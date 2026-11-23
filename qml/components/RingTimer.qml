import QtQuick
import QtQuick.Shapes
import RiserBot

// Gauge ring with a dashed outer scale; children are centred inside it.
Item {
    id: root

    property real progress: 0          // 0..1, fraction of the ring shown
    property color color: Theme.primary
    property real thickness: 8
    default property alias content: holder.data

    Shape {
        anchors.fill: parent

        // track
        ShapePath {
            fillColor: "transparent"
            strokeColor: Theme.secondaryContainer
            strokeWidth: root.thickness
            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.width / 2 - root.thickness / 2 - 2
                radiusY: root.height / 2 - root.thickness / 2 - 2
                startAngle: -90
                sweepAngle: 360
            }
        }
        // value
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.progress > 0 ? root.color : "transparent"
            strokeWidth: root.thickness
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.width / 2 - 4 - root.thickness / 2 - 3
                radiusY: root.height / 2 - 4 - root.thickness / 2 - 3
                startAngle: -90
                sweepAngle: 360 * Math.min(root.progress, 0.999)
            }
        }
    }

    Item {
        id: holder
        anchors.fill: parent
    }
}
