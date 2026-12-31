// Lysview - one line of a Panel that is on or off. A tap anywhere on it changes that.
import QtQuick 2.0

Item {
    id: toggle
    property string name: ""
    property string detail: ""
    property bool on: false
    property bool reached: false                  // it is not only on: it works
    property bool last: false
    signal tapped()
    width: parent ? parent.width : 0; height: 92

    Text { font.family: plane.fontFamily; y: 14; width: parent.width - 110; text: toggle.name; color: theme.text; font.pixelSize: 26; elide: Text.ElideRight }
    Text { font.family: plane.fontFamily; y: 49; width: parent.width - 110; text: toggle.detail; color: theme.text2; font.pixelSize: 23; elide: Text.ElideRight }
    Rectangle {
        x: parent.width - width; anchors.verticalCenter: parent.verticalCenter; width: 84; height: 48; radius: 24
        color: toggle.on ? theme.good : theme.line
        Rectangle { x: toggle.on ? 40 : 4; y: 4; width: 40; height: 40; radius: 20; color: toggle.on ? theme.surface : theme.text2; Behavior on x { NumberAnimation { duration: 120 } } }
    }
    MouseArea { objectName: toggle.objectName + "Key"; anchors.fill: parent; onClicked: toggle.tapped() }
    Rectangle { y: parent.height; width: parent.width; height: 1; visible: !toggle.last; color: theme.line; opacity: .6 }
}
