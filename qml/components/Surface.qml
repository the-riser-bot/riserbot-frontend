import QtQuick
import RiserBot

// Fluent-style surface: flat fill, and a 1 px hairline border. Built from plain rectangles (no shader or offscreen layer, cheap on the Pi).
// Used by Card, the settings category rail and dialogs. Size it like any Item; children go on top.
// A transparent fill draws nothing.
Item {
    id: root

    property color fillColor: Theme.cardFill
    property int radius: Theme.shapeLg
    property real pressedOpacity: 0          // press state layer, driven by the owner
    property real borderWidth: 1
    property color borderColor: Theme.dark ? "#1affffff" : "#14000000"
    default property alias content: inner.data

    readonly property bool drawn: fillColor.a > 0


    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.fillColor
        border.width: root.drawn ? root.borderWidth : 0
        border.color: root.borderColor

        Rectangle {   // state layer
            anchors.fill: parent
            radius: parent.radius
            color: Theme.inkSurface
            opacity: root.pressedOpacity
        }
    }
    Item { id: inner; anchors.fill: parent }
}
