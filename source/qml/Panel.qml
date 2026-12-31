// Lysview - a list on one card; its lines are Stops.
import QtQuick 2.0

Rectangle {
    default property alias lines: column.children
    x: 24; width: parent.width - 48; height: column.height + 12; radius: 34
    color: theme.card
    Column { id: column; x: 30; y: 6; width: parent.width - 60 }
}
