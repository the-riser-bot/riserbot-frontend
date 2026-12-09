import QtQuick
import QtQuick.Shapes
import RiserBot

// Running-track gauge: a stadium (two straights joined by half circles) that fills clockwise from the
// top centre. Children sit inside it, centred. When the item is square it is a plain ring.
Item {
    id: root

    property real progress: 0          // 0..1, fraction of the track shown
    property color color: Theme.primary
    property real thickness: 8
    default property alias content: holder.data

    // Centre line of the stroke
    readonly property real inset: thickness / 2 + 2
    readonly property real r: Math.max(1, height / 2 - inset)            // radius of the end arcs
    readonly property real straight: Math.max(0, width - height)         // length of each straight
    readonly property real perimeter: 2 * straight + 2 * Math.PI * r
    readonly property real xLeft: inset + r
    readonly property real xRight: width - inset - r
    readonly property real yTop: inset
    readonly property real yBottom: height - inset

    // Closed track starting at the top centre, clockwise
    component Track: ShapePath {
        fillColor: "transparent"
        strokeWidth: root.thickness
        startX: root.width / 2
        startY: root.yTop
        PathLine { x: root.xRight; y: root.yTop }
        PathArc { x: root.xRight; y: root.yBottom; radiusX: root.r; radiusY: root.r; direction: PathArc.Clockwise }
        PathLine { x: root.xLeft; y: root.yBottom }
        PathArc { x: root.xLeft; y: root.yTop; radiusX: root.r; radiusY: root.r; direction: PathArc.Clockwise }
        PathLine { x: root.width / 2; y: root.yTop }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        Track { strokeColor: Theme.secondaryContainer }
        Track {
            readonly property real shown: root.perimeter * Math.min(root.progress, 0.999)
            strokeColor: root.progress > 0 ? root.color : "transparent"
            capStyle: ShapePath.RoundCap
            strokeStyle: ShapePath.DashLine
            // dash lengths are in units of the stroke width; a round cap adds half a width at each end
            dashPattern: [Math.max(0.01, shown / root.thickness - 1), root.perimeter / root.thickness]
        }
    }

    Item {
        id: holder
        anchors.fill: parent
    }
}
