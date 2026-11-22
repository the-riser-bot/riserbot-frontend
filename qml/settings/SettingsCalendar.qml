import QtQuick
import RiserBot

SettingsDetail {
    id: root
    title: qsTr("Calendar & notifications")
    icon: "bell"

    readonly property var s: Settings.values
    readonly property var remindOpts: [{ label: qsTr("Off"), value: 0 }].concat(root.numOpts([5, 10, 15, 30, 60], qsTr("min")))

    SettingHeader { width: parent.width; text: qsTr("Accounts") }
    SettingItem {
        width: parent.width
        icon: "calendar"
        title: "Google Calendar"
        summary: root.s["calendar.google"] ? qsTr("Connected") : qsTr("Not connected")
        RbButton {
            anchors.verticalCenter: parent.verticalCenter
            width: 124
            height: 38
            kind: root.s["calendar.google"] ? "secondary" : "primary"
            text: root.s["calendar.google"] ? qsTr("Disconnect") : qsTr("Connect")
            onClicked: Settings.set("calendar.google", !root.s["calendar.google"])
        }
    }
    SettingItem {
        width: parent.width
        icon: "calendar"
        title: "Outlook"
        summary: root.s["calendar.outlook"] ? qsTr("Connected") : qsTr("Not connected")
        RbButton {
            anchors.verticalCenter: parent.verticalCenter
            width: 124
            height: 38
            kind: root.s["calendar.outlook"] ? "secondary" : "primary"
            text: root.s["calendar.outlook"] ? qsTr("Disconnect") : qsTr("Connect")
            onClicked: Settings.set("calendar.outlook", !root.s["calendar.outlook"])
        }
    }

    SettingHeader { width: parent.width; text: qsTr("Notifications") }
    SettingItem {
        width: parent.width
        icon: "clock"
        title: qsTr("Remind before event")
        valueText: root.labelFor(root.remindOpts, root.s["calendar.remind"])
        onClicked: root.choose(qsTr("Remind before event"), root.remindOpts, "calendar.remind")
    }
    SettingItem {
        width: parent.width
        icon: "volume"
        title: qsTr("Alert sound")
        summary: qsTr("Play a sound with the reminder")
        isSwitch: true
        checked: root.s["calendar.sound"]
        enabled: root.s["calendar.remind"] > 0
        onToggled: (on) => Settings.set("calendar.sound", on)
    }

    SettingHeader { width: parent.width; text: qsTr("Sync") }
    SettingItem {
        width: parent.width
        icon: "sync"
        title: qsTr("Sync interval")
        valueText: root.s["calendar.sync"] + " " + qsTr("min")
        onClicked: root.choose(qsTr("Sync interval"), root.numOpts([1, 5, 10, 15], qsTr("min")), "calendar.sync")
    }
}
