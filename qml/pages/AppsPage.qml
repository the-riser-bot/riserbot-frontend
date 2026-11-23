import QtQuick
import QtQuick.Layouts
import RiserBot

// One-tap launcher. The PC agent owns the real commands; we only send the id.
Item {
    id: root

    signal openQuickMenu()

    Card {
        anchors.fill: parent
        anchors.margins: Theme.gap
        anchors.topMargin: Theme.insetTop
        anchors.bottomMargin: Theme.insetBottom
        title: qsTr("Quick launch")

        headerContent: [
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "power"
                onClicked: root.openQuickMenu()
            },
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Pc.online ? qsTr("Opens on your PC") : qsTr("PC is off")
                color: Pc.online ? Theme.inkSurfaceVariant : Theme.orange
                font.pixelSize: Theme.labelM
            }
        ]

        GridView {
            id: grid
            anchors.fill: parent
            clip: true
            interactive: contentHeight > height
            enabled: Pc.online
            opacity: Pc.online ? 1 : 0.35
            model: Launcher.apps

            readonly property int columns: 5
            cellWidth: Math.floor(width / columns)
            cellHeight: 104

            delegate: TileButton {
                id: cell
                required property var modelData
                property bool flash: false

                width: grid.cellWidth
                height: grid.cellHeight
                icon: modelData.icon
                label: modelData.name
                highlighted: flash
                onClicked: {
                    Launcher.launch(modelData.id)
                    flash = true
                    flashTimer.restart()
                }

                Timer {
                    id: flashTimer
                    interval: 600
                    onTriggered: cell.flash = false
                }
            }
        }

        Column {
            visible: Launcher.count === 0
            anchors.centerIn: parent
            spacing: 6
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("No shortcuts yet")
                color: Theme.inkSurface
                font.pixelSize: Theme.bodyL
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Add apps in the RiserBot desktop app.")
                color: Theme.inkSurfaceVariant
                font.pixelSize: Theme.bodyM
            }
        }
    }
}
