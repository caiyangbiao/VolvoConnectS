# Auto.exe: Android Auto in Lysview

This is [Android Auto+](https://github.com/aaayd/SPAppstore-Repo) 3.1.0 by **aaayd** and its contributors, without its window. It is a program of its own, under the
[GPL 3.0](LICENSE), while the rest of Lysview is under the GPL 2.0. The two are not linked: Lysview starts it, and they share a piece of memory ([link.h](link.h)).
Whose work is in it: [THIRD-PARTY.md](THIRD-PARTY.md), which also names parts that are not here (the pages in `qml/`, their icons, `tools/`).

## What was changed for Lysview, in December 2026

* `src/host.c` and `link.h` are new. They take the place of `main.cpp`, `shell.cpp`, `screen.c`, `log.c` and `permit.cpp`: pictures, touches, the settings and the log
  go through the shared memory.
* The unit gives its sound, its microphone and the lines on the driver display only to an app with a tile. So `qvi()`, which was in `src/car.c`, passes those
  calls on to Lysview, and the car's answers come back the same way.
* `src/video.c` puts its pictures into the shared memory.
* `ihu/h264` is `port/h264` here.
* **No map behind the wheel**: `src/settings.c` leaves it off. Android Auto+ has it.
* **By cable only.** For Wi-Fi the original registers the phone's address with the unit, which this program cannot do.

Everything else in `core/`, `src/` and `third_party/` is as it was.
