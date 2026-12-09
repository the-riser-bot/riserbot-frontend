import QtQuick
import RiserBot

// Home card: the next `rows` events that have not ended yet, on an inverse (dark in light mode) card.
// Tap opens the calendar screen.
Card {
    id: root

    title: qsTr("Next event")
    titleColor: Theme.inkInverseVariant
    fillColor: Theme.inverseSurface
    radius: Theme.shapeLg
    clickable: true

    property int rows: 1

    CalendarGlance {
        anchors.fill: parent
        rows: root.rows
        ink: Theme.inkInverse
        inkVariant: Theme.inkInverseVariant
        barColor: Theme.inkInverse
    }
}
