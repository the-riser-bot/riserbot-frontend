import QtQuick
import QtQuick.Layouts
import RiserBot

// Quick panel: pulled down from the top edge, laid out like Android quick settings.
//
//   time and date          [home] [gear]
//   network  dark mode  night dim  PC power       (QuickTile)
//   [ brightness ................ ] [clock]       (PillSlider + toggle)
//   [ PC volume ................. ] [   ]         (the gap keeps the two sliders aligned)
//                 grip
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
        spacing: 16

        // time and date on the left; home and settings buttons on the right
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    text: { Clock.now; return LocaleManager.timeText(Clock.now) }
                    color: Theme.inkSurface
                    font.pixelSize: 40
                }
                Text {
                    Layout.fillWidth: true
                    text: { LocaleManager.locale; return LocaleManager.dateText(Clock.now) }
                    color: Theme.inkSurfaceVariant
                    font.pixelSize: Theme.bodyL
                    elide: Text.ElideRight
                }
            }
            IconButton {
                icon: "home"
                onClicked: {
                    root.close()
                    root.openHome()
                }
            }
            IconButton {
                icon: "gear"
                onClicked: {
                    root.close()
                    root.openSettings(-1)
                }
            }
        }

        // four tiles, evenly spread
        RowLayout {
            Layout.fillWidth: true
            spacing: 0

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
            QuickTile {
                Layout.fillWidth: true
                icon: "power"
                label: qsTr("PC power")
                onClicked: {
                    root.close()
                    root.openPowerMenu()
                }
            }
        }

        // backlight: the Pi's own screen brightness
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
            // night dim toggle, same as its tile above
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

        // PC volume: shown only while the PC is reachable (the slider is disabled otherwise)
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
