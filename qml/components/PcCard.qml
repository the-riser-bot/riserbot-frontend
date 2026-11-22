import QtQuick
import QtQuick.Layouts
import RiserBot

Card {
    id: root
    title: qsTr("PC")
    tagColor: Pc.online ? Theme.accent : Theme.textDim
    clickable: true

    headerContent: [
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Pc.waking ? qsTr("Waking…") : Pc.online ? qsTr("Online") : qsTr("Offline")
            color: Pc.online ? Theme.accent : Theme.textDim
            font.pixelSize: Theme.fontXs
        }
    ]

    ColumnLayout {
        anchors.fill: parent
        visible: Pc.online
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 2
                NumText {
                    text: qsTr("CPU %1%  %2°C").arg(Math.round(Pc.cpu)).arg(Pc.cpuTemp)
                    color: Theme.text
                    font.pixelSize: Theme.fontXs + 1
                }
                Sparkline {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    values: Pc.cpuHistory
                    color: Theme.accent
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 2
                NumText {
                    text: qsTr("GPU %1%  %2°C").arg(Math.round(Pc.gpu)).arg(Pc.gpuTemp)
                    color: Theme.text
                    font.pixelSize: Theme.fontXs + 1
                }
                Sparkline {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    values: Pc.gpuHistory
                    color: Theme.cyan
                }
            }
        }

        StatBar {
            Layout.fillWidth: true
            label: qsTr("RAM")
            value: Pc.ram
        }
        NetSpeed {}
    }

    ColumnLayout {
        anchors.centerIn: parent
        visible: !Pc.online
        spacing: 8

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Pc.waking ? qsTr("Waking up the PC…") : qsTr("PC is off")
            color: Theme.textDim
            font.pixelSize: Theme.fontMd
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
