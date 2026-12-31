// Lysview - the weather: now, the next hours, the next days.
import QtQuick 2.0

Item {
    id: page
    signal placeAsked()
    property var now: online.weather ? online.weather.current : null

    Text { font.family: plane.fontFamily;
        objectName: "weatherSays"
        x: 60; width: parent.width - 120; y: 300; visible: !page.now
        horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: theme.text2; font.pixelSize: 28
        text: !online.placed ? plane.tr("Choose your town once. After that the weather follows the car, if the car tells where it is.", "先选一次城市。之后天气会跟随车辆位置（如果车辆提供位置）。")
            : online.failed ? plane.tr("The weather did not come. Check that the car is online. It is tried again by itself.", "天气未获取。请检查车辆网络，会自动重试。") : plane.tr("Getting the weather", "正在获取天气")
    }
    Item {
        anchors.fill: parent; visible: page.now !== null
        Image { x: 54; y: 118; width: 128; height: 128; source: online.sky[0] + "-big" + theme.end }
        Text { font.family: plane.fontFamily; objectName: "degrees"; x: 214; y: 98; text: online.degrees; color: theme.text; font.pixelSize: 130; font.weight: Font.Light }
        Text { font.family: plane.fontFamily; objectName: "sky"; x: 440; y: 128; width: 280; text: online.sky[1]; color: theme.text; font.pixelSize: 34; elide: Text.ElideRight }
        Text { font.family: plane.fontFamily; objectName: "feels"; x: 440; y: 180; color: theme.text2; font.pixelSize: 24; text: page.now ? plane.tr("Feels like ", "体感 ") + Math.round(page.now.apparent_temperature) + "°" : "" }
        Text { font.family: plane.fontFamily; x: 440; y: 214; color: theme.text2; font.pixelSize: 24; text: page.now ? plane.tr("Wind ", "风速 ") + Math.round(page.now.wind_speed_10m) + " mph" : "" }
        Rectangle {
            x: 24; y: 276; width: parent.width - 48; height: 196; radius: 34; color: theme.card
            Repeater {
                model: online.hours
                Item {
                    objectName: "hour" + index
                    x: 14 + index * 96; width: 96; height: parent.height
                    Text { font.family: plane.fontFamily; anchors.horizontalCenter: parent.horizontalCenter; y: 20; text: modelData[0]; color: theme.text2; font.pixelSize: 22 }
                    Image { anchors.horizontalCenter: parent.horizontalCenter; y: 54; width: 48; height: 48; source: modelData[1] + theme.end }
                    Text { font.family: plane.fontFamily; anchors.horizontalCenter: parent.horizontalCenter; y: 110; text: modelData[2]; color: theme.text; font.pixelSize: 28 }
                    Text { font.family: plane.fontFamily; anchors.horizontalCenter: parent.horizontalCenter; y: 152; text: modelData[3]; color: theme.text2; font.pixelSize: 20 }
                }
            }
        }
        Panel {
            y: 490
            Repeater {
                model: online.days
                Item {
                    objectName: "day" + index
                    width: parent.width; height: 68
                    Text { font.family: plane.fontFamily; x: 0; anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; color: theme.text; font.pixelSize: 26 }
                    Image { x: 168; anchors.verticalCenter: parent.verticalCenter; width: 42; height: 42; source: modelData[1][0] + theme.end }
                    Text { font.family: plane.fontFamily; x: 228; anchors.verticalCenter: parent.verticalCenter; text: modelData[1][1]; color: theme.text2; font.pixelSize: 23 }
                    Text { font.family: plane.fontFamily; x: 408; anchors.verticalCenter: parent.verticalCenter; text: modelData[2]; color: theme.text2; font.pixelSize: 23 }
                    Text { font.family: plane.fontFamily; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: modelData[3]; color: theme.text; font.pixelSize: 26 }
                    Rectangle { y: parent.height; width: parent.width; height: 1; visible: index < 2; color: theme.line; opacity: .6 }
                }
            }
        }
    }
    Place { credit: plane.tr("Weather by Open-Meteo.com", "天气数据：Open-Meteo.com"); onChangeAsked: page.placeAsked() }
}
