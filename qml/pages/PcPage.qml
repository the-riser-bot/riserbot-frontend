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
        anchors.topMargin: Theme.insetTop
        anchors.bottomMargin: Theme.insetBottom
        spacing: Theme.gap

        // ---- status ----
        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 2
            title: qsTr("Status")
            titleColor: Pc.online ? Theme.primary : Theme.inkSurfaceVariant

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
                spacing: 5

                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 2
                    rowSpacing: 2
                    columnSpacing: 2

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
                    SpeedGauge {
                        Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                        label: qsTr("Disk")
                        value: Pc.disk
                        subText: Pc.diskText
                        color: Theme.tertiary
                    }
                }
                NetSpeed { Layout.fillWidth: true }
            }

            Text {
                visible: !Pc.online
                anchors.centerIn: parent
                text: Pc.waking ? qsTr("Waking up the PC…") : qsTr("PC is off")
                color: Theme.inkSurfaceVariant
                font.pixelSize: Theme.bodyL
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
                    Icon { name: Pc.muted ? "mute" : "volume"; size: 22; color: Theme.primary }
                    RbSlider {
                        Layout.fillWidth: true
                        value: Pc.volume
                        onMoved: Pc.setVolume(Math.round(value))
                    }
                    Text {
                        Layout.preferredWidth: 34
                        text: Pc.volume
                        color: Theme.inkSurface
                        font.pixelSize: Theme.bodyM
                        horizontalAlignment: Text.AlignRight
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    enabled: Pc.online
                    Icon { name: "sun"; size: 22; color: Theme.primary }
                    RbSlider {
                        Layout.fillWidth: true
                        value: Pc.brightness
                        onMoved: Pc.setBrightness(Math.round(value))
                    }
                    Text {
                        Layout.preferredWidth: 34
                        text: Pc.brightness
                        color: Theme.inkSurface
                        font.pixelSize: Theme.bodyM
                        horizontalAlignment: Text.AlignRight
                    }
                }

                // six actions fill the space under the sliders: macros on top, power below
                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.topMargin: 6
                    columns: 3
                    rowSpacing: 6
                    columnSpacing: 6

                    Repeater {
                        model: Pc.macros
                        RbButton {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.preferredWidth: 1
                            enabled: Pc.online
                            // mute is a toggle: label and icon show the action the press will do
                            icon: modelData.id === "mute" ? (Pc.muted ? "volume" : "mute")
                                : modelData.id === "lock" ? "lock" : "camera"
                            // built-in macros are translated here by id; unknown ones show the agent's name
                            text: modelData.id === "mute" ? (Pc.muted ? qsTr("Unmute") : qsTr("Mute"))
                                : modelData.id === "screenshot" ? qsTr("Screenshot")
                                : modelData.id === "lock" ? qsTr("Lock")
                                : modelData.name
                            onClicked: Pc.runMacro(modelData.id)
                        }
                    }

                    RbButton {
                        visible: !Pc.online
                        Layout.columnSpan: 3
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        kind: "primary"
                        icon: "power"
                        text: qsTr("Power on")
                        enabled: !Pc.waking
                        onClicked: Pc.wake()
                    }
                    RbButton {
                        visible: Pc.online
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        kind: "primary"
                        icon: "moon"
                        text: qsTr("Sleep")
                        onClicked: root.powerAction(qsTr("Put PC to sleep?"),
                                                    qsTr("The PC will go to sleep. You can wake it with Power on."),
                                                    qsTr("Sleep"), function () { Pc.sleep() })
                    }
                    RbButton {
                        visible: Pc.online
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        kind: "warn"
                        icon: "restart"
                        text: qsTr("Restart")
                        onClicked: root.powerAction(qsTr("Restart PC?"),
                                                    qsTr("Unsaved work on the PC may be lost."),
                                                    qsTr("Restart"), function () { Pc.reboot() })
                    }
                    RbButton {
                        visible: Pc.online
                        Layout.fillWidth: true
                        Layout.fillHeight: true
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
