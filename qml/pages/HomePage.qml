import QtQuick
import QtQuick.Layouts
import RiserBot

// Four windows (left column narrow, right column wide); tapping one opens its page (page index, settings section or -1).
Item {
    id: root

    property int startCardPage: 0      // dev: --card, page of the top-right card
    signal openPc()
    signal openApps()
    signal openQuickMenu()
    signal openScreen(string name)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.gap
        anchors.topMargin: Theme.insetTop
        anchors.bottomMargin: Theme.insetBottom
        spacing: Theme.gap

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: 1
            spacing: Theme.gap

            ClockWeatherCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 2
                onClicked: root.openScreen("weather")
            }
            PcCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 3
                startPage: root.startCardPage
                onOpenPc: root.openPc()
                onOpenCalendar: root.openScreen("calendar")
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: 1
            spacing: Theme.gap

            PomodoroCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 2
                onClicked: root.openScreen("pomodoro")   // Pomodoro settings screen
            }
            LaunchCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 3
                onClicked: root.openApps()
                onMenuRequested: root.openQuickMenu()
            }
        }
    }
}
