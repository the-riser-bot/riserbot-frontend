import QtQuick
import RiserBot

// Home strip: the next event that has not ended yet. Tap opens the calendar screen.
Card {
    id: root

    title: qsTr("Calendar")
    clickable: true

    CalendarGlance {
        anchors.fill: parent
        rows: 1
    }
}
