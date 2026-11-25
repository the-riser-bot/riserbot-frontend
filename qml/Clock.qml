pragma Singleton
import QtQuick

// One shared 1 Hz clock. Bind to `Clock.now` (ms since epoch) for anything
// that depends on the current time.
// Dev only: `--time HH:mm` freezes the clock at today's HH:mm (stable screenshots).
QtObject {
    id: root

    // "HH:mm" after --time, or "" when the switch is absent / malformed.
    readonly property string fixedTime: {
        const a = Qt.application.arguments
        const i = a.indexOf("--time")
        return i >= 0 && i + 1 < a.length && /^\d{1,2}:\d{2}$/.test(a[i + 1]) ? a[i + 1] : ""
    }
    function _fixedMs() {
        const p = root.fixedTime.split(":")
        const d = new Date()
        d.setHours(parseInt(p[0]), parseInt(p[1]), 0, 0)
        return d.getTime()
    }

    property real now: root.fixedTime !== "" ? root._fixedMs() : Date.now()

    readonly property Timer ticker: Timer {
        interval: 1000
        running: root.fixedTime === ""
        repeat: true
        onTriggered: root.now = Date.now()
    }
}
