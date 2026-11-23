import QtQuick
import QtQuick.Layouts
import RiserBot

// Dimmed in-scene modal for one expansion module (slot 0 = left, 1 = right): firmware update.
Item {
    id: root

    property int slot: 0
    property var info: ({})
    readonly property bool updating: info.state === Modules.Updating

    visible: opacity > 0
    opacity: 0
    Behavior on opacity { NumberAnimation { duration: 110 } }

    function open(slot) {
        root.slot = slot
        root.refresh()
        root.opacity = 1
    }
    function close() {
        if (!root.updating)
            root.opacity = 0
    }
    function refresh() {
        root.info = Modules.get(root.slot)
        if (!root.info.present)
            root.opacity = 0     // unplugged while open
    }

    Connections {
        target: Modules
        function onDataChanged() { root.refresh() }
    }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.72
        MouseArea { anchors.fill: parent; onClicked: root.close() }   // tap outside = close
    }

    Card {
        width: 460
        height: col.implicitHeight + 38 + 24
        anchors.centerIn: parent
        title: root.slot === 0 ? qsTr("Left module") : qsTr("Right module")

        MouseArea { anchors.fill: parent }   // keep taps inside the card from closing

        ColumnLayout {
            id: col
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                Box {
                    Layout.preferredWidth: 56
                    Layout.preferredHeight: 56
                    fillColor: Theme.accent
                    Icon {
                        anchors.centerIn: parent
                        name: "module"
                        size: 30
                        color: Theme.accentInk
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Text {
                        Layout.fillWidth: true
                        text: root.info.type || ""
                        color: Theme.text
                        font.pixelSize: Theme.fontLg - 2
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Firmware v%1").arg(root.info.fwVer || "")
                        color: Theme.textDim
                        font.pixelSize: Theme.fontSm
                        elide: Text.ElideRight
                    }
                }
            }

            // progress while updating
            ColumnLayout {
                visible: root.updating
                Layout.fillWidth: true
                spacing: 4
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 12
                    Rectangle { anchors.fill: parent; color: Theme.bg; border.width: 1; border.color: Theme.line }
                    Rectangle {
                        width: parent.width * (root.info.progress || 0) / 100
                        height: parent.height
                        color: Theme.accent
                    }
                }
                Text {
                    text: qsTr("Updating… %1%").arg(root.info.progress || 0)
                    color: Theme.accent
                    font.pixelSize: Theme.fontXs
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 8
                spacing: 10

                RbButton {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    text: qsTr("Close")
                    enabled: !root.updating
                    onClicked: root.close()
                }
                RbButton {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    kind: "primary"
                    icon: "sync"
                    text: qsTr("Update firmware")
                    enabled: root.info.state === Modules.Ready
                    onClicked: Modules.updateFirmware(root.slot)
                }
            }
        }
    }
}
