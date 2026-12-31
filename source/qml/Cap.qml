// Lysview - one key of the keyboard.
import QtQuick 2.0

Rectangle {
    id: cap
    property string label: ""
    property bool strong: false
    property bool lit: false
    property bool repeats: false                  // as long as it is held
    signal tapped()
    height: 62; radius: 12
    color: strong ? (press.pressed ? theme.mainDown : theme.main) : press.pressed || lit ? theme.line : theme.card
    Text { font.family: plane.fontFamily; anchors.centerIn: parent; text: cap.label; color: cap.strong ? theme.mainText : theme.text; font.pixelSize: cap.label.length > 1 ? 24 : 30 }
    MouseArea { id: press; anchors.fill: parent; onPressed: cap.tapped() }
    Timer { interval: 150; repeat: true; running: cap.repeats && press.pressed && wait.done; onTriggered: cap.tapped() }
    Timer { id: wait; property bool done: false; interval: 500; running: cap.repeats && press.pressed; onRunningChanged: if (running) done = false; onTriggered: done = true }
}
