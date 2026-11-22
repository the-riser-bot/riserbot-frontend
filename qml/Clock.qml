pragma Singleton
import QtQuick

// One shared 1 Hz clock. Bind to `Clock.now` (ms since epoch) for anything
// that depends on the current time.
QtObject {
    id: root
    property real now: Date.now()

    readonly property Timer ticker: Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = Date.now()
    }
}
