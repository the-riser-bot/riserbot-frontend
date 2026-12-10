import QtQuick

// The strip along the top edge that pulls a PullDownSheet down. Put it *under* everything else
// (z: -1): items above it still get their taps and press feedback, and its DragHandler sees the
// press anyway and takes over once the finger moves down.
//
//   press in the top strip (sheet.edgeHeight)
//     |
//     +--> released without moving ──> the item on top gets the click; nothing happens here
//     |
//     v  moved down
//   past sheet.openThreshold ──> sheet.open()
Item {
    id: root

    required property var sheet

    width: parent ? parent.width : 0
    height: sheet.edgeHeight
    z: -1

    DragHandler {
        target: null
        xAxis.enabled: false
        enabled: root.sheet.gestureEnabled && !root.sheet.opened
        onTranslationChanged: if (active && translation.y >= root.sheet.openThreshold) root.sheet.open()
    }
}
