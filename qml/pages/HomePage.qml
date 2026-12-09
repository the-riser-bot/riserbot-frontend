import QtQuick
import QtQuick.Layouts
import RiserBot

// Two columns (1 : 2). Left: clock and weather over the next events. Right: PC controls (speaker,
// microphone, brightness sliders) and the Pomodoro card side by side, over the round quick-launch
// shortcuts. The PC status dial is on the PC page only. Sizes come from one column width and one row
// height so every edge lines up.
// Tapping a card opens its page or screen.
Item {
    id: root

    signal openPc()
    signal openApps()
    signal openQuickMenu()
    signal openScreen(string name)

    readonly property real colW: (content.width - 2 * Theme.gap) / 3
    readonly property real topH: (content.height - Theme.gap) * 2 / 5
    readonly property real bottomH: content.height - Theme.gap - topH

    RowLayout {
        id: content
        anchors.fill: parent
        anchors.margins: Theme.gap
        anchors.topMargin: Theme.insetTop
        anchors.bottomMargin: Theme.insetBottom
        spacing: Theme.gap

        ColumnLayout {
            Layout.preferredWidth: root.colW
            Layout.fillHeight: true
            spacing: Theme.gap

            ClockWeatherCard {
                Layout.fillWidth: true
                Layout.preferredHeight: root.topH
                Layout.minimumHeight: root.topH
                Layout.maximumHeight: root.topH
                onClicked: root.openScreen("weather")
            }
            CalendarCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                rows: 3
                onClicked: root.openScreen("calendar")
            }
        }
        ColumnLayout {
            Layout.preferredWidth: 2 * root.colW + Theme.gap
            Layout.fillHeight: true
            spacing: Theme.gap

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: root.topH
                Layout.minimumHeight: root.topH
                Layout.maximumHeight: root.topH
                spacing: Theme.gap

                PcControlCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    onOpenPc: root.openPc()
                }
                PomodoroCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    onClicked: root.openScreen("pomodoro")   // Pomodoro settings screen
                }
            }
            LaunchCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                onClicked: root.openApps()
                onMenuRequested: root.openQuickMenu()
            }
        }
    }
}
