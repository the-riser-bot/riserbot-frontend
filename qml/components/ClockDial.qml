import QtQuick
import RiserBot
import "../ClockMath.js" as ClockMath

// Analog clock face: ring, 12 ticks, hour and minute hand (no numerals, no seconds hand).
// Everything scales with the smaller side, so give it a square-ish area.
Item {
    id: root

    property int hour: 0
    property int minute: 0

    readonly property real d: Math.min(width, height)
    implicitWidth: 120
    implicitHeight: 120

    Rectangle {   // ring
        anchors.centerIn: parent
        width: root.d
        height: root.d
        radius: width / 2
        color: "transparent"
        border.width: Math.max(2, root.d * 0.02)
        border.color: Theme.outlineVariant
    }

    Repeater {   // ticks: 12 o'clock-style marks, the quarter hours are longer and heavier
        model: 12
        Item {
            required property int index
            readonly property bool quarter: index % 3 === 0
            anchors.centerIn: parent
            width: 0
            height: 0
            rotation: index * 30
            Rectangle {
                x: -width / 2
                y: -root.d * 0.5 + root.d * 0.07
                width: parent.quarter ? Math.max(3, root.d * 0.03) : Math.max(2, root.d * 0.018)
                height: root.d * (parent.quarter ? 0.09 : 0.05)
                radius: width / 2
                color: parent.quarter ? Theme.inkSurface : Theme.outline
            }
        }
    }

    Item {   // hour hand
        anchors.centerIn: parent
        width: 0
        height: 0
        rotation: ClockMath.hourAngle(root.hour, root.minute)
        Rectangle {
            x: -width / 2
            y: -height + root.d * 0.04
            width: Math.max(4, root.d * 0.045)
            height: root.d * 0.26
            radius: width / 2
            color: Theme.inkSurface
        }
    }

    Item {   // minute hand
        anchors.centerIn: parent
        width: 0
        height: 0
        rotation: ClockMath.minuteAngle(root.minute)
        Rectangle {
            x: -width / 2
            y: -height + root.d * 0.04
            width: Math.max(3, root.d * 0.03)
            height: root.d * 0.38
            radius: width / 2
            color: Theme.primary
        }
    }

    Rectangle {   // hub
        anchors.centerIn: parent
        width: Math.max(7, root.d * 0.07)
        height: width
        radius: width / 2
        color: Theme.primary
    }
}
