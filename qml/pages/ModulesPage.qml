import QtQuick
import QtQuick.Layouts
import RiserBot

// Master-detail (Android settings style): connected modules on the left (2), the selected one on the right (3).
Item {
    id: root

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.gap
        anchors.topMargin: Theme.insetTop
        anchors.bottomMargin: Theme.insetBottom
        spacing: Theme.gap

        // ---- list of connected modules ----
        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 2
            title: qsTr("Expansion modules")

            headerContent: [
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("%n connected", "", Modules.count)
                    color: Theme.inkSurfaceVariant
                    font.pixelSize: Theme.labelM
                }
            ]

            ListView {
                id: list
                anchors.fill: parent
                clip: true
                model: Modules
                boundsBehavior: Flickable.StopAtBounds

                delegate: Item {
                    id: row
                    required property int index
                    required property string moduleId
                    required property string type
                    required property string fwVer
                    required property int fwState
                    required property int progress

                    width: ListView.view.width
                    height: item.implicitHeight

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.shapeLg
                        color: Theme.secondaryContainer
                        visible: row.ListView.isCurrentItem
                    }
                    SettingItem {
                        id: item
                        width: parent.width
                        icon: "module"
                        title: row.type
                        summary: row.fwState === Modules.Updating
                                 ? qsTr("Updating… %1%").arg(row.progress)
                                 : qsTr("Firmware v%1").arg(row.fwVer)
                        chevron: true
                        onClicked: list.currentIndex = row.index
                    }
                }
            }
        }

        // ---- details of the selected module ----
        Card {
            id: detail

            readonly property var cur: list.currentItem
            readonly property bool updating: cur !== null && cur.fwState === Modules.Updating

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 3
            title: qsTr("Details")

            ColumnLayout {
                anchors.fill: parent
                spacing: 14
                visible: detail.cur !== null

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    Box {
                        Layout.preferredWidth: 56
                        Layout.preferredHeight: 56
                        radius: Theme.shapeLg
                        fillColor: Theme.primaryContainer
                        Icon {
                            anchors.centerIn: parent
                            name: "module"
                            size: 30
                            color: Theme.inkPrimaryContainer
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text {
                            Layout.fillWidth: true
                            text: detail.cur ? detail.cur.type : ""
                            color: Theme.inkSurface
                            font.pixelSize: Theme.titleL
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: qsTr("Firmware v%1").arg(detail.cur ? detail.cur.fwVer : "")
                            color: Theme.inkSurfaceVariant
                            font.pixelSize: Theme.bodyM
                            elide: Text.ElideRight
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: qsTr("ID: %1").arg(detail.cur ? detail.cur.moduleId : "")
                    color: Theme.inkSurfaceVariant
                    font.pixelSize: Theme.bodyM
                    elide: Text.ElideRight
                }

                // progress while updating
                ColumnLayout {
                    visible: detail.updating
                    Layout.fillWidth: true
                    spacing: 6
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 6
                        Rectangle { anchors.fill: parent; radius: height / 2; color: Theme.secondaryContainer }
                        Rectangle {
                            width: parent.width * (detail.cur ? detail.cur.progress : 0) / 100
                            height: parent.height
                            radius: height / 2
                            color: Theme.primary
                        }
                    }
                    Text {
                        text: qsTr("Updating… %1%").arg(detail.cur ? detail.cur.progress : 0)
                        color: Theme.primary
                        font.pixelSize: Theme.labelM
                    }
                }

                Item { Layout.fillHeight: true }

                RbButton {
                    Layout.alignment: Qt.AlignRight
                    kind: "primary"
                    icon: "sync"
                    text: qsTr("Update firmware")
                    enabled: detail.cur !== null && detail.cur.fwState === Modules.Ready
                    onClicked: Modules.updateFirmware(detail.cur.moduleId)
                }
            }

            // nothing plugged in
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 10
                visible: detail.cur === null

                Icon {
                    Layout.alignment: Qt.AlignHCenter
                    name: "module"
                    size: 40
                    color: Theme.outline
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: qsTr("No module connected")
                    color: Theme.inkSurfaceVariant
                    font.pixelSize: Theme.bodyL
                }
            }
        }
    }
}
