// Volvo Connect S main interface: the Lysview dashboard/navigation shell and style only
// (Zephyre195/lysviewv2.0). Modules behind it: CarPlay settings (CarPlaySettings.qml,
// Chengdu SensusCarPlay 1.0.31-beta receiver) and the SensusLink vehicle-status
// module (Car.qml, door/window banner included). Lysview's own car page and
// CarPlay settings are removed; navigation is 主界面 -> CarPlay / 车况.
//
// The window covers all 768 x 1024 pixels, see-through; view/shell.cpp sets the properties below. 748 x 856 of it are the app's in
// full view. view/screen.c draws the phone's picture over this page.
import QtQuick 2.0

Item {
    id: plane
    width: 768; height: 1024
    Component.onCompleted: console.log("[qml] main.qml loaded and completed")

    property int safeX: 0
    property int safeY: 0
    property int safeWidth: 0
    property int safeHeight: 0
    property int freeY: 0                         // on the home screen a banner of the unit covers what is above
    property int layoutState: 0                   // 3: a place on the home screen, 4: full view
    property int car: 0                           // the car's CarPlay program. -2: another one than we know, -1: out of reach, 0: not found yet, 1: there, 2: with an iPhone
    property int size: 0                          // 0: the car's own, 1: full once the iPhone is unplugged, 2: full, 3: the car's own once it is unplugged
    property int live: 0                          // 0: no, 1: the iPhone is asked, 2: its picture is there, below 0: why it ended
    property int pictureHeight: 0                 // of the iPhone's picture while it is on the screen
    signal fullScreenAsked()
    signal command(int what, int value)           // 1: picture size, value 1 full and 0 the car's own; 2: show CarPlay, 0 ends it; 3: a finger comes down on it; 8: everything in the car is shut now; 10 to 18: the browser (view/web.h); 20: the look, 22: the colour of the buttons; 45: what the owner chose, letter by letter; 30: Android Auto on or off, 31: whether its picture's page is open, 32 to 36: Android.qml, 37: a button beside the knob, 60 to 63: a finger on its picture (auto/link.h)
    property int webState: 0                      // the browser's, see Browser.qml
    property int webProgress: 0
    property int webTyping: 0
    property string webUrl: ""
    property string webTitle: ""
    property int android: 0                       // Android Auto's program: 0 off, 1 on, 2 it ends, -1 it has ended by itself; the others: Android.qml
    property int androidStage: 0                  // 6: Android Auto runs on the phone
    property int androidPicture: 0                // 1: the phone sends its picture
    property bool androidShown: false             // it is on the screen
    property int androidBad: 0
    property int androidFps: 30
    property int androidSize: 100
    property string androidHead: ""
    property string androidDetail: ""
    property string androidName: ""
    property string carSays: ""                   // see Car.qml
    property int look: 0                          // 0 as the car has it, 1 light, 2 dark
    property int picture: 0                       // 1: the owner's own picture of the car is in the app's data, from a USB stick (view/start.c)
    property int accent: 0                        // the colour of the buttons, see Theme.qml
    property int granted: 0                       // these three: see Online.qml
    property string at: ""
    property string kept: ""
    property string chosen: ""                    // the owner's choices, view/online.c keeps them: the apps in the bar in their order | weather | fuel | welcome, 0: not wanted
    property var choices: chosen.split("|")
    property string lang: choices[4] === "zh" ? "zh" : "en"   // interface language, kept in choices[4]
    function tr(en, zh) { return lang === "zh" ? zh : en }
    FontLoader { id: cjk; source: "cjk.ttf" }              // 0.4.49S: subset Noto Serif SC (Songti-style serif, TrueType glyf outlines: the unit's old Qt/GDI cannot load CFF OpenType, which showed Chinese as boxes in 0.4.0)
    property string fontFamily: cjk.status === FontLoader.Ready && cjk.name !== "" ? cjk.name : "Noto Serif SC, SimSun, Songti SC, serif"
    property var apps: chosen === "" ? Object.keys(all) : choices[0].split(",").filter(function (a) { return all[a] !== undefined })
    property var all: ({ android: [plane.tr("Android", "安卓"), "phone"], web: [plane.tr("Browser", "浏览器"), "web"], news: [plane.tr("News", "新闻"), "news"], wiki: [plane.tr("Wikipedia", "维基百科"), "wiki"], game: [plane.tr("Lights off", "关灯游戏"), "game"] })
    function wants(which) { return choices[which] !== "0" }          // 1 weather, 2 fuel, 3 the welcome
    function choose(which, value) {
        var c = [apps.join(","), wants(1) ? 1 : 0, wants(2) ? 1 : 0, wants(3) ? 1 : 0, lang, choices[5] || 0, choices[6] || 0]
        c[which] = value
        var s = c.join("|")
        command(45, 0); for (var i = 0; i < s.length; i++) command(45, s.charCodeAt(i)); command(45, -1)
        chosen = s
    }
    function flip(app) { choose(0, (apps.indexOf(app) < 0 ? apps.concat(app) : apps.filter(function (a) { return a !== app })).join(",")) }
    property var carModels: ["XC90", "XC60", "XC40", "S90", "S60", "V90", "V60", "EX90", "EX30"]
    property int carModel: Math.max(0, Math.min(8, Number(choices[5]) || 0))   // car-status model choice; default XC90
    property int tab: 0                           // of the settings: 0 look, 1 home (both main interface), 2 CarPlay module
    property int dim: 0
    property int dimRate: 0
    property int dimChip: 0
    property int route: 0
    property int pinch: 0
    property int autoWireless: 0                  // USB first, auto wireless: off unless the owner turned it on (wireless can leave no picture)
    property int touchDy: 0                       // touch calibration y offset, px (Settings > CarPlay > General)
    property int oldMusic: 0                      // Chengdu: music the old way (data\music-old)
    property int carplaySettings: 0               // 1: settings asked for from the CarPlay screen (its VolvoConnectS icon)
    property int dimView: 0                       // driver display: 0 map + directions, 1 map only, 2 directions
    property int dimSide: 0                       // directions: 0 auto, 1 left, 2 right, 3 top
    property int dimSize: 0                       // resolution: 0 640x480, 1 720x540, 2 800x600
    property int dimZoom: 5                       // 0..10, 5 standard
    property int dimEta: 1
    property int dimSong: 0                       // song under the map: 0 on change, 1 always, 3 never
    property int carplayPage: 0                   // of the CarPlay settings: 0 general, 1 driver display, 2 sound, 3 diagnostics
    property int autoStart: 0                     // start with the car (boot.h)
    property int autoFailed: 0                    // 1 could not be changed, 2 turned itself off
    property int autoOpen: 0                      // open CarPlay when the iPhone connects
    property int tileVideo: 0                     // live picture in the home-screen tile
    property int mediaGain: 6                     // gain steps of 10%: 0 is 50%, 10 is 150%
    property int navGain: 5
    property int splitAudio: 1                    // independent navigation volume
    property int logsSaved: 0                     // report to USB: 1 done, 2 no stick, 3 failed, 4 saving
    property int wiped: 0
    property int blue: 0                          // wireless test: 1 running, 2 ended, 3 did not start
    property int blueStep: 0
    property int blueError: 0
    property int hotspot: 0
    property int knocks: 0
    property int libraries: 0                     // copy communication programs to USB
    property int libDone: 0
    property int libCount: 0
    property int expandAsked: 0                   // the phone asks for the whole screen (live tile dock)
    property int tileShowing: 0                   // the live tile picture is on the screen
    property int picX: 0
    property int picY: 0
    property int picW: 0
    property int picH: 0
    onExpandAskedChanged: if (expandAsked > 0 && !full && page !== "setup") fullScreenAsked()
    onCarplaySettingsChanged: if (carplaySettings) { carplayPage = 0; openTab(2) }
    property int lent: 0
    property var tabs: [plane.tr("Look", "外观"), plane.tr("Home", "主页"), "CarPlay"]   // no Lysview phone/car tabs: CarPlay is the Chengdu-core module, the car is the 车况 module page
    function openTab(which) { tab = which; page = "setup" }
    // Settings while CarPlay runs (small-window button / dashboard gear):
    // command 47 hides the picture (drawn over this page) and keeps the
    // session, so no unplugging; Back / the CarPlay tile brings it back.
    function openSettings() { command(47, 1); openTab(2) }
    // 0.4.48S: settings (or half-screen) while CarPlay runs used to be
    // pulled back to CarPlay after ~10 s (receiver wantFull / phone
    // Expand re-arming fullscreen; the adapter now holds those while
    // settings are open). Auto-return is 30 s, reset by interaction
    // (tab/page/command changes below), with a manual return button.
    property bool settingsHold: page === "setup" && live === 2
    property bool wasShowing: false
    function returnToCarPlay() { command(47, 0); page = "home"; if (!full) fullScreenAsked() }
    Timer { id: returnAway; objectName: "returnAway"; interval: 30000
            running: plane.settingsHold || (!plane.full && plane.live === 2 && plane.wasShowing)
            onTriggered: plane.returnToCarPlay() }
    onTabChanged: if (settingsHold) returnAway.restart()
    onCarplayPageChanged: if (settingsHold) returnAway.restart()
    onCommand: function(what, value) { if (settingsHold && what !== 47 && what !== 48) returnAway.restart() }
    property int pace: 220                        // ms that a page takes to come
    Theme { id: theme; accent: plane.accent < accents.length ? plane.accent : 0; day: plane.look === 1 || plane.look === 0 && carPage.day }

    Online {
        id: online
        objectName: "online"
        granted: plane.granted; at: plane.at
        awake: plane.full && !plane.showing && !plane.androidShown && (plane.page === "home" || plane.page === "weather" || plane.page === "fuel" || plane.page === "town")
        page: plane.page
        onCommand: plane.command(what, value)
    }
    onKeptChanged: online.kept = kept
    property string townFor: "home"               // the page that asked for a town

    property bool large: size === 1 || size === 2 // what is wanted
    property bool full: layoutState === 4
    property bool showing: full && live === 2 && !carplaySettings && page !== "setup"
    property date now: new Date()
    // 0.4.45S perf: the clock does not tick under CarPlay fullscreen
    Timer { interval: 2000; repeat: true; triggeredOnStart: true; running: !plane.showing; onTriggered: plane.now = new Date() }

    property string page: "home"                  // what full view shows: "home" the dashboard, "setup", "game", "web", "car", "android" Android Auto's settings, "aa" its picture
    onPageChanged: {
        if (page !== "web") browser.close()
        if (!greeting.running) come.restart()
        if (mirrors !== (page === "aa")) { mirrors = !mirrors; if (mirrors) fresh = false; command(31, mirrors ? 1 : 0) }
    }
    property bool mirrors: false
    property bool fresh: false                    // an Android phone has connected, and its picture was not shown yet
    function offer() { if (fresh && full && !showing && (page === "home" || page === "android")) page = "aa" }
    onAndroidStageChanged: { fresh = androidStage === 6; offer(); if (androidStage !== 6 && page === "aa") page = "android" }
    onAndroidPictureChanged: if (!androidPicture && page === "aa") page = "android"      // left in the phone's own menu
    onShowingChanged: { if (showing) { wasShowing = true; page = "home"; if (plane.anomaly !== "") overlayAway.restart() } else plane.now = new Date() }
    onLiveChanged: if (live !== 2) wasShowing = false
    function go(site) { page = "web"; browser.open(site) }
    onFullChanged: if (!full) { page = "home"; command(2, 0) } else if (!greeted) { greeted = true; if (wants(3)) greeting.restart(); offer() } else offer()      // so the app always opens on its dashboard

    property bool greeted: false                  // once for each start: the headlamps come on, then the car, then the rest
    SequentialAnimation {
        id: greeting
        ScriptAction { script: { lamps.opacity = 0; vehicle.opacity = 0; wall.opacity = 0; pages.opacity = 0 } }
        NumberAnimation { target: lamps; property: "opacity"; to: 1; duration: plane.pace * 3; easing.type: Easing.InQuad }
        ParallelAnimation {
            NumberAnimation { targets: [vehicle, wall]; property: "opacity"; to: 1; duration: plane.pace * 4; easing.type: Easing.OutQuad }
            SequentialAnimation { PauseAnimation { duration: plane.pace * 2 } NumberAnimation { target: pages; property: "opacity"; to: 1; duration: plane.pace * 2 } }
        }
        NumberAnimation { target: lamps; property: "opacity"; to: 0; duration: plane.pace * 3 }
    }
    NumberAnimation { id: come; target: pages; property: "opacity"; from: 0; to: 1; duration: plane.pace }

    // a door, the boot, a tyre or the fuel: told on top of every page for some seconds, and whenever it changes
    property string alarm: carPage.alarm
    onAlarmChanged: if (alarm !== "") away.restart(); else away.stop()
    property int told: 9000                       // ms
    Timer { id: away; interval: plane.told }

    // 0.4.45S: car-status anomaly floating overlay over CarPlay fullscreen.
    // Real 14-signal list from Car.qml (doors/windows/tailgate/sunroof/tyres),
    // shown on change and on entering fullscreen, auto-dismissed, and with no
    // MouseArea so touches pass straight through to CarPlay. overlayTest is
    // the diagnostics trigger (Settings > CarPlay > Test & diagnostics).
    property string anomaly: carPage.anomaly
    onAnomalyChanged: if (anomaly !== "" && showing) overlayAway.restart()
    property int overlayTest: 0
    onOverlayTestChanged: if (overlayTest > 0) testAway.restart()
    Timer { id: overlayAway; interval: plane.told }
    Timer { id: testAway; interval: 6000 }
    // 0.4.47S: the picture is drawn OVER this page (screen_draw, after
    // rendering), so the QML banner alone was covered by CarPlay - the
    // diagnostics test showed only because no picture was up. The picture
    // now gives up a strip at the top (command 48 -> adapter banner_h):
    // tall for 9 s on a change / entering CarPlay, then a slim strip that
    // stays while the anomaly does and re-expands every 30 s (Chengdu
    // doorAlert behaviour). No anomaly, no strip, full picture.
    property bool overlayOn: showing && anomaly !== ""
    property bool overlayBig: overlayAway.running || (overlayTest > 0 && testAway.running)
    property int overlayLines: overlayTest > 0 && testAway.running ? 3 : anomaly === "" ? 0 : anomaly.split("\n").length
    property int bannerH: (overlayOn || (showing && overlayTest > 0 && testAway.running))
                          ? Math.min(230, (overlayBig ? 20 : 14) + overlayLines * (overlayBig ? 46 : 34)) : 0
    onBannerHChanged: command(48, bannerH)
    Timer { interval: 30000; repeat: true; running: plane.overlayOn && !overlayAway.running
            onTriggered: overlayAway.restart() }

    property string why: live === -1 ? plane.tr("The car's CarPlay picture was not found.", "未找到车辆的 CarPlay 画面。") : live === -2 ? plane.tr("The car's CarPlay program did not answer.", "车辆的 CarPlay 程序无响应。")
                       : live === -3 ? plane.tr("The iPhone sent no picture.", "iPhone 未发送画面。") : live === -4 ? plane.tr("The car has no second video decoder free.", "车辆没有空闲的第二视频解码器。") : ""
    property string note: {                       // what the CarPlay tile has no room for
        if (car === -2) return plane.tr("This car has another CarPlay program. Nothing was changed.", "此车是另一套 CarPlay 程序，未做任何更改。")
        if (car === -1) return plane.tr("The car's CarPlay program is out of reach. Nothing was changed.", "无法访问车辆的 CarPlay 程序，未做任何更改。")
        if (live === 1) return plane.tr("Waiting for the iPhone. Connect it with the cable.", "等待 iPhone，请用线连接。")
        if (live < 0) return why
        if (car === 1 && waiting) return plane.tr("Now connect the iPhone with the cable. CarPlay opens here.", "现在用线连接 iPhone，CarPlay 会在这里打开。")
        return car === 2 && size !== 2 && size !== 3 ? plane.tr("Opens small for now. For full view, unplug the iPhone and connect it again.", "暂时小画面。全屏请拔下 iPhone 再重新连接。") : ""
    }
    property string carplay: car < 0 ? plane.tr("Not available", "不可用") : live === 1 ? plane.tr("Tap to stop", "点按停止") : live < 0 ? plane.tr("Tap to try again", "点按重试") : car === 0 ? plane.tr("One moment", "稍等") : car === 2 ? plane.tr("iPhone connected", "iPhone 已连接") : waiting ? plane.tr("Waiting for iPhone", "等待 iPhone") : plane.tr("Tap, then connect iPhone", "点按后连接 iPhone")
    property bool waiting: false                  // CarPlay was tapped before the iPhone was there
    onCarChanged: if (car !== 1) waiting = false


    Rectangle {
        id: box
        objectName: "box"
        visible: plane.safeWidth > 0
        x: plane.safeX; y: plane.freeY
        width: plane.safeWidth; height: plane.safeY + plane.safeHeight - plane.freeY
        clip: true
        color: theme.surface

        Item {
            anchors.fill: parent
            visible: !plane.showing && !plane.androidShown
            Image { id: wall; x: vehicle.side ? 0 : -166; y: vehicle.side ? -76 : 0; visible: plane.full && vehicle.visible; source: "wall" + theme.end }
            Item {                                      // the car
                id: vehicle
                objectName: "vehicle"
                property bool side: false
                visible: !plane.full || plane.page === "home"
                Behavior on x { enabled: plane.full; NumberAnimation { duration: plane.pace * 1.5; easing.type: Easing.OutCubic } }
                Behavior on y { enabled: plane.full; NumberAnimation { duration: plane.pace * 1.5; easing.type: Easing.OutCubic } }
                // Full home: moved up and shrunk (640x450 at y128 -> 540x380
                // at y84, bottom 464) so the vehicle image no longer covers
                // the CarPlay prompt note above the tiles (its top is 508
                // for one line, 474 for two).
                x: !plane.full ? 352 : side ? 242 : 104; y: !plane.full ? 0 : side ? 75 : 84
                width: !plane.full ? 396 : side ? 595 : 540; height: width * 450 / 640
                // 0.4.49S rebuild: XC90 front PHOTO-style image (rendered,
                // art/front-xc90-photo.py) day/night on half/full home by
                // default; model selection stays on the car-status page.
                // When an alarm/anomaly is present this top-right (half) /
                // home vehicle image is REPLACED by the car-status top-view
                // image with the door/window amber lines (same positions as
                // Car.qml). The warning TEXT is not on this image in
                // half-screen (it sits below "iPhone 已连接", see halfWarnText);
                // on the full home page it overlays the top of this image,
                // top-aligned and centred (see homeWarn).
                Image { objectName: "frontCar"; anchors.fill: parent; visible: own.status !== Image.Ready && carPage.anomaly === ""; source: "front-xc90-photo" + theme.end }
                Image { id: own; objectName: "own"; anchors.fill: parent; cache: false; visible: carPage.anomaly === ""; source: plane.picture ? "../../data/car" + theme.end : "" }
                Item {
                    id: warnCar
                    objectName: "halfWarn"
                    anchors.fill: parent
                    visible: carPage.anomaly !== ""
                    property real carH: height
                    property var aspects: [0.4422, 0.4516, 0.4734, 0.4156, 0.4375, 0.4203, 0.45, 0.4328, 0.4778]
                    property real carW: carH * aspects[plane.carModel]
                    Item {
                        id: warnTop
                        objectName: "warnTopView"
                        anchors.horizontalCenter: parent.horizontalCenter; y: 0
                        width: warnCar.carW; height: warnCar.carH
                        Image { anchors.fill: parent; fillMode: Image.Stretch; smooth: true
                                source: "top-" + plane.carModels[plane.carModel].toLowerCase() + (theme.day ? "-white.png" : "-black.png") }
                        Repeater {   // open doors, amber lines at the door places
                            model: 4
                            Rectangle {
                                property bool isLeft: index % 2 === 0
                                property bool front: index < 2
                                visible: (carPage.anomalyMask & (1 << index)) !== 0
                                x: isLeft ? -4 : warnTop.width - 1
                                y: warnTop.height * (front ? 0.38 : 0.555)
                                width: 5; height: warnTop.height * (front ? 0.17 : 0.16); radius: 2
                                color: "#ffb454"
                                rotation: isLeft ? 55 : -55
                                transformOrigin: isLeft ? Item.TopLeft : Item.TopRight
                            }
                        }
                        Repeater {   // open windows, amber lines at the window places
                            model: 4
                            Rectangle {
                                property bool isLeft: index % 2 === 0
                                property bool front: index < 2
                                visible: (carPage.anomalyMask & (1 << (5 + index))) !== 0
                                x: isLeft ? warnTop.width * 0.20 : warnTop.width * 0.80 - 5
                                y: warnTop.height * (front ? 0.405 : 0.56)
                                width: 5; height: warnTop.height * (front ? 0.125 : 0.115); radius: 2
                                color: "#ffb454"
                            }
                        }
                        Rectangle {   // sunroof open
                            visible: (carPage.anomalyMask & (1 << 9)) !== 0
                            x: warnTop.width * 0.22; width: warnTop.width * 0.56
                            y: warnTop.height * 0.42; height: warnTop.height * 0.18
                            color: "transparent"; border.width: 4; border.color: "#ffb454"; radius: 8
                        }
                        Rectangle {   // tailgate open
                            visible: (carPage.anomalyMask & (1 << 4)) !== 0
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: warnTop.height - 14; width: warnTop.width * 0.8; height: 6; radius: 3
                            color: "#ffb454"
                        }
                    }
                    // No warning text strip on the top-view image: in
                    // half-screen the text sits below "iPhone 已连接" on the
                    // left (halfWarnText); on the full home page it overlays
                    // the top of this image (homeWarn, in pages).
                    Item {   // amber lines over the top-view image
                        anchors.horizontalCenter: parent.horizontalCenter; y: 0
                        width: warnCar.carW; height: warnCar.carH
                        Repeater {
                            model: 4
                            Rectangle {
                                property bool isLeft: index % 2 === 0
                                property bool front: index < 2
                                visible: (carPage.anomalyMask & (1 << index)) !== 0
                                x: isLeft ? -4 : parent.width - 1
                                y: parent.height * (front ? 0.38 : 0.555)
                                width: 6; height: parent.height * (front ? 0.17 : 0.16); radius: 3
                                color: "#ffb454"
                                rotation: isLeft ? 55 : -55
                                transformOrigin: isLeft ? Item.TopLeft : Item.TopRight
                            }
                        }
                        Repeater {
                            model: 4
                            Rectangle {
                                property bool isLeft: index % 2 === 0
                                property bool front: index < 2
                                visible: (carPage.anomalyMask & (1 << (5 + index))) !== 0
                                x: isLeft ? parent.width * 0.20 : parent.width * 0.80 - 6
                                y: parent.height * (front ? 0.405 : 0.56)
                                width: 6; height: parent.height * (front ? 0.125 : 0.115); radius: 3
                                color: "#ffb454"
                            }
                        }
                        Rectangle {
                            visible: (carPage.anomalyMask & (1 << 9)) !== 0
                            x: parent.width * 0.22; width: parent.width * 0.56
                            y: parent.height * 0.42; height: parent.height * 0.18
                            color: "transparent"; border.width: 4; border.color: "#ffb454"; radius: 8
                        }
                        Rectangle {
                            visible: (carPage.anomalyMask & (1 << 4)) !== 0
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: parent.height - 14; width: parent.width * 0.8; height: 6; radius: 3
                            color: "#ffb454"
                        }
                    }
                    MouseArea { anchors.fill: parent
                                onClicked: { plane.page = "car"; if (!plane.full) plane.fullScreenAsked() } }
                }
            }

            Image { id: lamps; objectName: "lamps"; anchors.fill: vehicle; visible: vehicle.visible && opacity > 0 && carPage.anomaly === ""; opacity: 0; source: "lamps.png" }

            Item {
            id: pages
            objectName: "pages"
            anchors.fill: parent
            Text { font.family: plane.fontFamily; objectName: "clock"; x: 36; y: 26; visible: !plane.full || plane.page === "home"; text: Qt.formatTime(plane.now, "h:mm AP"); color: theme.text; font.pixelSize: plane.full ? 40 : 64 }
            Row {                                       // how the car stands
                objectName: "status"
                anchors.horizontalCenter: parent.horizontalCenter; y: 36; spacing: 10
                // With a warning present this top "全部关闭" area is replaced
                // by homeWarn below (orange, over the vehicle image).
                visible: plane.full && plane.page === "home" && carPage.anomaly === ""
                Rectangle { width: 10; height: 10; radius: 5; visible: carPage.known; color: carPage.wrong ? theme.warn : theme.good; anchors.verticalCenter: parent.verticalCenter }
                Text { font.family: plane.fontFamily; objectName: "date"; text: carPage.summary || Qt.formatDate(plane.now, plane.lang === "zh" ? "M月d日 dddd" : "dddd, MMMM d"); color: theme.text2; font.pixelSize: 24 }
            }
            // Full-home positional warnings (0.4.49S): NOT overlaid on the
            // top-view image. Left-side warnings left-aligned in the blank
            // below the weather tile, right-side right-aligned below the
            // fuel tile; sunroof label inside the sunroof box, trunk label
            // at the tailgate position.
            Text { font.family: plane.fontFamily; objectName: "homeWarnLeft"
                   x: 24; y: 170; width: 252
                   visible: plane.full && plane.page === "home" && carPage.warnLeft !== ""
                   horizontalAlignment: Text.AlignLeft; wrapMode: Text.WordWrap
                   text: carPage.warnLeft
                   color: theme.day ? "#c25e00" : "#ffa028"
                   font.pixelSize: 22; font.weight: Font.Bold; lineHeight: 1.25 }
            Text { font.family: plane.fontFamily; objectName: "homeWarnRight"
                   x: parent.width - 24 - 252; y: 170; width: 252
                   visible: plane.full && plane.page === "home" && carPage.warnRight !== ""
                   horizontalAlignment: Text.AlignRight; wrapMode: Text.WordWrap
                   text: carPage.warnRight
                   color: theme.day ? "#c25e00" : "#ffa028"
                   font.pixelSize: 22; font.weight: Font.Bold; lineHeight: 1.25 }
            Text { font.family: plane.fontFamily; objectName: "homeWarnSunroof"
                   anchors.horizontalCenter: parent.horizontalCenter
                   y: vehicle.y + vehicle.height * 0.42 + 18   // inside the sunroof box
                   visible: plane.full && plane.page === "home" && carPage.warnSunroof !== ""
                   horizontalAlignment: Text.AlignHCenter
                   text: carPage.warnSunroof
                   color: theme.day ? "#c25e00" : "#ffa028"
                   font.pixelSize: 22; font.weight: Font.Bold }
            Text { font.family: plane.fontFamily; objectName: "homeWarnTrunk"
                   anchors.horizontalCenter: parent.horizontalCenter
                   y: vehicle.y + vehicle.height - 18 - height // above the tailgate line (line top = vehicle bottom - 14), text bottom 4px clear of it
                   visible: plane.full && plane.page === "home" && carPage.warnTrunk !== ""
                   horizontalAlignment: Text.AlignHCenter
                   text: carPage.warnTrunk
                   color: theme.day ? "#c25e00" : "#ffa028"
                   font.pixelSize: 22; font.weight: Font.Bold }
            Round { objectName: "setupKey"; x: parent.width - 21 - width; y: 15; bare: true; visible: plane.full && plane.page === "home"; name: plane.tr("Settings", "设置"); picture: "setup"; onTapped: plane.openSettings() }
            Round { objectName: "back"; x: 14; y: 14; bare: true; visible: plane.full && plane.page !== "home" && plane.page !== "web"; name: plane.tr("Dashboard", "主页"); picture: "back"; onTapped: { plane.command(47, 0); plane.page = plane.page === "town" ? plane.townFor : "home" } }
            Text { font.family: plane.fontFamily;
                objectName: "heading"
                x: 92; y: 32; visible: plane.full && text !== ""
                text: ({ "setup": plane.tr("Settings", "设置"), "android": "Android Auto", "aa": "Android Auto", "game": plane.tr("Lights off", "关灯游戏"), "weather": plane.tr("Weather", "天气"), "fuel": plane.tr("Fuel prices", "油价"), "town": plane.tr("Your town", "你的城市"), "car": plane.tr("Vehicle Status", "车况总览") })[plane.page] || ""
                color: theme.text; font.pixelSize: 30
            }
            Text { font.family: plane.fontFamily; objectName: "dateSmall"; x: parent.width - width - 36; y: 38; visible: plane.full && plane.page !== "home" && plane.page !== "web"; text: Qt.formatTime(plane.now, "h:mm AP"); color: theme.text2; font.pixelSize: 24 }

            Item {
                id: board
                anchors.fill: parent
                visible: plane.full && plane.page === "home"
                Repeater {
                    model: [["weather", online.weather ? online.sky[0] : "partly", online.weather ? online.degrees + "  " + online.sky[1] : plane.tr("Weather", "天气")],
                            ["fuel", "pump", online.price ? "$" + online.price.toFixed(2) : plane.tr("Fuel", "油价")]]
                    Rectangle {
                        objectName: modelData[0] + "Tile"
                        visible: plane.wants(index + 1)
                        x: index ? parent.width - width - 24 : 24; y: 92; width: words.width + 88; height: 60; radius: 30
                        color: wordsPress.pressed ? theme.line : theme.card
                        Image { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; source: modelData[1] + theme.end }
                        Text { font.family: plane.fontFamily; id: words; x: 66; anchors.verticalCenter: parent.verticalCenter; text: modelData[2]; color: theme.text; font.pixelSize: 24 }
                        MouseArea { id: wordsPress; anchors.fill: parent; anchors.margins: -8; onClicked: plane.page = modelData[0] }
                    }
                }
                Text { font.family: plane.fontFamily;
                    objectName: "note"
                    x: 54; width: parent.width - 108; y: 542 - height; visible: text !== ""
                    horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: plane.note; color: theme.text; font.pixelSize: 24
                }
                Rectangle {
                    objectName: "carplayTile"
                    property string detail: plane.carplay
                    x: 24; y: 556; width: 344; height: 140; radius: 34
                    opacity: enabled ? 1 : 0.5
                    enabled: plane.car > 0
                    color: theme.main
                    Rectangle { anchors.fill: parent; radius: 34; visible: carplayPress.pressed; color: theme.mainDown }
                    Text { font.family: plane.fontFamily; x: 30; y: 28; text: plane.tr("CarPlay", "CarPlay"); color: theme.mainText; font.pixelSize: 38; font.weight: Font.DemiBold }
                    Text { font.family: plane.fontFamily; x: 30; y: 80; text: parent.detail; color: theme.mainText2; font.pixelSize: 20 }   // necessary label kept, 3 sizes smaller
                    Rectangle { x: 262; y: 42; width: 56; height: 56; radius: 28; color: theme.mainText; Image { anchors.centerIn: parent; width: 28; height: 28; source: "forward" + theme.end } }
                    MouseArea {
                        id: carplayPress
                        anchors.fill: parent
                        onClicked: {
                            plane.command(47, 0)   // picture back if settings hid it
                            if (plane.live === 1) { plane.command(7, 0); return }   // Volvo Connect S: end the receiver
                            plane.waiting = plane.car === 1
                            plane.command(2, 1)
                        }
                    }
                }
                Rectangle {
                    objectName: "carTile"
                    x: 380; y: 556; width: 344; height: 140; radius: 34
                    color: theme.card                            // plain: on the unit this tile was white with `carPress.pressed ? :` and a property of its own here
                    Rectangle { anchors.fill: parent; radius: 34; visible: carPress.pressed; color: theme.line }
                    Text { font.family: plane.fontFamily; id: miles; objectName: "miles"; x: 30; anchors.verticalCenter: parent.verticalCenter; visible: carPage.reach > 0; text: carPage.reach; color: theme.text; font.pixelSize: carPage.reach > 999 ? 60 : 80; font.weight: Font.Light }
                    Text { font.family: plane.fontFamily; x: miles.x + miles.width + 12; y: 36; visible: carPage.reach > 0; text: carPage.far; color: theme.text; font.pixelSize: 28 }
                    Text { font.family: plane.fontFamily; x: miles.x + miles.width + 12; y: 72; visible: carPage.reach > 0; text: plane.tr("to empty", "剩余里程"); color: theme.text2; font.pixelSize: 20 }
                    Text { font.family: plane.fontFamily; x: 30; y: 32; visible: carPage.reach <= 0; text: plane.tr("Vehicle Status", "车况总览"); color: theme.text; font.pixelSize: 34 }
                    Text { font.family: plane.fontFamily; x: 30; y: 80; visible: carPage.reach <= 0; text: carPage.there ? plane.tr("Doors, windows, tyres", "门窗胎压 14 路") : plane.tr("No word yet", "暂无信息"); color: theme.text2; font.pixelSize: 20 }
                    // Remaining-range tile: never "全部关闭" here (that lives
                    // in the top status area only); other states still show.
                    Text { font.family: plane.fontFamily; objectName: "rangeStatus"; x: 30; y: 106
                           visible: carPage.known && carPage.statusLine !== "全部关闭" && carPage.statusLine !== "All shut"
                           text: carPage.statusLine; color: carPage.wrong ? theme.warn : theme.good; font.pixelSize: 17 }
                    Image { x: 296; y: 57; width: 26; height: 26; opacity: .6; source: "forward" + theme.end }
                    MouseArea { id: carPress; anchors.fill: parent; onClicked: plane.page = "car" }
                }
                Rectangle {
                    objectName: "bar_"
                    x: 24; y: 708; width: 700; height: 124; radius: 34; color: theme.card; visible: plane.apps.length > 0
                    Repeater {
                        model: plane.apps
                        Item {
                            objectName: modelData + "Tile"
                            property real room: 684 / plane.apps.length
                            x: 8 + index * room; y: 8; width: room; height: 108
                            Rectangle { anchors.fill: parent; radius: 26; visible: appPress.pressed; color: theme.line }
                            Image { anchors.horizontalCenter: parent.horizontalCenter; y: 33; width: 42; height: 42; source: plane.all[modelData][1] + theme.end }   // 0.4.49S: bottom menu label texts removed
                            Rectangle { x: parent.width / 2 + 23; y: 31; width: 10; height: 10; radius: 5; color: theme.good; visible: modelData === "android" && plane.androidStage === 6 }
                            MouseArea {
                                id: appPress
                                anchors.fill: parent
                                onClicked: if (modelData === "news") plane.go("https://text.npr.org"); else if (modelData === "wiki") plane.go("https://en.m.wikipedia.org/wiki/Main_Page"); else if (modelData === "android") { if (!plane.android || plane.android < 0) plane.command(30, 1); plane.page = plane.androidStage === 6 ? "aa" : "android" } else plane.page = modelData
                            }
                        }
                    }
                }
            }
            Row {                                       // the parts of the settings
                objectName: "tabs"
                x: 24; y: 104; spacing: 8; visible: plane.full && plane.page === "setup"
                property int now: plane.tab
                Repeater {
                    model: plane.tabs
                    Item {
                        objectName: "tab" + index
                        property string label: modelData
                        width: 228; height: 64
                        Rectangle { anchors.fill: parent; radius: 32; visible: parent.parent.now !== index; color: theme.card }
                        Rectangle { anchors.fill: parent; radius: 32; visible: parent.parent.now === index; color: theme.main }
                        Rectangle { anchors.fill: parent; radius: 32; visible: tabPress.pressed; color: theme.line }
                        Text { font.family: plane.fontFamily; anchors.centerIn: parent; text: modelData; color: parent.parent.now === index ? theme.mainText : theme.text; font.pixelSize: 24 }
                        MouseArea { id: tabPress; anchors.fill: parent; anchors.margins: -4; onClicked: plane.openTab(index) }
                    }
                }
            }
            Panel {
                y: 190; visible: plane.full && plane.page === "setup" && plane.tab === 0
                Choice { objectName: "look"; name: plane.tr("Day / Night", "日夜模式"); options: [plane.tr("Auto (like the car)", "自动（跟随车辆）"), plane.tr("Day", "日间"), plane.tr("Night", "夜间")]; current: plane.look; onPicked: plane.command(20, which) }
                Item {
                    objectName: "accent"
                    width: parent.width; height: 152
                    Text { font.family: plane.fontFamily; y: 11; text: plane.tr("Button colour", "按钮颜色"); color: theme.text; font.pixelSize: 26 }
                    Row {
                        y: 52
                        Repeater {
                            model: theme.accents
                            Item {
                                objectName: "accent" + index
                                width: 128; height: 100
                                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 60; height: 60; radius: 30; color: "transparent"; border.width: 3; border.color: theme.accent === index ? theme.text : "transparent" }
                                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 7; width: 46; height: 46; radius: 23; color: modelData[theme.day ? 1 : 2] }
                                Text { font.family: plane.fontFamily; anchors.horizontalCenter: parent.horizontalCenter; y: 65; text: modelData[0]; color: theme.accent === index ? theme.text : theme.text2; font.pixelSize: 20 }
                                MouseArea { anchors.fill: parent; onClicked: plane.command(22, index) }
                            }
                        }
                    }
                    Rectangle { y: parent.height; width: parent.width; height: 1; color: theme.line; opacity: .6 }
                }
                Choice { objectName: "language"; name: plane.tr("Language", "语言"); options: ["English", "中文"]; current: plane.lang === "zh" ? 1 : 0; onPicked: plane.choose(4, which ? "zh" : "en") }
                Toggle { objectName: "welcome"; name: plane.tr("Welcome", "欢迎动画"); last: true; detail: plane.tr("The headlamps come on when the app opens", "打开应用时大灯亮起"); on: plane.wants(3); onTapped: plane.choose(3, on ? 0 : 1) }
            }
            Panel {
                y: 190; visible: plane.full && plane.page === "setup" && plane.tab === 1
                Toggle { objectName: "wantWeather"; name: plane.tr("Weather", "天气"); detail: plane.tr("Above the car", "显示在车辆上方"); on: plane.wants(1); onTapped: plane.choose(1, on ? 0 : 1) }
                Toggle { objectName: "wantFuel"; name: plane.tr("Fuel prices", "油价"); detail: plane.tr("Above the car", "显示在车辆上方"); on: plane.wants(2); onTapped: plane.choose(2, on ? 0 : 1) }
                Item {
                    objectName: "shortcuts"
                    width: parent.width; height: 336
                    Text { font.family: plane.fontFamily; y: 11; text: plane.tr("Shortcuts", "快捷方式"); color: theme.text; font.pixelSize: 26 }
                    Grid {
                        y: 56; columns: 3; spacing: 10
                        Repeater {
                            model: Object.keys(plane.all)
                            Item {
                                objectName: "pick" + modelData
                                property int at: plane.apps.indexOf(modelData)
                                width: (640 - 20) / 3; height: 128
                                Rectangle { anchors.fill: parent; radius: 26; color: theme.card }
                                Rectangle { anchors.fill: parent; radius: 26; color: "transparent"; border.width: 3; border.color: theme.text; visible: parent.at >= 0 }
                                Image { anchors.horizontalCenter: parent.horizontalCenter; y: 24; width: 42; height: 42; opacity: parent.at < 0 ? .45 : 1; source: plane.all[modelData][1] + theme.end }
                                Text { font.family: plane.fontFamily; anchors.horizontalCenter: parent.horizontalCenter; y: 80; text: plane.all[modelData][0]; color: parent.at < 0 ? theme.text2 : theme.text; font.pixelSize: 22 }
                                Text { font.family: plane.fontFamily; x: parent.width - width - 18; y: 14; visible: parent.at >= 0; text: parent.at + 1; color: theme.text; font.pixelSize: 22 }
                                MouseArea { anchors.fill: parent; onClicked: plane.flip(modelData) }
                            }
                        }
                    }
                }
            }
            Text { font.family: plane.fontFamily;
                objectName: "homeNote"
                x: 40; y: 742; width: parent.width - 80; visible: plane.full && plane.page === "setup" && plane.tab === 1
                color: theme.text2; font.pixelSize: 24; wrapMode: Text.WordWrap
                text: plane.tr("The numbers are the order on the home page. To move one to the end, turn it off and on again.", "数字是主页上的顺序。移到最后：关掉再打开。")
            }
            // Loaded by name, only when the settings are open: a fault in this module
            // (0.5.1S-beta: one in Car.qml) must not keep the whole app from opening.
            Loader {
                id: cpSettings
                objectName: "carplaySettings"
                x: 0; y: 178; width: parent.width; height: 678
                visible: plane.full && plane.page === "setup" && plane.tab === 2
                active: plane.full && plane.page === "setup"
                asynchronous: true   // a fault in the module (even a FINAL-property override, which hangs a synchronous Loader) must not hang the dashboard
                source: "CarPlaySettings.qml"
                onStatusChanged: console.log("[qml] CarPlaySettings loader status " + status)
            }
            Text { font.family: plane.fontFamily; x: 40; y: 300; width: parent.width - 80; wrapMode: Text.WordWrap
                   visible: cpSettings.visible && cpSettings.status === Loader.Error
                   text: plane.tr("The CarPlay settings could not be loaded. The rest of the app still works; please save the report to USB from the car page or send data\\view.log.", "CarPlay 设置加载失败，应用其余部分可用。请保存 data\\view.log。")
                   color: theme.warn; font.pixelSize: 24 }
            Weather { objectName: "weatherPage"; anchors.fill: parent; visible: plane.full && plane.page === "weather"; onPlaceAsked: { plane.townFor = "weather"; plane.page = "town" } }
            Fuel { objectName: "fuelPage"; anchors.fill: parent; visible: plane.full && plane.page === "fuel"; onPlaceAsked: { plane.townFor = "fuel"; plane.page = "town" } }
            Town { objectName: "townPage"; anchors.fill: parent; visible: plane.full && plane.page === "town"; onDone: plane.page = plane.townFor }
            // Car.qml by name through a Loader, behind this stand-in: the dashboard
            // reads carPage.* from the first frame, and a fault in Car.qml (as in
            // 0.5.1S-beta, where `property bool left` overrode Item's FINAL anchor
            // line and main.qml never loaded) must leave the dashboard standing.
            Item {
                id: carPage
                objectName: "carPage"
                property string says: plane.carSays
                onSaysChanged: if (carLoader.item) carLoader.item.says = says
                property bool day: carLoader.item ? carLoader.item.day : false
                property bool there: carLoader.item ? carLoader.item.there : false
                property bool known: carLoader.item ? carLoader.item.known : false
                property bool wrong: carLoader.item ? carLoader.item.wrong : false
                property string alarm: carLoader.item ? carLoader.item.alarm : ""
                property string anomaly: carLoader.item ? carLoader.item.anomaly : ""
                property string warnLeft: carLoader.item ? carLoader.item.warnLeft : ""
                property string warnRight: carLoader.item ? carLoader.item.warnRight : ""
                property string warnSunroof: carLoader.item ? carLoader.item.warnSunroof : ""
                property string warnTrunk: carLoader.item ? carLoader.item.warnTrunk : ""
                property int anomalyMask: carLoader.item ? carLoader.item.anomalyMask : 0
                property string summary: carLoader.item ? carLoader.item.summary : ""
                property string statusLine: carLoader.item ? carLoader.item.statusLine : ""
                property int reach: carLoader.item ? carLoader.item.reach : 0
                property string far: carLoader.item ? carLoader.item.far : ""
            }
            Loader {
                id: carLoader
                objectName: "carLoader"
                anchors.fill: parent
                visible: plane.full && plane.page === "car"
                asynchronous: true   // see cpSettings: FINAL-property faults hang a synchronous Loader
                source: "Car.qml"
                onLoaded: { item.says = carPage.says; item.learn.connect(function () { plane.command(8, 1) }) }
                onStatusChanged: console.log("[qml] Car loader status " + status)
            }
            Text { font.family: plane.fontFamily; x: 40; y: 300; width: parent.width - 80; wrapMode: Text.WordWrap
                   visible: carLoader.visible && carLoader.status === Loader.Error
                   text: plane.tr("The vehicle page could not be loaded. The rest of the app still works; please save data\\view.log.", "车辆页面加载失败，应用其余部分可用。请保存 data\\view.log。")
                   color: theme.warn; font.pixelSize: 24 }
            Android {
                id: androidPage
                objectName: "androidPage"
                anchors.fill: parent
                visible: plane.full && (plane.page === "android" || plane.page === "aa")
                state_: plane.android; stage: plane.androidStage; bad: plane.androidBad; fps: plane.androidFps; size: plane.androidSize
                head: plane.androidHead; detail: plane.androidDetail; phone: plane.androidName; asked: plane.page === "aa"
                onCommand: plane.command(what, value)
                onShowAsked: plane.page = "aa"
            }
            Text { font.family: plane.fontFamily;
                objectName: "score"
                x: 36; y: 112; width: parent.width - 72; visible: plane.full && plane.page === "game"
                color: theme.text2; font.pixelSize: 24
                text: game.won ? plane.tr("All off after ", "全部关掉，用了 ") + game.moves + " taps." : plane.tr("A tap also turns the lights next to it. Taps: ", "点按也会切换相邻的灯。步数：") + game.moves
            }
            Lights {
                id: game
                objectName: "game"
                x: 24; y: 166; width: parent.width - 48; height: 550
                visible: plane.full && plane.page === "game"
            }
            Browser {
                id: browser
                objectName: "browser"
                anchors.fill: parent
                visible: plane.full && plane.page === "web"
                state_: plane.webState; progress: plane.webProgress; typing: plane.webTyping === 1; url: plane.webUrl; title: plane.webTitle
                onCommand: plane.command(what, value)
                onLeaveAsked: plane.page = "home"
            }
            Text { font.family: plane.fontFamily;
                id: halfStatus; objectName: "halfStatus"
                x: 40; y: 116; width: 400; visible: !plane.full
                color: theme.text2; font.pixelSize: 28; wrapMode: Text.WordWrap
                text: plane.car === 2 ? plane.tr("The iPhone is connected.", "iPhone 已连接。") : plane.car < 0 ? plane.tr("This car's CarPlay cannot be used.", "此车的 CarPlay 不可用。") : plane.androidStage === 6 ? plane.tr("Android Auto is connected.", "Android Auto 已连接。") : plane.tr("Connect the iPhone for CarPlay.", "连接 iPhone 使用 CarPlay。")
            }
            Text { font.family: plane.fontFamily;   // half-screen warning: below "iPhone 已连接"
                id: halfWarnText; objectName: "halfWarnText"
                x: 40; y: halfStatus.y + halfStatus.height + 10; width: 334   // box no wider than half the screen
                visible: !plane.full && carPage.anomaly !== ""
                wrapMode: Text.WordWrap; maximumLineCount: 6; elide: Text.ElideRight
                text: carPage.anomaly.split("\n").join(plane.lang === "zh" ? "，" : ", ")   // comma-separated, wraps when full
                color: theme.day ? "#c25e00" : "#ffa028"
                font.pixelSize: 21; font.weight: Font.Bold; lineHeight: 1.12
            }
            Row {
                id: keys
                x: 24; spacing: 12
                anchors.bottom: parent.bottom; anchors.bottomMargin: 24
                Key { objectName: "newGame"; visible: plane.full && plane.page === "game"; width: box.width - 48; label: plane.tr("New game", "新游戏"); strong: game.won; onTapped: game.begin() }
                // Half-screen row: 打开全屏 leftmost taking half the row
                // width, 剩余里程 middle-right, 设置 rightmost. Tapping the
                // range button (or Vehicle Status when no range is known)
                // opens the car-status page.
                Key { objectName: "open"; visible: !plane.full; width: (box.width - 48) / 2; label: plane.tr("Open full view", "打开全屏"); strong: true; onTapped: plane.fullScreenAsked() }
                Key { objectName: "halfRange"; visible: !plane.full; width: box.width - 48 - (box.width - 48) / 2 - 12 - 132 - 12; fontSize: 22
                      label: carPage.reach > 0 ? plane.tr("Range ", "剩余里程 ") + carPage.reach + " " + carPage.far
                                               : plane.tr("Vehicle Status", "车况总览")
                      onTapped: { plane.page = "car"; plane.fullScreenAsked() } }
                Key { objectName: "tileSettings"; visible: !plane.full; width: 132; label: plane.tr("Settings", "设置"); onTapped: { plane.openSettings(); plane.fullScreenAsked() } }
            }
            }

            Rectangle {
                objectName: "alarm"
                property string text: plane.alarm
                x: 24; y: 14; width: parent.width - 48; height: 76; radius: 34
                visible: plane.full && away.running && plane.alarm !== "" && plane.page !== "car"
                color: theme.main
                Rectangle { x: 30; y: 30; width: 16; height: 16; radius: 8; color: plane.alarm === "" ? theme.good : theme.day ? "#ffb454" : "#8a4a00" }
                Text { font.family: plane.fontFamily; x: 64; anchors.verticalCenter: parent.verticalCenter; text: plane.alarm; color: theme.mainText; font.pixelSize: 28 }
                Image { x: parent.width - 52; y: 25; width: 26; height: 26; source: "forward" + (theme.day ? ".png" : "-day.png") }
                MouseArea { anchors.fill: parent; onClicked: { away.stop(); plane.page = "car" } }
            }
            Rectangle {
                // manual return to CarPlay from settings (0.4.48S); the
                // 30 s auto-return timer resets on interaction
                objectName: "returnCarPlay"
                z: 60
                visible: plane.settingsHold
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom; anchors.bottomMargin: 18
                width: 300; height: 56; radius: 28; color: theme.main
                Text { font.family: plane.fontFamily; anchors.centerIn: parent
                       text: plane.tr("Return to CarPlay", "返回 CarPlay")
                       color: theme.mainText; font.pixelSize: 23; font.weight: Font.Bold }
                MouseArea { anchors.fill: parent; onClicked: plane.returnToCarPlay() }
            }
        }

        Text { font.family: plane.fontFamily;
            objectName: "again"
            x: 40; width: parent.width - 80
            anchors.bottom: parent.bottom; anchors.bottomMargin: 36
            visible: plane.showing && plane.large && plane.pictureHeight > 0 && plane.pictureHeight < 600
            color: theme.text2; font.pixelSize: 24; wrapMode: Text.WordWrap
            text: plane.tr("Unplug the iPhone and connect it again for the full size.", "拔下 iPhone 再连接即可全屏。")
        }
        // 0.4.49S: Volvo Connect S Settings entry inside the CarPlay
        // picture (fullscreen corner and live-tile/half-screen corner).
        // The video plane draws over QML, so paint.h scissors this
        // bottom-right corner out of the picture (adapter corner cut,
        // 314x70) and the pill shows/takes touches there; the touch
        // area below skips points inside the pill. Opens settings
        // without unplugging (command 47 keeps the session); return
        // via the Return to CarPlay button or the 30 s auto-return.
        Rectangle {
            id: cpPill
            objectName: "cpSettingsPill"
            z: 70
            visible: plane.showing || plane.tileShowing > 0
            width: 300; height: 56; radius: 28
            x: plane.tileShowing > 0 && plane.picW > 0
               ? plane.picX - plane.safeX + plane.picW - width - 10
               : parent.width - width - 14
            y: plane.tileShowing > 0 && plane.picH > 0
               ? plane.picY - plane.freeY + plane.picH - height - 10
               : parent.height - height - 14
            color: cpPillPress.pressed ? theme.line : theme.day ? "#e6ffffff" : "#d91c1f24"
            border.width: 2; border.color: theme.day ? "#40000000" : "#66ffffff"
            Image { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 30; height: 30; source: "setup" + theme.end }
            Text { font.family: plane.fontFamily; x: 54; anchors.verticalCenter: parent.verticalCenter
                   width: parent.width - 62; elide: Text.ElideRight
                   text: plane.tr("Volvo Connect S Settings", "Volvo Connect S 设置")
                   color: theme.text; font.pixelSize: 18; font.weight: Font.Bold }
            MouseArea { id: cpPillPress; anchors.fill: parent; anchors.margins: -6
                        onClicked: { plane.openSettings(); if (!plane.full) plane.fullScreenAsked() } }
        }
        MultiPointTouchArea {                           // Volvo Connect S: fingers with their place, two of them for pinch-to-zoom
            objectName: "touch"
            anchors.fill: parent; enabled: plane.showing || plane.tileShowing > 0; visible: enabled
            minimumTouchPoints: 1; maximumTouchPoints: 10
            property var slots: ({})
            function tell(points, bits) {
                for (var i = 0; i < points.length; i++) {
                    var p = points[i], id = p.pointId
                    if (slots[id] === undefined) {
                        var used = 0
                        for (var k in slots) used |= 1 << slots[k]
                        if (!bits || used === 3) continue
                        slots[id] = used & 1
                    }
                    if (cpPill.visible && p.x >= cpPill.x && p.x < cpPill.x + cpPill.width
                        && p.y >= cpPill.y && p.y < cpPill.y + cpPill.height) continue   // the settings pill's corner is not CarPlay's
                    var x, y
                    if (plane.tileShowing > 0 && plane.picW > 0) {
                        x = Math.max(0, Math.min(911, Math.floor((p.x - (plane.picX - plane.safeX)) * 912 / plane.picW)))
                        y = Math.max(0, Math.min(483, Math.floor((p.y - (plane.picY - plane.freeY)) * 484 / plane.picH)))
                    } else {
                        // This area fills box, which is the safe area the
                        // picture fills too, so p is already relative to
                        // the picture's corner: scale it the way upstream
                        // SensusCarPlay does (p.x * 748 / width). The old
                        // p.x - 10 / p.y - 56 subtracted the safe area's
                        // origin a second time and shifted every finger
                        // up/left of where it touched.
                        if (p.y < plane.bannerH) continue   // the anomaly strip is not CarPlay's
                        x = Math.max(0, Math.min(747, Math.floor(p.x * 748 / width)))
                        y = Math.max(0, Math.min(855, Math.floor(p.y * 856 / height)))   // picture is full-size under the strip (scissored, not shrunk)
                    }
                    plane.command(3, x + y * 1024 + bits * 0x100000 + slots[id] * 0x800000)
                    if (!bits) delete slots[id]
                }
            }
            onPressed: tell(touchPoints, 1)
            onUpdated: tell(touchPoints, 3)
            onReleased: tell(touchPoints, 0)
            onCanceled: tell(touchPoints, 0)
        }
        Item {
            // floating anomaly overlay (see plane.anomaly): above the CarPlay
            // touch area in z, but no MouseArea, so it never blocks a finger.
            // 0.4.48S: background box 10% opacity, warning text orange,
            // each alert its own line, top-aligned, horizontally centred.
            objectName: "carOverlay"
            z: 50
            property bool test: plane.overlayTest > 0 && testAway.running
            visible: test || plane.overlayOn
            x: 24; y: 6; width: parent.width - 48
            height: (plane.bannerH > 0 ? plane.bannerH : 122) - 12
            Rectangle { objectName: "overlayBg"; anchors.fill: parent; radius: 24
                        color: "#ff8a00"; opacity: 0.10 }
            Rectangle { anchors.fill: parent; radius: 24; color: "transparent"
                        border.width: 2; border.color: "#66ff8a00" }
            Text { font.family: plane.fontFamily; id: overlayWords; objectName: "overlayWords"
                   anchors.horizontalCenter: parent.horizontalCenter; y: 8
                   width: parent.width - 40
                   horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignTop
                   wrapMode: Text.WordWrap; lineHeight: 1.15
                   text: parent.test ? plane.tr("Test overlay: Check: Front left door\nSunroof\nFront left tyre",
                                                "测试提示：请检查：左前门\n天窗\n左前胎压")
                                     : plane.anomaly
                   color: theme.day ? "#d96c00" : "#ffa028"
                   font.pixelSize: plane.overlayBig ? 25 : 20; font.weight: Font.Bold
                   maximumLineCount: Math.max(1, plane.overlayLines); elide: Text.ElideRight }
        }
        MultiPointTouchArea {                           // on Android Auto's picture. The unit's Qt gives fingers or a mouse; this takes both
            objectName: "fingers"
            property var ids: []                        // which finger is which: the phone wants small numbers
            anchors.fill: parent; enabled: plane.androidShown; visible: enabled
            function tell(kind, points) {
                for (var i = 0; i < points.length; i++) {
                    var p = points[i], n = ids.indexOf(p.pointId)
                    if (n < 0) { if (kind !== 0) continue; n = ids.indexOf(null); if (n < 0) n = ids.length; ids[n] = p.pointId }
                    if (kind === 1) ids[n] = null
                    if (n < 10) plane.command(60 + kind, n << 26 | at(p.x, width) << 13 | at(p.y, height))
                }
                if (kind === 2) plane.command(63, 0)
            }
            function at(v, most) { return Math.max(0, Math.min(8191, Math.round(v * 8191 / most))) }
            onEnabledChanged: ids = []
            onPressed: tell(0, touchPoints)
            onUpdated: tell(2, touchPoints)
            onReleased: tell(1, touchPoints)
            onCanceled: tell(1, touchPoints)
        }
        Item {                                          // the buttons beside the knob
            focus: plane.page !== "web" && plane.androidStage === 6
            Keys.onPressed: { var n = ({ 0x01000080: 1, 0x01000085: 1, 0x01000086: 1, 0x01000083: 2, 0x01000082: 3 })[event.key]; if (n && !event.isAutoRepeat) { plane.command(37, n); event.accepted = true } }
        }
    }
}
