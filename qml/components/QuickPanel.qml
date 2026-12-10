import QtQuick
import QtQuick.Layouts
import RiserBot

// Quick panel: pulled down from the top edge, laid out like Android quick settings.
//
//   socket status: [dot] state   Sent N   Received N   Last received HH:mm:ss   IP   date time [gear]
//   [ Pi backlight ................................................. ]
//   [ 3 x 2 launcher tiles .......  ]  [ PC volume .................. ]
//                                      [ PC microphone .............. ]
//                                      [ PC screen brightness ....... ]
//                 grip
// The panel is 80 % of the screen tall; the two cards take the space between status and grip.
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
        y: 8
        width: root.width - 48
        height: Math.round(root.height * 0.8) - y
        spacing: 8

        // socket connection status to riserbotd, with traffic counters
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            spacing: 10

            // state and counters share one outline, the same height as the chips on the right
            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: status.implicitWidth + 24
                implicitHeight: 32
                radius: height / 2
                color: "transparent"
                border.color: Theme.outlineVariant

                RowLayout {
                    id: status
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -1   // CJK glyphs sit low in the line box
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
                        font.pixelSize: Theme.bodyM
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
                        text: qsTr("Last received %1").arg(Settings.ipcLastReceived || "—")
                        color: Theme.inkSurfaceVariant
                        font.pixelSize: Theme.bodyM
                    }
                }
            }
            Item { Layout.fillWidth: true }   // pushes the rest to the right

            // IP, date and time, and the gear: outlined, all the same height
            component Chip: Rectangle {
                property alias text: label.text

                Layout.alignment: Qt.AlignVCenter
                implicitWidth: label.implicitWidth + 24
                implicitHeight: 32
                radius: height / 2
                color: "transparent"
                border.color: Theme.outlineVariant

                Text {
                    id: label
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -1   // CJK glyphs sit low in the line box
                    color: Theme.inkSurfaceVariant
                    font.pixelSize: Theme.bodyM
                }
            }
            Chip {
                visible: Network.ip !== ""
                text: "IP " + Network.ip
            }
            Chip {
                text: { LocaleManager.locale; return LocaleManager.dateText(Clock.now) + "  " + LocaleManager.timeText(Clock.now) }
            }
            IconButton {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 32
                implicitHeight: 32
                icon: "gear"
                onClicked: {
                    root.close()
                    root.openSettings(-1)
                }

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: "transparent"
                    border.color: Theme.outlineVariant
                }
            }
        }

        // the Pi's own screen, on its own above the cards. The status row has empty space under its
        // text, so only the bottom margin is needed to sit midway between the text and the cards.
        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 11
            spacing: 12

            Text {
                text: qsTranslate("SettingsSystem", "Backlight")   // same wording as Settings > System
                Layout.alignment: Qt.AlignVCenter
                Layout.bottomMargin: 2         // CJK glyphs sit low in the line box: lift them to the slider's centre
                color: Theme.inkSurface
                font.pixelSize: Theme.bodyL
            }
            PillSlider {
                id: brightness
                Layout.fillWidth: true
                leftPadding: 0
                rightPadding: 0                // the right edge lines up with the cards below
                trackHeight: 40
                icon: "sun"
                from: 5
                level: Settings.values["system.brightness"]
                onMoved: Settings.set("system.brightness", Math.round(brightness.value))
            }
        }

        // two cards side by side, same height
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            // left card: six tiles like the Quick launch page (TileButton), 3 x 2
            Rectangle {
                id: buttonCard
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                radius: Theme.shapeLg
                color: Theme.surface

                GridLayout {
                    anchors.fill: parent
                    anchors.margins: 7               // TileButton keeps 5 more around itself
                    columns: 3
                    uniformCellWidths: true
                    uniformCellHeights: true
                    rowSpacing: 0
                    columnSpacing: 0

                    component Tile: TileButton {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }

                    // row 1
                    Tile {
                        icon: Network.wired ? "lan" : "wifi-" + Network.level
                        label: Network.wired ? qsTr("Ethernet (LAN)")
                               : Network.connected ? Network.ssid : qsTr("Not connected")
                        highlighted: Network.connected
                        onClicked: {
                            root.close()
                            root.openSettings(0)
                        }
                    }
                    Tile {
                        icon: "moon"
                        label: qsTr("Dark mode")
                        highlighted: Theme.dark
                        onClicked: Settings.set("appearance.mode", Theme.dark ? "light" : "dark")
                    }
                    Tile {
                        icon: "clock"
                        label: qsTr("Night dim")
                        highlighted: Settings.values["system.nightDim"]
                        onClicked: Settings.set("system.nightDim", !Settings.values["system.nightDim"])
                    }

                    // row 2
                    Tile {
                        icon: "power"
                        label: qsTr("PC power")
                        onClicked: {
                            root.close()
                            root.openPowerMenu()
                        }
                    }
                    Tile {
                        icon: "home"
                        label: qsTr("Home")
                        onClicked: {
                            root.close()
                            root.openHome()
                        }
                    }
                    // speaker mute goes through the built-in "mute" macro
                    Tile {
                        enabled: Pc.online
                        icon: Pc.muted ? "mute" : "volume"
                        label: qsTr("Mute")
                        highlighted: Pc.online && Pc.muted
                        onClicked: Pc.runMacro("mute")
                    }
                }
            }

            // right card: the PC page's three sliders, sharing the card's height
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                radius: Theme.shapeLg
                color: Theme.surface

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12

                    // all disabled while the PC is unreachable; sent on release
                    PillSlider {
                        id: volume
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredHeight: 1
                        trackHeight: height
                        icon: Pc.muted ? "mute" : "volume"
                        enabled: Pc.online
                        level: Pc.volume
                        onCommitted: (v) => Pc.setVolume(v)
                    }
                    PillSlider {
                        id: mic
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredHeight: 1
                        trackHeight: height
                        icon: Pc.micMuted ? "mic-off" : "mic"
                        iconClickable: true
                        enabled: Pc.online
                        level: Pc.mic
                        onCommitted: (v) => Pc.setMic(v)
                        onIconClicked: Pc.toggleMicMute()
                    }
                    // the PC's screen (the Pi's own is the slider above the cards)
                    PillSlider {
                        id: pcBrightness
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredHeight: 1
                        trackHeight: height
                        icon: "sun"
                        enabled: Pc.online
                        level: Pc.brightness
                        onCommitted: (v) => Pc.setBrightness(v)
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
