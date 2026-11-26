import QtQuick
import QtQuick.Layouts
import RiserBot

// 佔滿寬度的網速列："↓ ▰▰▱▱ 4.1 MB/s   ↑ ▰▱▱▱ 0.5 MB/s"（首頁 PC 卡片與 Pc 頁共用）。
//
//   Pc.netDownMBs / netUpMBs
//              |
//              v
//   進度條比例 = 速度 / Pc.netScaleMBs（近期峰值）
//              |
//              v
//   圖示 + 進度條 + 固定寬度數字，Rx / Tx 各佔一半
RowLayout {
    id: root

    spacing: 10

    component Channel: RowLayout {
        id: channel

        required property string icon
        required property color tint
        required property real speed

        spacing: 4
        Layout.fillWidth: true
        Layout.preferredWidth: 1     // 兩組各佔一半

        // 以最寬的常見數值固定數字欄，避免進度條長度跟著數字跳動；超過時才加寬
        TextMetrics {
            id: widest
            font: value.font
            text: qsTr("%1 MB/s").arg("888.8")
        }

        Icon { name: channel.icon; size: 14; color: channel.tint }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 6
            radius: height / 2
            color: Theme.surfaceContainerHigh

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, channel.speed / Pc.netScaleMBs))
                height: parent.height
                radius: parent.radius
                color: channel.tint
            }
        }
        Text {
            id: value
            Layout.preferredWidth: Math.max(implicitWidth, Math.ceil(widest.advanceWidth))
            horizontalAlignment: Text.AlignRight
            text: qsTr("%1 MB/s").arg(channel.speed.toFixed(1))
            color: Theme.inkSurfaceVariant
            font.pixelSize: Theme.labelM + 1
        }
    }

    Channel { icon: "arrow-down"; tint: Theme.primary; speed: Pc.netDownMBs }
    Channel { icon: "arrow-up"; tint: Theme.tertiary; speed: Pc.netUpMBs }
}
