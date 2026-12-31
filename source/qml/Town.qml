// Lysview - where the town is chosen that Weather and Fuel are for.
import QtQuick 2.0

Item {
    id: page
    property string typed: ""
    property var found: []
    property string says: plane.tr("Type your town, then tap Find.", "输入城市，然后点查找。")
    signal done()
    onVisibleChanged: if (visible) { typed = ""; found = []; says = plane.tr("Type your town, then tap Find.", "输入城市，然后点查找。") }

    function find() {
        var name = typed.trim()
        if (name.length < 2) return
        found = []; says = plane.tr("Looking for ", "正在查找 ") + name
        online.fetch(2, "/v1/search?name=" + encodeURIComponent(name) + "&countryCode=US&count=4&language=en&format=json", function(o) {
            found = o && o.results || []
            says = !o ? plane.tr("No answer. Check that the car is online.", "无响应。请检查车辆网络。") : found.length ? "" : plane.tr("No town with that name was found.", "未找到该城市。")
        })
    }
    Rectangle {
        x: 24; y: 104; width: parent.width - 48; height: 72; radius: 36; color: theme.card; border.width: 3; border.color: theme.main
        Text { font.family: plane.fontFamily; objectName: "townTyped"; x: 28; width: parent.width - 56; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideLeft; font.pixelSize: 27; color: page.typed ? theme.text : theme.text2; text: page.typed || plane.tr("Town", "城市") }
    }
    Text { font.family: plane.fontFamily; objectName: "townSays"; x: 52; y: 200; width: parent.width - 104; visible: text !== ""; wrapMode: Text.WordWrap; text: page.says; color: theme.text2; font.pixelSize: 25 }
    Panel {
        y: 192; visible: page.found.length > 0
        Repeater {
            model: page.found
            Rectangle {
                objectName: "town" + index
                width: parent.width; height: 66; radius: 20; color: townPress.pressed ? theme.line : "transparent"
                Text { font.family: plane.fontFamily; x: 8; width: 270; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: modelData.name; color: theme.text; font.pixelSize: 27 }
                Text { font.family: plane.fontFamily; x: 290; width: parent.width - 298; elide: Text.ElideRight; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: modelData.admin1 || ""; color: theme.text2; font.pixelSize: 22 }
                MouseArea { id: townPress; anchors.fill: parent; onClicked: { online.choose(modelData); page.done() } }
            }
        }
    }
    Keyboard {
        objectName: "townBoard"
        width: parent.width; anchors.bottom: parent.bottom; enter: plane.tr("Find", "查找")
        onKey: if (code === 13) page.find(); else if (code === 8) page.typed = page.typed.slice(0, -1); else if (page.typed.length < 40) page.typed += String.fromCharCode(code)
    }
}
