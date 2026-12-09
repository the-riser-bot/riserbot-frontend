import QtQuick
import QtQuick.Shapes
import RiserBot

// Countdown outline: a rounded rectangle (a stadium when `cornerRadius` is half the height) whose stroke
// fills clockwise from the top centre. With progress 0 only the track shows, so the same item is also a
// plain thick card border. Children are centred inside.
Item {
    id: root

    property real progress: 0          // 0..1, fraction of the outline shown
    property color color: Theme.primary
    property color colorEnd: Qt.lighter(color, 1.35)
    property int segments: 16
    property color trackColor: Theme.secondaryContainer
    property real thickness: 8
    property real margin: 2            // gap between the item edge and the stroke
    property real cornerRadius: height / 2
    default property alias content: holder.data

    // Centre line of the stroke
    readonly property real inset: thickness / 2 + margin
    readonly property real r: Math.max(1, Math.min(cornerRadius - inset, width / 2 - inset, height / 2 - inset))
    readonly property real hStraight: Math.max(0, width - 2 * inset - 2 * r)
    readonly property real vStraight: Math.max(0, height - 2 * inset - 2 * r)
    readonly property real perimeter: 2 * hStraight + 2 * vStraight + 2 * Math.PI * r
    readonly property real xLeft: inset + r
    readonly property real xRight: width - inset - r
    readonly property real yTop: inset
    readonly property real yBottom: height - inset

    // Closed outline starting at the top centre, clockwise
    component Outline: ShapePath {
        fillColor: "transparent"
        strokeWidth: root.thickness
        startX: root.width / 2
        startY: root.yTop
        PathLine { x: root.xRight; y: root.yTop }
        PathArc { x: root.width - root.inset; y: root.yTop + root.r; radiusX: root.r; radiusY: root.r; direction: PathArc.Clockwise }
        PathLine { x: root.width - root.inset; y: root.yBottom - root.r }
        PathArc { x: root.xRight; y: root.yBottom; radiusX: root.r; radiusY: root.r; direction: PathArc.Clockwise }
        PathLine { x: root.xLeft; y: root.yBottom }
        PathArc { x: root.inset; y: root.yBottom - root.r; radiusX: root.r; radiusY: root.r; direction: PathArc.Clockwise }
        PathLine { x: root.inset; y: root.yTop + root.r }
        PathArc { x: root.xLeft; y: root.yTop; radiusX: root.r; radiusY: root.r; direction: PathArc.Clockwise }
        PathLine { x: root.width / 2; y: root.yTop }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        Outline { strokeColor: root.trackColor }
    }

    // Progress stroke, drawn as `segments` consecutive arcs so the colour can shade from `color` (top centre)
    // to `colorEnd` (all the way round); a ShapePath stroke itself cannot take a gradient.
    Repeater {
        model: root.segments
        Shape {
            id: seg
            required property int index
            readonly property real segLen: root.perimeter / root.segments
            readonly property real shown: Math.max(0, Math.min(1, Math.min(root.progress, 0.999) * root.segments - index)) * segLen
            anchors.fill: parent
            visible: shown > 0
            Outline {
                strokeColor: Qt.tint(root.color, Qt.rgba(root.colorEnd.r, root.colorEnd.g, root.colorEnd.b,
                                                         (seg.index + 0.5) / root.segments))
                // dash lengths and offset are in units of the stroke width: one dash (+1 px overlap against
                // seams) shifted along the path to this segment, then a gap longer than the outline
                dashPattern: [Math.max(0.5, (seg.shown + 1) / root.thickness), root.perimeter / root.thickness]
                // a negative offset hangs the renderer, so start `index` segments in by going round the pattern the other way
                dashOffset: seg.index > 0 ? (seg.shown + 1 + root.perimeter - seg.index * seg.segLen) / root.thickness : 0
                strokeStyle: ShapePath.DashLine
            }
        }
    }

    Item {
        id: holder
        anchors.fill: parent
    }
}
