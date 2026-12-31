// Lysview - one line of a Panel: a name and how it stands, below it or, `aside`, at the right. A dot is green when it is as it should be, amber
// when it is to be looked at. `action` puts a button at the right.
import QtQuick 2.0

Item {
    id: stop
    property string name: ""
    property string detail: ""
    property bool reached: false
    property bool warn: false
    property bool aside: false
    property bool last: false
    property string action: ""
    signal tapped()
    width: parent ? parent.width : 0; height: aside ? 64 : 92

    Text { font.family: plane.fontFamily; id: title; y: stop.aside ? (parent.height - height) / 2 : (parent.height - 64) / 2; width: stop.aside ? implicitWidth : words.width; text: stop.name; color: theme.text; font.pixelSize: 26; elide: Text.ElideRight }
    Text { font.family: plane.fontFamily;
        id: words
        y: stop.aside ? (parent.height - height) / 2 : (parent.height - 64) / 2 + 35
        x: stop.aside ? parent.width - width : 0
        width: stop.aside ? Math.min(implicitWidth, parent.width - title.width - 50) : parent.width - (stop.action ? 170 : 40)
        text: stop.detail; color: theme.text2; font.pixelSize: 23; elide: Text.ElideRight
    }
    Rectangle {
        width: 10; height: 10; radius: 5; visible: stop.reached || stop.warn; color: stop.warn ? theme.warn : theme.good
        x: stop.aside ? words.x - 24 : parent.width - 14 - (stop.action ? 160 : 0); y: (parent.height - height) / 2
    }
    Rectangle {
        visible: stop.action !== ""; width: 140; height: 60; radius: 30; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        color: press.pressed ? theme.line : theme.card
        Text { font.family: plane.fontFamily; anchors.centerIn: parent; text: stop.action; color: theme.text; font.pixelSize: 23 }
        MouseArea { id: press; objectName: stop.objectName + "Key"; anchors.fill: parent; anchors.margins: -10; enabled: stop.action !== ""; onClicked: stop.tapped() }
    }
    Rectangle { y: parent.height; width: parent.width; height: 1; visible: !stop.last; color: theme.line; opacity: .6 }
}
