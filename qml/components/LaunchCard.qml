import QtQuick
import QtQuick.Layouts
import RiserBot

// Round shortcuts: up to nine launcher apps and the power button, five to a row. Tap a circle to use
// it, tap elsewhere to open the Apps page.
Card {
    id: root
    title: qsTr("Quick launch")
    clickable: true

    signal menuRequested()

    GridLayout {
        anchors.fill: parent
        columns: 5
        rowSpacing: 0
        columnSpacing: 0

        Repeater {
            model: Launcher.apps.slice(0, 9)

            TileButton {
                id: dot
                required property var modelData
                property bool flash: false

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: 1
                round: true
                labelSize: Theme.labelM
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
            round: true
            labelSize: Theme.labelM
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            Layout.preferredHeight: 1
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
