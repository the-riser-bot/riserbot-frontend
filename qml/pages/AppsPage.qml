import QtQuick
import QtQuick.Layouts
import RiserBot

// One-tap launcher. The PC agent owns the real commands; we only send the id.
Item {
    id: root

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
                color: Pc.online ? Theme.textDim : Theme.orange
                font.pixelSize: Theme.fontXs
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

            delegate: Item {
                id: cell
                required property var modelData
                property bool flash: false

                width: grid.cellWidth
                height: grid.cellHeight

                Box {
                    anchors.fill: parent
                    anchors.margins: 5
                    fillColor: cell.flash ? Theme.accent : (ma.pressed ? Theme.line : Theme.panelHi)
                    strokeColor: Theme.line
                    strokeWidth: cell.flash ? 0 : 2
                }

                Column {
                    anchors.centerIn: parent
                    width: parent.width - 20
                    spacing: 8

                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        name: cell.modelData.icon
                        size: 36
                        color: cell.flash ? Theme.accentInk : Theme.accent
                    }
                    Text {
                        width: parent.width
                        text: cell.modelData.name
                        color: cell.flash ? Theme.accentInk : Theme.text
                        font.pixelSize: Theme.fontSm
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    id: ma
                    anchors.fill: parent
                    onClicked: {
                        Launcher.launch(cell.modelData.id)
                        cell.flash = true
                        flashTimer.restart()
                    }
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
                color: Theme.text
                font.pixelSize: Theme.fontMd
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qsTr("Add apps in the RiserBot desktop app.")
                color: Theme.textDim
                font.pixelSize: Theme.fontSm
            }
        }
    }
}
