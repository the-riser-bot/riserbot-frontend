import QtQuick
import RiserBot

SettingsDetail {
    id: root
    title: qsTr("Pomodoro")
    icon: "timer"

    readonly property var s: Settings.values

    SettingHeader { width: parent.width; text: qsTr("Durations") }
    SettingItem {
        width: parent.width
        icon: "play"
        title: qsTr("Focus")
        valueText: root.s["pomodoro.focus"] + " " + qsTr("min")
        onClicked: root.choose(qsTr("Focus"), root.numOpts([15, 20, 25, 30, 45, 50, 60, 90], qsTr("min")), "pomodoro.focus")
    }
    SettingItem {
        width: parent.width
        icon: "pause"
        title: qsTr("Short break")
        valueText: root.s["pomodoro.short"] + " " + qsTr("min")
        onClicked: root.choose(qsTr("Short break"), root.numOpts([3, 5, 10, 15], qsTr("min")), "pomodoro.short")
    }
    SettingItem {
        width: parent.width
        icon: "moon"
        title: qsTr("Long break")
        valueText: root.s["pomodoro.long"] + " " + qsTr("min")
        onClicked: root.choose(qsTr("Long break"), root.numOpts([10, 15, 20, 30], qsTr("min")), "pomodoro.long")
    }

    SettingHeader { width: parent.width; text: qsTr("Cycle") }
    SettingItem {
        width: parent.width
        icon: "sync"
        title: qsTr("Focus rounds before long break")
        valueText: "" + root.s["pomodoro.rounds"]
        onClicked: root.choose(qsTr("Focus rounds before long break"), root.numOpts([2, 3, 4, 5, 6], ""), "pomodoro.rounds")
    }
    SettingItem {
        width: parent.width
        icon: "play"
        title: qsTr("Start next focus automatically")
        summary: qsTr("When off, the timer waits after each break")
        isSwitch: true
        checked: root.s["pomodoro.autoNext"]
        onToggled: (on) => Settings.set("pomodoro.autoNext", on)
    }

    SettingHeader { width: parent.width; text: qsTr("Alerts") }
    SettingItem {
        width: parent.width
        icon: "bell"
        title: qsTr("Sound when a phase ends")
        isSwitch: true
        checked: root.s["pomodoro.sound"]
        onToggled: (on) => Settings.set("pomodoro.sound", on)
    }
}
