import QtQuick
import RiserBot

// One App screen at a time, slid in from the right over the page carousel.
//
// Screen content contract (the loaded item may provide any of these):
//   property int topInset            top padding the content should keep (set to Theme.gap)
//   property string screenTitle      title bar text
//   property string screenIcon       title bar icon
//   function back(): bool            handle "back" itself (true = consumed, screen stays open)
//
// Leave a screen with the back arrow or by swiping left (>= 80 px, mostly horizontal). Items that
// handle horizontal drags themselves set `blocksSwipeBack: true` (see RbSlider).
Item {
    id: root

    required property var picker
    required property var dialog
    property var wifiDialog: null
    property bool swipeLocked: false          // true while a full-screen overlay is open

    // name: "weather" | "calendar" | "settings" | "pomodoro"   params: { section: int } (settings only)
    function open(name, params) {
        root._params = params || ({})
        const c = root.componentFor(name)
        if (c === null)
            console.warn("ScreenStack: unknown screen '" + name + "'")
        root.current = name
        loader.sourceComponent = c
        root.shown = true
    }
    function back() {
        if (!root.shown)
            return
        const it = loader.item
        if (it && typeof it.back === "function" && it.back() === true)
            return
        root.shown = false
    }

    readonly property bool active: shown
    property bool shown: false
    property string current: ""
    property var _params: ({})

    visible: holder.x < width

    function componentFor(name) {
        switch (name) {
        case "weather":  return weatherC
        case "calendar": return calendarC
        case "settings": return settingsC
        case "pomodoro": return pomodoroC
        default:         return null
        }
    }

    Component { id: weatherC;  WeatherPage {} }
    Component { id: calendarC; CalendarPage {} }
    Component { id: settingsC;  SettingsPage { picker: root.picker; dialog: root.dialog; wifiDialog: root.wifiDialog } }
    Component { id: pomodoroC;  SettingsPomodoro { picker: root.picker; dialog: root.dialog } }

    // True when the press point lies on an item that wants its own horizontal drags.
    function blockedAt(x, y) {
        const p = root.mapToItem(holder, x, y)
        let cur = holder, cx = p.x, cy = p.y
        while (true) {
            const c = cur.childAt(cx, cy)
            if (!c)
                return false
            const q = cur.mapToItem(c, cx, cy)
            cur = c; cx = q.x; cy = q.y
            if (cur.blocksSwipeBack === true)
                return true
        }
    }

    Item {
        id: holder
        width: root.width
        height: root.height
        x: root.shown ? 0 : root.width
        Behavior on x {
            NumberAnimation {
                duration: Theme.durMedium
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.easeStandard
            }
        }
        onXChanged: if (x >= root.width && !root.shown) {
            loader.sourceComponent = null
            root.current = ""
        }

        AppScreen {
            anchors.fill: parent
            title: loader.item && loader.item.screenTitle !== undefined ? loader.item.screenTitle : ""
            icon: loader.item && loader.item.screenIcon !== undefined ? loader.item.screenIcon : ""
            onBackRequested: root.back()

            Loader {
                id: loader
                anchors.fill: parent
                onLoaded: {
                    if (item.topInset !== undefined)
                        item.topInset = Theme.gap
                    if (root._params.section !== undefined && root._params.section >= 0
                            && typeof item.openSection === "function")
                        item.openSection(root._params.section)
                }
            }
        }
    }

    // Swipe right to go back
    PointHandler {
        id: press
        property bool onBlocker: false
        onActiveChanged: if (active) onBlocker = root.blockedAt(point.position.x, point.position.y)
    }
    DragHandler {
        id: swipe
        target: null
        yAxis.enabled: false
        enabled: root.shown && !press.onBlocker && !root.swipeLocked
        onActiveChanged: {
            if (active)
                return
            const dx = centroid.position.x - centroid.pressPosition.x
            const dy = centroid.position.y - centroid.pressPosition.y

            if (dx >= 80 && Math.abs(dx) > 2 * Math.abs(dy))
                root.back()
        }
    }
}
