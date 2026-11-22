import QtQuick
import RiserBot

// One sticker in the background collage. Until real artwork exists it shows a frame
// (ring / square / burst / none) with a cross inside; set `source` to an image to replace it.
Item {
    id: root

    property string kind: "ring"        // ring | square | burst | cross
    property string source: ""          // image URL; empty = placeholder cross
    property bool accented: false
    property real strength: 0.1         // overall opacity

    readonly property color tint: accented ? Theme.accent : Theme.textDim

    opacity: strength

    // frames
    Rectangle {
        visible: root.kind === "ring"
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: 3
        border.color: root.tint
    }
    Rectangle {
        visible: root.kind === "square"
        anchors.fill: parent
        color: "transparent"
        border.width: 3
        border.color: root.tint
    }
    Repeater {
        model: root.kind === "burst" ? 4 : 0
        Rectangle {
            required property int index
            anchors.centerIn: parent
            width: root.width
            height: 3
            rotation: index * 45
            color: root.tint
        }
    }

    // artwork, once there is some
    Image {
        visible: root.source !== ""
        anchors.fill: parent
        source: root.source
        fillMode: Image.PreserveAspectFit
        smooth: true
    }

    // placeholder icon: a cross
    Item {
        visible: root.source === ""
        anchors.centerIn: parent
        width: root.width * 0.5
        height: width

        Rectangle { anchors.centerIn: parent; width: parent.width * 1.4; height: 4; rotation: 45; color: root.tint }
        Rectangle { anchors.centerIn: parent; width: parent.width * 1.4; height: 4; rotation: -45; color: root.tint }
    }
}
