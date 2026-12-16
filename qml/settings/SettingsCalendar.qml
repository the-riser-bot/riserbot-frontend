import QtQuick
import RiserBot

SettingsDetail {
    id: root
    title: qsTr("Calendar & notifications")
    icon: "bell"

    readonly property var s: Settings.values
    readonly property var remindOpts: [{ label: qsTr("Off"), value: 0 }].concat(root.numOpts([5, 10, 15, 30, 60], qsTr("min")))

    // Accounts are linked in CatToolbox; riserbotd reports which ones, so these rows are read-only
    SettingHeader { width: parent.width; text: qsTr("Accounts") }
    SettingItem {
        width: parent.width
        icon: "calendar"
        title: "Google Calendar"
        valueText: root.s["calendar.google"] ? qsTr("Connected") : qsTr("Not connected")
        info: true
    }
    SettingItem {
        width: parent.width
        icon: "calendar"
        title: "Outlook"
        summary: qsTr("Link accounts and set the sync interval in CatToolbox")
        valueText: root.s["calendar.outlook"] ? qsTr("Connected") : qsTr("Not connected")
        info: true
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
}
