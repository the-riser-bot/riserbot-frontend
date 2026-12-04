import QtQuick
import RiserBot

// Fluent-style surface: flat fill, and a 1 px hairline border. Built from plain rectangles (no shader or offscreen layer, cheap on the Pi).
// Used by Card, the settings category rail and dialogs. Size it like any Item; children go on top.
// A transparent fill draws nothing.
Item {
    id: root

    property color fillColor: Theme.cardFill
    property int radius: Theme.shapeSm
    property real pressedOpacity: 0          // press state layer, driven by the owner
    default property alias content: inner.data

    readonly property bool drawn: fillColor.a > 0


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
