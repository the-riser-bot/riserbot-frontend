import QtQuick
import QtQuick.Layouts
import RiserBot

// Four windows (left column narrow, right column wide); tapping one opens its page (page index, settings section or -1).
Item {
    id: root

    signal navigate(int page, int section)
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

            WeatherCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 2
                onClicked: root.navigate(1, -1)          // Weather page
            }
            PcCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 3
                onClicked: root.navigate(4, -1)         // PC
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
                onClicked: root.navigate(2, -1)         // Apps
                onMenuRequested: root.openQuickMenu()
            }
        }
    }
}
