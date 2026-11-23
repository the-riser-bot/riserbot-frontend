import QtQuick
import RiserBot

// Plain rectangle with a fill and an optional inside border.
Rectangle {
    id: root

    property color fillColor: Theme.surfaceContainer
    property color strokeColor: "transparent"
    property real strokeWidth: 0

    color: fillColor
    border.color: strokeColor
    border.width: strokeWidth > 0 ? strokeWidth : 0
}
