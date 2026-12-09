import QtQuick
import QtQuick.Layouts
import RiserBot

// Two columns (1 : 2). Left: clock and weather over the Pomodoro card. Right: PC status and PC controls
// (speaker, microphone, brightness sliders) side by side, over the round quick-launch shortcuts and the
// next-event card. Sizes come from one column width and one row height so every edge lines up.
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
            PomodoroCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                onClicked: root.openScreen("pomodoro")   // Pomodoro settings screen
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

                PcStatusCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    onOpenPc: root.openPc()
                }
                PcControlCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    onOpenPc: root.openPc()
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Theme.gap

                LaunchCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 2
                    onClicked: root.openApps()
                    onMenuRequested: root.openQuickMenu()
                }
                CalendarCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    onClicked: root.openScreen("calendar")
                }
            }
        }
    }
}
