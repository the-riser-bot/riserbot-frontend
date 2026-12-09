import QtQuick

// Horizontal page carousel that loops: swipe left/right to change page, and the last page wraps
// round to the first. Child items are the pages; each is sized to this item.
Item {
    id: root

    default property alias content: holder.data

    // false while something sits on top (an App screen): the swipe handler would still see drags there
    // and steal them from the screen's own lists.
    property bool swipeEnabled: true
    property int currentIndex: 0          // follows the position; use go() to change it
    property real pos: 0                  // unbounded page position, animated while snapping
    readonly property int count: holder.children.length

    // The pager hides clicks from items stacked below it, so a nested pager reports taps itself
    // (taps on the pages' own buttons and sliders are not included).
    property bool tappable: false
    readonly property alias pressed: tap.pressed
    signal tapped()

    function wrap(i) { return count > 0 ? ((i % count) + count) % count : 0 }

    // Jump to a page by the shortest way round.
    function go(index) {
        if (count === 0) return
        var d = wrap(index) - wrap(Math.round(pos))
        if (d > count / 2) d -= count
        else if (d < -count / 2) d += count
        snap(Math.round(pos) + d)
    }

    function snap(target) {
        anim.stop()
        anim.to = target
        anim.start()
    }

    function layout() {
        var n = count, w = width
        for (var i = 0; i < n; ++i) {
            var it = holder.children[i]
            var d = i - pos
            d = ((d + n / 2) % n + n) % n - n / 2     // nearest copy in [-n/2, n/2)
            it.width = w
            it.height = height
            it.x = d * w
            it.visible = Math.abs(d) < 1
        }
    }

    onPosChanged: { layout(); currentIndex = wrap(Math.round(pos)) }
    onWidthChanged: layout()
    onHeightChanged: layout()
    Component.onCompleted: { pos = currentIndex; layout() }

    clip: true

    MouseArea { id: tap; anchors.fill: parent; enabled: root.tappable; onClicked: root.tapped() }

    Item { id: holder; anchors.fill: parent }

    NumberAnimation {
        id: anim
        target: root
        property: "pos"
        duration: 260
        easing.type: Easing.OutCubic
    }

    DragHandler {
        id: drag
        target: null
        yAxis.enabled: false
        enabled: root.swipeEnabled
        property real startPos: 0
        onActiveChanged: {
            if (active) {
                anim.stop()
                startPos = root.pos
            } else {
                var flick = Math.max(-0.5, Math.min(0.5, -centroid.velocity.x / root.width * 0.25))
                var t = Math.round(root.pos + flick)
                root.snap(Math.max(Math.round(startPos) - 1, Math.min(Math.round(startPos) + 1, t)))
            }
        }
        onTranslationChanged: if (active) root.pos = startPos - translation.x / root.width
    }
}
