import QtQuick
import RiserBot

SettingsDetail {
    id: root
    title: qsTr("PC")
    icon: "monitor"

    readonly property var s: Settings.values

    SettingHeader { width: parent.width; text: qsTr("Power on") }
    SettingItem {
        width: parent.width
        icon: "chip"
        title: qsTr("MAC address")
        summary: qsTr("Target of the Wake-on-LAN packet")
        valueText: root.s["pc.mac"]
        info: true
    }
    SettingItem {
        width: parent.width
        icon: "restart"
        title: qsTr("Retries")
        valueText: "" + root.s["pc.wakeRetries"]
        onClicked: root.choose(qsTr("Retries"), root.numOpts([1, 2, 3, 5], ""), "pc.wakeRetries")
    }
    SettingItem {
        width: parent.width
        icon: "clock"
        title: qsTr("Wait for PC to come online")
        valueText: root.s["pc.wakeTimeout"] + " " + qsTr("sec")
        onClicked: root.choose(qsTr("Wait for PC to come online"), root.numOpts([60, 90, 120, 180], qsTr("sec")), "pc.wakeTimeout")
    }

    SettingHeader { width: parent.width; text: qsTr("Safety") }
    SettingItem {
        width: parent.width
        icon: "lock"
        title: qsTr("Confirm power actions")
        summary: qsTr("Ask before sleep, restart and shut down")
        isSwitch: true
        checked: root.s["pc.confirmPower"]
        onToggled: (on) => Settings.set("pc.confirmPower", on)
    }

    SettingHeader { width: parent.width; text: qsTr("Desktop connection") }
    SettingItem {
        width: parent.width
        icon: "server"
        title: qsTr("Connection token")
        summary: qsTr("The PC app must use the same token")
        valueText: root.s["agent.tokenSet"] ? qsTr("Set") : qsTr("Not set")
        enabled: Settings.backendState !== "offline"
        onClicked: root.wifiDialog.ask(qsTr("New connection token"),
                                       qsTr("8 to 63 characters, no spaces. The PC app disconnects until it uses the new token."),
                                       qsTr("Save"),
                                       // Save greys out if the backend drops while typing: the token would not be sent
                                       function (t) { return Settings.backendState !== "offline" && Settings.validAgentToken(t) },
                                       Settings.setAgentToken)
    }
}
