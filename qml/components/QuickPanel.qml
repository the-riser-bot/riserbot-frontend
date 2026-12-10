import QtQuick
import QtQuick.Layouts
import RiserBot

// Quick panel: pulled down from the top edge, laid out like Android quick settings.
//
//   socket status: [dot] state   Sent N   Received N   Last received HH:mm:ss
//   [ 3 x 2 round tiles (QuickTile) ]  [ brightness + night-dim toggle ]
//                                      [ PC volume ................ ]
//                 grip
// The panel is two thirds of the screen tall; the two cards take the space between status and grip.
//
// Each action closes the panel first, except the toggles, which stay open so the change can be seen.
PullDownSheet {
    id: root

    signal openHome()
    signal openSettings(int section)      // -1 = no section
    signal openPowerMenu()

    scrimColor: Theme.scrim

    // Panel background: the bottom corners are rounded, so the shape starts above the top edge
    // (the top of the window clips the part that is out of view).
    Rectangle {
        x: 0
        y: -Theme.shapeXl
        width: parent.width
        height: col.y + col.height + Theme.shapeXl
        radius: Theme.shapeXl
        color: Theme.surfaceContainerHigh
    }

    ColumnLayout {
        id: col
        x: 24
        y: 24
        width: root.width - 48
        height: Math.round(root.height * 2 / 3) - y
        spacing: 16

        // socket connection status to riserbotd, with traffic counters
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 10
                implicitHeight: 10
                radius: 5
                color: Settings.backendState === "online" ? Theme.primary
                       : Settings.backendState === "offline" ? Theme.error
                       : Theme.outline
            }
            Text {
                text: Settings.backendState === "online" ? qsTr("Connected")
                      : Settings.backendState === "offline" ? qsTr("Offline")
                      : qsTr("Mock")
                color: Theme.inkSurface
                font.pixelSize: Theme.bodyL
            }
            Text {
                text: qsTr("Sent %1").arg(Settings.ipcSent)
                color: Theme.inkSurfaceVariant
                font.pixelSize: Theme.bodyM
            }
            Text {
                text: qsTr("Received %1").arg(Settings.ipcReceived)
                color: Theme.inkSurfaceVariant
                font.pixelSize: Theme.bodyM
            }
            Text {
                Layout.fillWidth: true
                text: qsTr("Last received %1").arg(Settings.ipcLastReceived || "—")
                color: Theme.inkSurfaceVariant
                font.pixelSize: Theme.bodyM
                elide: Text.ElideRight
            }
        }

        // two cards side by side, same height
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            // left card: six round buttons in a 3 x 2 grid
            Rectangle {
                id: buttonCard
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: grid.implicitHeight + 2 * 12
                radius: Theme.shapeLg
                color: Theme.surface

                GridLayout {
                    id: grid
                    anchors.verticalCenter: parent.verticalCenter
                    x: 12
                    width: parent.width - 24
                    columns: 3
                    uniformCellWidths: true
                    rowSpacing: 24
                    columnSpacing: 0

                    // row 1
                    QuickTile {
                        Layout.fillWidth: true
                        icon: Network.wired ? "lan" : "wifi-" + Network.level
                        label: Network.wired ? qsTr("Ethernet (LAN)")
                               : Network.connected ? Network.ssid : qsTr("Not connected")
                        active: Network.connected
                        onClicked: {
                            root.close()
                            root.openSettings(0)
                        }
                    }
                    QuickTile {
                        Layout.fillWidth: true
                        icon: "moon"
                        label: qsTr("Dark mode")
                        active: Theme.dark
                        onClicked: Settings.set("appearance.mode", Theme.dark ? "light" : "dark")
                    }
                    QuickTile {
                        Layout.fillWidth: true
                        icon: "clock"
                        label: qsTr("Night dim")
                        active: Settings.values["system.nightDim"]
                        onClicked: Settings.set("system.nightDim", !Settings.values["system.nightDim"])
                    }

                    // row 2
                    QuickTile {
                        Layout.fillWidth: true
                        icon: "power"
                        label: qsTr("PC power")
                        onClicked: {
                            root.close()
                            root.openPowerMenu()
                        }
                    }
                    QuickTile {
                        Layout.fillWidth: true
                        icon: "home"
                        label: qsTr("Home")
                        onClicked: {
                            root.close()
                            root.openHome()
                        }
                    }
                    QuickTile {
                        Layout.fillWidth: true
                        icon: "gear"
                        label: qsTr("Settings")
                        onClicked: {
                            root.close()
                            root.openSettings(-1)
                        }
                    }
                }
            }

            // right card: backlight (the Pi's own screen brightness) and PC volume
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.shapeLg
                color: Theme.surface

                ColumnLayout {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 12
                    width: parent.width - 24
                    spacing: 32

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        PillSlider {
                            id: brightness
                            Layout.fillWidth: true
                            icon: "sun"
                            from: 5
                            value: Settings.values["system.brightness"]
                            onMoved: Settings.set("system.brightness", Math.round(brightness.value))
                        }
                        // night dim toggle, same as its tile
                        Rectangle {
                            implicitWidth: 52
                            implicitHeight: 52
                            radius: Theme.shapeLg
                            color: Settings.values["system.nightDim"] ? Theme.primary : Theme.secondaryContainer
                            Icon {
                                anchors.centerIn: parent
                                name: "clock"
                                size: 24
                                color: Settings.values["system.nightDim"] ? Theme.inkPrimary : Theme.inkSecondaryContainer
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: Settings.set("system.nightDim", !Settings.values["system.nightDim"])
                            }
                        }
                    }

                    // PC volume: disabled while the PC is unreachable
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        PillSlider {
                            id: volume
                            Layout.fillWidth: true
                            icon: Pc.muted ? "mute" : "volume"
                            enabled: Pc.online
                            value: Pc.volume
                            onMoved: Pc.setVolume(Math.round(volume.value))
                        }
                        Item {   // keeps the two sliders the same width
                            implicitWidth: 52
                            implicitHeight: 52
                        }
                    }
                }
            }
        }

        // grip: shows the panel can be pulled back up
        Item {
            Layout.fillWidth: true
            implicitHeight: 20
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 8
                width: 32
                height: 4
                radius: 2
                color: Theme.outline
            }
        }
    }
}
