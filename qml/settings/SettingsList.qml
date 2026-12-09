import QtQuick
import RiserBot

// Category rail of Settings: one icon per category, all visible at once; the current one is filled.
Item {
    id: root

    property int currentIndex: -1
    signal open(int index)

    // same order as SettingsPage.details
    readonly property var icons: ["wifi", "cloud", "bell", "monitor", "palette", "sliders", "info", "key"]

    Column {
        anchors.fill: parent

        Repeater {
            model: root.icons

            Item {
                id: row
                required property string modelData
                required property int index
                readonly property bool selected: index === root.currentIndex
                width: parent.width
                height: root.height / root.icons.length

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.shapeLg
                    color: Theme.secondaryContainer
                    visible: row.selected
                }
                Rectangle {   // state layer
                    anchors.fill: parent
                    radius: Theme.shapeLg
                    color: Theme.inkSurface
                    opacity: ma.pressed ? Theme.statePressed : 0
                }
                Icon {
                    anchors.centerIn: parent
                    name: row.modelData
                    size: 24
                    color: row.selected ? Theme.inkSecondaryContainer : Theme.inkSurfaceVariant
                }
                MouseArea { id: ma; anchors.fill: parent; onClicked: root.open(row.index) }
            }
        }
    }
}
