# Volvo Connect S

A Homebrew repository for Volvo Sensus IHU 3.2 head units.
**0.4.50S is in-car verified and is what Homebrew offers here.**
Tested by Yang on a **2020 Volvo XC90, IHU 3.2**: 0.4.50S pass
(2027-01-02; 0.4.49S/0.4.48S/0.4.47S likewise verified there, incl. the
car-status anomaly overlay in CarPlay.) / **0.4.50S 已实车验证，
Homebrew 提供此版**（测试车型 2020 XC90、IHU 3.2）。

**Volvo Connect S 0.4.50S = Lysview main/navigation interface**
(dashboard, WEX fuel prices, EN/中文， day/night, settings, Android Auto,
browser; Zephyre195, in the Volvo Connect Full 0.4.1 merge by nis057489)
**+ Chengdu SensusCarPlay 1.0.31-beta CarPlay core**
(csco11094995 / SensusPlay, GPL-3.0, klusekP/SensusCarPlay lineage based
on LIVI by Lasse Heitgres) **+ 沃尔沃智联 SensusLink car-status module**
(PaiPai, GPL-3.0).

Integration route: the Chengdu receiver and Bluetooth programs are shipped
**under their own names** (`SensusCarPlayReceiver.exe`,
`SensusCarPlayBluetooth.exe`; in 0.4.49S two same-length identity fields
are patched in place — session name `SensusCarPlay` -> `VolvoConnectS`
and the embedded 120x120 OEM icon -> the Volvo Connect S icon — so the
CarPlay screen and iPhone CarPlay settings show this app; no code bytes
change, see `source/chengdu/PATCH-0.4.49S.txt`) and driven by our Lysview host through their
`SensusCarPlayArea30` shared memory, exactly as the Chengdu host drives
them. The Chengdu view host is not used (it has no Lysview/WEX/browser/
Android Auto services); its host-side extras are ported instead:
**USB有线优先、找不到手机自动转无线** (toggle in Settings > CarPlay >
General, **off by default** since this rebuild: wireless can leave
CarPlay with no picture, so it only runs when turned on there), **门窗未关横幅** (door/window alarm banner from
the SensusLink module), old-music output toggle. Its white/black/blue
skin is not ported; Lysview day/night + accent colour stays.

The Chengdu receiver is a 1.0.20-era core (it reports "1.0.20-beta"
internally), so features klusekP 1.0.21 added are **not** in this build and
their controls are removed, not left dead: CarPlay theme following the car,
settings from the icon on the CarPlay screen (that icon presses Home;
settings are reached from the half-screen tile button row),
driver-display map on/off, compass / speed-limit / display-scale choices.
Sound gains and independent nav volume remain (mixed on the host side).
Full corresponding source is in `source/` (GPL); the Chengdu fork source is
unpublished, so for the two binaries the corresponding source is
this tree plus upstream klusekP (see `UPSTREAM.lock`).

**Volvo Connect S 0.4.50S = Lysview 主界面**（仪表盘、WEX 油价、中英、
日夜、设置、Android Auto、浏览器）**+ 成都 SensusCarPlay 1.0.31-beta
CarPlay 内核**（接收器/蓝牙程序保留原名、用其共享内存驱动；0.4.49S 等长修补身份字段：CarPlay 内名称/图标改为 VolvoConnectS；USB 有线
优先、找不到手机自动转无线；门窗未关横幅）**+ 沃尔沃智联车况模块**。
成都内核没有 CarPlay 主题、仪表地图开关、指南针/限速/显示比例，
相关开关已移除；声音增益/导航独立音量保留（宿主侧混音）。

## Install / 安装

App ID **`0x000000F2`**, version code **19**, VBF letters **NB**
(Homebrew offers this build).
**Uninstall Volvo Connect Full, the old Volvo Connect S (`0x000000F1`),
the Chengdu SensusCarPlay app (`0x000000E9`) and any other CarPlay app
first** — this build shares the Chengdu receiver's shared-memory/mutex
names, so only one CarPlay app can run. IHU 3.2 only, beta. Connect flow:
open the app, tap the CarPlay tile on the dashboard; wireless is off by
default (it can leave no picture); turn on USB-first auto-wireless in
Settings > CarPlay > General only if you want it. Leaving full view
keeps music and the DIM map running. Start-with-the-car rescue file on a
USB stick is named `SensusCarPlay-off` (the name inside the Chengdu
receiver). Unofficial software, not affiliated with Volvo or Apple;
install at your own risk. **Tested vehicle: 2020 Volvo XC90
(IHU 3.2) — 0.4.50S in-car verified there.**

新 app ID `0x000000F2`，版本代码 19，VBF 字母 NB（Homebrew 提供
0.4.50S）。装前先卸载 Volvo
Connect Full、旧版 Volvo Connect S（F1）、成都 SensusCarPlay（E9）等
其他 CarPlay app。仅 IHU 3.2。测试车辆为 2020 XC90（IHU 3.2）：
0.4.50S 已实车验证（测试通过）。

The nis057489-core version, **Volvo Connect Full**, lives in
[caiyangbiao/VolvoConnectfull](https://github.com/caiyangbiao/VolvoConnectfull).

## Changelog / 变动日记

### 0.4.50S — 2027-01-02 (in-car verified / 已实车验证)
- On in-car-verified 0.4.49S (2020 XC90, IHU 3.2). Yang photo
  feedback: bottom-right CarPlay "Volvo Connect S Settings" pill
  removed entirely (fullscreen + live tile, incl. native corner cut
  and touch exclusion — full CarPlay picture restored; settings from
  the half-screen tile button row). Anomaly overlay shows 10 seconds
  only on anomaly change / entering CarPlay, then hides completely
  (no persistent strip, no re-expand). Code 19, letters NB.
  In-car verified by Yang (2020 XC90, IHU 3.2); Homebrew offers 0.4.50S.
  / 去掉 CarPlay 右下角设置 pill（全屏+半屏，画面完整恢复，设置从
  半屏按钮栏进入）；车况异常浮窗只显示 10 秒后完全隐藏。已实车验证
  （2020 XC90、IHU 3.2），Homebrew 提供此版。

### 0.4.49S — 2027-01-02 (in-car verified / 已实车验证)
- **Same-version rebuild, code 18, letters NA** (Yang corrections):
  CarPlay icon re-embedded at the app-tile framing (96%, 115x115 in the
  120x120 OEM slot) so it corresponds to the Volvo Connect S app icon,
  name VolvoConnectS (13-char field); alarm replaces the top-right
  (half-screen) / home vehicle image with the car-status top-view
  image, warning text overlaid ON that image, door/window amber lines;
  remaining range is a button in the same row as Open full view /
  Settings (tap -> car-status); homepage XC90 front is now a full
  front PHOTO-style image (photorealistic render, not a real photo;
  day/night, default; model selection on car-status unchanged);
  diagnostics Kernel line shows 0.4.49S (upstream credits/versions
  below unchanged). In-car verified by Yang (2020 XC90, IHU 3.2);
  Homebrew offers 0.4.49S.
  / 同版本重构（代码 18、字母 NA）：CarPlay 图标与应用图标同框
  （96%）、名称 VolvoConnectS；报警时右上/主页车图换车况俯视图、
  警告文字叠在俯视图上、门窗琥珀线；剩余里程按钮与打开全屏/设置
  同一行、点按进车况；主页 XC90 为完整正面照片风格图（渲染图、
  非实拍，日/夜）；诊断内核显示 0.4.49S。已实车验证（2020 XC90、IHU 3.2），
  Homebrew 提供此版。
- On in-car-verified 0.4.48S (2020 XC90, IHU 3.2). CarPlay identity:
  receiver/Bluetooth session name patched in place `SensusCarPlay` ->
  `VolvoConnectS` (13 chars, the fixed field cannot hold the spaced
  name) and the embedded OEM icon replaced by the Volvo Connect S icon
  (same 4897-byte slot), so the CarPlay screen icon/label and iPhone
  CarPlay settings show this app; no code bytes change
  (`source/chengdu/PATCH-0.4.49S.txt`; an already-paired iPhone may cache
  the old name/icon — forget the car and re-pair if so).
  **Volvo Connect S Settings pill** in the CarPlay picture corner
  (fullscreen + live tile/half-screen; corner scissored out of the video
  plane like the anomaly banner strip, touch excluded there) opens
  settings without unplugging, return button / 30 s auto-return as
  before. Half-screen home: door-open warning dialog top-aligned and
  centred (warning text + car-status top-view car image centred, amber
  door/window lines), remaining range （剩余里程） and a Vehicle Status
  entry. Chinese font unified Songti: subset Noto Serif SC Medium
  (glyf, (0,3) cmap). The old shut wording is replaced by 关闭 everywhere.
  Half/full home car image is now the XC90 facelift front (diagonal
  grille, slim Thor's hammer; car-status model selection unchanged).
  Bottom menu label texts removed, necessary labels 3 sizes smaller.
  Diagnostics: kernel shown as version number (1.0.31-beta), credits
  Lysview 2.0 / SensusCarPlay 1.0.21-beta (klusekP) / SensusCarPlay
  1.0.31-beta (Chengdu csco11094995) / SensusLink PaiPai, releases link,
  open-source note and disclaimer, EN/中文. Code 17, letters MZ.
  (First 0.4.49S build, code 17/MZ, superseded by the rebuild above.)
  / CarPlay 内名称/图标改为 VolvoConnectS（等长修补）；画面角落
  Volvo Connect S 设置入口（全屏+半屏，不拔线进设置）；半屏主页
  车门未关警告弹窗（靠上居中、车况俯视图、琥珀色门窗线）+ 剩余里程
  + 车况总览入口；中文统一宋体（Noto Serif SC 子集）；关闭用词统一；
  半屏/全屏主页为 XC90 改款前脸；底部菜单文字去掉、必要文字小 3 号；
  诊断页内核版本号+版权方/版本+链接+开源说明+免责。

### 0.4.48S — 2027-01-01 (in-car verified / 已实车验证)
- On in-car-verified 0.4.47S (2020 XC90, IHU 3.2): anomaly overlay
  restyled (background box 10% opacity, orange warning text, each
  alert on its own line, top-aligned and centred; strip height grows
  per line), homepage no longer shows "tyres OK", tyre labels deduped
  ("Front left", just "OK" in a compact pill above the wheel),
  car-status stage enlarged (car body as large as it fits, compact
  translucent pills), open windows drawn at their window position in
  the same line style as open doors, settings/half-screen while
  CarPlay runs now auto-returns after 30 s (reset on interaction,
  manual "Return to CarPlay" button; receiver wantFull / phone Expand
  held while settings are open), homepage front-face car image
  follows the car-status model selection (9 models day/night, default
  2020 XC90 front). Code 16, letters MY. **In-car verified on a
  2020 XC90, IHU 3.2 (2027-01-01); Homebrew offers 0.4.48S.**
  / 浮窗改版（10% 底框、橙字、一行一条、
  居中靠上）；主页去掉胎压正常文字；轮胎标签去重、车身上方小 pill
  显示 OK；车况车身放大；开窗在窗位画线；设置/半屏 30 秒自动返回
  CarPlay（操作重置、手动返回按钮）；主页正脸车图跟随车型选择
  （默认 XC90）。已实车验证（2020 XC90、IHU 3.2），
  Homebrew 提供 0.4.48S。

### 0.4.47S — 2027-01-01 (in-car verified / 已实车验证)
- **Tested on a 2020 Volvo XC90, IHU 3.2: the car-status anomaly
  overlay works in CarPlay.** The overlay never popped during CarPlay
  navigation because the phone's picture is drawn over the QML page;
  now the picture is scissored out of a strip at the top while an
  anomaly is present (tall banner 9 s on a change / entering CarPlay,
  then a slim strip that stays and re-expands every 30 s, picture
  undistorted). Settings button in the small window: opens CarPlay
  settings with the phone still plugged in (picture hidden, session
  kept). Code 15, letters MX. / 2020 XC90（IHU 3.2）实车验证：CarPlay
  中车况异常浮窗可用（画面顶部让出横幅带）；小窗口新增设置按钮，
  不拔线进设置。

### 0.4.46S — 2027-01-01
- Replug auto-fullscreen fix (sound but no fullscreen after several
  plug/unplug cycles): every new session arms a bounded fullscreen-ask
  budget (8 asks, 2 s apart, tile included); a deliberate leave pauses
  it for that session only. Page-bottom footer text and the tyre
  pressure placeholder removed (no numeric tyre signal exists).
  Code 14, letters MW. / 重新插拔自动全屏修复；去掉页脚与胎压占位数字。

### 0.4.45S (MV fix rebuild) — 2027-01-01 (in-car verified / 已实车验证)
- Touch mapping fixed (finger was reported 10 px left / 56 px above),
  touch calibration stepper, wireless auto-fallback off by default,
  first-plug auto-open watchdog, CarPlay lag optimizations, car-status
  anomaly overlay, four-tab spacing. Code 13, letters MV.
  / 触屏位置修复+校准、无线默认关闭、首次插入自动打开、卡顿优化、
  车况异常浮窗。

### 0.4.45S Chengdu core (MU, superseded by the MV fix above) — 2027-01-01
- On in-car-working 0.4.44S: first-plug auto-open watchdog (auto-open
  listens from app start; phone on cable with no session 9 s -> receiver
  restarted by software, max 2, `[auto]` log milestones), CarPlay lag
  perf (no per-touch logging, cached QML property sets, browser/online/
  Android/clock paused under fullscreen, place re-work on change + 2/s),
  car-status anomaly floating overlay over CarPlay fullscreen (real
  14 signals, EN/中文， auto-dismiss, touch passes through, diagnostics
  test trigger), four-tab fitted widths + four-corner tyre card spacing,
  IAQS recirculation text removed. Numeric tyre pressure investigated:
  **no real psi/kPa signal** (one warning byte per tyre, no unit/scale)
  — warning kept, `-- psi · -- kPa` placeholder, nothing invented.
  Code 12, letters MU. Not tested in a car. / 首次插入自动打开看门狗、
  CarPlay 卡顿优化、车况异常浮窗、四栏间距、去掉 IAQS 内循环提示；
  胎压无真实数值信号，不编造数字。未实车测试。

### 0.4.44S Chengdu core — 2027-01-01 (UNTESTED, local only / 未实车测试，仅本地，未发布)
- CarPlay core swapped from klusekP 1.0.21-beta (previous local 0.4.44S,
  code 10 / MS) to **Chengdu SensusCarPlay 1.0.31-beta** receiver +
  Bluetooth binaries, verbatim under their own names, driven by the
  Lysview host/adapter through `SensusCarPlayArea30` shared memory
  (1.0.20-era layout: no theme word, no OpenSettings request; host
  paint/queue/decoder back to the 1.0.20-era code). Lysview interface
  (dashboard/WEX/EN-中文/day-night) and SensusLink car-status module
  preserved, incl. door/window alarm banner.
- Chengdu host extras ported: USB-first with automatic wireless fallback
  when no phone is on the cable (DiPO field read, checksum-verified;
  toggle, default on), old-music output toggle. White/black/blue skin
  not ported (Lysview day/night + accent instead).
- Removed as unavailable in the Chengdu core (no dead controls): CarPlay
  theme, settings-from-CarPlay-icon, DIM map on/off, compass/speed-limit/
  display-scale. Gains/split audio kept (host-side mixing). DIM settings
  are the six the Chengdu receiver reads (content/position/resolution/
  zoom/ETA/song, data\map-view).
- Manifest sleeping-service line now single-spaced exactly as the
  Chengdu receiver searches for it (the tabbed form never matched, so
  start-with-the-car could not find its line). Rescue file:
  `SensusCarPlay-off`. Same ID 0x000000F2, version code 11, VBF letters
  MT. Not tested in a car. / 内核换成都 SensusCarPlay 1.0.31-beta
  （接收器/蓝牙原样保留）；USB 有线优先自动无线、门窗横幅；无主题/
  仪表开关/指南针等成都内核没有的功能。未实车测试。


### 0.4.44S (klusekP core, superseded locally) — 2027-01-01 (UNTESTED, local only / 未实车测试，仅本地，未发布)
- Lysview main/navigation interface + **klusekP/SensusCarPlay receiver
  core 1.0.21-beta (f1b470d)** + CarPlay+ complete settings module +
  **沃尔沃智联 SensusLink car-status module** (PaiPai, GPL-3.0), on the
  0.5.1S-beta3 three-module base. **Note: a "1.0.31-beta" core does not
  exist upstream as of 2027-01-01 — klusekP's latest release is
  1.0.21-beta, which is what this build uses.**
- Startup fix ported from the 0.4.3S-fix tree (0.4.3S hung on the
  spinner in the car): `night::begin()` (QtVictoriaIF/AppSettingLib
  day/night init) no longer runs inside `carplay_start()` before Qt;
  it runs in `carplay_qt_up()` after Qt/QML have loaded, with startup
  log milestones to data\view.log. `cjk.ttf` gained a (0,3) Unicode
  cmap subtable. Async Loader module isolation retained.
- Same ID 0x000000F2, version code 10, VBF letters MS. Not tested in
  a car. / Lysview 主界面 + klusekP 1.0.21-beta 内核（上游无
  1.0.31-beta，最新即 1.0.21-beta）+ 智联车况模块；日夜初始化移到
  Qt/QML 加载之后（修复 0.4.3S 转圈），字体补 (0,3) cmap。未实车测试。

### 0.5.1S-beta3 — 2027-01-01 (BETA, untested, local only / 未测试，仅本地)
- Three-module architecture: **Lysview is only the main/navigation
  interface and style** (dashboard, WEX, EN/中文， day/night; weather/
  browser/Android Auto/Lights-off remain main-interface tiles). Lysview's
  own car page and CarPlay settings are removed — Settings tabs are now
  外观 / 主页 / CarPlay+ (old 手机/车辆 tabs gone). **CarPlay module =
  CarPlay+ complete** (four tabs 通用/仪表显示/声音/测试与诊断 on the
  klusekP 1.0.21-beta receiver; knob-adjusts-nav gap stated in the Sound
  tab). **车况 module = 沃尔沃智联 SensusLink complete car-status module**
  (PaiPai, GPL-3.0: 14-signal `carPartMask`, summary + calibration, IAQS,
  reach/fuel/speed cards, top/side views, 14-chip matrix; our 9 models
  day/night, EN/中文）. Same ID 0x000000F2, version code 8, VBF letters MQ.
  QML harness + Loader-isolation + glyph/reserved-name checks pass
  (tests-qml/). Not tested in a car. / 三模块架构：Lysview 仅主界面；
  CarPlay+ 完整模块；智联完整车况模块。未实车测试。

### 0.5.1S-beta — 2027-01-01 (BETA, untested, local only / 未测试，仅本地)
- Three modules merged on the Lysview navigation shell: **CarPlay+ settings**
  (four tabs 通用/仪表显示/声音/测试与诊断： start with the car with failure
  auto-off + USB rescue, open on connect, live half-screen tile, driver
  display content/position/resolution/scale/zoom/arrival/speed-limit/
  compass/music, independent nav volume + nav/media gains 50–150%,
  wireless test, connection checklist, save report / copy communication
  programs to USB, clear data), **SensusLink vehicle status** （车况总览：
  14 signals, summary line, IAQS, top/side views, 9 models day/night,
  door animation; structure by PaiPai, GPL-3.0, adapted), Lysview
  dashboard/WEX/EN-中文/day-night preserved. Receiver/adapter modified
  where the klusekP core lacked support (cluster compass/limit/scale,
  voice gains, boot/tile/wireless wiring, Bluetooth program built).
  Same ID 0x000000F2, version code 6, VBF letters MO. Not tested in a car.
  / 三模块合并：Lysview 导航界面 + CarPlay+ 四页设置（随车启动含失败
  自动关闭与 U 盘救援、接入自动打开、半屏实时、仪表全项、导航独立
  音量与增益、无线测试、诊断/保存报告/清除数据）+ 智联车况总览
  （14 路信号、汇总行、IAQS、俯视/侧视、9 车型日夜）。未实车测试。

### 0.4.3S — 2027-01-01 (UNTESTED / 未实车测试)
- klusekP/SensusCarPlay core 1.0.20-beta -> **1.0.21-beta** (f1b470d):
  CarPlay theme follows the car's day/night (Auto/Light/Dark in
  Settings > CarPlay), tap the VolvoConnectS icon on the CarPlay screen to
  open settings without disconnecting, upstream transition painting merged
  (no live tile in this shell). Driver-display settings added: content,
  directions position, resolution 640×480/720×540/800×600, zoom ±5,
  arrival time, song under the map (next iPhone connection). Dashboard,
  WEX, EN/中文， day/night, Android Auto, browser, pinch and the black-tile
  fix preserved. Version code 5, VBF letters MN. Not tested in a car.
  / 内核更新至 klusekP 1.0.21-beta：CarPlay 主题跟随车辆日夜（设置 >
  CarPlay 里可选自动/浅色/深色）；点 CarPlay 画面上的 VolvoConnectS 图标
  打开设置不断开连接。新增仪表盘设置：显示内容、导航位置、分辨率、缩放
  ±5、到达时间、地图下歌曲（下次连接生效）。未实车测试。

### 0.4.1S — 2026-12-31
- Rebuilt on the known-good **Full 0.4.1** shell (no Vehicle Status page),
  CarPlay core from klusekP/SensusCarPlay @ 2f72a7c. New app ID
  `0x000000F2`; the withdrawn 0.5.1S/0.5.2S ID `0x000000F1` is not reused.
  Fixes the 0.5.2S black CarPlay screen: the picture place is now re-worked
  every 20 ms (as upstream does), so the picture turns on when the iPhone
  connects instead of staying black. Pinch-to-zoom on by default.
  / 以稳定的 Full 0.4.1 界面重建，只换 klusekP 内核；新 ID F2，不复用已
  撤回的 F1。修复 0.5.2S 黑屏：画面位置每 20ms 重算，iPhone 连上即亮。
  双指缩放默认开启。

### 0.5.2S / 0.5.1S — 2026-12-31 (withdrawn)
- Black CarPlay screen in the car; withdrawn the same day. Do not install.
  / 车上 CarPlay 黑屏，已撤回，请勿安装。

