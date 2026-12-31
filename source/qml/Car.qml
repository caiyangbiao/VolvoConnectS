// Lysview - what the car says about itself (view/car.c): doors, windows, tyres, fuel and trip.
import QtQuick 2.0

Item {
    id: car
    property string says: ""                      // any word, whether "all shut" was tapped, 14 numbers now, 14 when all was shut, 3 units, 4 values, night
    property var n: says === "" ? [] : says.split(" ").map(Number)
    property bool there: n.length === 38 && n[0] === 1
    property bool known: there && n[1] === 1
    property var units: [["l/100 km", "km/l", "mpg", "mpg (US)"], ["km/h", "mph"], ["km", "mi"]]

    // names of the parts from..to whose number is not the one it was when all was shut
    function other(from, names) {
        var o = [], heard = false, k
        for (k = 2; k < 12; k++) if (n[k] !== 0) heard = true      // all 0: nothing is known of them yet
        if (!heard) return o
        for (var i = 0; i < names.length; i++) if (n[2 + from + i] !== n[16 + from + i]) o.push(names[i])
        return o
    }
    property var doors: known ? other(0, ["driver", "front passenger", "behind driver", "behind passenger", "boot"]) : []
    property var windows: known ? other(5, ["driver", "front passenger", "behind driver", "behind passenger", "roof"]) : []
    property var tyres: known ? other(10, ["front left", "front right", "rear left", "rear right"]) : []
    function tell(from, count, list, fine, bad) {
        if (!there) return plane.tr("No word from the car yet", "尚未收到车辆信息")
        if (!known) return plane.tr("The car sends ", "车辆发送 ") + n.slice(2 + from, 2 + from + count).join(" ")
        return list.length === 0 ? fine : list.length > 2 ? bad + list.length + plane.tr(" of ", "/") + count : bad + list.join(", ")
    }
    property string summary: !there ? "" : !known ? "" : doors.length ? tell(0, 5, doors, "", plane.tr("Open: ", "打开：")) : windows.length ? plane.tr("A window is open", "有车窗打开") : tyres.length ? plane.tr("Check the tyres", "请检查轮胎") : low ? plane.tr("Low fuel", "油量低") : plane.tr("All shut", "全部关闭")

    function amount(value, unit, scale) { return n[33 + value] > 0 && n[33 + value] < 10000 && units[unit][n[30 + unit]] ? (n[33 + value] / scale).toFixed(scale > 1 ? 1 : 0) + " " + units[unit][n[30 + unit]] : "" }
    // shortcut: whether the car sends tenths is not known, and seen from the average: nobody drives 30 L/100 km or 100 MPG.
    property int tenths: there && n[33] > (n[30] > 1 ? 100 : 30) ? 10 : 1
    property bool day: there && n[37] === 0
    property bool low: reach > 0 && reach < (far === "mi" ? 50 : 80)
    // what is worth a message; a window is not
    property string alarm: doors.length === 1 ? ({ "driver": plane.tr("Driver's door is open", "驾驶员车门打开"), "front passenger": plane.tr("Passenger's door is open", "副驾驶车门打开"), "behind driver": plane.tr("Door behind you is open", "驾驶员后方车门打开"), "behind passenger": plane.tr("Rear passenger's door is open", "后排乘客车门打开"), "boot": plane.tr("Boot is open", "后备箱打开") })[doors[0]]
                         : doors.length ? doors.length + plane.tr(" doors are open", " 扇车门打开") : tyres.length ? plane.tr("Check the ", "请检查") + tyres[0] + plane.tr(" tyre", "轮胎") : low ? plane.tr("Low fuel", "油量低") : ""
    property bool wrong: low || doors.length + windows.length + tyres.length > 0
    property int reach: amount(3, 2, 1) ? n[36] : 0         // how far it goes, 0: not known
    property string far: reach ? units[2][n[32]] : ""
    property string fuelNow: there ? amount(2, 0, tenths) : ""
    property string fuel: there ? amount(0, 0, tenths) : ""
    property string speed: there ? amount(1, 1, 1) : ""

    signal learn()

    // ---- Vehicle Status page (0.5.0). Real signals: doors/windows/roof/boot and tyre warnings above,
    // calibration-relative (view/car.c); reach/fuel/speed. No psi or seatbelt signal exists on the unit:
    // psi numbers and seatbelt states are DEMO placeholders, shown only in demo mode.
    property var models: ["XC90", "XC60", "XC40", "S90", "S60", "V90", "V60", "EX90", "EX30"]
    property var aspects: [0.4422, 0.4516, 0.4734, 0.4156, 0.4375, 0.4203, 0.45, 0.4328, 0.4778]
    property var roofs: [[0.295,0.705,0.435,0.73],[0.3,0.7,0.42,0.68],[0.3,0.7,0.47,0.735],[0.35,0.65,0.465,0.565],[0.35,0.65,0.475,0.6],[0.3,0.7,0.42,0.78],[0.3,0.7,0.48,0.77],[0.26,0.74,0.38,0.76],[0.27,0.73,0.36,0.72]]
    property int model: Math.max(0, Math.min(8, Number(plane.choices[5]) || 0))
    property bool demo: false
    property var demoOpen: [false,false,false,false,false,false,false,false,false,false] // doors FL FR RL RR boot, windows FL FR RL RR roof
    property var demoBelt: [false,false,false,false,false] // unbuckled: driver, front passenger, rear L/M/R
    property var demoPsi: [36, 36, 35, 29]
    function realOpen(i) {
        var d = ["driver","front passenger","behind driver","behind passenger","boot"]
        var w = ["driver","front passenger","behind driver","behind passenger","roof"]
        return i < 5 ? doors.indexOf(d[i]) >= 0 : windows.indexOf(w[i-5]) >= 0
    }
    function isOpen(i) { return demo ? demoOpen[i] : realOpen(i) }
    function flip(i) { if (!demo) return; var a = demoOpen.slice(); a[i] = !a[i]; demoOpen = a }
    function flipBelt(i) { if (!demo) return; var a = demoBelt.slice(); a[i] = !a[i]; demoBelt = a }
    function setDemo(on) {
        demo = on
        demoOpen = [on,on,on,on,on,on,on,on,on,on]
        demoBelt = [on,on,on,on,on]
    }
    property var seatNames: [plane.tr("Driver","驾驶员"), plane.tr("Front passenger","副驾驶"), plane.tr("Rear left","后排左"), plane.tr("Rear middle","后排中"), plane.tr("Rear right","后排右")]
    property var seatPos: [[0.36,0.47],[0.64,0.47],[0.33,0.625],[0.50,0.635],[0.67,0.625]]
    property string openText: {
        var names = [plane.tr("Front left door","左前门"),plane.tr("Front right door","右前门"),plane.tr("Rear left door","左后门"),plane.tr("Rear right door","右后门"),plane.tr("Tailgate","尾门"),
                     plane.tr("Front left window","左前窗"),plane.tr("Front right window","右前窗"),plane.tr("Rear left window","左后窗"),plane.tr("Rear right window","右后窗"),plane.tr("Sunroof","天窗")]
        var o = []
        for (var i = 0; i < 10; i++) if (isOpen(i)) o.push(names[i])
        if (demo) for (var s = 0; s < 5; s++) if (demoBelt[s]) o.push(seatNames[s] + plane.tr(" seatbelt unbuckled","安全带未系"))
        if (!demo) for (var t = 0; t < tyres.length; t++) o.push(plane.tr("Check tyre: ","检查轮胎：") + tyres[t])
        return o.length ? plane.tr("Open:","打开：") + "\n" + o.join("\n") : ""
    }

    // toolbar: Demo | model | Calibrate, one row
    Row {
        x: 24; y: 86; spacing: 10
        Repeater {
            model: [plane.tr("Demo","演示"), car.models[car.model] + " ▾", plane.tr("Calibrate","校准")]
            Rectangle {
                width: index === 0 ? 150 : index === 1 ? 190 : 170; height: 56; radius: 28
                color: index === 0 && car.demo ? theme.warn : press.pressed ? theme.line : theme.card
                Text { font.family: plane.fontFamily; anchors.centerIn: parent; text: modelData; color: theme.text; font.pixelSize: 24 }
                MouseArea { id: press; anchors.fill: parent; onClicked: {
                    if (index === 0) car.setDemo(!car.demo)
                    else if (index === 1) plane.choose(5, (car.model + 1) % 9)
                    else if (car.demo) car.demoPsi = [36,36,36,36]; else car.learn()
                } }
            }
        }
        Text { font.family: plane.fontFamily; anchors.verticalCenter: parent.verticalCenter; visible: !car.demo && !car.known
               text: car.there ? plane.tr("Shut all, then Calibrate","全部关好后点校准") : plane.tr("No word from the car yet","尚未收到车辆信息")
               color: theme.text2; font.pixelSize: 21 }
    }

    Item { // stage
        id: stage
        x: 0; y: 156; width: parent.width; height: 560
        property real carH: height * 0.9          // car image at 90%, straightened: centred, front up
        property real carW: carH * car.aspects[car.model]
        property real carX: (width - carW) / 2
        property real carY: (height - carH) / 2

        Image {
            x: stage.carX; y: stage.carY; width: stage.carW; height: stage.carH
            source: "top-" + car.models[car.model].toLowerCase() + (theme.day ? "-white.png" : "-black.png")
            fillMode: Image.Stretch; smooth: true
        }
        // sunroof: front glass slides back, yellow frame only when open
        Rectangle {
            property var r: car.roofs[car.model]
            x: stage.carX + r[0] * stage.carW; width: (r[1]-r[0]) * stage.carW
            y: stage.carY + r[2] * stage.carH + (car.isOpen(9) ? (r[3]-r[2]) * stage.carH * 0.42 : 0)
            height: (r[3]-r[2]) * stage.carH * 0.55
            color: "transparent"; border.width: 4; border.color: "#ffd60a"; radius: 10
            visible: car.isOpen(9)
            Behavior on y { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
        }
        // tailgate grows rearward when open
        Rectangle {
            x: stage.carX + stage.carW * 0.18; width: stage.carW * 0.64
            y: stage.carY + stage.carH * 0.875; height: stage.carH * 0.1
            transformOrigin: Item.Top; scale: car.isOpen(4) ? 1.45 : 1
            color: "transparent"; border.width: car.isOpen(4) ? 5 : 0; border.color: theme.warn; radius: 8
            Behavior on scale { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
        }
        // doors + glass rotate together; straight thick orange line on outer edge
        Repeater {
            model: 4
            Item {
                property bool left: index % 2 === 0
                property bool front: index < 2
                property real len: stage.carH * (front ? 0.17 : 0.16)
                x: left ? stage.carX + 2 : stage.carX + stage.carW - 2
                y: stage.carY + stage.carH * (front ? 0.38 : 0.555)
                width: 1; height: len
                rotation: car.isOpen(index) ? (left ? 65 : -65) : 0
                transformOrigin: left ? Item.TopLeft : Item.TopRight
                Behavior on rotation { NumberAnimation { duration: 550; easing.type: Easing.OutCubic } }
                Rectangle { // door panel
                    x: parent.left ? 0 : -26; width: 26; height: parent.len; radius: 8
                    color: theme.day ? "#e8e8e8" : "#151515"; opacity: car.isOpen(index) ? 0.92 : 0
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                }
                Rectangle { // glass strip, slides down when window open
                    x: parent.left ? 15 : -25; width: 10; height: parent.len * 0.82
                    y: car.isOpen(index + 5) ? 16 : 4
                    color: "#10161d"; opacity: car.isOpen(index) ? 0.9 : 0
                    border.width: car.isOpen(index + 5) ? 3 : 0; border.color: theme.warn
                    Behavior on y { NumberAnimation { duration: 400 } }
                }
                Rectangle { // straight thick line
                    x: parent.left ? -3 : -2; width: 5; height: parent.len; radius: 2
                    color: theme.warn; visible: car.isOpen(index)
                }
                MouseArea { x: parent.left ? -14 : -40; width: 54; height: parent.len; onClicked: car.flip(index) }
            }
        }
        // window outlines when door shut
        Repeater {
            model: 4
            Rectangle {
                property bool left: index % 2 === 0
                visible: car.isOpen(index + 5) && !car.isOpen(index)
                x: stage.carX + (left ? stage.carW * 0.06 : stage.carW * 0.82); width: stage.carW * 0.12
                y: stage.carY + stage.carH * (index < 2 ? 0.40 : 0.575) + 12; height: stage.carH * 0.13
                color: "transparent"; border.width: 3; border.color: theme.warn; radius: 6
            }
        }
        // seatbelt warnings, every seat, only when unbuckled (demo data)
        Repeater {
            model: 5
            Item {
                visible: car.demo && car.demoBelt[index]
                x: stage.carX + car.seatPos[index][0] * stage.carW - 62
                y: stage.carY + car.seatPos[index][1] * stage.carH - 24
                width: 124; height: 48
                Rectangle { anchors.centerIn: parent; width: 40; height: 40; radius: 20; color: "#a0190f"; border.width: 3; border.color: "#ff6b5e"
                    Text { font.family: plane.fontFamily; anchors.centerIn: parent; text: "!"; color: "#ffffff"; font.pixelSize: 26; font.weight: Font.Bold } }
                Rectangle { x: 0; y: 42; width: 124; height: 30; radius: 15; color: "#78140c"; border.width: 2; border.color: "#ff6b5e"
                    Text { font.family: plane.fontFamily; anchors.centerIn: parent; text: car.seatNames[index] + plane.tr(" unbuckled","未系"); color: "#ffffff"; font.pixelSize: 16 } }
                MouseArea { anchors.fill: parent; onClicked: car.flipBelt(index) }
            }
        }
        // tire psi labels by wheels (demo numbers; real: warning only)
        Repeater {
            model: 4
            Rectangle {
                property bool left: index % 2 === 0
                property bool bad: car.demo ? car.demoPsi[index] < 32 : car.tyres.length > 0
                x: left ? stage.carX - 86 : stage.carX + stage.carW + 10
                y: stage.carY + stage.carH * (index < 2 ? 0.16 : 0.80)
                width: 76; height: 36; radius: 18; color: theme.card
                border.width: 2; border.color: bad ? "#ff5040" : theme.line
                Text { font.family: plane.fontFamily; anchors.centerIn: parent
                       text: car.demo ? car.demoPsi[index] + " psi" : "-- psi"
                       color: bad ? "#ff5040" : theme.text; font.pixelSize: 19 }
            }
        }
        // corner door/window tiles (no tire tiles, no checkmarks)
        Repeater {
            model: 8
            Rectangle {
                property int corner: Math.floor(index / 2)       // FL FR RL RR
                property bool isDoor: index % 2 === 0
                property int sig: isDoor ? corner : corner + 5
                x: (corner % 2 === 0 ? 24 : parent.width - 24 - 156) + (isDoor ? 0 : 82)
                y: corner < 2 ? 36 : 300
                width: 74; height: 86; radius: 18
                color: car.isOpen(sig) ? theme.warn : press.pressed ? theme.line : theme.card
                Text { font.family: plane.fontFamily; anchors.centerIn: parent
                       text: isDoor ? plane.tr("Door","车门") : plane.tr("Window","车窗")
                       color: car.isOpen(sig) ? "#14161a" : theme.text; font.pixelSize: 20 }
                Text { font.family: plane.fontFamily; x: 8; y: 6; text: [plane.tr("FL","左前"),plane.tr("FR","右前"),plane.tr("RL","左后"),plane.tr("RR","右后")][corner]
                       color: car.isOpen(sig) ? "#14161a" : theme.text2; font.pixelSize: 16 }
                MouseArea { id: press; anchors.fill: parent; onClicked: car.flip(sig) }
            }
        }
        // sunroof / tailgate tiles, width = door + gap + window
        Repeater {
            model: 2
            Rectangle {
                property int sig: index === 0 ? 9 : 4
                x: index === 0 ? 24 : parent.width - 24 - 156; y: 452; width: 156; height: 64; radius: 18
                color: car.isOpen(sig) ? theme.warn : press2.pressed ? theme.line : theme.card
                Text { font.family: plane.fontFamily; anchors.centerIn: parent
                       text: index === 0 ? plane.tr("Sunroof","天窗") : plane.tr("Tailgate","尾门")
                       color: car.isOpen(sig) ? "#14161a" : theme.text; font.pixelSize: 22 }
                MouseArea { id: press2; anchors.fill: parent; onClicked: car.flip(sig) }
            }
        }
        // Open overlay above the car, one item per line
        Rectangle {
            visible: car.openText !== ""
            anchors.horizontalCenter: parent.horizontalCenter; y: 2
            width: openLabel.width + 36; height: openLabel.height + 22; radius: 18
            color: theme.day ? "#e6ffffff" : "#d91c1e22"; border.width: 2; border.color: theme.warn
            Text { font.family: plane.fontFamily; id: openLabel; anchors.centerIn: parent; text: car.openText; color: theme.text; font.pixelSize: 21; lineHeight: 1.25 }
        }
    }

    Rectangle { // bottom card: real reach / fuel / speed
        x: 24; y: 726; width: parent.width - 48; height: 104; radius: 30; color: theme.card
        Text { font.family: plane.fontFamily; x: 30; anchors.verticalCenter: parent.verticalCenter
               text: car.reach > 0 ? car.reach + " " + car.far : "--"
               color: theme.text; font.pixelSize: 52; font.weight: Font.Light }
        Text { font.family: plane.fontFamily; x: 30; y: 72; text: plane.tr("to empty","剩余续航"); color: theme.text2; font.pixelSize: 20 }
        Text { font.family: plane.fontFamily; x: 330; y: 18; width: 350; wrapMode: Text.WordWrap
               text: plane.tr("Average ","平均 ") + (car.fuel || "--") + (car.speed ? "  ·  " + car.speed : "")
               color: theme.text; font.pixelSize: 24 }
        Text { font.family: plane.fontFamily; x: 330; y: 58; width: 350
               text: plane.tr("Now ","瞬时 ") + (car.fuelNow || "--"); color: theme.text2; font.pixelSize: 22 }
    }
}
