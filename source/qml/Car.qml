// 车况模块 Vehicle status: the complete car-status module of 沃尔沃智联
// SensusLink (by PaiPai, GPL-3.0 as declared by its author), extracted from
// its PAGE 1 （车况总成： stage, 14-signal split, summary + calibration bar,
// 2x2 telemetry cards, IAQS) and adapted to this shell:
//   - signals come from view/car.c as the `says` string (QVICIFCarSignal,
//     calibration-relative: 14 parts now vs the all-shut baseline), from
//     which the SensusLink properties carPartMask / carTyreMask / carNorm /
//     carAir / carRange / fuel / speed are derived below;
//   - SensusLink's 3 model classes （轿车/SUV/旅行） become our 9 models with
//     day/night top-view images and animated doors; the side view uses the
//     shell's side picture plus SensusLink's 14-chip sensor matrix;
//   - Lysview style (theme, EN/中文， day/night) instead of SensusLink's
//     dark-only palette; no demo psi/seatbelt data: tyre state is the real
//     calibration-relative warning, as in SensusLink.
// 0.4.45S numeric tyre pressure, investigated: QVICIFCarSignal gives one
// byte per tyre (view/car.c car_info.tyre[4]) with no unit or scale, and
// SensusLink only ever turns it into the carTyreMask warning bits; the
// struct's numeric values are fuel/speed/range. There is no real psi/kPa
// source, so (0.4.46S) the corner cards show only the warning/normal
// state per wheel; no placeholder numbers are shown or invented.
// The dashboard (main.qml) reads day/there/known/wrong/alarm/summary/
// statusLine/reach/far from this module through its Loader stand-in.
import QtQuick 2.0

Item {
    id: car
    property string says: ""      // any, calibrated, 14 now, 14 all-shut, 3 units, 4 values, night, air, climate x2
    property var n: says === "" ? [] : says.split(" ").map(Number)
    property bool there: n.length >= 38 && n[0] === 1
    property bool known: there && n[1] === 1
    signal learn()                // calibrate: everything is shut and right now

    // ---- SensusLink signal properties, derived from the shell's `says` ----
    // 14 parts: bit0..3 doors FL FR RL RR, bit4 tailgate, bit5..8 windows,
    // bit9 sunroof, bit10..13 tyres FL FR RL RR. A bit is set when the part
    // differs from the all-shut baseline (and calibration exists).
    property int carPartMask: {
        if (!known) return 0
        var heard = false, mask = 0, k
        for (k = 2; k < 12; k++) if (n[k] !== 0) heard = true   // all 0: nothing heard yet
        if (!heard) return 0
        for (k = 0; k < 14; k++) if (n[2 + k] !== n[16 + k]) mask |= (1 << k)
        return mask
    }
    property int carTyreMask: (carPartMask >> 10) & 15
    property int carNorm: known ? 1 : 0
    property int carAir: n.length > 38 ? n[38] : 0              // IAQS
    property int carDoors: {                                    // SensusLink: differing parts count
        var c = 0; for (var k = 0; k < 14; k++) if (carPartMask & (1 << k)) c++; return c
    }
    property var units: [["l/100 km", "km/l", "mpg", "mpg (US)"], ["km/h", "mph"], ["km", "mi"]]
    function amount(value, unit, scale) {
        return n[33 + value] > 0 && n[33 + value] < 10000 && units[unit][n[30 + unit]]
            ? (n[33 + value] / scale).toFixed(scale > 1 ? 1 : 0) : ""
    }
    // whether the car sends fuel in tenths is not known; seen from the average:
    // nobody drives 30 L/100 km or 100 MPG (shell's existing heuristic).
    property int tenths: there && n[33] > (n[30] > 1 ? 100 : 30) ? 10 : 1
    property string fuelUnit: there && units[0][n[30]] ? units[0][n[30]] : "l/100 km"
    property string speedUnit: there && units[1][n[31]] ? units[1][n[31]] : "km/h"
    property int carRange: there && amount(3, 2, 1) ? n[36] : 0
    property string carAvgFuel: there ? amount(0, 0, tenths) : ""
    property string carNowFuel: there ? amount(2, 0, tenths) : ""
    property string carAvgSpeed: there ? amount(1, 1, 1) : ""
    property bool day: there && n[37] === 0
    property int reach: carRange
    property string far: reach ? units[2][n[32]] : ""
    property bool low: reach > 0 && reach < (far === "mi" ? 50 : 80)

    // ---- SensusLink helper functions, adapted (EN/中文） ----
    function partOpen(bit) { return carNorm === 1 && ((carPartMask & (1 << bit)) !== 0) }
    function tyreAlert(bit) { return carNorm === 1 && ((carTyreMask & (1 << bit)) !== 0) }
    function airLabel(a) {
        return a <= 0 ? plane.tr("Air good", "空气优") : a === 1 ? plane.tr("Air fair", "空气良")
                      : plane.tr("Air poor", "空气不好")   // 0.4.45S: no "use recirculation" advice
    }
    function sideLabel(dBit, wBit, name) {
        var d = partOpen(dBit), w = partOpen(wBit)
        if (d && w) return name + plane.tr(" door+window", "门窗未关")
        if (d) return name + plane.tr(" door", "门未关")
        if (w) return name + plane.tr(" window", "窗未关")
        return ""
    }
    property var partNames: [plane.tr("Front left door", "左前门"), plane.tr("Front right door", "右前门"),
        plane.tr("Rear left door", "左后门"), plane.tr("Rear right door", "右后门"),
        plane.tr("Tailgate", "后尾门"), plane.tr("Front left window", "左前窗"),
        plane.tr("Front right window", "右前窗"), plane.tr("Rear left window", "左后窗"),
        plane.tr("Rear right window", "右后窗"), plane.tr("Sunroof", "天窗"),
        plane.tr("Front left tyre", "左前胎压"), plane.tr("Front right tyre", "右前胎压"),
        plane.tr("Rear left tyre", "左后胎压"), plane.tr("Rear right tyre", "右后胎压")]
    function alertDetailText() {
        if (!there) return plane.tr("No word from the car yet", "尚未收到车辆信息")
        if (carNorm === 0) return plane.tr("Not calibrated: shut all doors, windows and sunroof, then Calibrate",
                                           "未校准：关好全部车门车窗天窗后点右侧校准")
        var list = []
        for (var i = 0; i < 14; i++) if (carPartMask & (1 << i)) list.push(partNames[i])
        if (list.length === 0) return plane.tr("All 14 shut · tyres OK", "14 路门窗天窗全部关闭 · 四轮胎压正常")
        if (list.length <= 3) return plane.tr("Issues: ", "异常：") + list.join(" · ")
        return plane.tr("Issues: ", "异常：") + list.slice(0, 3).join(" · ")
             + plane.tr(" and ", " 等 ") + list.length + plane.tr(" items", " 项")
    }
    // every differing part, for the floating overlay over CarPlay (main.qml)
    property int anomalyMask: carPartMask
    property string anomaly: {
        if (!known || carPartMask === 0) return ""
        var list = []
        for (var i = 0; i < 14; i++) if (carPartMask & (1 << i))
            list.push((list.length === 0 ? plane.tr("Check: ", "请检查：") : "") + partNames[i])
        return list.join("\n")   // 0.4.48S: each alert on its own line in the overlay
    }
    // positional warnings for the full home page (0.4.49S): left-side
    // parts left, right-side right, sunroof/trunk at their own places
    function warnSide(left) {
        if (!known) return ""
        var idx = left ? [0, 2, 5, 7, 10, 12] : [1, 3, 6, 8, 11, 13], list = []
        for (var i = 0; i < idx.length; i++) if (carPartMask & (1 << idx[i])) list.push(partNames[idx[i]])
        return list.join("\n")
    }
    property string warnLeft: warnSide(true)
    property string warnRight: warnSide(false)
    property string warnSunroof: known && (carPartMask & (1 << 9)) ? partNames[9] : ""
    property string warnTrunk: known && (carPartMask & (1 << 4)) ? partNames[4] : ""
    function tyreText(bit) {
        if (!there) return plane.tr("No signal", "无信号")
        if (carNorm === 0) return plane.tr("To calibrate", "待校准")
        return tyreAlert(bit) ? plane.tr("Warning", "异常") : plane.tr("OK", "正常")   // 0.4.48S: just OK above the wheel
    }
    property int issueCount: carDoors + (low ? 1 : 0)
    property string statusLine: !there ? plane.tr("No word from the car yet", "尚未收到车辆信息")
                              : !known ? plane.tr("Not calibrated", "未校准")
                              : carDoors ? plane.tr("Issues: ", "异常 ") + carDoors + plane.tr("", " 项")
                              : plane.tr("All shut", "全部关闭")   // 0.4.48S: homepage shows no "tyres OK" text; 0.4.49S wording 关闭
    property string summary: known ? statusLine : ""
    property bool wrong: low || carDoors > 0
    // what is worth a message on top of every page; a window is not
    property string alarm: {
        var doors = []
        for (var i = 0; i < 5; i++) if (partOpen(i)) doors.push(i)
        if (doors.length === 1) return [plane.tr("Driver's door is open", "驾驶员车门打开"),
            plane.tr("Passenger's door is open", "副驾驶车门打开"),
            plane.tr("Door behind you is open", "驾驶员后方车门打开"),
            plane.tr("Rear passenger's door is open", "后排乘客车门打开"),
            plane.tr("Boot is open", "后备箱打开")][doors[0]]
        if (doors.length) return doors.length + plane.tr(" doors are open", " 扇车门打开")
        for (var t = 0; t < 4; t++) if (tyreAlert(t))
            return plane.tr("Check the ", "请检查") + partNames[10 + t]
        return low ? plane.tr("Low fuel", "油量低") : ""
    }

    // ---- models / view (our 9 top images in SensusLink's 3-class stage) ----
    property var models: ["XC90", "XC60", "XC40", "S90", "S60", "V90", "V60", "EX90", "EX30"]
    property var aspects: [0.4422, 0.4516, 0.4734, 0.4156, 0.4375, 0.4203, 0.45, 0.4328, 0.4778]
    property var roofs: [[0.295,0.705,0.435,0.73],[0.3,0.7,0.42,0.68],[0.3,0.7,0.47,0.735],[0.35,0.65,0.465,0.565],
                         [0.35,0.65,0.475,0.6],[0.3,0.7,0.42,0.78],[0.3,0.7,0.48,0.77],[0.26,0.74,0.38,0.76],[0.27,0.73,0.36,0.72]]
    property int model: Math.max(0, Math.min(8, Number(plane.choices[5]) || 0))
    property int carView: Number(plane.choices[6]) === 1 ? 1 : 0    // 0 top, 1 side
    property bool calibHint: false
    Timer { id: calibTimer; interval: 2600; onTriggered: car.calibHint = false }
    function doCalibrate() { car.learn(); calibHint = true; calibTimer.restart() }

    property color cWarn: "#e5484d"        // door / tailgate / tyre (SensusLink red)
    property color cAmber: theme.warn      // window / sunroof (SensusLink gold)

    // ---- toolbar: model cycle + IAQS + top/side switch (SensusLink stage top bar) ----
    Item {
        x: 24; y: 84; width: parent.width - 48; height: 48
        Rectangle {
            width: 190; height: 48; radius: 24; color: modelPress.pressed ? theme.line : theme.card
            Text { font.family: plane.fontFamily; anchors.centerIn: parent
                   text: car.models[car.model] + "  ›"; color: theme.text; font.pixelSize: 24 }
            MouseArea { id: modelPress; anchors.fill: parent
                        onClicked: plane.choose(5, (car.model + 1) % 9) }
        }
        Text { font.family: plane.fontFamily; anchors.centerIn: parent
               text: "IAQS " + car.airLabel(car.carAir)
               color: car.carAir <= 1 ? theme.good : theme.warn; font.pixelSize: 22; font.weight: Font.Bold }
        Rectangle {
            anchors.right: parent.right; width: 216; height: 48; radius: 24; color: theme.card
            Row {
                x: 4; y: 4; spacing: 4
                Repeater {
                    model: [plane.tr("Top", "俯视"), plane.tr("Side", "侧视")]
                    Rectangle {
                        width: 102; height: 40; radius: 20
                        color: car.carView === index ? theme.main : "transparent"
                        Text { font.family: plane.fontFamily; anchors.centerIn: parent; text: modelData
                               color: car.carView === index ? theme.mainText : theme.text2; font.pixelSize: 21 }
                        MouseArea { anchors.fill: parent; onClicked: plane.choose(6, index) }
                    }
                }
            }
        }
    }

    // ---- stage card (SensusLink carStage) ----
    Rectangle {
        id: stage
        x: 24; y: 144; width: parent.width - 48; height: 408; radius: 30; color: theme.card
        Rectangle {     // SensusLink top accent line: gold, red when something is open
            x: 40; y: 0; width: parent.width - 80; height: 3; radius: 2
            color: car.carPartMask !== 0 ? car.cWarn : theme.warn; opacity: 0.8
        }

        // top view: our 9-model image, animated doors, SensusLink corner tyre
        // cards with leader lines and door/window labels beside the car
        Item {
            id: topView
            visible: car.carView === 0
            anchors.fill: parent
            property real carH: 336   // 0.4.48S: car body as large as the stage allows
            property real carW: carH * car.aspects[car.model]
            property real carX: (width - carW) / 2
            property real carY: 6
            Image {
                id: topCarImg
                x: topView.carX; y: topView.carY; width: topView.carW; height: topView.carH
                source: "top-" + car.models[car.model].toLowerCase() + (theme.day ? "-white.png" : "-black.png")
                fillMode: Image.Stretch; smooth: true
                MouseArea { anchors.fill: parent; onClicked: plane.choose(6, 1) }
            }
            // sunroof frame, slides back when open (bit9)
            Rectangle {
                property var r: car.roofs[car.model]
                x: topView.carX + r[0] * topView.carW; width: (r[1] - r[0]) * topView.carW
                y: topView.carY + r[2] * topView.carH + (car.partOpen(9) ? (r[3] - r[2]) * topView.carH * 0.42 : 0)
                height: (r[3] - r[2]) * topView.carH * 0.55
                color: "transparent"; border.width: 4; border.color: "#ffd60a"; radius: 10
                visible: car.partOpen(9)
                Behavior on y { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
            }
            // tailgate badge (bit4)
            Rectangle {
                visible: car.partOpen(4)
                anchors.horizontalCenter: topCarImg.horizontalCenter
                y: topView.carY + topView.carH - 30; width: 150; height: 32; radius: 16
                color: car.cWarn
                Text { font.family: plane.fontFamily; anchors.centerIn: parent
                       text: plane.tr("Tailgate open", "后尾门未关"); color: "#ffffff"; font.pixelSize: 18 }
            }
            // animated doors (bits0..3) with glass (bits5..8)
            Repeater {
                model: 4
                Item {
                    property bool isLeft: index % 2 === 0
                    property bool front: index < 2
                    property real len: topView.carH * (front ? 0.17 : 0.16)
                    x: isLeft ? topView.carX + 2 : topView.carX + topView.carW - 2
                    y: topView.carY + topView.carH * (front ? 0.38 : 0.555)
                    width: 1; height: len
                    rotation: car.partOpen(index) ? (isLeft ? 65 : -65) : 0
                    transformOrigin: isLeft ? Item.TopLeft : Item.TopRight
                    Behavior on rotation { NumberAnimation { duration: 550; easing.type: Easing.OutCubic } }
                    Rectangle {
                        x: parent.isLeft ? 0 : -26; width: 26; height: parent.len; radius: 8
                        color: theme.day ? "#e8e8e8" : "#151515"; opacity: car.partOpen(index) ? 0.92 : 0
                        Behavior on opacity { NumberAnimation { duration: 300 } }
                    }
                    Rectangle {
                        x: parent.isLeft ? -3 : -2; width: 5; height: parent.len; radius: 2
                        color: car.cWarn; visible: car.partOpen(index)
                    }
                }
            }
            // open windows (bits5..8) drawn at the window's own place on
            // the cabin side, same 5 px line style as an open door (0.4.48S)
            Repeater {
                model: 4
                Rectangle {
                    property bool isLeft: index % 2 === 0
                    property bool front: index < 2
                    objectName: "windowLine" + index
                    visible: car.partOpen(5 + index)
                    x: isLeft ? topView.carX + topView.carW * 0.20 : topView.carX + topView.carW * 0.80 - 5
                    y: topView.carY + topView.carH * (front ? 0.405 : 0.56)
                    width: 5; height: topView.carH * (front ? 0.125 : 0.115); radius: 2
                    color: car.cAmber
                }
            }
            // door/window labels beside the car (SensusLink sideLabel badges)
            Repeater {
                model: [[0, 5, plane.tr("Front left", "左前"), 0.30], [1, 6, plane.tr("Front right", "右前"), 0.30],
                        [2, 7, plane.tr("Rear left", "左后"), 0.50], [3, 8, plane.tr("Rear right", "右后"), 0.50]]
                Rectangle {
                    property string label: car.sideLabel(modelData[0], modelData[1], modelData[2])
                    property bool doorHit: car.partOpen(modelData[0])
                    visible: label !== ""
                    x: modelData[0] % 2 === 0 ? topView.carX - 212 : topView.carX + topView.carW + 16
                    y: topView.carY + topView.carH * modelData[3]; width: 196; height: 32; radius: 16
                    color: doorHit ? car.cWarn : car.cAmber
                    Text { font.family: plane.fontFamily; anchors.centerIn: parent; text: parent.label
                           color: doorHit ? "#ffffff" : "#14161a"; font.pixelSize: 17 }
                }
            }
            // four compact tyre pills above the wheels (0.4.48S: was
            // 176x78 corner cards; deduped label, just OK / Warning)
            Repeater {
                model: [[0, plane.tr("Front left", "左前轮")], [1, plane.tr("Front right", "右前轮")],
                        [2, plane.tr("Rear left", "左后轮")], [3, plane.tr("Rear right", "右后轮")]]
                Item {
                    objectName: "tyrePill" + modelData[0]
                    x: modelData[0] % 2 === 0 ? 12 : stage.width - 12 - 172
                    y: modelData[0] < 2 ? 14 : 212; width: 172; height: 36
                    Rectangle {
                        anchors.fill: parent; radius: 18; color: theme.card
                        border.width: 2
                        border.color: car.tyreAlert(modelData[0]) ? car.cWarn
                                    : car.carNorm === 1 ? theme.good : theme.line
                        Row {
                            anchors.centerIn: parent; spacing: 6
                            Text { font.family: plane.fontFamily; text: modelData[1]
                                   color: theme.text2; font.pixelSize: 17 }
                            Text { font.family: plane.fontFamily; text: car.tyreText(modelData[0])
                                   color: car.tyreAlert(modelData[0]) ? car.cWarn
                                        : car.carNorm === 1 ? theme.good : theme.text
                                   font.pixelSize: 17; font.weight: Font.Bold }
                        }
                    }
                    Rectangle {     // leader line toward the wheel
                        x: modelData[0] % 2 === 0 ? 172 : -36; y: 17; width: 36; height: 2
                        color: car.tyreAlert(modelData[0]) ? car.cWarn : theme.line
                    }
                }
            }
        }

        // side view: side picture + SensusLink 14-chip sensor matrix (2 x 7)
        Item {
            visible: car.carView === 1
            anchors.fill: parent
            Image {
                anchors.horizontalCenter: parent.horizontalCenter; y: 8; width: 520; height: 190
                source: "front-" + car.models[car.model].toLowerCase() + theme.end; fillMode: Image.PreserveAspectFit; smooth: true
                MouseArea { anchors.fill: parent; onClicked: plane.choose(6, 0) }
            }
            Text { font.family: plane.fontFamily; x: 22; y: 14; text: car.models[car.model]
                   color: theme.text2; font.pixelSize: 19; font.weight: Font.Bold }
            Grid {
                x: 18; y: 206; columns: 7; columnSpacing: 6; rowSpacing: 8
                Repeater {
                    model: [[0, plane.tr("FL door", "左前门"), 0], [1, plane.tr("FR door", "右前门"), 0],
                            [2, plane.tr("RL door", "左后门"), 0], [3, plane.tr("RR door", "右后门"), 0],
                            [4, plane.tr("Tailgate", "后尾门"), 0], [9, plane.tr("Sunroof", "天窗"), 1],
                            [10, plane.tr("FL tyre", "左前胎"), 2], [5, plane.tr("FL window", "左前窗"), 1],
                            [6, plane.tr("FR window", "右前窗"), 1], [7, plane.tr("RL window", "左后窗"), 1],
                            [8, plane.tr("RR window", "右后窗"), 1], [11, plane.tr("FR tyre", "右前胎"), 2],
                            [12, plane.tr("RL tyre", "左后胎"), 2], [13, plane.tr("RR tyre", "右后胎"), 2]]
                    Rectangle {
                        property bool hit: car.partOpen(modelData[0])
                        property bool isWin: modelData[2] === 1
                        width: (stage.width - 36 - 36) / 7; height: 52; radius: 12
                        color: hit ? (isWin ? car.cAmber : car.cWarn) : theme.surface
                        border.width: 1
                        border.color: hit ? "transparent" : car.carNorm === 1 ? theme.good : theme.line
                        Column {
                            anchors.centerIn: parent; spacing: 1
                            Text { font.family: plane.fontFamily; anchors.horizontalCenter: parent.horizontalCenter
                                   text: modelData[1]; font.pixelSize: 16
                                   color: hit ? (isWin ? "#14161a" : "#ffffff") : theme.text }
                            Text { font.family: plane.fontFamily; anchors.horizontalCenter: parent.horizontalCenter
                                   font.pixelSize: 15; font.weight: Font.Bold
                                   text: car.carNorm === 0 ? "--"
                                       : hit ? (modelData[2] === 2 ? plane.tr("Warning", "异常") : plane.tr("Open", "未关"))
                                             : plane.tr("OK", "正常")
                                   color: car.carNorm === 0 ? theme.text2
                                        : hit ? (isWin ? "#14161a" : "#ffffff") : theme.good }
                        }
                    }
                }
            }
        }

        // summary + calibration bar (SensusLink stage bottom bar)
        Item {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 58
            Text {
                font.family: plane.fontFamily
                anchors { left: parent.left; leftMargin: 22; right: calibBtn.left; rightMargin: 12
                          verticalCenter: parent.verticalCenter }
                elide: Text.ElideRight
                text: car.calibHint ? plane.tr("✓ All-shut baseline saved", "✓ 已锁存 14 路全关基准")
                                    : car.alertDetailText()
                color: car.calibHint ? theme.good : car.carPartMask !== 0 ? car.cWarn : theme.text2
                font.pixelSize: 20
            }
            Rectangle {
                id: calibBtn
                anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                width: 210; height: 48; radius: 24
                color: car.calibHint ? theme.good : calibPress.pressed ? theme.mainDown : theme.main
                Text { font.family: plane.fontFamily; anchors.centerIn: parent
                       text: car.calibHint ? plane.tr("✓ Baseline saved", "✓ 基准已更新")
                             : car.carNorm === 1 ? plane.tr("Recalibrate", "重新校准基准")
                                                 : plane.tr("Calibrate all-shut", "校准全关基准")
                       color: theme.mainText; font.pixelSize: 20 }
                MouseArea { id: calibPress; anchors.fill: parent; onClicked: car.doCalibrate() }
            }
        }
    }

    // ---- 2x2 telemetry cards (SensusLink: range / avg fuel / instant / avg speed) ----
    Grid {
        x: 24; y: 564; columns: 2; columnSpacing: 14; rowSpacing: 10
        Repeater {
            model: [[plane.tr("Range to empty · RANGE", "表显续航里程 · RANGE"),
                     car.carRange > 0 ? "" + car.carRange : "--", car.far || "km"],
                    [plane.tr("Average fuel · AVG FUEL", "行程平均油耗 · AVG FUEL"),
                     car.carAvgFuel || "--", car.fuelUnit],
                    [plane.tr("Fuel now · INSTANT", "实时瞬时油耗 · INSTANT"),
                     car.carNowFuel || "--", car.fuelUnit],
                    [plane.tr("Average speed · AVG SPEED", "行程平均车速 · AVG SPEED"),
                     car.carAvgSpeed || "--", car.speedUnit]]
            Rectangle {
                width: (700 - 14) / 2; height: 92; radius: 24; color: theme.card
                Column {
                    x: 22; anchors.verticalCenter: parent.verticalCenter; spacing: 3
                    Text { font.family: plane.fontFamily; text: modelData[0]
                           color: theme.text2; font.pixelSize: 18 }
                    Row {
                        spacing: 8
                        Text { font.family: plane.fontFamily; text: modelData[1]
                               color: theme.text; font.pixelSize: 40; font.weight: Font.Light }
                        Text { font.family: plane.fontFamily; y: 18; text: modelData[2]
                               color: theme.text2; font.pixelSize: 19 }
                    }
                }
            }
        }
    }
}
