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

    Text { font.family: plane.fontFamily; id: number; objectName: "left"; x: 30; y: 104; visible: car.reach > 0; text: car.reach; color: theme.text; font.pixelSize: car.reach > 999 ? 118 : 148; font.weight: Font.Light }
    Text { font.family: plane.fontFamily;
        objectName: "leftUnit"
        x: 36; y: 290; width: 290; wrapMode: Text.WordWrap; color: theme.text2; font.pixelSize: 26
        text: car.reach ? (car.far === "mi" ? plane.tr("miles to empty", "英里续航") : plane.tr("km to empty", "公里续航")) : plane.tr("No word from the car yet", "尚未收到车辆信息")
    }
    Key { objectName: "allShut"; x: 30; y: 372; width: 290; visible: car.there && !car.known; label: plane.tr("Set as all shut", "设为全部关闭"); strong: true; onTapped: car.learn() }
    Panel {
        y: 500
        Stop { objectName: "doorStop"; aside: true; name: plane.tr("Doors and boot", "车门和后备箱"); reached: car.known; warn: car.doors.length > 0; detail: car.tell(0, 5, car.doors, plane.tr("All shut", "全部关闭"), plane.tr("Open: ", "打开：")) }
        Stop { objectName: "windowStop"; aside: true; name: plane.tr("Windows and roof", "车窗和天窗"); reached: car.known; warn: car.windows.length > 0; detail: car.tell(5, 5, car.windows, plane.tr("All shut", "全部关闭"), plane.tr("Open: ", "打开：")) }
        Stop { objectName: "tyreStop"; aside: true; name: plane.tr("Tyres", "轮胎"); reached: car.known; warn: car.tyres.length > 0; detail: car.tell(10, 4, car.tyres, plane.tr("No warning", "无警告"), plane.tr("Check: ", "检查：")) }
        Stop { objectName: "fuelStop"; aside: true; name: plane.tr("Fuel use now", "当前油耗"); detail: car.fuelNow || plane.tr("Not told", "未提供") }
        Stop { objectName: "tripStop"; aside: true; name: plane.tr("Average", "平均"); last: true; detail: car.fuel && car.speed ? car.fuel + " at " + car.speed : car.fuel || car.speed || plane.tr("Not told", "未提供") }
    }
}
