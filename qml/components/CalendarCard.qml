import QtQuick
import RiserBot

// Home card: the next event that has not ended yet, on an inverse (dark in light mode) card.
// Tap opens the calendar screen.
Card {
    id: root

    title: qsTr("Next event")
    titleColor: Theme.inkInverseVariant
    fillColor: Theme.inverseSurface
    radius: Theme.shapeLg
    clickable: true

    CalendarGlance {
        anchors.fill: parent
        rows: 1
        ink: Theme.inkInverse
        inkVariant: Theme.inkInverseVariant
        barColor: Theme.inkInverse
    }
}
