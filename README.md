# Volvo Connect S

A Homebrew repository for Volvo Sensus IHU 3.2 head units.

**Volvo Connect S is a separate app whose CarPlay receiver core comes from
klusekP/SensusCarPlay** (https://github.com/klusekP/SensusCarPlay, source:
https://github.com/klusekP/SensusCarPlay-Source, GPL-3.0, based on LIVI by
Lasse Heitgres). It is an independent CarPlay receiver (not the car's own
CarPlay enlarged): full centre screen 748×856, driver-display (DIM) map
640×480, **pinch-to-zoom** (two-finger touch since klusekP 1.0.14),
music/Siri/calls. Full corresponding source is in `source/` (GPL-3.0).

**Volvo Connect S 是单独的 app，CarPlay 内核来自 klusekP/SensusCarPlay**
（独立接收器，非放大原车 CarPlay）：全屏 748×856、仪表盘地图 640×480、
**双指缩放**，音乐/Siri/电话。完整源码在 `source/`（GPL-3.0）。

## Install / 安装

Open **Homebrew** in the car → **Repositories** → **Add repository** → type
`caiyangbiao/VolvoConnectS`, then install **Volvo Connect S** from Apps.
Uninstall Volvo Connect Full (and Lysview / CarPlay Full / SensusCarPlay)
first — only one CarPlay app can run. IHU 3.2 only, wired only (wireless not
working yet), beta, manual Connect/Stop flow. It does not include the
Lysview dashboard / WEX fuel / Vehicle Status page. Unofficial software, not
affiliated with Volvo or Apple; install at your own risk.

车上打开 Homebrew → Repositories → Add repository → 输入
`caiyangbiao/VolvoConnectS`，在 Apps 里安装。装前先卸载 Volvo Connect
Full 等其他 CarPlay app。仅 IHU 3.2、仅有线、beta，需手动 Connect/Stop。

Looking for the Lysview-dashboard version? **Volvo Connect Full** lives in
[caiyangbiao/VolvoConnectfull](https://github.com/caiyangbiao/VolvoConnectfull).

## Changelog / 变动日记

### 0.5.1S — 2026-12-31
- First Volvo Connect S release (app ID `0x000000F1`), core from
  klusekP/SensusCarPlay @ 2f72a7c (1.0.20-beta). Moved to its own repo
  (previously shipped alongside Full in VolvoConnectfull v0.5.1).
  / 首个 S 版，内核来自 klusekP/SensusCarPlay，迁至独立 repo。
