# Volvo Connect S

> **⚠️ Withdrawn (2026-12-31):** 0.5.1S/0.5.2S do not work and have been
> removed pending a fix. No version is offered here right now. If S is
> installed in the car, uninstall it in Homebrew; Volvo Connect Full
> 0.4.1 in caiyangbiao/VolvoConnectfull is the current working version.
>
> **⚠️ 已下架（2026-12-31）：** 0.5.1S/0.5.2S 不能用，已移除待修复。
> 本 repo 目前不提供任何版本。车上若已装 S，请在 Homebrew 里卸载；
> 当前可用版本是 caiyangbiao/VolvoConnectfull 的 Full 0.4.1。


A Homebrew repository for Volvo Sensus IHU 3.2 head units.

**Volvo Connect S is the same app as Volvo Connect Full — Lysview dashboard,
WEX fuel prices, Vehicle Status （车况总览）, EN/中文， day/night, Android Auto,
browser — with only the CarPlay core replaced.** Its CarPlay receiver core
comes from **klusekP/SensusCarPlay** (https://github.com/klusekP/SensusCarPlay,
source: https://github.com/klusekP/SensusCarPlay-Source, GPL-3.0, based on
LIVI by Lasse Heitgres): an independent CarPlay receiver (not the car's own
CarPlay enlarged), full centre screen 748×856, driver-display (DIM) map
640×480, **pinch-to-zoom** (two-finger touch since klusekP 1.0.14),
music/Siri/calls. The dashboard shell is Lysview by Zephyre195
(https://github.com/Zephyre195/lysviewv2.0). Full corresponding source is in
`source/` (GPL).

**Volvo Connect S 与 Volvo Connect Full 是同一个 app**（Lysview 仪表盘、WEX
油价、车况总览、中英、日夜、Android Auto、浏览器），**只把 CarPlay 内核
换成 klusekP/SensusCarPlay 的独立接收器**：全屏 748×856、仪表盘地图
640×480、**双指缩放**、音乐/Siri/电话。完整源码在 `source/`。

## Install / 安装

Open **Homebrew** in the car → **Repositories** → **Add repository** → type
`caiyangbiao/VolvoConnectS`, then install **Volvo Connect S** from Apps.
Uninstall Volvo Connect Full (and Lysview / CarPlay Full / SensusCarPlay)
first — only one CarPlay app can run. IHU 3.2 only, wired only, beta.
Connect flow: tap the CarPlay tile on the dashboard, then connect the
iPhone with the cable; tap the tile again while waiting to stop.
Unofficial software, not affiliated with Volvo or Apple; install at your
own risk.

车上打开 Homebrew → Repositories → Add repository → 输入
`caiyangbiao/VolvoConnectS`，在 Apps 里安装。装前先卸载 Volvo Connect
Full 等其他 CarPlay app。仅 IHU 3.2、仅有线、beta。连接方式：点仪表盘
CarPlay tile，再用线连接 iPhone；等待时再点 tile 即停止。

The nis057489-core version, **Volvo Connect Full**, lives in
[caiyangbiao/VolvoConnectfull](https://github.com/caiyangbiao/VolvoConnectfull).

## Changelog / 变动日记

### 0.5.2S — 2026-12-31
- **Now the full Lysview shell**: dashboard, WEX fuel, Vehicle Status,
  EN/中文， day/night, settings, Android Auto and browser are the same as
  Volvo Connect Full 0.5.1; only the CarPlay core is klusekP/SensusCarPlay's
  receiver (full screen + DIM map + pinch-to-zoom). 0.5.1S was the
  standalone klusekP app without the shell — that scope was wrong, fixed here.
  / **改为完整 Lysview 界面**：仪表盘、WEX 油价、车况总览、中英、日夜、
  设置、Android Auto、浏览器与 Volvo Connect Full 0.5.1 相同，只换
  CarPlay 内核为 klusekP/SensusCarPlay 接收器。0.5.1S 是无界面的独立版，
  范围不对，本版修正。

### 0.5.1S — 2026-12-31
- First Volvo Connect S release (app ID `0x000000F1`), core from
  klusekP/SensusCarPlay @ 2f72a7c (1.0.20-beta). Moved to its own repo
  (previously shipped alongside Full in VolvoConnectfull v0.5.1).
  / 首个 S 版，内核来自 klusekP/SensusCarPlay，迁至独立 repo。
