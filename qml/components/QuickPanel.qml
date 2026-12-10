import QtQuick
import RiserBot

// Quick panel: pulled down from the top edge. Network status and the gear button (to Settings) on
// top, then the backlight slider, the dark-mode switch, and a grip at the bottom.
PullDownSheet {
    id: root

    signal openSettings()

    scrimColor: Theme.scrim

    // Panel background: the bottom corners are rounded, so the shape starts above the top edge
    // (the top of the window clips the part that is out of view).
    Rectangle {
        x: 0
        y: -Theme.shapeXl
        width: parent.width
        height: col.height + Theme.shapeXl
        radius: Theme.shapeXl
        color: Theme.surfaceContainerHigh
    }

    Column {
        id: col
        width: parent.width

        // network row: icon, name, and the gear button on the right
        Item {
            width: parent.width
            height: 56

            Icon {
                id: netIcon
                x: 16
                anchors.verticalCenter: parent.verticalCenter
                name: Network.wired ? "lan" : "wifi-" + Network.level
                size: 24
                color: Theme.inkSurfaceVariant
            }
            Text {
                anchors.left: netIcon.right
                anchors.leftMargin: 12
                anchors.right: gear.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: Network.wired ? qsTr("Ethernet (LAN)")
                      : Network.connected ? Network.ssid : qsTr("Not connected")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.inkSurface
                font.pixelSize: Theme.bodyL
            }
            IconButton {
                id: gear
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                icon: "gear"
                onClicked: {
                    root.close()
                    root.openSettings()
                }
            }
        }

        SliderItem {
            width: parent.width
            icon: "sun"
            title: qsTr("Backlight")
            from: 5
            value: Settings.values["system.brightness"]
            onMoved: (v) => Settings.set("system.brightness", v)
        }

        SettingItem {
            width: parent.width
            icon: "moon"
            title: qsTr("Dark mode")
            isSwitch: true
            checked: Theme.dark
            onToggled: (on) => Settings.set("appearance.mode", on ? "dark" : "light")
        }

        // grip: shows the panel can be pulled back up
        Item {
            width: parent.width
            height: 20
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
