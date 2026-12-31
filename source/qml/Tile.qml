// Lysview - a tile with a picture, a name and a line below it.
import QtQuick 2.0

Rectangle {
    id: tile
    property string name: ""
    property string detail: ""
    property string picture: ""
    signal tapped()
    radius: 34
    color: press.pressed ? theme.line : theme.card
    Image { x: 28; anchors.verticalCenter: parent.verticalCenter; width: 48; height: 48; source: tile.picture + theme.end }
    Text { font.family: plane.fontFamily; id: title; x: 100; y: (parent.height - height - detail.height - 2) / 2; width: parent.width - x - 16; text: tile.name; color: theme.text; font.pixelSize: 28; elide: Text.ElideRight }
    Text { font.family: plane.fontFamily; id: detail; x: 100; y: title.y + title.height + 2; width: parent.width - x - 16; text: tile.detail; color: theme.text2; font.pixelSize: 22; elide: Text.ElideRight }
    MouseArea { id: press; anchors.fill: parent; onClicked: tile.tapped() }
}
