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
    Behavior on opacity { NumberAnimation { duration: Theme.durShort } }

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

    DialogSurface {
        anchors.fill: parent
        surfaceWidth: 460
        title: root.slot === 0 ? qsTr("Left module") : qsTr("Right module")
        onDismissed: root.close()     // tap outside = close (ignored while updating)

        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            Rectangle {
                Layout.preferredWidth: 56
                Layout.preferredHeight: 56
                radius: Theme.shapeLg
                color: Theme.primaryContainer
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
                    text: root.info.type || ""
                    color: Theme.inkSurface
                    font.pixelSize: Theme.titleL
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    text: qsTr("Firmware v%1").arg(root.info.fwVer || "")
                    color: Theme.inkSurfaceVariant
                    font.pixelSize: Theme.bodyM
                    elide: Text.ElideRight
                }
            }
        }

        // progress while updating
        ColumnLayout {
            visible: root.updating
            Layout.fillWidth: true
            spacing: 6
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 6
                Rectangle { anchors.fill: parent; radius: height / 2; color: Theme.secondaryContainer }
                Rectangle {
                    width: parent.width * (root.info.progress || 0) / 100
                    height: parent.height
                    radius: height / 2
                    color: Theme.primary
                }
            }
            Text {
                text: qsTr("Updating… %1%").arg(root.info.progress || 0)
                color: Theme.primary
                font.pixelSize: Theme.labelM
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 8
            spacing: 8

            Item { Layout.fillWidth: true }
            RbButton {
                kind: "text"
                text: qsTr("Close")
                enabled: !root.updating
                onClicked: root.close()
            }
            RbButton {
                kind: "primary"
                icon: "sync"
                text: qsTr("Update firmware")
                enabled: root.info.state === Modules.Ready
                onClicked: Modules.updateFirmware(root.slot)
            }
        }
    }
}
