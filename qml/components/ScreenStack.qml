import QtQuick
import RiserBot

// One App screen at a time, slid in from the right over the page carousel.
//
// Screen content contract (the loaded item may provide any of these):
//   property int topInset            top padding the content should keep (set to Theme.gap)
//   property string screenTitle      title bar text
//   property string screenIcon       title bar icon
//   property Component screenActions buttons at the right end of the title bar
//   function back(): bool            handle "back" itself (true = consumed, screen stays open)
//
// Leave a screen with the back arrow only: no swipe gesture, so touch drags always reach the content's Flickable.
Item {
    id: root

    required property var picker
    required property var dialog
    property var wifiDialog: null

    // name: "weather" | "calendar" | "settings" | "pomodoro" | "debuglog"   params: { section: int } (settings only)
    function open(name, params) {
        root._params = params || ({})
        if (name === root.current && loader.item !== null) {
            // already loaded: onLoaded will not run again, so jump to the section here
            if (root._params.section !== undefined && root._params.section >= 0
                    && typeof loader.item.openSection === "function")
                loader.item.openSection(root._params.section)
        } else {
            const c = root.componentFor(name)
            if (c === null)
                console.warn("ScreenStack: unknown screen '" + name + "'")
            root.current = name
            loader.sourceComponent = c
        }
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
        case "debuglog": return debugLogC
        default:         return null
        }
    }

    Component { id: weatherC;  WeatherPage {} }
    Component { id: calendarC; CalendarPage {} }
    Component { id: settingsC;  SettingsPage { picker: root.picker; dialog: root.dialog; wifiDialog: root.wifiDialog } }
    Component { id: debugLogC;  DebugLogPage {} }
    Component { id: pomodoroC;  SettingsPomodoro { picker: root.picker; dialog: root.dialog } }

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
            actions: loader.item && loader.item.screenActions !== undefined ? loader.item.screenActions : null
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
}
