import QtQuick
import QtQuick.Shapes
import RiserBot

// Line chart of the latest `capacity` samples (newest at the right edge).
Item {
    id: root

    property var values: []
    property real maxValue: 100
    property int capacity: 60
    property color color: Theme.accent

    readonly property var points: {
        const n = values.length
        const out = []
        if (n < 2 || width <= 0)
            return out
        const stepX = width / (capacity - 1)
        const off = capacity - n
        for (let i = 0; i < n; ++i) {
            const v = Math.max(0, Math.min(values[i] / maxValue, 1))
            out.push(Qt.point((off + i) * stepX, 2 + (1 - v) * (height - 4)))
        }
        return out
    }

    readonly property var fillPoints: {
        if (points.length < 2)
            return []
        const a = points.slice()
        a.push(Qt.point(points[points.length - 1].x, height))
        a.push(Qt.point(points[0].x, height))
        return a
    }

    // baseline + faint grid
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 1; color: Theme.line; opacity: 0.45 }

    Shape {
        anchors.fill: parent

        ShapePath {
            fillColor: Qt.alpha(root.color, 0.14)
            strokeColor: "transparent"
            PathPolyline { path: root.fillPoints }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.color
            strokeWidth: 2
            joinStyle: ShapePath.MiterJoin
            PathPolyline { path: root.points }
        }
    }
}
