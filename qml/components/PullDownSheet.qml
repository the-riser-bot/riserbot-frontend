import QtQuick

// Sheet that drops down from the top edge. Only a drag that starts in the top edge strip (edgeHeight)
// and goes down past openThreshold opens it; taps and horizontal drags in the strip reach whatever is
// below. While open, a tap on the scrim closes it, and a drag up on the panel closes it.
//
//   drag down in the edge strip, past openThreshold
//     |
//     v
//   open(): opened = true, the panel slides in, the scrim fades in
//     |
//     +--> tap on the scrim outside the panel, or drag up on the panel past openThreshold
//     |
//     v
//   close(): opened = false, the panel slides out and the scrim fades out (both hidden at rest)
Item {
    id: root

    property bool opened: false
    property bool gestureEnabled: true
    property int edgeHeight: 24          // height of the top strip that starts the pull-down
    property int openThreshold: 40       // how far the drag must go before it opens / closes
    property color scrimColor: "transparent"   // the owner sets it (QuickPanel: Theme.scrim)

    // The panel's height follows its content (each child's implicit height when it has no height).
    default property alias content: panel.data

    function open() { opened = true }
    function close() { opened = false }

    // Scrim: covers the whole stage while open; a tap outside the panel closes the sheet.
    Rectangle {
        anchors.fill: parent
        color: root.scrimColor
        opacity: root.opened ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 250 } }

        MouseArea {
            anchors.fill: parent
            enabled: root.opened
            onClicked: (mouse) => { if (mouse.y > panel.y + panel.height) root.close() }
        }
    }

    // Top strip: a drag down opens the sheet. A MouseArea, not a DragHandler: a pointer handler
    // accepts the press, so a tap would never reach the item below. propagateComposedEvents passes
    // the click (a tap) on to the item below, while this area still tracks the drag.
    MouseArea {
        width: root.width
        height: root.edgeHeight
        enabled: root.gestureEnabled && !root.opened
        propagateComposedEvents: true
        property real pressY: 0
        onPressed: (mouse) => { pressY = mouse.y }
        onPositionChanged: (mouse) => { if (mouse.y - pressY >= root.openThreshold) root.open() }
    }

    // Panel: slides down from above the top edge; content is placed inside it.
    Item {
        id: panel
        width: root.width
        height: childrenRect.y + childrenRect.height
        y: root.opened ? 0 : -height
        visible: y > -height
        Behavior on y { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

        DragHandler {
            target: null
            xAxis.enabled: false
            yAxis.enabled: true
            enabled: root.opened
            onTranslationChanged: if (active && translation.y <= -root.openThreshold) root.close()
        }
    }
}
