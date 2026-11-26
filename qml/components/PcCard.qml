import QtQuick
import QtQuick.Layouts
import RiserBot

Card {
    id: root
    title: qsTr("PC")
    titleColor: Pc.online ? Theme.primary : Theme.inkSurfaceVariant
    clickable: true

    headerContent: [
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Pc.waking ? qsTr("Waking…") : Pc.online ? qsTr("Online") : qsTr("Offline")
            color: Pc.online ? Theme.primary : Theme.inkSurfaceVariant
            font.pixelSize: Theme.labelM
        }
    ]

    ColumnLayout {
        anchors.fill: parent
        visible: Pc.online
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 4

            SpeedGauge {
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                label: qsTr("CPU")
                value: Pc.cpu
                subText: qsTr("%1°C").arg(Pc.cpuTemp)
            }
            SpeedGauge {
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                label: qsTr("GPU")
                value: Pc.gpu
                subText: qsTr("%1°C").arg(Pc.gpuTemp)
                color: Theme.tertiary
            }
            SpeedGauge {
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                label: qsTr("RAM")
                value: Pc.ram
                subText: Pc.ramText
            }
        }
        NetSpeed { Layout.fillWidth: true }
    }

    ColumnLayout {
        anchors.centerIn: parent
        visible: !Pc.online
        spacing: 8

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Pc.waking ? qsTr("Waking up the PC…") : qsTr("PC is off")
            color: Theme.inkSurfaceVariant
            font.pixelSize: Theme.bodyL
        }
        RbButton {
            Layout.alignment: Qt.AlignHCenter
            kind: "primary"
            icon: "power"
            text: qsTr("Power on")
            enabled: !Pc.waking
            onClicked: Pc.wake()
        }
    }
}
