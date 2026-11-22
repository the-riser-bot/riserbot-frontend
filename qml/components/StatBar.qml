import QtQuick
import RiserBot

// Segmented gauge: "RAM ▰▰▰▰▱▱▱ 62%"
Item {
    id: root

    property string label: ""
    property real value: 0              // 0..100
    property string valueText: Math.round(value) + "%"
    property color color: Theme.accent

    readonly property int segments: 22

    implicitHeight: 20

    Text {
        id: lbl
        width: 50
        text: root.label
        color: Theme.textDim
        font.pixelSize: Theme.fontXs + 1
        anchors.verticalCenter: parent.verticalCenter
    }

    Item {
        id: segs
        anchors.left: lbl.right
        anchors.right: val.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        height: 12

        Repeater {
            model: root.segments

            Rectangle {
                required property int index
                readonly property real segW: (segs.width - (root.segments - 1) * 3) / root.segments
                readonly property bool lit: index < Math.round(Math.max(0, Math.min(root.value, 100)) / 100 * root.segments)

                x: index * (segW + 3)
                width: segW
                height: 12
                color: lit ? (index >= root.segments * 0.86 ? Theme.orange : root.color) : Theme.panelHi
            }
        }
    }

    Text {
        id: val
        width: 52
        text: root.valueText
        color: Theme.text
        font.pixelSize: Theme.fontXs + 1
        horizontalAlignment: Text.AlignRight
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
    }
}
