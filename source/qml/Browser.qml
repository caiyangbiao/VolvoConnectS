// Lysview - the browser's page: the address, the place for the web page, which view/screen.c draws, and the keys below. The web page
// itself is made by another program, Web.exe; view/shell.cpp passes the commands of view/web.h on to it.
import QtQuick 2.0

Item {
    id: web
    property int state_: 0                        // -2: the program has ended, -1: the page did not open, 0: off, 1: starting, 2: loading, 3: there
    property int progress: 0
    property bool typing: false                   // the web page waits for text
    property string url: ""
    property string title: ""
    signal command(int what, int value)
    signal leaveAsked()

    property string last: ""                      // the address opened last
    property bool editing: false                  // the address
    property string typed: ""
    property bool keys: editing || typing && !hidden
    property bool hidden: false                   // the keyboard was put away for this field
    onTypingChanged: hidden = false
    property int place: height - 100 - (keys ? board.height : 100)
    onPlaceChanged: if (visible && last !== "") command(18, place)

    /* words become a search, anything with a dot and no space an address */
    function address(s) {
        s = s.trim()
        if (s === "") return ""
        if (/^https?:\/\//i.test(s)) return s
        if (s.indexOf(" ") < 0 && /^[^\/]+\.[a-z]{2,}(:\d+)?(\/.*)?$/i.test(s)) return "https://" + s
        return "https://html.duckduckgo.com/html/?q=" + encodeURIComponent(s)
    }
    function open(s) {
        s = address(s)
        editing = false; typed = ""
        if (s === "") return
        last = s
        command(10, place)
        for (var i = 0; i < s.length; i++) command(11, s.charCodeAt(i))
        command(12, 0)
    }
    function close() { editing = false; typed = ""; if (last !== "") { last = ""; command(10, 0) } }

    Rectangle {
        id: line
        x: 16; y: 16; width: parent.width - 32 - 88; height: 72; radius: 36
        color: theme.card
        border.width: web.editing ? 3 : 0; border.color: theme.main
        Text { font.family: plane.fontFamily;
            objectName: "address"
            x: 28; width: parent.width - 48; anchors.verticalCenter: parent.verticalCenter
            elide: web.editing ? Text.ElideLeft : Text.ElideRight
            font.pixelSize: 27; color: web.editing && web.typed !== "" ? theme.text : theme.text2
            text: web.editing ? (web.typed !== "" ? web.typed : plane.tr("Search or address", "搜索或输入网址")) : web.title !== "" && web.last !== "" ? web.title : web.last !== "" ? (web.url || web.last) : plane.tr("Search or address", "搜索或输入网址")
        }
        MouseArea { objectName: "addressLine"; anchors.fill: parent; onClicked: { web.editing = !web.editing; web.typed = "" } }
    }
    Rectangle { x: 16 + 30; y: 91; height: 4; radius: 2; visible: web.state_ === 2; width: (line.width - 60) * Math.max(5, web.progress) / 100; color: theme.good }
    Round {
        objectName: "reload"
        x: parent.width - 88; y: 16; name: web.state_ === 2 ? plane.tr("Stop", "停止") : plane.tr("Reload", "刷新"); picture: web.state_ === 2 ? "stop" : "reload"
        enabled: web.last !== "" && web.state_ !== 1
        onTapped: if (web.state_ === -2) web.open(web.last); else web.command(17, web.state_ === 2 ? 3 : 2)
    }

    Item {                                        // the web page's place
        id: area
        y: 100; width: parent.width; height: web.place
        Rectangle { anchors.fill: parent; visible: web.last !== ""; color: theme.surface }
        Text { font.family: plane.fontFamily;
            objectName: "says"
            x: 60; width: parent.width - 120; anchors.centerIn: parent
            visible: web.last !== "" && web.state_ < 2
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: theme.text2; font.pixelSize: 28
            text: web.state_ === -2 ? plane.tr("The browser stopped. Tap the arrow at the top to open the page again.", "浏览器已停止。点顶部箭头重新打开页面。")
                : web.state_ === -1 ? plane.tr("This page did not open. Check that the car is online, then tap the arrow at the top.", "页面未打开。请检查车辆网络，再点顶部箭头。")
                : plane.tr("Starting the browser.", "正在启动浏览器。")
        }
        Column {
            x: 16; y: 8; spacing: 16; width: parent.width - 32
            visible: web.last === "" && !web.keys
            Text { font.family: plane.fontFamily; x: 20; width: parent.width - 40; text: plane.tr("It is the car's own web engine, from 2013. Simple pages work best, and it plays no video.", "这是车辆自带的 2013 年浏览器引擎，简单页面效果最好，不支持视频。"); color: theme.text2; font.pixelSize: 24; wrapMode: Text.WordWrap }
            Grid {
                columns: 2; spacing: 16
                Repeater {
                    model: [[plane.tr("Search", "搜索"), "duckduckgo.com", "search", "https://html.duckduckgo.com/html/"], [plane.tr("News", "新闻"), "apnews.com", "news", "https://apnews.com"],
                            [plane.tr("Wikipedia", "维基百科"), "wikipedia.org", "wiki", "https://en.m.wikipedia.org/wiki/Main_Page"]]
                    Tile { objectName: "site" + index; width: (web.width - 48) / 2; height: 132; name: modelData[0]; detail: modelData[1]; picture: modelData[2]; onTapped: web.open(modelData[3]) }
                }
            }
        }
        MouseArea {
            objectName: "finger"
            anchors.fill: parent
            enabled: web.last !== "" && web.state_ >= 2
            function at(m) { return Math.max(0, Math.min(747, Math.round(m.x))) * 65536 + Math.max(0, Math.min(web.place - 1, Math.round(m.y))) }
            onPressed: { web.hidden = false; web.command(13, at(mouse)) }
            onPositionChanged: web.command(14, at(mouse))
            onReleased: web.command(15, at(mouse))
        }
    }

    Row {
        objectName: "bar"
        x: 16; y: parent.height - 86; visible: !web.keys
        spacing: (parent.width - 32 - 6 * 72) / 5
        Round { objectName: "home"; name: plane.tr("Dashboard", "主页"); picture: "home"; onTapped: web.leaveAsked() }
        Round { objectName: "webBack"; name: plane.tr("Back", "返回"); picture: "back"; enabled: web.finger; onTapped: web.command(17, 0) }
        Round { objectName: "webForward"; name: plane.tr("Forward", "前进"); picture: "forward"; enabled: web.finger; onTapped: web.command(17, 1) }
        Round { objectName: "up"; name: plane.tr("Up", "上"); picture: "up"; enabled: web.finger; onTapped: web.command(17, 4) }
        Round { objectName: "down"; name: plane.tr("Down", "下"); picture: "down"; enabled: web.finger; onTapped: web.command(17, 5) }
        Round { objectName: "sites"; name: plane.tr("Sites", "站点"); picture: "sites"; enabled: web.last !== ""; onTapped: web.close() }
    }
    property bool finger: last !== "" && state_ !== 0 && state_ !== 1 && state_ !== -2

    Keyboard {
        id: board
        objectName: "board"
        y: parent.height - height; width: parent.width; visible: web.keys
        enter: web.editing ? plane.tr("Go", "前往") : plane.tr("Enter", "回车")
        onKey: {
            if (!web.editing) { web.command(16, code); if (code === 13) web.hidden = true }
            else if (code === 8) web.typed = web.typed.slice(0, -1)
            else if (code === 13) web.open(web.typed)
            else web.typed += String.fromCharCode(code)
        }
    }
}
