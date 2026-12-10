import QtQuick
import RiserBot

// Nine accent colours (rainbow, white, black) in a 3x3 grid, used by PickerDialog.
Item {
    id: root

    property string current: ""
    signal picked(string name)

    implicitHeight: grid.implicitHeight

    Grid {
        id: grid
        width: parent.width
        columns: 3
        spacing: 12

        Repeater {
            model: Theme.swatches

            Item {
                id: sw
                required property var modelData
                readonly property bool selected: modelData.name === root.current
                readonly property color pv: modelData.preview

                width: (grid.width - 2 * grid.spacing) / 3
                height: 56

                scale: ma.pressed ? 0.94 : 1
                Behavior on scale { NumberAnimation { duration: 70 } }

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.shapeMd
                    color: sw.pv
                    border.width: sw.selected ? 3 : 1
                    border.color: sw.selected ? Theme.inkSurface : Theme.outlineVariant
                }
                Icon {
                    visible: sw.selected
                    anchors.centerIn: parent
                    name: "check"
                    size: 22
                    color: (0.299 * sw.pv.r + 0.587 * sw.pv.g + 0.114 * sw.pv.b) > 0.58 ? Qt.darker(sw.pv, 5) : Qt.lighter(sw.pv, 5)
                }
                MouseArea { id: ma; anchors.fill: parent; onClicked: root.picked(sw.modelData.name) }
            }
        }
    }
}
