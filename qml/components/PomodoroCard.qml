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

    // Running track (stadium) filling the body: time and state, round count and the buttons all sit inside it.
    TrackTimer {
        anchors.fill: parent
        progress: Pomodoro.totalSec > 0 ? Pomodoro.remainingSec / Pomodoro.totalSec : 0
        thickness: 6
        color: root.mainColor

        ColumnLayout {
            anchors.centerIn: parent
            width: parent.width - 2 * 36
            spacing: 2

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.pad(Math.floor(root.shownSec / 60)) + ":" + root.pad(root.shownSec % 60)
                color: Pomodoro.state === Pomodoro.Paused ? Theme.inkSurfaceVariant : Theme.inkSurface
                font.pixelSize: Theme.headlineS - 2
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.stateText()
                color: root.mainColor
                font.pixelSize: Theme.labelM
            }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Round %1/%2 · Today %3").arg(Pomodoro.round).arg(Settings.values["pomodoro.rounds"]).arg(Pomodoro.todayCount)
                color: Theme.inkSurfaceVariant
                font.pixelSize: Theme.labelM
                elide: Text.ElideRight
            }
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 4
                spacing: 6

                RbButton {
                    Layout.preferredWidth: 100
                    visible: Pomodoro.state === Pomodoro.Idle
                    kind: "primary"
                    icon: "play"
                    text: qsTr("Start")
                    onClicked: Pomodoro.start()
                }
                RbButton {
                    Layout.preferredWidth: 100
                    visible: Pomodoro.state === Pomodoro.Focus
                    icon: "pause"
                    text: qsTr("Pause")
                    onClicked: Pomodoro.pause()
                }
                RbButton {
                    Layout.preferredWidth: 100
                    visible: Pomodoro.state === Pomodoro.Paused
                    kind: "primary"
                    icon: "play"
                    text: qsTr("Resume")
                    onClicked: Pomodoro.resume()
                }
                RbButton {
                    Layout.preferredWidth: 48
                    visible: Pomodoro.state !== Pomodoro.Idle
                    icon: "stop"
                    onClicked: Pomodoro.stop()
                }
            }
        }
    }
}
