import QtQuick
import QtQuick.Layouts
import RiserBot

// Home card: PC status (CPU / GPU / RAM as numbers, and network speed). Tap opens the PC page.
Card {
    id: root

    signal openPc()

    title: qsTr("PC status")
    titleColor: Pc.online ? Theme.primary : Theme.inkSurfaceVariant
    clickable: true
    onClicked: openPc()

    headerContent: [
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Pc.waking ? qsTr("Waking…") : Pc.online ? qsTr("Online") : qsTr("Offline")
            color: Pc.online ? Theme.primary : Theme.inkSurfaceVariant
            font.pixelSize: Theme.labelM
        }
    ]

    // One reading as plain numbers: label, big percentage (orange from 86%), and a detail line.
    component Stat: ColumnLayout {
        id: stat

        property string label: ""
        property real value: 0            // 0..100
        property string subText: ""
        property color tint: Theme.primary

        // Three equal columns: fixed width, so the group is centred whatever the text widths are.
        property real colWidth: 0
        Layout.preferredWidth: colWidth
        Layout.maximumWidth: colWidth
        spacing: 0

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: stat.label
            color: Theme.inkSurfaceVariant
            font.pixelSize: Theme.labelM
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Math.round(stat.value) + "%"
            color: stat.value >= 86 ? Theme.orange : stat.tint
            font.pixelSize: Theme.headlineS
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: stat.colWidth
            text: stat.subText
            color: Theme.inkSurfaceVariant
            font.pixelSize: Theme.labelM
            elide: Text.ElideRight
        }
    }

    ColumnLayout {
        id: col
        anchors.fill: parent
        visible: Pc.online
        spacing: 4

        Item { Layout.fillHeight: true }
        RowLayout {
            id: stats
            Layout.fillWidth: true
            spacing: 4

            Stat {
                colWidth: (col.width - 2 * stats.spacing) / 3
                label: qsTr("CPU")
                value: Pc.cpu
                subText: qsTr("%1°C").arg(Pc.cpuTemp)
            }
            Stat {
                colWidth: (col.width - 2 * stats.spacing) / 3
                label: qsTr("GPU")
                value: Pc.gpu
                subText: qsTr("%1°C").arg(Pc.gpuTemp)
                tint: Theme.tertiary
            }
            Stat {
                colWidth: (col.width - 2 * stats.spacing) / 3
                label: qsTr("RAM")
                value: Pc.ram
                subText: qsTr("%1 GB").arg(Pc.ramText.split(" / ")[0])   // used only; the full text does not fit
            }
        }
        Item { Layout.fillHeight: true }
        NetSpeed { Layout.fillWidth: true }
    }
    PcOffline { anchors.centerIn: parent; visible: !Pc.online }
}
