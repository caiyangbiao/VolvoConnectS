// Volvo Connect S - one sound gain line: 50% to 150% in steps of 10%, tap or drag.
import QtQuick 2.0

Item {
    id: gain
    property string name: ""
    property int step: 5                        // 0: 50%, 5: 100%, 10: 150%
    property bool last: false
    signal picked(int step)
    width: parent ? parent.width : 0; height: 92

    Text { font.family: plane.fontFamily; y: 8; text: gain.name; color: theme.text; font.pixelSize: 24 }
    Text { font.family: plane.fontFamily; anchors.right: parent.right; y: 8
           text: (50 + gain.step * 10) + "%"; color: theme.text2; font.pixelSize: 24 }
    Rectangle {
        id: track
        y: 52; width: parent.width; height: 14; radius: 7; color: theme.line
        Rectangle { width: parent.width * gain.step / 10; height: parent.height; radius: 7; color: theme.good }
        Rectangle {
            x: parent.width * gain.step / 10 - 22; anchors.verticalCenter: parent.verticalCenter
            width: 44; height: 44; radius: 22; color: theme.text
            Behavior on x { NumberAnimation { duration: 100 } }
        }
        MouseArea {
            anchors.fill: parent; anchors.topMargin: -18; anchors.bottomMargin: -18
            function at(mx) { gain.picked(Math.max(0, Math.min(10, Math.round(mx / track.width * 10)))) }
            onPressed: at(mouse.x)
            onPositionChanged: if (pressed) at(mouse.x)
        }
    }
    Rectangle { y: parent.height; width: parent.width; height: 1; visible: !gain.last; color: theme.line; opacity: .6 }
}
