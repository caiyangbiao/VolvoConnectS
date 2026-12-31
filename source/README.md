# Lysview

<p align="center">
  <a href="https://northdial.net"><img src="art/northdial-banner.webp" width="860" alt="Enjoying Lysview? Why not try Northdial? Fullscreen CarPlay for your Volvo and maps in your driver display. Installation help and ongoing support included. northdial.net"></a>
</p>

<p align="center">
  <a href="https://paypal.me/Zephyre195"><img src="art/donate.svg" width="860" alt="Enjoying Lysview? Help fund new features and bug fixes. Donate with PayPal"></a><br>
  <sub><b>Your donation helps the development of new features and bug fixes.</b><br>Lysview is free for everyone. Donating is optional, and does not buy a particular feature, support or early access.</sub>
</p>

A dashboard for Volvo SPA Sensus head units that opens **CarPlay** and **Android Auto in full view**: 748 × 856 pixels
instead of the car's own 748 × 480, with nothing but the head unit itself. No adapter, no second computer.

There are three apps here. **Install one**, the one for your head unit:

| App | Head unit | |
|---|---|---|
| **Lysview** | IHU 3.2 | CarPlay, Android Auto and the dashboard, as on this page |
| **[Lysview for IHU 3.0](ihu30/README.md)** (beta) | IHU 3.0 | CarPlay and a simple home screen, by kaamo5 |
| **[Lysview CarPlay](carplay/README.md)** | IHU 3.2 | CarPlay in full view, and nothing else |

Lysview has:

* **CarPlay**, with up to 60 pictures a second
* **Android Auto** by cable, from aaayd's Android Auto+
* **The car**: doors, tailgate, windows, tyres, fuel and distance, with a message when a door is open or a tyre is low
* **The weather** and **the cheapest fuel** near the car (Great Britain)
* **News**, **Wikipedia** and a **Browser**, and **Lights off**, a small puzzle
* a light and a dark look that follow the car, and five button colours

> [!CAUTION]
> **Installing unofficial software can permanently damage your car's head unit.** This software is provided as is, with no
> warranty. You use it entirely at your own risk, and the authors accept no responsibility for any damage.

This is a personal project, updated for what its author wants to use. There is no promise of support, of fixes or of further versions.

> [!IMPORTANT]
> **This project is not affiliated with Volvo, Apple or Google in any way**, and **no Volvo VBF files or firmware are included or will be
> provided.** The VBF you build here contains only this app.

## What you need

* A Volvo with an **IHU 3.2** head unit, with CarPlay already enabled for an iPhone, or an Android phone with Android Auto. With any other CarPlay program than the one it was made
  for, Lysview changes nothing and says so.
  **For an IHU 3.0**, use [Lysview for IHU 3.0](ihu30/README.md). For Android Auto on a 3.0, use aaayd's
  [Android Auto+](https://github.com/aaayd/SPAppstore-Repo).
* A USB stick formatted as **FAT32**.
* A computer with Python 3.9 or newer and an internet connection.

## Install it with Homebrew

The easy way, if the car has [Homebrew](https://github.com/aaayd/SPAppstore), aaayd's app store for these head units:

1. In Homebrew, open **Repositories**, tap **Add repository** and type `Zephyre195/lysviewv2.0`.
2. Open **Apps**, choose the one for your head unit and tap **Install**. Homebrew greys out those for another. New versions show up there as an update.

Install only one of them: they use the same parts of the car's CarPlay.

* **If Lysview was installed from a USB stick**, Homebrew leaves it alone. Remove it from the car first, then install it in Homebrew.
* The app **QwenPlay** from another repository has the same app number as Lysview. A car can have only one of the two, and Homebrew may offer one as an update of the other: do not take it.

The rest of this page is for a USB stick instead, for a car without Homebrew.

## 1. Get the file for the USB stick

**Ready-made files are in [Releases](https://github.com/Zephyre195/lysviewv2.0/releases)**: take the `.vbf` of the app for your head unit and go on with step 2. They have the version
letters `AA`. If the car says that *a newer version is installed*, build the file yourself, with higher letters:

Download this repository (**Code**, **Download ZIP**, then unpack it) or clone it. In its folder:

```sh
pip install ziglang pillow certifi
```

```sh
python build.py usb AA
```

This makes one file, `build/usb/Lysview_v2.1.0.vbf`. For the other two apps it is `python build.py ihu30 usb AA` or `python build.py carplay usb AA`, and the file is in `build/ihu30/usb` or
`build/carplay/usb`.

`AA` are the version letters: two capital letters. The car skips a file whose letters it already has, so **use higher ones for
every new file** (`AB`, `AC`, ... `BA`). Other community apps installed from USB can use the same part number (31667039), so also
go higher than the letters you used for those.

## 2. Install it from the USB stick

1. Copy the `.vbf` file to the **root** of the USB stick, not into a folder. Remove any other `.vbf` files from the stick.
2. Plug the stick into the car.
3. The car offers a **Gracenote** update. That is this app: install it.
4. When it has finished installing, leave the USB stick in, lock the car and leave it for **4-5 minutes**.
5. Unlock the car and turn it back on. Check that **Lysview** is among your apps.
6. Once you see it there, you can take out the USB stick.

It takes the place of an earlier Lysview. **Do not have Phone View, CarPlay Full or Android Auto+ open beside it**: they use the same parts of the head unit.

If the car says *"a newer version is installed"*, build the file again with higher letters.

## Using it

### CarPlay

1. Open Lysview. It goes to full view by itself.
2. Tap **CarPlay**. If the iPhone was connected before Lysview started, CarPlay opens small. Unplug the iPhone and
   connect it again: then it has the full size.
3. To leave CarPlay, use the car's home button.

### Android Auto

1. Turn off auto-launch of the car's own Android Auto, in the car's settings.
2. Tap **Android** once. That turns it on, and it is remembered for the next start of the car.
3. Plug the phone in with a data cable, in the socket that the car's own Android Auto uses, and unlock it. Accept what it asks the first time.
4. Its picture opens by itself. To leave it, use the car's home button. Size and pictures per second are in **Settings**, **Phones**, **Android Auto**.

It is by cable only so far, and shown in full view only.

### Your own dashboard

Tap the settings at the top right. **Look** has light or dark and five button colours. **Home** chooses which shortcuts are in the bar, in which order, and whether weather and fuel prices are there.

### The car

Tap the tile with the miles. Lysview does not know what your car says when everything is shut. So shut everything once, check the tyres, and tap **Set as all shut**. It is no
replacement for the car's own warnings.

### Weather and fuel prices

Tap **Weather** or **Fuel** above the car and choose your town once. If the car tells where it is, both follow the car from then on; else they stay with the town. The weather service, Open-Meteo, gets the
place rounded to about 10 km, and the town's name when you look for it. The prices are the lists that some British retailers publish (Asda, Esso, SGN and others). Which stations are near is worked out in the car, so no
retailer learns where you are. Nothing is asked before you choose a town or while CarPlay is on the screen.

### A picture of your own car

Take a picture of a car from the front, without its surroundings, 640 × 450 or in that ratio, that you may use:

```sh
python art/car.py my-car.png Lysview
```

Put the folder `Lysview` that this makes onto a USB stick, and the stick into the car while Lysview is open and CarPlay is not.

### Good to know

* **Use CarPlay only in Lysview while Lysview runs.** The car's own CarPlay view can stay black meanwhile.
* The larger size is only in the head unit's memory. No file or setting of the car is changed, and a restart of the head unit
  without Lysview brings back the car's own size.
* If the head unit goes down within a minute of Lysview's start, the next start leaves the size alone. A tap on the CarPlay tile
  sets it again.
* The reversing camera, calls and messages of the car come first. Full view and CarPlay come back after them by themselves.
* The car starts the app that was open last, about a minute after it is switched on. Lysview then goes to full view, and opens CarPlay if it was open when the car was left. The car may refuse this.
* The browser uses the web engine that is in the car already, from 2013. Simple pages work best, and it plays no video. It gets no
  security updates: **do not log in, bank or pay with it.** It keeps no cookies and no history.
* Lysview keeps no log.
* You are responsible for driving safely and for the law where you drive.

## How it works

The car's own program `DiPO.exe` talks to the iPhone, and still does. Lysview ([view/carplay.c](view/carplay.c)) writes a larger
picture size into that program's memory, tells it that CarPlay is on the screen, reads the H.264 stream along with the car's own
player, and shows it through a decoder of its own. Before it writes anything, it compares the running program with the one it was
made for by a checksum. All of it is in memory, and a restart of the head unit removes it. The browser ([web/main.cpp](web/main.cpp)) is a program of its own, so a page that ends it does not end
CarPlay. So is Android Auto ([auto/](auto/README.md)).

## Licence

* The app is under the [GPL 2.0](LICENSE). See [NOTICE.txt](NOTICE.txt).
* Lysview for the IHU 3.0, in `ihu30/`, is under the GPL 2.0 too, and its layer for FFmpeg's decoder, `ihu30/h264/`, under the LGPL 2.1 or later. See [ihu30/NOTICE.txt](ihu30/NOTICE.txt).
* Android Auto, everything in `auto/`, is a program of its own under the [GPL 3.0](auto/LICENSE). It includes [BearSSL](auto/third_party/bearssl/LICENSE.txt) (MIT) and FFmpeg's
  H.264 decoder ([LGPL 2.1 or later](auto/third_party/ffmpeg/COPYING.LGPLv2.1)): see [auto/THIRD-PARTY.md](auto/THIRD-PARTY.md).
* The build tools in `ihu/` are by aaayd, from [SPAppstore](https://github.com/aaayd/SPAppstore), under the
  [PolyForm Noncommercial License 1.0.0](ihu/LICENSE.md): any noncommercial use is allowed, selling is not.
* `ihu/openihu/` is from the OpenIHU SDK, under the [MIT licence](ihu/openihu/LICENSE).
* `web/stb/` is in the public domain. The list of certificate authorities in the package is Mozilla's, under the
  [MPL 2.0](https://mozilla.org/MPL/2.0/).

## Credits

**Thank you** for your work and for sharing it:

* **aaayd** ([SPAppstore](https://github.com/aaayd/SPAppstore), SensusAuto and SensusMirror), and everybody who worked on
  **[Android Auto+](https://github.com/aaayd/SPAppstore-Repo)**, among them **Joker** and **AYastrebov**
* **nis057489** ([CarPlay Core](https://github.com/nis057489/Sensus-CarPlay-Core)): 60 pictures a second, drawn as they arrive
* **kaamo5** ([lysviewv2.0](https://github.com/kaamo5/lysviewv2.0)): Lysview for the IHU 3.0. In it, **mazzarin** showed CarPlay on that unit's hardware decoder, and **Salru13** and **KxP**
  wrote the code that drives it
* **mrmees** ([OpenAuto Prodigy](https://github.com/mrmees/openauto-prodigy) and [open-android-auto](https://github.com/mrmees/open-android-auto)) and **opencardev**
  ([aasdk](https://github.com/opencardev/aasdk)), on whose work Android Auto+ is built
* **Thomas Pornin** ([BearSSL](https://bearssl.org)) and the [FFmpeg](https://ffmpeg.org) developers
* [OpenIHU](https://github.com/x119/OpenIHU)
* **[Open-Meteo](https://open-meteo.com)**, whose weather this is (CC BY 4.0)
* **Saki** ([sensus-capture](https://github.com/sls13n/sensus-capture))
* **madboydwg** ([vbf-usb-pack](https://github.com/madboydwg/vbf-usb-pack))
* **Sean Barrett** and others ([stb_image](https://github.com/nothings/stb))

Lysview is an independent project. It is not part of, affiliated with or endorsed by any of them, Volvo Cars, Apple or Google. "Android Auto" is a trademark of Google, "CarPlay" one of Apple.
