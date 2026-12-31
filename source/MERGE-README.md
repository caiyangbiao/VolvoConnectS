# Lysview 2.2.0 — Lysview + CarPlay Core (pinch + DIM)

All Lysview features kept (dashboard, weather, fuel, browser, Wikipedia, news, game,
Android Auto via Auto.exe, car page, online choices). The CarPlay internals
(view/carplay.c, view/video.c, view/h264.*) were replaced by nis057489's CarPlay Core
(vendored in carplay-core/, from Sensus_Fullscreen_Carplay testing branch), which adds:

- Pinch to zoom (two fingers), toggle in Settings > Phones
- iPhone map on the driver display (DIM), toggle in Settings > Phones
  (command 4 = dim_map 60/0, 5 = dim_way, 6 = carplay_fingers, wired in view/shell.cpp)

Adaptations: Lysview's screen.c kept as view/lys_screen.c for Android Auto/browser
pictures only; look/accent/marks moved to view/marks.c; core_start() in view/main.cpp;
carplay_place() instead of carplay_full(); carplay_lent instead of carplay_busy;
vendored core gained carplay_resize_to(on) so Lysview's picture-size choice still works
(mark car-size). PackageID stays 0x000000B9 so it upgrades Lysview in place and keeps
its data folder; Version 15 / 2.2.0.

Build: `../.venv/bin/python build.py usb ZZ` (ziglang, pillow, certifi).
Outputs: build/pkg (127 files), build/usb/Lysview_v2.2.0.vbf,
homebrew/packages/0x000000B9-2.2.0.zip + homebrew/spappstore.json.

Status 2026-12-30: clean compile of Lysview.exe (896 kB), Web.exe, Auto.exe; QML brace
check passed. NOT tested in a car, QML not rendered on a PC. Uninstall CarPlay Full /
SensusCarPlay first (same DiPO memory), restart screen, try parked.

## 2.2.1 — US localization (2026-12-30)

- Weather: Open-Meteo now asked in Fahrenheit + inches (wind already mph); hourly labels 12-hour AM/PM; °F shown.
- City search: geocoding restricted to US (countryCode=US), results show county/state; chosen city kept as "Name, ST".
- Fuel: UK retailer price lists (Asda/Esso/SGN/Motor Fuel/Sainsbury's/BP/Jet, pence/litre) removed.
  No free per-station US price feed exists without an API key (GasBuddy etc. are paid/keyed), so the page
  shows nearby stations (GasStationAtlas.com /api/near, name/address/miles) plus the state average price
  in $/gal (EnerStats /api/v1/states/XX.json, EIA data, CC BY 4.0), said plainly on the page.
  Grades: Regular / Diesel (old UK grade codes fall back to Regular). Dashboard tile shows $x.xx/gal.
- Allowlist (view/online.c + qml/Online.qml sites, must match): api.open-meteo.com,
  geocoding-api.open-meteo.com, gasstationatlas.com, enerstats.com.
- Clock 12-hour with AM/PM, date "dddd, MMMM d"; News shortcut BBC -> AP News (apnews.com);
  boot->trunk, tyres->tires, headlamps->headlights, colour->color, town->city in user-facing strings.
- Version 16 / 2.2.1, PackageID unchanged 0x000000B9. Outputs: homebrew/packages/0x000000B9-2.2.1.zip,
  homebrew/spappstore.json, build/usb/Lysview_v2.2.1.vbf (letters ZZ).
- If a UK town was chosen before, re-choose a US city once so the state average can be fetched.
Status: clean compile, 127-file pkg, QML brace check passed. NOT tested in a car.

## 2.2.2 — WEX Connect per-station fuel prices + grade choice (2026-12-30)

- Backend found from the WEX Connect Android APK (com.wex.octane 4.7.8, via apk20 mirror, SHA-1 matched
  APKPure): OAuth client-credentials (static embedded client id/secret, guest app, no user account) at
  wmd.wexonline.com/oauth-service/uaa/oauth/token, then GET site-locator-rest/fuelSites/v2 with
  latitude/longitude/radius/fuelType. Tested live near Weston MA: real per-station $/gal (ppg) + distance.
  This uses the app's embedded guest credential — clearly labeled in qml/Online.qml; WEX could rotate/block it.
- Grades (from fuelSites/fuelTypes): Regular (Unleaded Regular), Midgrade (Unleaded Plus),
  Premium (Unleaded Premium), Diesel (Diesel Regular). Choice persists in the kept town|fuel string,
  tap the grade key on the Fuel page to cycle; stations sorted cheapest first for the grade;
  dashboard tile shows the cheapest price for the chosen grade.
- Fallback if WEX fails: GasStationAtlas stations + EnerStats state average (2.2.1 behavior).
- Allowlist adds wmd.wexonline.com (view/online.c + Online.qml sites). fetch() gained method/body/headers.
- Version 17 / 2.2.2. Outputs: homebrew/packages/0x000000B9-2.2.2.zip, homebrew/spappstore.json,
  build/usb/Lysview_v2.2.2.vbf (ZZ). Clean compile, 127-file pkg. NOT tested in a car.

## Volvo Connect S 0.4.1S — 2026-12-31 (local build, not published)
Base is Volvo Connect Full **0.4.1** exactly (QML byte-identical to the 0.4.1
package; dashboard, WEX fuel, EN/中文, day/night, settings, Android Auto,
browser; **no** 0.5.0 Vehicle Status page), with only the CarPlay core
replaced by klusekP/SensusCarPlay's independent receiver
(klusek/adapter.cpp + VolvoConnectSReceiver.exe, upstream 2f72a7c /
1.0.20-beta). New PackageID **0x000000F2** (0x000000F1 was the withdrawn
0.5.1S/0.5.2S and is not reused), Version 3 / 0.4.1S, VBF letters MK.
QML diff vs 0.4.1 is main.qml only: connect/stop wording, tile tap ends the
receiver (command 7), picture-size choice disabled (receiver is always full
view), and the CarPlay touch area is a MultiPointTouchArea sending two
fingers with their place (pinch-to-zoom, on by default; Settings > Phones
toggle persists via data\one-finger / two-fingers marks).
Black-screen fix vs 0.5.2S: the adapter now re-works the picture place every
20 ms (apply_place(), as upstream watch() does) instead of only on a layout
change, when the iPhone was not connected yet and watching/carplay_w/h stayed
0 forever. Shared-memory/mutex/firewall names carry an F2 suffix so a
still-running withdrawn F1 receiver cannot block this one.
Build: `../../.venv/bin/python build.py usb MK`. NOT tested in a car.
Uninstall Volvo Connect Full / old Volvo Connect S (F1) / other CarPlay
apps first; settings do not carry over (new app ID).
Leaving full view keeps the session; returning to full view resumes the
picture (resume_wanted in adapter.cpp) instead of a black screen with the
dashboard hidden behind live==2.
