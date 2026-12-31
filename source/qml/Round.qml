// Lysview - a round button with a picture and no words; `name` says what it does. bare: without its disc.
import QtQuick 2.0

Rectangle {
    id: key
    property string name: ""
    property string picture: ""
    property bool bare: false
    signal tapped()
    width: 72; height: 72; radius: 36
    opacity: enabled ? 1 : 0.35
    color: press.pressed ? theme.line : bare ? "transparent" : theme.card
    Image { anchors.centerIn: parent; width: 42; height: 42; source: key.picture + theme.end }
    MouseArea { id: press; anchors.fill: parent; onClicked: key.tapped() }
}
