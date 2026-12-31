// Lysview - Android Auto's page: how the phone stands, and the settings. Its picture comes over this page (view/screen.c).
import QtQuick 2.0

Item {
    id: aa
    property int state_: 0                        // of its program: 0 off, 1 on, 2 it ends, -1 it has ended by itself
    property int stage: 0                         // 0 no phone, 1 to 5 the phone is asked, 6 it runs, 7 and 8 it is over
    property int bad: 0                           // 1: no decoder, 2: left alone, as the last start ended with it
    property int fps: 30
    property int size: 100
    property string head: ""
    property string detail: ""
    property string phone: ""
    property bool asked: false                    // its picture is waited for
    signal command(int what, int value)           // see main.qml
    signal showAsked()
    property bool on: state_ === 1

    property string line: state_ === 0 ? plane.tr("Off", "关") : state_ === 2 ? plane.tr("Turning off", "正在关闭") : state_ === -1 ? plane.tr("It has ended. Turn it on again.", "已结束，请重新开启。")
                        : bad === 1 ? plane.tr("Connected, but there is no picture", "已连接，但没有画面") : bad === 2 ? plane.tr("The picture is off, as the last start failed", "画面已关闭（上次启动失败）")
                        : stage === 6 ? (asked ? plane.tr("Asking the phone for its picture", "正在请求手机画面") : plane.tr("Connected", "已连接")) : head === "" ? plane.tr("Starting", "启动中") : head
    property string note: !on ? plane.tr("For Android phones, by cable. Turn it on, then connect the phone. It is remembered for the next start of the car.", "安卓手机用数据线连接。先开启，再连接手机。下次启动车辆会记住。")
                        : bad ? plane.tr("The rest of Lysview works all the same. Tap Try the picture again to have it tried once more.", "其余功能照常。点“重试画面”再试一次。")
                        : stage === 6 ? plane.tr("Leave the picture with the car's home button.", "用车辆主页键退出画面。") : detail

    Panel {
        id: panel
        y: 110
        Stop {
            objectName: "aaStop"
            name: aa.stage === 6 && aa.phone !== "" ? aa.phone : "Android Auto"; detail: aa.line
            reached: aa.stage === 6 && !aa.bad; warn: aa.on && aa.bad > 0 || aa.state_ === -1
            action: aa.state_ === 2 ? "" : aa.on ? plane.tr("Turn off", "关闭") : plane.tr("Turn on", "开启"); onTapped: aa.command(30, aa.on ? 0 : 1)
        }
        Stop {
            objectName: "aaSize"
            visible: aa.on; height: visible ? 92 : 0
            name: plane.tr("Text and buttons", "文字和按钮"); detail: aa.size + plane.tr(" %. From the next connection on.", " %。下次连接起生效。")
            action: plane.tr("Change", "更改"); onTapped: aa.command(34, aa.size >= 140 ? 80 : Math.floor(aa.size / 10) * 10 + 10)
        }
        Stop {
            objectName: "aaFps"
            visible: aa.on; height: visible ? 92 : 0
            name: plane.tr("Pictures per second", "帧率"); detail: aa.fps + plane.tr(". From the next connection on.", "。下次连接起生效。"); last: true
            action: plane.tr("Change", "更改"); onTapped: aa.command(33, aa.fps === 60 ? 30 : 60)
        }
    }
    Text { font.family: plane.fontFamily;
        objectName: "aaNote"
        x: 40; y: panel.y + panel.height + 24; width: parent.width - 80
        text: aa.note; textFormat: Text.PlainText; color: theme.text2; font.pixelSize: 24; wrapMode: Text.WordWrap
    }
    Key {
        objectName: "aaKey"
        x: 24; width: parent.width - 48; anchors.bottom: parent.bottom; anchors.bottomMargin: 24
        visible: aa.on && !aa.asked; strong: aa.stage === 6
        label: aa.bad ? plane.tr("Try the picture again", "重试画面") : aa.stage === 6 ? plane.tr("Show Android Auto", "显示 Android Auto") : plane.tr("Try again", "重试")
        onTapped: if (aa.bad) aa.command(36, 1); else if (aa.stage === 6) aa.showAsked(); else aa.command(32, 1)
    }
}
