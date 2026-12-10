import QtQuick
import QtQuick.Layouts
import RiserBot

// One row of shortcuts: the first three launcher apps and the power button. Tap a tile to use
// it, tap elsewhere to open the Apps page.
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
                id: dot
                required property var modelData
                property bool flash: false

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                enabled: Pc.online
                icon: modelData.icon
                label: modelData.name
                highlighted: flash
                onClicked: {
                    Launcher.launch(modelData.id)
                    flash = true
                    flashTimer.restart()
                }

                Timer { id: flashTimer; interval: 600; onTriggered: dot.flash = false }
            }
        }

        // The power button stays enabled while the PC is off: the menu is also how it is powered on.
        PowerTile {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            onClicked: root.menuRequested()
        }
    }

    Text {
        visible: Launcher.count === 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0
        text: qsTr("No shortcuts yet")
        color: Theme.inkSurfaceVariant
        font.pixelSize: Theme.bodyL
    }
}
