// Volvo Connect S - a compact choice line for the CarPlay settings: name at the left,
// the choices as capsules at the right, so the driver-display page fits one screen.
import QtQuick 2.0

Item {
    id: choice
    property string name: ""
    property var options: []
    property int current: 0
    property bool last: false
    signal picked(int which)
    width: parent ? parent.width : 0; height: 70

    Text { font.family: plane.fontFamily; anchors.verticalCenter: parent.verticalCenter; width: 168
           text: choice.name; color: theme.text; font.pixelSize: 24; elide: Text.ElideRight
           opacity: choice.enabled ? 1 : .5 }
    Rectangle {
        x: 180; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 180; height: 52; radius: 26
        color: theme.card; opacity: choice.enabled ? 1 : .5
        Row {
            x: 4; y: 4
            Repeater {
                model: choice.options
                Item {
                    property bool chosen: choice.current === index
                    width: (choice.width - 188) / choice.options.length; height: 44
                    Rectangle { anchors.fill: parent; radius: 22; visible: parent.chosen; color: theme.main }
                    Rectangle { anchors.fill: parent; radius: 22; visible: press.pressed; color: theme.line }
                    Text { font.family: plane.fontFamily; anchors.centerIn: parent; text: modelData
                           color: parent.chosen ? theme.mainText : theme.text; font.pixelSize: 21 }
                    MouseArea { id: press; anchors.fill: parent; anchors.topMargin: -8; anchors.bottomMargin: -8
                                enabled: choice.enabled; onClicked: choice.picked(index) }
                }
            }
        }
    }
    Rectangle { y: parent.height; width: parent.width; height: 1; visible: !choice.last; color: theme.line; opacity: .6 }
}
