import QtQuick
import QtQuick.Layouts
import RiserBot

Card {
    id: root
    title: qsTr("Pomodoro")
    clickable: true
    radius: Theme.shapeSm + Theme.cardBorder   // so the inner corner of the thick outline is rounded too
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

    // The card outline is the countdown (see Card.progress); time, state, round count and buttons sit inside it.
    progress: Pomodoro.totalSec > 0 ? Pomodoro.remainingSec / Pomodoro.totalSec : 0
    progressColor: root.mainColor

    // Two equal halves, each centred vertically: the countdown on the left, the state, the round count and the
    // buttons on the right.
    RowLayout {
        anchors.fill: parent
        spacing: Theme.gap

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1

            Text {
                anchors.centerIn: parent
                text: root.pad(Math.floor(root.shownSec / 60)) + ":" + root.pad(root.shownSec % 60)
                color: Pomodoro.state === Pomodoro.Paused ? Theme.inkSurfaceVariant : Theme.inkSurface
                font.pixelSize: 72
                font.bold: true
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            spacing: 4

            Item { Layout.fillHeight: true }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: root.stateText()
                color: root.mainColor
                font.pixelSize: Theme.titleL
                font.bold: true
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Round %1/%2 · Today %3").arg(Pomodoro.round).arg(Settings.values["pomodoro.rounds"]).arg(Pomodoro.todayCount)
                color: Theme.inkSurfaceVariant
                font.pixelSize: Theme.bodyM
                elide: Text.ElideRight
            }
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 6
                spacing: 8

                RbButton {
                    Layout.preferredWidth: 124
                    visible: Pomodoro.state === Pomodoro.Idle
                    kind: "primary"
                    icon: "play"
                    text: qsTr("Start")
                    onClicked: Pomodoro.start()
                }
                RbButton {
                    Layout.preferredWidth: 124
                    visible: Pomodoro.state === Pomodoro.Focus
                    icon: "pause"
                    text: qsTr("Pause")
                    onClicked: Pomodoro.pause()
                }
                RbButton {
                    Layout.preferredWidth: 124
                    visible: Pomodoro.state === Pomodoro.Paused
                    kind: "primary"
                    icon: "play"
                    text: qsTr("Resume")
                    onClicked: Pomodoro.resume()
                }
                RbButton {
                    Layout.preferredWidth: 56
                    visible: Pomodoro.state !== Pomodoro.Idle
                    icon: "stop"
                    onClicked: Pomodoro.stop()
                }
            }
            Item { Layout.fillHeight: true }
        }
    }
}
