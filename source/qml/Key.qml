// Lysview - a button; strong: the one to press next.
import QtQuick 2.0

Rectangle {
    id: key
    property string label: ""
    property bool strong: false
    property int fontSize: 29
    signal tapped()
    height: 92; radius: 34
    opacity: enabled ? 1 : 0.4
    color: strong ? (press.pressed ? theme.mainDown : theme.main) : (press.pressed ? theme.line : theme.card)
    Text { font.family: plane.fontFamily; anchors.centerIn: parent; text: key.label; color: key.strong ? theme.mainText : theme.text; font.pixelSize: key.fontSize }
    MouseArea { id: press; anchors.fill: parent; onClicked: key.tapped() }
}
