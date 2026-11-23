import QtQuick
import QtQuick.Layouts
import RiserBot

Item {
    id: root

    required property var dialog      // ModuleDialog

    Card {
        anchors.fill: parent
        anchors.margins: Theme.gap
        anchors.topMargin: Theme.insetTop
        anchors.bottomMargin: Theme.insetBottom
        title: qsTr("Expansion modules")

        headerContent: [
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("%n connected", "", Modules.count)
                color: Theme.textDim
                font.pixelSize: Theme.fontXs
            }
        ]

        // Two big buttons: left module / right module. Empty slot = not pressable.
        RowLayout {
            anchors.fill: parent
            spacing: 12

            Repeater {
                model: Modules

                delegate: Item {
                    id: slotBtn
                    required property int index
                    required property bool present
                    required property string type
                    required property string fwVer
                    required property int state
                    required property int progress

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    opacity: present ? 1 : 0.5
                    scale: ma.pressed ? 0.98 : 1
                    Behavior on scale { NumberAnimation { duration: 70 } }

                    Box {
                        anchors.fill: parent
                        fillColor: slotBtn.present && ma.pressed ? Qt.darker(Theme.panelHi, 1.12) : Theme.panelHi
                        strokeColor: slotBtn.present ? Theme.accent : Theme.line
                        strokeWidth: 2
                    }

                    Text {
                        x: 14
                        y: 12
                        text: slotBtn.index === 0 ? qsTr("Left module") : qsTr("Right module")
                        color: Theme.textDim
                        font.pixelSize: Theme.fontSm
                    }

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 32
                        spacing: 10

                        Box {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 72
                            height: 72
                            fillColor: slotBtn.present ? Theme.accent : Theme.panel
                            strokeColor: Theme.line
                            strokeWidth: slotBtn.present ? 0 : 2
                            Icon {
                                anchors.centerIn: parent
                                name: "module"
                                size: 40
                                color: slotBtn.present ? Theme.accentInk : Theme.line
                            }
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: slotBtn.present ? slotBtn.type : qsTr("Not connected")
                            color: slotBtn.present ? Theme.text : Theme.textDim
                            font.pixelSize: Theme.fontLg - 2
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            visible: slotBtn.present && slotBtn.state !== Modules.Updating
                            text: qsTr("Firmware v%1").arg(slotBtn.fwVer)
                            color: Theme.textDim
                            font.pixelSize: Theme.fontSm
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            visible: slotBtn.present && slotBtn.state === Modules.Updating
                            text: qsTr("Updating… %1%").arg(slotBtn.progress)
                            color: Theme.accent
                            font.pixelSize: Theme.fontSm
                        }
                    }

                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        enabled: slotBtn.present
                        onClicked: root.dialog.open(slotBtn.index)
                    }
                }
            }
        }
    }
}
