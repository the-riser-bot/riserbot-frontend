import QtQuick
import QtQuick.Shapes
import RiserBot

// Gauge ring with a dashed outer scale; children are centred inside it.
Item {
    id: root

    property real progress: 0          // 0..1, fraction of the ring shown
    property color color: Theme.accent
    property real thickness: 10
    default property alias content: holder.data

    Shape {
        anchors.fill: parent

        // dashed outer scale
        ShapePath {
            fillColor: "transparent"
            strokeColor: Theme.line
            strokeWidth: 4
            strokeStyle: ShapePath.DashLine
            dashPattern: [0.5, 2.2]
            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.width / 2 - 2
                radiusY: root.height / 2 - 2
                startAngle: -90
                sweepAngle: 360
            }
        }
        // track
        ShapePath {
            fillColor: "transparent"
            strokeColor: Theme.panelHi
            strokeWidth: root.thickness
            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.width / 2 - 4 - root.thickness / 2 - 3
                radiusY: root.height / 2 - 4 - root.thickness / 2 - 3
                startAngle: -90
                sweepAngle: 360
            }
        }
        // value
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.progress > 0 ? root.color : "transparent"
            strokeWidth: root.thickness
            capStyle: ShapePath.FlatCap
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
