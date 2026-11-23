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
                color: Theme.inkSurfaceVariant
                font.pixelSize: Theme.labelM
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
                        radius: Theme.shapeLg
                        fillColor: slotBtn.present && ma.pressed ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
                        strokeColor: slotBtn.present ? Theme.primary : Theme.outlineVariant
                        strokeWidth: slotBtn.present ? 2 : 1
                    }

                    Text {
                        x: 14
                        y: 12
                        text: slotBtn.index === 0 ? qsTr("Left module") : qsTr("Right module")
                        color: Theme.inkSurfaceVariant
                        font.pixelSize: Theme.bodyM
                    }

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 32
                        spacing: 10

                        Box {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 72
                            height: 72
                            radius: Theme.shapeLg
                            fillColor: slotBtn.present ? Theme.primaryContainer : Theme.surfaceContainer
                            Icon {
                                anchors.centerIn: parent
                                name: "module"
                                size: 40
                                color: slotBtn.present ? Theme.inkPrimaryContainer : Theme.outline
                            }
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: slotBtn.present ? slotBtn.type : qsTr("Not connected")
                            color: slotBtn.present ? Theme.inkSurface : Theme.inkSurfaceVariant
                            font.pixelSize: Theme.headlineS - 2
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            visible: slotBtn.present && slotBtn.state !== Modules.Updating
                            text: qsTr("Firmware v%1").arg(slotBtn.fwVer)
                            color: Theme.inkSurfaceVariant
                            font.pixelSize: Theme.bodyM
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            visible: slotBtn.present && slotBtn.state === Modules.Updating
                            text: qsTr("Updating… %1%").arg(slotBtn.progress)
                            color: Theme.primary
                            font.pixelSize: Theme.bodyM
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
