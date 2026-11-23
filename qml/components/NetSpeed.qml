import QtQuick
import RiserBot

// "↓ 4.1 MB/s   ↑ 0.5 MB/s" with icons
Row {
    spacing: 6

    Icon { anchors.verticalCenter: parent.verticalCenter; name: "arrow-down"; size: 14; color: Theme.primary }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: qsTr("%1 MB/s").arg(Pc.netDownMBs.toFixed(1))
        color: Theme.inkSurfaceVariant
        font.pixelSize: Theme.labelM + 1
    }
    Item { width: 10; height: 1 }
    Icon { anchors.verticalCenter: parent.verticalCenter; name: "arrow-up"; size: 14; color: Theme.tertiary }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: qsTr("%1 MB/s").arg(Pc.netUpMBs.toFixed(1))
        color: Theme.inkSurfaceVariant
        font.pixelSize: Theme.labelM + 1
    }
}
