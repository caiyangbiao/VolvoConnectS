// Fuel: real per-station prices from WEX Connect's guest backend, for the chosen grade,
// sorted by price (low to high) or by distance, within the chosen radius in miles.
// State average only as a fallback if WEX does not answer.
import QtQuick 2.0

Item {
    id: page
    signal placeAsked()

    Text { font.family: plane.fontFamily;
        objectName: "fuelAvg"
        x: 24; width: parent.width - 48; y: 100; visible: online.cheapest > 0 || online.avg > 0
        horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: theme.text; font.pixelSize: 30
        text: online.cheapest > 0 ? plane.tr("Cheapest ", "") + online.fuelNames[online.fuel] + plane.tr(" within ", " ") + online.radius + plane.tr(" mi: $", " 英里内最低：$") + online.cheapest.toFixed(2) + "/gal"
              : (online.stateCode ? online.stateCode + plane.tr(" average ", " 平均") : plane.tr("State average ", "州平均")) + online.fuelNames[online.fuel] + ": $" + online.avg.toFixed(2) + "/gal"
    }
    Row {
        x: 24; y: 148; spacing: 12; visible: online.placed
        Repeater {
            model: online.fuels
            Key { objectName: "grade" + index; width: (page.width - 84) / 4; height: 62; label: online.fuelNames[modelData]
                  opacity: modelData === online.fuel ? 1 : 0.45; strong: modelData === online.fuel
                  onTapped: online.setFuel(modelData) }
        }
    }
    Row {
        x: 24; y: 220; spacing: 10; visible: online.placed
        Key { objectName: "fuelSort"; width: 230; height: 62
              label: online.sortBy === "distance" ? plane.tr("Sort: Distance", "排序：距离") : plane.tr("Sort: Price", "排序：价格")
              onTapped: online.setSort(online.sortBy === "distance" ? "price" : "distance") }
        Repeater {
            model: [3, 5, 10, 15]
            Key { objectName: "radius" + index; width: (page.width - 48 - 230 - 40) / 4; height: 62; label: modelData + plane.tr(" mi", " 英里")
                  opacity: modelData === online.radius ? 1 : 0.45; strong: modelData === online.radius
                  onTapped: online.setRadius(modelData) }
        }
    }
    Text { font.family: plane.fontFamily;
        objectName: "fuelSays"
        x: 60; width: parent.width - 120; y: 360; visible: !online.near.length
        horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: theme.text2; font.pixelSize: 28
        text: !online.placed ? plane.tr("Choose your town once. After that the stations are those near the car, if the car tells where it is.", "先选一次城市。之后会显示车辆附近的加油站（如果车辆提供位置）。")
            : online.loading ? plane.tr("Getting the stations", "正在获取加油站") : online.heard ? plane.tr("No stations came back within ", "") + online.radius + plane.tr(" mi. Try a wider radius, or check that the car is online.", " 英里内没有加油站。请扩大半径，或检查车辆网络。") : ""
    }
    Panel {
        y: 294; visible: online.near.length > 0
        Repeater {
            model: online.near.slice(0, 5)
            Item {
                objectName: "station" + index
                width: parent.width; height: 84
                Text { font.family: plane.fontFamily; x: 0; y: 11; width: 520; elide: Text.ElideRight; text: modelData[0]; color: theme.text; font.pixelSize: 27 }
                Text { font.family: plane.fontFamily; x: 0; y: 47; width: 520; elide: Text.ElideRight; textFormat: Text.PlainText; text: modelData[1]; color: theme.text2; font.pixelSize: 21 }
                Text { font.family: plane.fontFamily; anchors.right: parent.right; y: 6; text: modelData[3] > 0 ? "$" + modelData[3].toFixed(2) : ""; color: theme.text; font.pixelSize: 32 }
                Text { font.family: plane.fontFamily; anchors.right: parent.right; y: 48; text: modelData[2].toFixed(1) + plane.tr(" mi", " 英里"); color: theme.text2; font.pixelSize: 22 }
                Rectangle { y: parent.height; width: parent.width; height: 1; visible: index < Math.min(online.near.length, 5) - 1; color: theme.line; opacity: .6 }
            }
        }
    }
    Place { credit: online.cheapest > 0 ? plane.tr("Prices: WEX Connect", "价格来源：WEX Connect") : "Stations: GasStationAtlas.com · Average: EnerStats (EIA)"; onChangeAsked: page.placeAsked() }
}
