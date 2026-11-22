import QtQuick
import QtQuick.Layouts
import RiserBot

Item {
    id: root

    // Overlays living in Main.qml's stage
    required property var dialog

    // Ask first unless the user turned the confirmation off (Settings > PC)
    function powerAction(title, message, confirmText, action) {
        if (Settings.values["pc.confirmPower"])
            root.dialog.ask(title, message, confirmText, action)
        else
            action()
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.gap
        spacing: Theme.gap

        // ---- status ----
        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 2
            title: qsTr("Status")
            tagColor: Pc.online ? Theme.accent : Theme.textDim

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
                spacing: 5

                NumText {
                    text: qsTr("CPU %1%  %2°C").arg(Math.round(Pc.cpu)).arg(Pc.cpuTemp)
                    color: Theme.text
                    font.pixelSize: Theme.fontSm
                }
                Sparkline {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 54
                    values: Pc.cpuHistory
                    color: Theme.accent
                }
                NumText {
                    text: qsTr("GPU %1%  %2°C").arg(Math.round(Pc.gpu)).arg(Pc.gpuTemp)
                    color: Theme.text
                    font.pixelSize: Theme.fontSm
                }
                Sparkline {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 54
                    values: Pc.gpuHistory
                    color: Theme.cyan
                }
                Item { Layout.fillHeight: true }
                StatBar { Layout.fillWidth: true; label: qsTr("RAM"); value: Pc.ram }
                StatBar { Layout.fillWidth: true; label: qsTr("Disk"); value: Pc.disk }
                NetSpeed {}
            }

            Text {
                visible: !Pc.online
                anchors.centerIn: parent
                text: Pc.waking ? qsTr("Waking up the PC…") : qsTr("PC is off")
                color: Theme.textDim
                font.pixelSize: Theme.fontMd
            }
        }

        // ---- controls ----
        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 3
            title: qsTr("Controls")

            ColumnLayout {
                anchors.fill: parent
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    enabled: Pc.online
                    Icon { name: Pc.volume === 0 ? "mute" : "volume"; size: 22; color: Theme.accent }
                    RbSlider {
                        Layout.fillWidth: true
                        value: Pc.volume
                        onMoved: Pc.setVolume(Math.round(value))
                    }
                    Text {
                        Layout.preferredWidth: 34
                        text: Pc.volume
                        color: Theme.text
                        font.pixelSize: Theme.fontSm
                        horizontalAlignment: Text.AlignRight
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    enabled: Pc.online
                    Icon { name: "sun"; size: 22; color: Theme.accent }
                    RbSlider {
                        Layout.fillWidth: true
                        value: Pc.brightness
                        onMoved: Pc.setBrightness(Math.round(value))
                    }
                    Text {
                        Layout.preferredWidth: 34
                        text: Pc.brightness
                        color: Theme.text
                        font.pixelSize: Theme.fontSm
                        horizontalAlignment: Text.AlignRight
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    spacing: 4
                    enabled: Pc.online

                    Repeater {
                        model: Pc.macros
                        RbButton {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            icon: modelData.id === "mute" ? "mute" : modelData.id === "lock" ? "lock" : "camera"
                            text: modelData.name
                            onClicked: Pc.runMacro(modelData.id)
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    RbButton {
                        visible: !Pc.online
                        Layout.fillWidth: true
                        kind: "primary"
                        icon: "power"
                        text: qsTr("Power on")
                        enabled: !Pc.waking
                        onClicked: Pc.wake()
                    }
                    RbButton {
                        visible: Pc.online
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        icon: "moon"
                        text: qsTr("Sleep")
                        onClicked: root.powerAction(qsTr("Put PC to sleep?"),
                                                    qsTr("The PC will go to sleep. You can wake it with Power on."),
                                                    qsTr("Sleep"), function () { Pc.sleep() })
                    }
                    RbButton {
                        visible: Pc.online
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        icon: "restart"
                        text: qsTr("Restart")
                        onClicked: root.powerAction(qsTr("Restart PC?"),
                                                    qsTr("Unsaved work on the PC may be lost."),
                                                    qsTr("Restart"), function () { Pc.reboot() })
                    }
                    RbButton {
                        visible: Pc.online
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        kind: "danger"
                        icon: "power"
                        text: qsTr("Shut down")
                        onClicked: root.powerAction(qsTr("Shut down PC?"),
                                                    qsTr("Unsaved work on the PC may be lost."),
                                                    qsTr("Shut down"), function () { Pc.shutdown() })
                    }
                }
            }
        }
    }
}
