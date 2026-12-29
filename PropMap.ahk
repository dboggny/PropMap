#Requires AutoHotkey v2.0
#SingleInstance Force
#Include lib\WebView2\WebView2.ahk

; ============================================================
; PropMap.ahk  -  FT8 to CW propagation map (listen only)
; Listens for WSJT-X UDP messages on 127.0.0.1:2237 and shows
; FT8 and WSPR senders on a map, colored by whether CW should be readable.
; Sends nothing to WSJT-X and nothing to any radio.
; Map, colors and cutoffs live in map\propmap.html.
; ============================================================

global UDP_HOST := "127.0.0.1"
global UDP_PORT := 2237
global WM_SOCKET := 0x5000          ; private window message for socket events
global sock := -1, wv := 0, wvc := 0

main := Gui("+Resize", "FT8 to CW Map")
main.MarginX := main.MarginY := 0
main.OnEvent("Close", Shutdown)
main.OnEvent("Size", (g, mm, w, h) => (mm != -1 && wvc) ? wvc.Fill() : 0)
main.Show("w1200 h700")

dataDir := EnvGet("LOCALAPPDATA") "\PropMap"
DirCreate(dataDir)
wvc := WebView2.CreateControllerAsync(main.Hwnd, , dataDir).await2()
wv := wvc.CoreWebView2
page := "file:///" StrReplace(StrReplace(A_ScriptDir "\map\propmap.html", "\", "/"), " ", "%20")
wv.Navigate(page)

if !StartUDP() {
    MsgBox("Could not listen on UDP " UDP_HOST ":" UDP_PORT ".`nAnother program may already be using it.", "PropMap", "Icon!")
}
return


; ============================================================
; UDP LISTENER (Winsock, event driven through a window message)
; ============================================================
StartUDP() {
    global sock
    wsadata := Buffer(408, 0)
    if DllCall("Ws2_32\WSAStartup", "UShort", 0x0202, "Ptr", wsadata)
        return false
    sock := DllCall("Ws2_32\socket", "Int", 2, "Int", 2, "Int", 17, "Ptr")   ; AF_INET, SOCK_DGRAM, UDP
    if (sock = -1)
        return false
    sa := Buffer(16, 0)
    NumPut("UShort", 2, sa, 0)
    NumPut("UShort", DllCall("Ws2_32\htons", "UShort", UDP_PORT, "UShort"), sa, 2)
    NumPut("UInt", DllCall("Ws2_32\inet_addr", "AStr", UDP_HOST, "UInt"), sa, 4)
    if DllCall("Ws2_32\bind", "Ptr", sock, "Ptr", sa, "Int", 16) {
        DllCall("Ws2_32\closesocket", "Ptr", sock), sock := -1
        return false
    }
    OnMessage(WM_SOCKET, OnSocket)
    DllCall("Ws2_32\WSAAsyncSelect", "Ptr", sock, "Ptr", main.Hwnd, "UInt", WM_SOCKET, "Int", 1)  ; FD_READ
    return true
}

OnSocket(wParam, lParam, msg, hwnd) {
    static pkt := Buffer(65536, 0)
    loop {
        n := DllCall("Ws2_32\recvfrom", "Ptr", sock, "Ptr", pkt, "Int", pkt.Size, "Int", 0, "Ptr", 0, "Ptr", 0, "Int")
        if (n <= 0)
            break
        try HandlePacket(pkt, n)
    }
}


; ============================================================
; WSJT-X MESSAGE PARSING (Qt QDataStream, big-endian)
; ============================================================
HandlePacket(b, n) {
    if (n < 12 || BE32(b, 0) != 0xADBCCBDA)
        return
    typ := BE32(b, 8)
    off := 12
    ReadStr(b, &off)                         ; Id
    if (typ = 1) {                           ; Status
        dial := BE32(b, off) * 4294967296 + BE32(b, off + 4), off += 8
        mode := ReadStr(b, &off)
        Post('{"type":"status","dial":' dial ',"mode":"' Esc(mode) '"}')
    } else if (typ = 2) {                    ; Decode
        isNew := NumGet(b, off, "UChar"), off += 1
        off += 4                             ; time (ms since midnight)
        snr := BE32(b, off), off += 4
        if (snr >= 0x80000000)
            snr -= 4294967296
        off += 8                             ; delta time (double)
        off += 4                             ; delta frequency
        mode := ReadStr(b, &off)
        text := ReadStr(b, &off)
        lowConf := NumGet(b, off, "UChar"), off += 1
        offAir := (off < n) ? NumGet(b, off, "UChar") : 0
        if (!isNew || lowConf || offAir)
            return
        Post('{"type":"spot","snr":' snr ',"mode":"' Esc(mode) '","msg":"' Esc(text) '"}')
    } else if (typ = 10) {                   ; WSPR Decode
        isNew := NumGet(b, off, "UChar"), off += 1
        off += 4                             ; time
        snr := BE32(b, off), off += 4
        if (snr >= 0x80000000)
            snr -= 4294967296
        off += 8                             ; delta time (double)
        freq := BE32(b, off) * 4294967296 + BE32(b, off + 4), off += 8
        off += 4                             ; drift
        call := ReadStr(b, &off)
        grid := ReadStr(b, &off)
        off += 4                             ; power (dBm)
        offAir := (off < n) ? NumGet(b, off, "UChar") : 0
        if (!isNew || offAir)
            return
        Post('{"type":"wspr","snr":' snr ',"freq":' freq ',"call":"' Esc(call) '","grid":"' Esc(grid) '"}')
    }
}

BE32(b, off) {
    return (NumGet(b, off, "UChar") << 24) | (NumGet(b, off + 1, "UChar") << 16)
         | (NumGet(b, off + 2, "UChar") << 8) | NumGet(b, off + 3, "UChar")
}

ReadStr(b, &off) {
    len := BE32(b, off), off += 4
    if (len = 0xFFFFFFFF || len = 0)
        return ""
    s := StrGet(b.Ptr + off, len, "UTF-8")
    off += len
    return s
}

Esc(s) {
    s := StrReplace(s, "\", "\\")
    return StrReplace(s, '"', '\"')
}

Post(json) {
    global wv
    if wv
        try wv.PostWebMessageAsJson(json)
}

Shutdown(*) {
    global sock, wv, wvc
    if (sock != -1)
        DllCall("Ws2_32\closesocket", "Ptr", sock)
    DllCall("Ws2_32\WSACleanup")
    wv := wvc := 0
    ExitApp
}
