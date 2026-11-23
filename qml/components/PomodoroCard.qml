import QtQuick
import QtQuick.Layouts
import RiserBot

Card {
    id: root
    title: qsTr("Pomodoro")
    clickable: true
    titleColor: onBreak ? Theme.tertiary : Theme.primary

    readonly property bool onBreak: Pomodoro.state === Pomodoro.ShortBreak
                                    || Pomodoro.state === Pomodoro.LongBreak
    readonly property int shownSec: Pomodoro.state === Pomodoro.Idle
                                    ? Settings.values["pomodoro.focus"] * 60 : Pomodoro.remainingSec
    readonly property color mainColor: onBreak ? Theme.tertiary : Theme.primary

    function pad(n) { return n < 10 ? "0" + n : "" + n }

    function stateText() {
        switch (Pomodoro.state) {
        case Pomodoro.Focus:      return qsTr("Focus")
        case Pomodoro.Paused:     return qsTr("Paused")
        case Pomodoro.ShortBreak: return qsTr("Short break")
        case Pomodoro.LongBreak:  return qsTr("Long break")
        default:                  return qsTr("Ready")
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 12

        RingTimer {
            Layout.preferredWidth: 100
            Layout.preferredHeight: 100
            Layout.alignment: Qt.AlignVCenter
            progress: Pomodoro.totalSec > 0 ? Pomodoro.remainingSec / Pomodoro.totalSec : 0
            color: root.mainColor

            Text {
                anchors.centerIn: parent
                text: root.pad(Math.floor(root.shownSec / 60)) + ":" + root.pad(root.shownSec % 60)
                color: Pomodoro.state === Pomodoro.Paused ? Theme.inkSurfaceVariant : Theme.inkSurface
                font.pixelSize: Theme.headlineS - 2
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                text: root.stateText()
                color: root.mainColor
                font.pixelSize: Theme.bodyL + 1
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
            Text {
                text: qsTr("Round %1/%2 · Today %3").arg(Pomodoro.round).arg(Settings.values["pomodoro.rounds"]).arg(Pomodoro.todayCount)
                color: Theme.inkSurfaceVariant
                font.pixelSize: Theme.labelM
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            RowLayout {
                Layout.topMargin: 4
                Layout.fillWidth: true
                spacing: 4

                RbButton {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    visible: Pomodoro.state === Pomodoro.Idle
                    kind: "primary"
                    icon: "play"
                    text: qsTr("Start")
                    onClicked: Pomodoro.start()
                }
                RbButton {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    visible: Pomodoro.state === Pomodoro.Focus
                    icon: "pause"
                    text: qsTr("Pause")
                    onClicked: Pomodoro.pause()
                }
                RbButton {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    visible: Pomodoro.state === Pomodoro.Paused
                    kind: "primary"
                    icon: "play"
                    text: qsTr("Resume")
                    onClicked: Pomodoro.resume()
                }
                RbButton {
                    Layout.preferredWidth: 52
                    visible: Pomodoro.state !== Pomodoro.Idle
                    icon: "stop"
                    onClicked: Pomodoro.stop()
                }
            }
        }
    }
}
