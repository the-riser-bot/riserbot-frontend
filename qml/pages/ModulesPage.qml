import QtQuick
import QtQuick.Layouts
import RiserBot

Item {
    Card {
        anchors.fill: parent
        anchors.margins: Theme.gap
        title: qsTr("Expansion modules")

        headerContent: [
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("%n connected", "", Modules.count)
                color: Theme.textDim
                font.pixelSize: Theme.fontXs
            }
        ]

        ListView {
            id: list
            anchors.fill: parent
            clip: true
            model: Modules
            spacing: 8

            delegate: Item {
                id: row
                required property int index
                required property string type
                required property string fwVer
                required property int state
                required property int progress

                width: list.width
                height: 66

                Box {
                    anchors.fill: parent
                    fillColor: Theme.panelHi
                    strokeColor: Theme.line
                    strokeWidth: 2
                }

                Box {
                    id: iconBox
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 46
                    height: 46
                    fillColor: Theme.accent

                    Icon {
                        anchors.centerIn: parent
                        name: "module"
                        size: 26
                        color: Theme.accentInk
                    }
                }

                Column {
                    anchors.left: iconBox.right
                    anchors.leftMargin: 14
                    anchors.right: action.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Text {
                        width: parent.width
                        text: row.type
                        color: Theme.text
                        font.pixelSize: Theme.fontMd
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: row.state !== Modules.Updating
                        width: parent.width
                        text: qsTr("Firmware v%1").arg(row.fwVer)
                        color: Theme.textDim
                        font.pixelSize: Theme.fontSm
                        elide: Text.ElideRight
                    }
                    Item {
                        visible: row.state === Modules.Updating
                        width: parent.width
                        height: 12
                        Rectangle { anchors.fill: parent; color: Theme.bg; border.width: 1; border.color: Theme.line }
                        Rectangle {
                            width: parent.width * row.progress / 100
                            height: parent.height
                            color: Theme.accent
                        }
                    }
                    Text {
                        visible: row.state === Modules.Updating
                        text: qsTr("Updating… %1%").arg(row.progress)
                        color: Theme.accent
                        font.pixelSize: Theme.fontXs
                    }
                }

                RbButton {
                    id: action
                    width: 120
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "sync"
                    text: qsTr("Update")
                    enabled: row.state === Modules.Ready
                    onClicked: Modules.updateFirmware(row.index)
                }
            }

            Column {
                visible: list.count === 0
                anchors.centerIn: parent
                spacing: 8
                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: "module"
                    size: 40
                    color: Theme.line
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("No modules connected")
                    color: Theme.text
                    font.pixelSize: Theme.fontMd
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("Plug a module into a USB port.")
                    color: Theme.textDim
                    font.pixelSize: Theme.fontSm
                }
            }
        }
    }
}
