import QtQuick
import QtQuick.Shapes
import RiserBot

// Diagonal hatching, clipped to its box.
Item {
    id: root

    property color color: Theme.accent
    property real step: 9
    property real lineWidth: 2

    clip: true

    readonly property var lines: {
        const out = []
        for (let x = -height; x < width; x += step)
            out.push([Qt.point(x, height), Qt.point(x + height, 0)])
        return out
    }

    Shape {
        anchors.fill: parent

        ShapePath {
            fillColor: "transparent"
            strokeColor: root.color
            strokeWidth: root.lineWidth
            PathMultiline { paths: root.lines }
        }
    }
}
