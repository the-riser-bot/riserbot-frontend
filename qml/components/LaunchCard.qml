import QtQuick
import QtQuick.Layouts
import RiserBot

// First three launcher apps plus the power tile; tap a tile to use it, tap elsewhere to open
// the Apps page.
Card {
    id: root
    title: qsTr("Quick launch")
    clickable: true

    signal menuRequested()

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Repeater {
            model: Launcher.apps.slice(0, 3)

            TileButton {
                id: tile
                required property var modelData
                property bool flash: false

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                enabled: Pc.online
                iconSize: 26
                labelSize: Theme.labelM
                icon: modelData.icon
                label: modelData.name
                highlighted: flash
                onClicked: {
                    Launcher.launch(modelData.id)
                    flash = true
                    flashTimer.restart()
                }

                Timer { id: flashTimer; interval: 600; onTriggered: tile.flash = false }
            }
        }

        Text {
            visible: Launcher.count === 0
            Layout.fillWidth: true
            Layout.preferredWidth: 3
            text: qsTr("No shortcuts yet")
            color: Theme.inkSurfaceVariant
            font.pixelSize: Theme.bodyL
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
        }

        PowerTile {
            iconSize: 26
            labelSize: Theme.labelM
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            onClicked: root.menuRequested()
        }
    }
}
