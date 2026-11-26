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
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Pc.online ? qsTr("Opens on your PC") : qsTr("PC is off")
                color: Pc.online ? Theme.inkSurfaceVariant : Theme.orange
                font.pixelSize: Theme.labelM
            }
        ]

        Flickable {
            id: flick
            anchors.fill: parent
            clip: true
            interactive: contentHeight > height
            contentHeight: grid.height

            Grid {
                id: grid
                width: flick.width
                columns: 5

                readonly property int cellWidth: Math.floor(width / columns)
                readonly property int cellHeight: 104

                Repeater {
                    model: Launcher.apps

                    TileButton {
                        id: cell
                        required property var modelData
                        property bool flash: false

                        width: grid.cellWidth
                        height: grid.cellHeight
                        enabled: Pc.online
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

                PowerTile {
                    width: grid.cellWidth
                    height: grid.cellHeight
                    onClicked: root.openQuickMenu()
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
