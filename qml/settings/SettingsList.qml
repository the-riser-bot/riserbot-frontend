import QtQuick
import RiserBot

// Top level of Settings: one row per category with a live summary.
Item {
    id: root

    signal open(int index)

    readonly property var s: Settings.values

    readonly property var sections: [
        { icon: "wifi", title: qsTr("Network"),
          summary: Network.wired ? qsTr("Ethernet (LAN)") : Network.connected ? Network.ssid : qsTr("Not connected") },
        { icon: "cloud", title: qsTr("Weather"),
          summary: s["weather.city"] + " · " + (s["weather.units"] === "imperial" ? "°F" : "°C")
                   + " · " + qsTr("every %1 min").arg(s["weather.interval"]) },
        { icon: "bell", title: qsTr("Calendar & notifications"),
          summary: (s["calendar.remind"] > 0 ? qsTr("Remind %1 min before").arg(s["calendar.remind"]) : qsTr("Reminders off"))
                   + " · " + qsTr("%n account(s)", "", (s["calendar.google"] ? 1 : 0) + (s["calendar.outlook"] ? 1 : 0)) },
        { icon: "monitor", title: qsTr("PC"),
          summary: s["pc.confirmPower"] ? qsTr("Confirm power actions") : qsTr("No confirmation for power actions") },
        { icon: "palette", title: qsTr("Appearance"),
          summary: (s["appearance.mode"] === "light" ? qsTr("Light") : s["appearance.mode"] === "auto" ? qsTr("Auto (night hours)") : qsTr("Dark"))
                   + " · " + qsTr("Accent: %1").arg(Theme.accentLabel(s["appearance.accent"])) },
        { icon: "sliders", title: qsTr("System"),
          summary: (LocaleManager.locale === "en" ? "English" : "繁體中文") + " · " + qsTr("Backlight %1%").arg(s["system.brightness"]) },
        { icon: "info", title: qsTr("About"),
          summary: "RiserBot " + Settings.about.version },
        { icon: "key", title: qsTr("Licences"),
          summary: qsTr("Open-source software, fonts and icons") }
    ]

    Flickable {
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: list.implicitHeight + 8
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: list
            width: parent.width

            Repeater {
                model: root.sections

                SettingItem {
                    required property var modelData
                    required property int index
                    width: list.width
                    icon: modelData.icon
                    title: modelData.title
                    summary: modelData.summary
                    chevron: true
                    onClicked: root.open(index)
                }
            }
        }
    }
}
