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
