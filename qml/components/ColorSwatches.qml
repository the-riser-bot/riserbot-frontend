import QtQuick
import RiserBot

// Nine accent colours: rainbow, white, black.
Item {
    id: root

    property string current: ""
    signal picked(string name)

    implicitHeight: 74

    Row {
        id: row
        x: 12
        width: parent.width - 24
        spacing: 6

        Repeater {
            model: Theme.swatches

            Item {
                id: sw
                required property var modelData
                readonly property bool selected: modelData.name === root.current
                readonly property color pv: modelData.preview

                width: (row.width - 8 * row.spacing) / 9
                height: 46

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

    Text {
        anchors.top: row.bottom
        anchors.topMargin: 8
        x: 14
        text: Theme.accentLabel(root.current)
        color: Theme.primary
        font.pixelSize: Theme.bodyM
    }
}
