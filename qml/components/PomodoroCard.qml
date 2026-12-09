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

    // The card is tall on its own (ring, round count, buttons stacked) or wide and short when it sits in the
    // home top row (ring on the left, round count and buttons on the right).
    readonly property bool wide: width > height * 1.3

    GridLayout {
        anchors.fill: parent
        columns: root.wide ? 2 : 1
        rowSpacing: 4
        columnSpacing: 12

        Item {
            Layout.fillWidth: !root.wide
            Layout.fillHeight: true
            Layout.preferredWidth: root.wide ? height * 0.8 : -1

            RingTimer {
                anchors.centerIn: parent
                width: Math.min(parent.width, parent.height)
                height: width
                progress: Pomodoro.totalSec > 0 ? Pomodoro.remainingSec / Pomodoro.totalSec : 0
                color: root.mainColor

                Column {
                    anchors.centerIn: parent
                    spacing: 0

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.pad(Math.floor(root.shownSec / 60)) + ":" + root.pad(root.shownSec % 60)
                        color: Pomodoro.state === Pomodoro.Paused ? Theme.inkSurfaceVariant : Theme.inkSurface
                        font.pixelSize: root.wide ? Theme.bodyL : Theme.headlineS - 2
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.stateText()
                        color: root.mainColor
                        font.pixelSize: Theme.labelM
                    }
                }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: root.wide
            spacing: 4

            Text {
                Layout.fillWidth: true
                horizontalAlignment: root.wide ? Text.AlignLeft : Text.AlignHCenter
                text: qsTr("Round %1/%2 · Today %3").arg(Pomodoro.round).arg(Settings.values["pomodoro.rounds"]).arg(Pomodoro.todayCount)
                color: Theme.inkSurfaceVariant
                font.pixelSize: Theme.labelM
                wrapMode: root.wide ? Text.WordWrap : Text.NoWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            RowLayout {
                Layout.alignment: root.wide ? Qt.AlignLeft : Qt.AlignHCenter
                spacing: 6

                RbButton {
                    Layout.preferredWidth: root.wide ? 46 : 112
                    visible: Pomodoro.state === Pomodoro.Idle
                    kind: "primary"
                    icon: "play"
                    text: root.wide ? "" : qsTr("Start")
                    onClicked: Pomodoro.start()
                }
                RbButton {
                    Layout.preferredWidth: root.wide ? 46 : 112
                    visible: Pomodoro.state === Pomodoro.Focus
                    icon: "pause"
                    text: root.wide ? "" : qsTr("Pause")
                    onClicked: Pomodoro.pause()
                }
                RbButton {
                    Layout.preferredWidth: root.wide ? 46 : 112
                    visible: Pomodoro.state === Pomodoro.Paused
                    kind: "primary"
                    icon: "play"
                    text: root.wide ? "" : qsTr("Resume")
                    onClicked: Pomodoro.resume()
                }
                RbButton {
                    Layout.preferredWidth: root.wide ? 46 : 52
                    visible: Pomodoro.state !== Pomodoro.Idle
                    icon: "stop"
                    onClicked: Pomodoro.stop()
                }
            }
        }
    }
}
