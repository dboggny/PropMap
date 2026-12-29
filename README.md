# PropMap

FT8/WSPR to CW propagation map for Windows, by KD2RCQ.

PropMap listens to WSJT-X and draws a line from each station it decodes to your grid. The line color tells you whether CW from that area should be readable by ear. It only listens. It sends nothing to WSJT-X or to your radio.

- Green: -6 dB or better, solid copy
- Yellow: -7 to -17 dB, marginal
- Red: -18 dB or worse, not copyable

## What you need

- Windows 10 or 11
- [AutoHotkey v2](https://www.autohotkey.com/) (version 2, not 1.1)
- WSJT-X, decoding FT8 or WSPR

Everything else is included.

## Setup

1. On this page click the green Code button, then Download ZIP.
2. Right-click the ZIP file, choose Extract All, and extract it to `C:\PropMap`. Avoid Desktop and Documents, because they can be inside OneDrive.
3. Open the extracted folder, then the `map` folder. Right-click `propmap.html`, choose Open with, then Notepad.
4. Find the line `const HOME_GRID = "AA00AA";` and replace AA00AA with your grid. Keep the quotation marks. Save.
5. In WSJT-X open File, Settings, Reporting. Set UDP Server to `127.0.0.1` and the port to `2237`. Click OK.
6. Put WSJT-X in FT8 or WSPR mode and let it decode.
7. Double-click `PropMap.ahk`.

Lines should appear within a minute or two. Only messages that include a grid are plotted, so a quiet band takes longer.

## Controls

- Band: Live follows WSJT-X. Pick another band to see spots heard earlier this session.
- Lines: how many stations to show, most recent first.
- Color checkboxes: show or hide each color.
- Mouse wheel zooms, drag pans, double-click resets.
- Side list: call, grid, median dB, number of reports (n), minutes since last heard.

## If something goes wrong

- Error about the AutoHotkey version: install version 2.
- "Could not listen on UDP": another program, such as GridTracker or JTAlert, is using port 2237. Close it and start PropMap again.
- Stays on "Waiting for WSJT-X": check step 5, and that WSJT-X is running.
- Error about WebView2: install the Evergreen runtime from [Microsoft](https://developer.microsoft.com/en-us/microsoft-edge/webview2).

## How the colors were chosen

FT8, WSPR and CW signal reports are all compared in a 2500 Hz bandwidth. Each color uses the median report for that callsign on that band.

- Red: [PA3FWM](https://www.pa3fwm.nl/technotes/tn09b.html) lists -18 dB for CW copied by ear.
- Green: [K0NR](https://www.amateurradio.com/weak-signal-performance-of-common-modulation-formats/) gives -12 dB as a conservative figure. Green adds 6 dB for fading, QRM and operator skill. That margin is a judgment call, not a sourced number.

FT8 reports count for 15 minutes and WSPR reports for 30. You can change the cutoffs and times at the top of the script in `map\propmap.html`.

The map shows that the path is open. It does not promise a given CW station is loud, since its power and antenna may differ.

## Credits

- [thqby/ahk2_lib](https://github.com/thqby/ahk2_lib): WebView2 library for AutoHotkey v2, MIT license
- `WebView2Loader.dll`: Microsoft, from the [WebView2 SDK](https://www.nuget.org/packages/Microsoft.Web.WebView2), under the license on that page
- [Natural Earth](https://github.com/martynafford/natural-earth-geojson): map outlines, public domain

The ahk2_lib license is in the `licenses` folder.
