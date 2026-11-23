import QtQuick
import QtQuick.Layouts
import RiserBot

// First three launcher apps; tap a tile to run it, tap elsewhere to open the Apps page.
Card {
    id: root
    title: qsTr("Quick launch")
    clickable: true

    signal menuRequested()

    headerContent: [
        IconButton {
            anchors.verticalCenter: parent.verticalCenter
            icon: "power"
            onClicked: root.menuRequested()
        }
    ]

    RowLayout {
        anchors.fill: parent
        spacing: 8
        enabled: Pc.online
        opacity: Pc.online ? 1 : 0.35

        Repeater {
            model: Launcher.apps.slice(0, 3)

            Item {
                id: tile
                required property var modelData
                property bool flash: false

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1

                Box {
                    anchors.fill: parent
                    radius: Theme.shapeMd
                    fillColor: tile.flash ? Theme.primary : (ma.pressed ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)
                }
                Column {
                    anchors.centerIn: parent
                    width: parent.width - 10
                    spacing: 6
                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        name: tile.modelData.icon
                        size: 32
                        color: tile.flash ? Theme.inkPrimary : Theme.primary
                    }
                    Text {
                        width: parent.width
                        text: tile.modelData.name
                        color: tile.flash ? Theme.inkPrimary : Theme.inkSurface
                        font.pixelSize: Theme.labelM + 1
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                    }
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    onClicked: {
                        Launcher.launch(tile.modelData.id)
                        tile.flash = true
                        flashTimer.restart()
                    }
                }
                Timer { id: flashTimer; interval: 600; onTriggered: tile.flash = false }
            }
        }
    }

    Text {
        visible: Launcher.count === 0
        anchors.centerIn: parent
        text: qsTr("No shortcuts yet")
        color: Theme.inkSurfaceVariant
        font.pixelSize: Theme.bodyL
    }
}
