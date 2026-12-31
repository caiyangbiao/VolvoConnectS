# Volvo Connect S

> [!WARNING]
> **⚠️ UNTESTED / 未实车测试** — Version 0.4.1S has **not yet been tested in a car**. Install at your own risk.
> 0.4.1S **尚未实车测试**，安装风险自负。Wired only, IHU 3.2, beta. Uninstall Volvo Connect Full / old Volvo Connect S (and any other CarPlay app) first.
> 仅有线、IHU 3.2、beta。安装前先卸载 Volvo Connect Full / 旧版 Volvo Connect S（及其他 CarPlay 应用）。

Volvo Connect Full 0.4.1 shell (Lysview dashboard, WEX fuel prices, EN/中文， day/night) with the CarPlay core replaced by klusekP/SensusCarPlay: full-screen CarPlay, DIM driver-display map, pinch-to-zoom. App ID `0x000000F2`.

基于 Volvo Connect Full 0.4.1（Lysview 仪表盘、WEX 油价、中英切换、日夜切换），CarPlay 内核换为 klusekP/SensusCarPlay：全屏 CarPlay、DIM 仪表地图、双指缩放。应用 ID `0x000000F2`。

## Install / 安装

- Homebrew: add repo `caiyangbiao/VolvoConnectS`, install Volvo Connect S. / 在 Homebrew 添加仓库 `caiyangbiao/VolvoConnectS` 后安装。
- Or USB: put the VBF from the release on a FAT32 stick. / 或把 release 里的 VBF 放到 FAT32 U 盘安装。
- Try parked: open the app → tap the CarPlay tile → plug in the iPhone. Tap the tile again while waiting to stop.
  建议停车测试：打开应用 → 点 CarPlay → 插 iPhone。等待时再点一次可停止。
- If the CarPlay screen stays black, check `data\view.log` and the receiver log `odbiornik.txt` for `[host] CarPlay on the screen`.
  若黑屏，查看 `data\view.log` 和 receiver 日志 `odbiornik.txt` 中是否有 `[host] CarPlay on the screen`。

## Changelog / 更新日志

- **2026-12-31 — 0.4.1S (UNTESTED / 未实车测试)**: Full 0.4.1 shell + klusekP/SensusCarPlay receiver, new ID 0x000000F2, pinch-to-zoom verified in code. Fixes the black-screen deadlock of the withdrawn 0.5.2S (picture place now recomputed continuously, as upstream does). Not yet tested in a car.

## Credits / 致谢

Zephyre195 (Lysview), nis057489 (CarPlay Full), klusekP (SensusCarPlay). Source in `source/`; upstream pins in `UPSTREAM.lock`.

Not affiliated with Volvo, Apple or Google. Installing unofficial software can damage your head unit; use at your own risk.
与 Volvo、Apple、Google 无关。安装非官方软件可能损坏车机，风险自负。
