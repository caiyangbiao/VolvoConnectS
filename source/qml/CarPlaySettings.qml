// CarPlay 模块 settings, complete replacement of Lysview's own CarPlay settings:
// four capsule tabs 通用/仪表显示/声音/测试与诊断 (General / Driver display / Sound / Test &
// diagnostics), in the Lysview style of the shell. Receiver: Chengdu
// SensusCarPlay 1.0.31-beta binaries (csco11094995/SensusPlay, GPL-3.0,
// klusekP lineage after LIVI by Lasse Heitgres) driven by klusek/adapter.cpp;
// every control below is wired to a shell command (view/shell.cpp) and a real
// adapter/receiver function - no dead toggles. The Chengdu core has no CarPlay
// theme, no driver-display on/off, and no compass/speed-limit/display-scale
// choices, so none are offered. Sound gains stay (mixed on the host side).
// Known gap: turning the car volume knob during
// a navigation prompt does not adjust nav volume separately (no volume callback in
// the receiver); the gains on the Sound tab are the independent control, and the
// Sound tab says so in the UI.
import QtQuick 2.0

Item {
    id: cp
    property int sure: 0                        // clear data asked once
    function blueGuide() {
        if (plane.blue === 4) return plane.tr("Stop the receiver first, then start the test.", "请先停止接收，再开始测试。")
        if (plane.blue === 3) return plane.tr("The Bluetooth program did not start.", "蓝牙程序未能启动。")
        if (plane.blue !== 1) return plane.blue === 2 ? plane.tr("Test ended. Save the report to USB.", "测试结束，可保存报告到 U 盘。")
                                                      : plane.tr("Unplug the iPhone first, then start.", "请先拔下 iPhone 数据线，再开始。")
        if (plane.live === 2) return plane.tr("Wireless CarPlay is connected.", "无线 CarPlay 已连接。")
        var steps = [plane.tr("Starting…", "正在启动…"),
                     plane.tr("Waiting for the iPhone over Bluetooth…", "等待 iPhone 蓝牙连接…"),
                     plane.tr("Bluetooth channel open…", "蓝牙通道已打开…"),
                     plane.tr("iPhone answered. Unlock it and allow CarPlay.", "iPhone 已响应，请解锁并允许 CarPlay。"),
                     plane.tr("iPhone known, pairing…", "已识别 iPhone，正在配对…"),
                     plane.tr("Paired. Preparing the car hotspot…", "已配对，正在准备车载热点…"),
                     plane.tr("iPhone asked for Wi-Fi…", "iPhone 正在请求 Wi-Fi…"),
                     plane.tr("Hotspot told to the iPhone, waiting…", "已告知热点，等待 iPhone 接入…"),
                     plane.tr("iPhone is joining the receiver…", "iPhone 正在接入接收器…")]
        return steps[Math.max(0, Math.min(8, plane.blueStep - 1))] +
               (plane.hotspot ? plane.tr(" Hotspot on.", " 热点已开。") : "")
    }

    Row {                                       // the four tabs: widths fitted to
        x: 24; spacing: 8                       // their labels (EN longest), the
        Repeater {                              // row spans the same 24..724
            model: [[plane.tr("General", "通用"), 148], [plane.tr("Driver display", "仪表显示"), 192],
                    [plane.tr("Sound", "声音"), 128], [plane.tr("Test & diagnostics", "测试与诊断"), 208]]
            Item {
                objectName: "cpTab" + index
                width: modelData[1]; height: 56
                Rectangle { anchors.fill: parent; radius: 28; visible: plane.carplayPage !== index; color: theme.card }
                Rectangle { anchors.fill: parent; radius: 28; visible: plane.carplayPage === index; color: theme.main }
                Rectangle { anchors.fill: parent; radius: 28; visible: tabPress.pressed; color: theme.line }
                Text { font.family: plane.fontFamily; anchors.centerIn: parent; text: modelData[0]
                       width: parent.width - 20; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                       color: plane.carplayPage === index ? theme.mainText : theme.text; font.pixelSize: 22 }
                MouseArea { id: tabPress; anchors.fill: parent; anchors.margins: -4
                            onClicked: { plane.carplayPage = index; cp.sure = 0 } }
            }
        }
    }

    Panel {                                     // 通用
        y: 68; visible: plane.carplayPage === 0
        CpToggle { name: plane.tr("Start with the car", "随车启动")
                   detail: plane.autoFailed === 2 ? plane.tr("Turned itself off after failed starts", "多次启动失败，已自动关闭")
                         : plane.autoFailed === 1 ? plane.tr("Could not be changed, try again", "未能更改，请重试")
                         : plane.tr("Receiver listens from car start", "车辆启动后接收器自动待命")
                   on: plane.autoStart > 0; onTapped: plane.command(23, on ? 0 : 1) }
        CpToggle { name: plane.tr("Open CarPlay on connect", "接入自动打开")
                   detail: plane.tr("When the iPhone connects", "iPhone 接入时自动进入 CarPlay")
                   on: plane.autoOpen > 0; onTapped: plane.command(24, on ? 0 : 1) }
        CpToggle { name: plane.tr("USB first, auto wireless", "有线优先，自动无线")
                   detail: plane.tr("Off by default: wireless may show no picture", "警告：无线时画面可能不显示")
                   on: plane.autoWireless > 0; onTapped: plane.command(38, on ? 0 : 1) }
        CpToggle { name: plane.tr("Live tile (half screen)", "半屏实时 CarPlay")
                   detail: plane.tr("Live picture in the home tile; next receiver start", "主页半屏实时画面；下次启动接收器生效")
                   on: plane.tileVideo > 0; onTapped: plane.command(25, on ? 0 : 1) }
        CpToggle { name: plane.tr("Two-finger zoom", "双指缩放")
                   detail: plane.tr("Unplug iPhone first", "请先拔下 iPhone")
                   on: plane.pinch > 0; onTapped: plane.command(6, on ? 1 : 2) }
        Item {
            width: parent.width; height: 70
            Text { font.family: plane.fontFamily; y: 8; width: parent.width - 260
                   text: plane.tr("Touch calibration (up/down)", "手指位置校准")
                   color: theme.text; font.pixelSize: 24; elide: Text.ElideRight }
            Text { font.family: plane.fontFamily; y: 40; width: parent.width - 260
                   text: plane.tr("If taps land above/below the picture", "画面与手指对不上时用")
                   color: theme.text2; font.pixelSize: 20; elide: Text.ElideRight }
            Text { font.family: plane.fontFamily; anchors.right: parent.right; anchors.rightMargin: 168; width: 120
                   horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter
                   color: theme.text2; font.pixelSize: 22
                   text: (plane.touchDy > 0 ? "+" : "") + plane.touchDy }
            Repeater {
                model: 2
                Rectangle {
                    x: parent.width - 152 + index * 80; anchors.verticalCenter: parent.verticalCenter
                    width: 56; height: 56; radius: 28
                    color: calPress.pressed ? theme.line : theme.card
                    opacity: (index ? plane.touchDy < 240 : plane.touchDy > -240) ? 1 : 0.4
                    Text { font.family: plane.fontFamily; anchors.centerIn: parent; text: index ? "+" : "−"
                           color: theme.text; font.pixelSize: 34 }
                    MouseArea { id: calPress; anchors.fill: parent; anchors.margins: -8
                                enabled: index ? plane.touchDy < 240 : plane.touchDy > -240
                                onClicked: plane.command(46, plane.touchDy + (index ? 8 : -8)) }
                }
            }
        }
    }
    Text { font.family: plane.fontFamily; x: 40; y: 68 + 432 + 22; width: parent.width - 80
           visible: plane.carplayPage === 0; wrapMode: Text.WordWrap
           color: theme.text2; font.pixelSize: 21; lineHeight: 1.3
           text: plane.tr("Wireless is off by default: it can leave CarPlay with no picture, so it only runs if you turn it on above. The cable always works either way. Start with the car: after two starts where the app did not open it turns itself off. Rescue: a USB stick with a file named SensusCarPlay-off turns it off. The Chengdu core always shows the driver-display map and has no CarPlay theme setting.",
                          "无线已关闭：无线时画面可能不显示，自己在上面打开后会用无线；有线连接一直可用。随车启动：连续两次应用未能打开会自动关闭。救援：U 盘放入名为 SensusCarPlay-off 的文件即可关闭。此内核一直显示仪表地图，也没有 CarPlay 主题设置。") }

    Panel {                                     // 仪表显示
        y: 68; visible: plane.carplayPage === 1
        CpChoice { height: 62; name: plane.tr("Shows", "转向内容")
                   options: [plane.tr("Map + turns", "地图+转向"), plane.tr("Map only", "仅地图"), plane.tr("Turns only", "仅转向")]
                   current: plane.dimView; onPicked: plane.command(19, 0 * 16 + which) }
        CpChoice { height: 62; name: plane.tr("Turn position", "转向位置"); enabled: plane.dimView === 0
                   options: [plane.tr("Auto", "自动"), plane.tr("Left", "左侧"), plane.tr("Right", "右侧"), plane.tr("Top", "顶部")]
                   current: plane.dimSide; onPicked: plane.command(19, 1 * 16 + which) }
        CpChoice { height: 62; name: plane.tr("Resolution", "分辨率")
                   options: ["640 × 480", "720 × 540", "800 × 600"]
                   current: plane.dimSize; onPicked: plane.command(19, 3 * 16 + which) }
        Item {
            width: parent.width; height: 62
            Text { font.family: plane.fontFamily; anchors.verticalCenter: parent.verticalCenter
                   text: plane.tr("Map zoom", "地图缩放"); color: theme.text; font.pixelSize: 24 }
            Text { font.family: plane.fontFamily; anchors.right: parent.right; anchors.rightMargin: 168; width: 220
                   horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter
                   color: theme.text2; font.pixelSize: 22
                   text: plane.dimZoom === 5 ? plane.tr("Standard", "标准")
                       : plane.dimZoom < 5 ? plane.tr((5 - plane.dimZoom) + " further away", "远 " + (5 - plane.dimZoom))
                       : plane.tr((plane.dimZoom - 5) + " closer", "近 " + (plane.dimZoom - 5)) }
            Repeater {
                model: 2
                Rectangle {
                    x: parent.width - 152 + index * 80; anchors.verticalCenter: parent.verticalCenter
                    width: 56; height: 56; radius: 28
                    color: zoomPress.pressed ? theme.line : theme.card
                    opacity: (index ? plane.dimZoom < 10 : plane.dimZoom > 0) ? 1 : 0.4
                    Text { font.family: plane.fontFamily; anchors.centerIn: parent; text: index ? "+" : "−"
                           color: theme.text; font.pixelSize: 34 }
                    MouseArea { id: zoomPress; anchors.fill: parent; anchors.margins: -8
                                enabled: index ? plane.dimZoom < 10 : plane.dimZoom > 0
                                onClicked: plane.command(19, 4 * 16 + plane.dimZoom + (index ? 1 : -1)) }
                }
            }
            Rectangle { y: parent.height; width: parent.width; height: 1; color: theme.line; opacity: .6 }
        }
        CpToggle { height: 62; name: plane.tr("Arrival time", "到达时间")
                   detail: plane.tr("Arrival, remaining time and distance", "到达时间、剩余时间和距离")
                   on: plane.dimEta > 0; onTapped: plane.command(19, 2 * 16 + (on ? 0 : 1)) }
        CpChoice { height: 62; name: plane.tr("Music on display", "仪表音乐"); last: true
                   options: [plane.tr("On change", "切歌提示"), plane.tr("Always", "常驻显示"), plane.tr("Never", "关闭")]
                   current: plane.dimSong === 3 ? 2 : plane.dimSong
                   onPicked: plane.command(19, 5 * 16 + [0, 1, 3][which]) }
    }
    Text { font.family: plane.fontFamily; x: 40; y: 68 + 384 + 16; width: parent.width - 80
           visible: plane.carplayPage === 1; wrapMode: Text.WordWrap
           color: theme.text2; font.pixelSize: 21
           text: plane.tr("Counts from the next iPhone connection. Waze ignores the zoom; the effect varies by car and map app.",
                          "下次连接 iPhone 生效。Waze 不理会缩放；效果因车机和地图而异。") }

    Panel {                                     // 声音
        y: 68; visible: plane.carplayPage === 2
        CpToggle { name: plane.tr("Independent nav volume", "导航独立音量")
                   detail: plane.tr("Nav on its own channel; music ducks under it", "导航独立通道，播报时音乐自动降低")
                   on: plane.splitAudio > 0; onTapped: plane.command(26, 2 * 32 + (on ? 0 : 1)) }
        CpGain { name: plane.tr("Navigation gain", "导航播报增益"); step: plane.navGain
                 onPicked: plane.command(26, 1 * 32 + step) }
        CpGain { name: plane.tr("Media music gain", "媒体音乐增益"); step: plane.mediaGain
                 onPicked: plane.command(26, 0 * 32 + step) }
        CpToggle { name: plane.tr("Music: old output", "音乐原方式"); last: true
                   detail: plane.tr("Legacy sound output, as in Chengdu settings", "原来的声音输出方式")
                   on: plane.oldMusic > 0; onTapped: plane.command(39, on ? 0 : 1) }
    }
    Text { font.family: plane.fontFamily; x: 40; y: 68 + 336 + 22; width: parent.width - 80
           visible: plane.carplayPage === 2; wrapMode: Text.WordWrap
           color: theme.text2; font.pixelSize: 21; lineHeight: 1.3
           text: plane.tr("Gains affect only CarPlay music and navigation, not the car's volume setting. 100% is the original level; lower the gain if it distorts. Music applies at once, navigation from its next prompt. With split audio off, navigation and music share the knob and the gains below still apply separately. Note: turning the volume knob during a prompt does not yet adjust navigation volume on its own; use the navigation gain here.",
                          "增益只影响 CarPlay 音乐和导航播报，不改变车机音量设置。100% 为原始音量；若声音失真，请降低增益。音乐即时生效，导航下次播报生效。关闭独立通道时导航和音乐共用音量旋钮，下方增益仍可分别调节。注意：播报时转动音量旋钮暂时不能单独调节导航音量，请用这里的导航增益。") }
    Rectangle {
        x: 24; y: 68 + 336 + 225;   // below the longer help text (knob-gap note) width: 220; height: 56; radius: 28
        visible: plane.carplayPage === 2; color: resetPress.pressed ? theme.line : theme.card
        Text { font.family: plane.fontFamily; anchors.centerIn: parent
               text: plane.tr("Reset gains", "重置增益"); color: theme.text; font.pixelSize: 22 }
        MouseArea { id: resetPress; anchors.fill: parent
                    onClicked: { plane.command(26, 0 * 32 + 6); plane.command(26, 1 * 32 + 5) } }
    }

    Panel {                                     // 测试与诊断
        y: 68; visible: plane.carplayPage === 3
        Item {
            width: parent.width; height: 140
            Grid {
                columns: 3; spacing: 8; y: 8
                Repeater {
                    model: [[plane.tr("Receiver", "接收器"), plane.car > 0, plane.car === 2 ? plane.tr("iPhone connected", "iPhone 已连接") : plane.car === 1 ? plane.tr("Listening", "待命") : plane.tr("Not ready", "未就绪")],
                            [plane.tr("Picture", "中控画面"), plane.live === 2, plane.live === 2 ? plane.tr("Live", "实时") : plane.live === 1 ? plane.tr("Waiting", "等待中") : plane.tr("No picture", "无画面")],
                            [plane.tr("Driver display", "仪表地图"), plane.dim > 2, plane.dim > 2 ? plane.tr("Live", "实时") : plane.dim === 0 ? plane.tr("Off", "关闭") : plane.tr("Waiting", "等待中")],
                            [plane.tr("Two fingers", "双指缩放"), plane.pinch > 0, plane.pinch > 0 ? plane.tr("On", "开启") : plane.pinch === 0 ? plane.tr("Waiting", "等待中") : plane.tr("Off", "关闭")],
                            [plane.tr("Sound route", "声音通道"), plane.route > 0, plane.route > 0 ? plane.tr("CarPlay", "CarPlay") : plane.tr("Car", "车机")],
                            [plane.tr("Kernel", "内核"), true, plane.blue === 1 ? "0.4.50S · " + plane.tr("wireless", "无线") : "0.4.50S"]]   // 0.4.49S rebuild: kernel line is Yang's release version; upstream versions stay in the credits below
                    Rectangle {
                        width: (640 - 16) / 3; height: 60; radius: 18; color: theme.card
                        Rectangle { x: 14; y: 14; width: 10; height: 10; radius: 5
                                    color: modelData[1] ? theme.good : theme.warn }
                        Text { font.family: plane.fontFamily; x: 32; y: 6; text: modelData[0]
                               color: theme.text; font.pixelSize: 20 }
                        Text { font.family: plane.fontFamily; x: 32; y: 34; text: modelData[2]
                               color: theme.text2; font.pixelSize: 18 }
                    }
                }
            }
            Rectangle { y: parent.height; width: parent.width; height: 1; color: theme.line; opacity: .6 }
        }
        Stop { height: 60; name: plane.tr("Wireless test", "无线测试"); detail: cp.blueGuide()
               action: plane.blue === 1 ? plane.tr("Stop test", "停止测试") : plane.tr("Start", "开始")
               onTapped: plane.command(27, plane.blue === 1 ? 0 : 1) }
        Stop { height: 60; name: plane.tr("Save report to USB", "保存报告到 U 盘")
               detail: plane.logsSaved === 4 ? plane.tr("Saving… do not remove the stick", "正在保存，请勿拔出 U 盘")
                     : plane.logsSaved === 1 ? plane.tr("Saved to the VolvoConnectS folder", "已保存到 VolvoConnectS 文件夹")
                     : plane.logsSaved === 2 ? plane.tr("No USB stick found", "未找到 U 盘")
                     : plane.logsSaved === 3 ? plane.tr("Save failed", "保存失败")
                     : plane.tr("Logs for diagnosis", "诊断日志")
               action: plane.tr("Save", "保存"); onTapped: plane.command(21, 1) }
        Stop { height: 60; name: plane.tr("Copy communication programs", "复制通信组件到 U 盘")
               detail: plane.libraries === 1 ? plane.tr("Copying ", "正在复制 ") + plane.libDone + " / " + plane.libCount
                     : plane.libraries === 2 ? plane.tr("Done", "已完成")
                     : plane.libraries === 3 ? plane.tr("No USB stick found", "未找到 U 盘")
                     : plane.libraries === 5 ? plane.tr("Stop the receiver first", "请先停止接收")
                     : plane.libraries === 4 ? plane.tr("Copy failed", "复制失败")
                     : plane.tr("For analysis; stop the receiver first", "供分析用；请先停止接收")
               action: plane.tr("Copy", "复制"); onTapped: plane.command(29, 1) }
        Stop { height: 60; name: plane.tr("Test car-status overlay", "测试车况提示")
               detail: plane.tr("Shows the anomaly overlay for 10 s; also over CarPlay", "显示异常提示 10s；CarPlay 全屏时也显示")
               action: plane.tr("Show", "显示"); onTapped: plane.overlayTest++ }
        Stop { height: 60; name: plane.tr("Clear data", "清除数据"); last: true
               detail: plane.wiped === 1 ? plane.tr("Data cleared", "数据已清除")
                     : plane.wiped === 2 ? plane.tr("Not fully cleared", "未完全清除")
                     : plane.wiped === 3 ? plane.tr("Stop the receiver first", "请先停止接收")
                     : cp.sure ? plane.tr("Pairing and logs will be deleted", "将删除配对和日志")
                     : plane.tr("Pairing keys and logs; settings stay", "配对密钥和日志；设置保留")
               action: cp.sure ? plane.tr("Delete?", "确认删除？") : plane.tr("Clear", "清除")
               onTapped: if (cp.sure) { cp.sure = 0; plane.command(28, 1) } else cp.sure = 1 }
    }
    // 0.4.49S diagnostics footer: copyright parties + versions, project
    // link, open-source note, simple disclaimer (EN/中文).
    Text { font.family: plane.fontFamily; objectName: "diagCredits"
           x: 40; y: 68 + 140 + 5 * 60 + 20; width: parent.width - 80
           visible: plane.carplayPage === 3; wrapMode: Text.WordWrap; lineHeight: 1.25
           color: theme.text2; font.pixelSize: 16
           text: plane.tr("© Lysview 2.0 · SensusCarPlay 1.0.21-beta (klusekP) · SensusCarPlay 1.0.31-beta (Chengdu csco11094995) · SensusLink (PaiPai)\n"
                          + "github.com/caiyangbiao/VolvoConnectS/releases/latest\n"
                          + "Open source (GPL); source in the repository above. Unofficial software, not affiliated with Volvo or Apple; use at your own risk.",
                          "© Lysview 2.0 · SensusCarPlay 1.0.21-beta（klusekP）· SensusCarPlay 1.0.31-beta（成都 csco11094995）· SensusLink 沃尔沃智联（PaiPai）\n"
                          + "github.com/caiyangbiao/VolvoConnectS/releases/latest\n"
                          + "开源软件（GPL），源码见上方仓库。非官方软件，与 Volvo、Apple 无关；使用风险自担。") }
}
