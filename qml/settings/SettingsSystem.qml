import QtQuick
import RiserBot

SettingsDetail {
    id: root
    title: qsTr("System")
    icon: "sliders"

    readonly property var s: Settings.values
    readonly property var langOpts: [
        { label: "繁體中文", value: "zh_TW" },
        { label: "English", value: "en" }
    ]

    SettingHeader { width: parent.width; text: qsTr("Language") }
    SettingItem {
        width: parent.width
        icon: "globe"
        title: qsTr("Language")
        valueText: root.labelFor(root.langOpts, LocaleManager.locale)
        onClicked: root.picker.pick(qsTr("Language"), root.langOpts, LocaleManager.locale,
                                    function (v) { LocaleManager.locale = v })
    }

    SettingHeader { width: parent.width; text: qsTr("Display") }
    SliderItem {
        width: parent.width
        icon: "sun"
        title: qsTr("Backlight")
        from: 5
        value: root.s["system.brightness"]
        onMoved: (v) => Settings.set("system.brightness", v)
    }
    SettingItem {
        width: parent.width
        icon: "moon"
        title: qsTr("Dim at night")
        summary: qsTr("Lower the backlight during the hours below")
        isSwitch: true
        checked: root.s["system.nightDim"]
        onToggled: (on) => Settings.set("system.nightDim", on)
    }
    SettingItem {
        width: parent.width
        icon: "clock"
        title: qsTr("From")
        valueText: root.labelFor(root.hourOpts(), root.s["system.nightFrom"])
        enabled: root.s["system.nightDim"]
        onClicked: root.choose(qsTr("From"), root.hourOpts(), "system.nightFrom")
    }
    SettingItem {
        width: parent.width
        icon: "clock"
        title: qsTr("Until")
        valueText: root.labelFor(root.hourOpts(), root.s["system.nightTo"])
        enabled: root.s["system.nightDim"]
        onClicked: root.choose(qsTr("Until"), root.hourOpts(), "system.nightTo")
    }

    SettingHeader { width: parent.width; text: qsTr("Connection") }
    SettingItem {
        width: parent.width
        icon: Network.wired ? "lan" : "wifi-" + Network.level
        title: qsTr("Network")
        valueText: Network.wired ? qsTr("Ethernet (LAN)")
                 : Network.connected ? Network.ssid + " · " + Network.signal + "%" : qsTr("Not connected")
        info: true
    }
    SettingItem {
        width: parent.width
        icon: "server"
        title: qsTr("Backend")
        valueText:    Settings.backendState === "online"  ? qsTr("Connected")
                    : Settings.backendState === "offline" ? qsTr("Offline")
                    : qsTr("Mock")
        summary: root.s["system.backend"]     // 原本的路徑縮成小字（Task 8 之後是 socket 路徑）
        info: true
    }

    SettingHeader { width: parent.width; text: qsTr("Reset") }
    SettingItem {
        width: parent.width
        icon: "restart"
        title: qsTr("Reset all settings")
        summary: qsTr("Restore defaults. Accounts and device info stay.")
        chevron: true
        onClicked: root.dialog.ask(qsTr("Reset all settings?"),
                                   qsTr("Every setting returns to its default value."),
                                   qsTr("Reset"), function () { Settings.resetDefaults() })
    }
}
