import QtQuick
import QtQuick.Layouts
import RiserBot

// Top row (2/5 of the height): weather, PC status, PC controls in equal thirds. Bottom row (3/5): the
// Pomodoro card in the first third, the next event and quick launch stacked over the other two.
// Sizes are computed from one column width and one row height so every edge lines up.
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

    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: Theme.gap
        anchors.topMargin: Theme.insetTop
        anchors.bottomMargin: Theme.insetBottom
        spacing: Theme.gap

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.topH
            spacing: Theme.gap

            ClockWeatherCard {
                Layout.preferredWidth: root.colW
                Layout.fillHeight: true
                onClicked: root.openScreen("weather")
            }
            PcStatusCard {
                Layout.preferredWidth: root.colW
                Layout.fillHeight: true
                onOpenPc: root.openPc()
            }
            PcControlCard {
                Layout.preferredWidth: root.colW
                Layout.fillHeight: true
                onOpenPc: root.openPc()
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.bottomH
            spacing: Theme.gap

            PomodoroCard {
                Layout.preferredWidth: root.colW
                Layout.fillHeight: true
                onClicked: root.openScreen("pomodoro")   // Pomodoro settings screen
            }
            ColumnLayout {
                Layout.preferredWidth: 2 * root.colW + Theme.gap
                Layout.fillHeight: true
                spacing: Theme.gap

                CalendarCard {
                    Layout.fillWidth: true
                    Layout.preferredHeight: (root.bottomH - Theme.gap) * 4 / 9
                    onClicked: root.openScreen("calendar")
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
}
