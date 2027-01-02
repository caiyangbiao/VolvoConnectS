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

## Volvo Connect S 0.4.3S — 2027-01-01 (UNTESTED test prerelease)
klusekP core updated 1.0.20-beta (2f72a7c) -> **1.0.21-beta (f1b470d, tag
v1.0.21-beta)**: CarPlay theme follows the car day/night signal
(Auto/Light/Dark, Settings > CarPlay, command 9, data\theme; night.h polled
in the adapter beat, receiver primes + setNightMode/uiAppearanceUpdate),
settings from the VolvoConnectS icon on the CarPlay screen
(shared::OpenSettings: picture hides, session/music/DIM go on, shell opens
Settings > CarPlay; back via dashboard CarPlay tile), upstream
paint/animation transition code merged (no live tile in this shell, so
hw::animate stays 0 — picture is Whole or hidden; inputTag/blockTouch/redraw
wired). Shared area renamed VolvoConnectSF2Area31 (upstream Area30->31).
Driver-display choices (cluster.h, since 1.0.19) now in Settings > CarPlay
(command 19, data\map-view, next connection): content (map+directions / map
only / directions), directions position (auto/left/right/top), resolution
640x480/720x540/800x600, zoom -5..+5, arrival time, song under map.
QML diff vs 0.4.1S: main.qml only (+ cjk.ttf extended with LXGW WenKai
glyphs for the new Chinese strings, glyf outlines, existing glyphs
unchanged; FONT-NOTICE.txt). Adapter black-tile fix (apply_place every
20 ms), pinch on by default, dashboard/WEX/EN-中文/day-night/Android
Auto/browser preserved. Version 5 / 0.4.3S, VBF letters MN, PackageID
0x000000F2 unchanged. IHU 3.2 only in this package (upstream 1.0.21 also
lists IHU 3.1 in its Homebrew entry; not claimed here). Homebrew repo
unchanged, still offering 0.4.1S; 0.4.3S is release assets only.
Build: `../../.venv/bin/python build.py usb MN`. NOT tested in a car.

## Volvo Connect S 0.4.44S — 2027-01-01 (UNTESTED, local only, not published)
Base: 0.5.1S-beta3 three-module tree (Lysview main/navigation interface
only, CarPlay+ complete settings on klusekP 1.0.21-beta, SensusLink
沃尔沃智联 car-status module GPL-3.0 PaiPai). Requested "SensusCarPlay
1.0.31-beta" does not exist upstream as of 2027-01-01; latest is
1.0.21-beta (f1b470d), already vendored, used here. Fixes ported from
volvo-connect-s-0.4.3-fix (diff vs 0.4.3): night::begin() moved out of
carplay_start() (pre-Qt; root cause of the 0.4.3S in-car spinner) into
carplay_qt_up() called from view/main.cpp after QML load, startup log
milestones ([view] carplay_start / done / QML loaded, [host] qt up /
day/night asked) to data\view.log; view/unit.h declaration; cjk.ttf
(0,3) Unicode cmap added (copy of (3,1), glyphs unchanged). Async
Loader isolation from beta3 retained. Version code 10 / 0.4.44S, VBF
letters MS, PackageID 0x000000F2 unchanged.
Build: `../../.venv-beta3/bin/python build.py usb MS`. NOT tested in a car.

## Volvo Connect S 0.4.44S Chengdu core — 2027-01-01 (UNTESTED, local only, not published)
Route (a): Chengdu SensusCarPlay 1.0.31-beta receiver + Bluetooth binaries
verbatim under their own names (src/chengdu/, sha256 in UPSTREAM.lock),
driven by LysviewFull/klusek/adapter.cpp through SensusCarPlayArea30
shared memory. Evidence: receiver/Bluetooth strings are klusekP 1.0.20-era
(internal version "1.0.20-beta", Area30, home-icon = Home press, no theme/
OpenSettings/compass-limit-scale/dim-off); all Chengdu extras
(door/window banner, USB-first auto-wireless, skin, oldMusic, resize,
DIM settings) live in its view host/QML, so the host extras were ported
(banner already via SensusLink alarm; cable detection via the DiPO
NoPhone field, checksum-verified; oldMusic via voice::old; skin not
ported) and the Chengdu view host was not used (no Lysview/WEX/browser/
Android services). Host paint/queue/decoder/cluster back to 1.0.20-era;
shared Area layout identical to 0.4.1 except the area name. Gains/split
kept (host-side voice mixing). Removed dead controls: CarPlay theme,
settings-from-icon, DIM on/off, compass/limit/scale. Manifest sleeping
line single-spaced to match the receiver's search (tabbed form never
matched). Startup lessons kept: no Qt-library init before Qt
(carplay_qt_up only logs), cjk.ttf (0,3) cmap, async Loader isolation,
data\view.log milestones. Version code 11 / 0.4.44S, VBF letters MT,
PackageID 0x000000F2 unchanged. Uninstall the Chengdu E9 app first
(shared Area30/mutex names). Rescue file SensusCarPlay-off.
Build: `../../.venv-beta3/bin/python build.py usb MT`. NOT tested in a car.

## Volvo Connect S 0.4.45S — 2027-01-01 (UNTESTED, local only, not published)
Copied from the in-car-working 0.4.44S Chengdu tree (that tree untouched).
Host/QML only: first-plug auto-open watchdog + `[auto]` view.log milestones
(adapter.cpp), lag perf (shell.cpp property cache, no touch logging,
fullscreen beat skips; adapter place on change + 2/s; QML clock pause),
anomaly overlay over CarPlay (Car.qml anomaly + main.qml overlay,
diagnostics test in CarPlaySettings.qml), four-tab/four-corner spacing,
IAQS recirculation text removed, tyre numeric placeholder (investigated:
no real psi/kPa in QVICIFCarSignal, warning byte only). Version code 12,
VBF letters MU. Artifacts sha256 vbf 3a6a58fd4f6f…, zip 2759b3613d2e….
