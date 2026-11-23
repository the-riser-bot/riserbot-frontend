import QtQuick
import QtQuick.Shapes
import RiserBot

// Speedometer: 270° dial open at the bottom, tick marks, needle, value in the
// middle and label in the bottom gap. Optional subText (e.g. temperature) below.
Item {
    id: root

    property string label: ""
    property real value: 0              // 0..100
    property string valueText: Math.round(value) + "%"
    property string subText: ""
    property color color: Theme.primary

    readonly property real shown: Math.max(0, Math.min(smooth, 100))
    property real smooth: value
    Behavior on smooth { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }

    readonly property color active: shown >= 86 ? Theme.orange : color
    readonly property real startDeg: 135
    readonly property real spanDeg: 270

    implicitWidth: 120
    implicitHeight: 120

    Item {
        id: dial
        readonly property real subH: subLbl.implicitHeight + 2   // always reserved so gauges in a row match
        width: Math.min(root.width, root.height - subH)
        height: width
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(0, (root.height - height - subH) / 2)   // dial + subText centred as one block
        readonly property real r: width / 2
        readonly property real th: Math.max(5, width * 0.085)
        readonly property real arcR: r - th / 2 - 1

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {          // track
                fillColor: "transparent"
                strokeColor: Theme.surfaceContainerHigh
                strokeWidth: dial.th
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: dial.r; centerY: dial.r
                    radiusX: dial.arcR; radiusY: dial.arcR
                    startAngle: root.startDeg
                    sweepAngle: root.spanDeg
                }
            }
            ShapePath {          // value
                fillColor: "transparent"
                strokeColor: root.shown > 0 ? root.active : "transparent"
                strokeWidth: dial.th
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: dial.r; centerY: dial.r
                    radiusX: dial.arcR; radiusY: dial.arcR
                    startAngle: root.startDeg
                    sweepAngle: Math.max(0.01, root.spanDeg * root.shown / 100)
                }
            }
        }

        // tick marks inside the arc
        Repeater {
            model: 11
            Item {
                required property int index
                anchors.centerIn: parent
                width: 1; height: 1
                rotation: root.startDeg + root.spanDeg * index / 10
                Rectangle {
                    x: dial.arcR - dial.th / 2 - dial.width * 0.07
                    y: -height / 2
                    width: dial.width * 0.05
                    height: index % 5 === 0 ? 2 : 1
                    color: Theme.inkSurfaceVariant
                }
            }
        }

        // needle
        Item {
            anchors.centerIn: parent
            width: 1; height: 1
            rotation: root.startDeg + root.spanDeg * root.shown / 100
            Rectangle {
                x: -dial.width * 0.04
                y: -height / 2
                width: dial.arcR - dial.th / 2 - dial.width * 0.1
                height: Math.max(2, dial.width * 0.03)
                radius: height / 2
                color: Theme.inkSurface
            }
        }
        Rectangle {
            anchors.centerIn: parent
            width: dial.width * 0.1; height: width; radius: width / 2
            color: Theme.inkSurface
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: dial.r + dial.r * 0.3
            text: root.valueText
            color: Theme.inkSurface
            font.pixelSize: Math.max(Theme.labelM, Math.round(dial.width * 0.15))
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: dial.r + dial.r * 0.7
            text: root.label
            color: Theme.inkSurfaceVariant
            font.pixelSize: Theme.labelM
        }
    }

    Text {
        id: subLbl
        visible: root.subText !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: dial.bottom
        anchors.topMargin: 2
        text: root.subText
        color: Theme.inkSurfaceVariant
        font.pixelSize: Theme.labelM + 1
    }
}
