import QtQuick
import RiserBot

// Fluent-style surface: layered shadow, a flat fill, and a 1 px hairline border. Built from plain rectangles (no shader or offscreen layer, cheap on the Pi).
// Used by Card, the settings category rail and dialogs. Size it like any Item; children go on top.
// A transparent fill draws nothing. `elevation` scales the shadow (1 = card, 2 = dialog).
Item {
    id: root

    property color fillColor: Theme.cardFill
    property int radius: Theme.shapeSm
    property real elevation: 1
    property real pressedOpacity: 0          // press state layer, driven by the owner
    default property alias content: inner.data

    readonly property bool drawn: fillColor.a > 0

    Repeater {
        model: [   // grow = how far past the edge, dy = downward shift, a = opacity of that layer
            { grow: 6, dy: 4, a: 0.025 }, { grow: 4, dy: 3, a: 0.03 }, { grow: 2, dy: 2, a: 0.035 },
            { grow: 1, dy: 1, a: 0.05 }
        ]

        Rectangle {
            required property var modelData
            visible: root.drawn
            x: -modelData.grow * root.elevation
            y: (modelData.dy - modelData.grow) * root.elevation
            width: root.width + 2 * modelData.grow * root.elevation
            height: root.height + 2 * modelData.grow * root.elevation
            radius: root.radius + modelData.grow * root.elevation
            color: "#000000"
            opacity: Theme.dark ? modelData.a * 3 : modelData.a
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.fillColor
        border.width: root.drawn ? 1 : 0
        border.color: Theme.dark ? "#1affffff" : "#14000000"

        Rectangle {   // state layer
            anchors.fill: parent
            radius: parent.radius
            color: Theme.inkSurface
            opacity: root.pressedOpacity
        }
    }
    Item { id: inner; anchors.fill: parent }
}
