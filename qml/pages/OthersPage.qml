import QtQuick
import RiserBot

// "Others": launcher-style grid of the secondary features. Each tile opens an App screen.
Item {
    id: root

    signal openScreen(string name)

    readonly property var entries: [
        { icon: "partly",   label: qsTr("Weather"),  screen: "weather" },
        { icon: "calendar", label: qsTr("Calendar"), screen: "calendar" },
        { icon: "timer",    label: qsTr("Pomodoro"), screen: "pomodoro" },
        { icon: "gear",     label: qsTr("Settings"), screen: "settings" },
        { icon: "note",     label: qsTr("Debug log"), screen: "debuglog" }
    ]

    Card {
        anchors.fill: parent
        anchors.margins: Theme.gap
        anchors.topMargin: Theme.insetTop
        anchors.bottomMargin: Theme.insetBottom
        title: qsTr("Others")

        GridView {
            id: grid
            anchors.fill: parent
            clip: true
            interactive: contentHeight > height
            model: root.entries

            readonly property int columns: 5
            cellWidth: Math.floor(width / columns)
            cellHeight: 104

            delegate: TileButton {
                required property var modelData
                width: grid.cellWidth
                height: grid.cellHeight
                icon: modelData.icon
                label: modelData.label
                onClicked: root.openScreen(modelData.screen)
            }
        }
    }
}
