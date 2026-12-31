// Lysview - one line of a Panel where one of a few is chosen: a name and, below it, all that can be chosen, side by side.
import QtQuick 2.0

Item {
    id: choice
    property string name: ""
    property string detail: ""                    // at the right of the name, if there is something to say
    property var options: []
    property int current: 0
    property bool last: false
    signal picked(int which)
    width: parent ? parent.width : 0; height: 126

    Text { font.family: plane.fontFamily; id: title; y: 11; text: choice.name; color: theme.text; font.pixelSize: 26; opacity: choice.enabled ? 1 : .5 }
    Text { font.family: plane.fontFamily; y: 14; x: title.width + 24; width: parent.width - x; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight; text: choice.detail; color: theme.text2; font.pixelSize: 21; opacity: choice.enabled ? 1 : .5 }
    Rectangle {
        y: 50; width: parent.width; height: 62; radius: 31; color: theme.card; opacity: choice.enabled ? 1 : .5
        Row {
            x: 4; y: 4
            Repeater {
                model: choice.options
                Item {                                  // no Rectangle with properties of its own and a colour that is chosen: see carTile in main.qml
                    objectName: choice.objectName + index
                    property string label: modelData
                    property bool chosen: choice.current === index
                    width: (choice.width - 8) / choice.options.length; height: 54
                    Rectangle { anchors.fill: parent; radius: 27; visible: parent.chosen; color: theme.main }
                    Rectangle { anchors.fill: parent; radius: 27; visible: press.pressed; color: theme.line }
                    Text { font.family: plane.fontFamily; anchors.centerIn: parent; text: modelData; color: parent.chosen ? theme.mainText : theme.text; font.pixelSize: 23 }
                    MouseArea { id: press; anchors.fill: parent; anchors.topMargin: -8; anchors.bottomMargin: -8; onClicked: choice.picked(index) }
                }
            }
        }
    }
    Rectangle { y: parent.height; width: parent.width; height: 1; visible: !choice.last; color: theme.line; opacity: .6 }
}
