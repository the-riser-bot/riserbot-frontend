import QtQuick
import RiserBot

SettingsDetail {
    id: root
    title: qsTr("Weather")
    icon: "cloud"

    readonly property var s: Settings.values
    readonly property var unitOpts: [
        { label: qsTr("Metric (°C)"), value: "metric" },
        { label: qsTr("Imperial (°F)"), value: "imperial" }
    ]

    SettingHeader { width: parent.width; text: qsTr("Display") }
    SettingItem {
        width: parent.width
        icon: "sun"
        title: qsTr("Temperature unit")
        valueText: root.labelFor(root.unitOpts, root.s["weather.units"])
        onClicked: root.choose(qsTr("Temperature unit"), root.unitOpts, "weather.units")
    }
    SettingItem {
        width: parent.width
        icon: "sync"
        title: qsTr("Update interval")
        summary: qsTr("How often weather is fetched while online")
        valueText: root.s["weather.interval"] + " " + qsTr("min")
        onClicked: root.choose(qsTr("Update interval"), root.numOpts([5, 15, 30, 60], qsTr("min")), "weather.interval")
    }

    SettingHeader { width: parent.width; text: qsTr("Location") }
    SettingItem {
        width: parent.width
        icon: "pin"
        title: qsTr("City")
        valueText: root.s["weather.city"]
        info: true
    }
    SettingItem {
        width: parent.width
        icon: "globe"
        title: qsTr("Coordinates")
        summary: qsTr("Set in CatToolbox")
        valueText: Number(root.s["weather.lat"]).toFixed(3) + ", " + Number(root.s["weather.lon"]).toFixed(3)
        info: true
    }

    SettingHeader { width: parent.width; text: qsTr("Data") }
    SettingItem {
        width: parent.width
        icon: "restart"
        title: qsTr("Refresh now")
        summary: Weather.stale ? qsTr("Offline · updated %1").arg(LocaleManager.timeText(Weather.updatedAtMs))
                               : qsTr("Updated %1").arg(LocaleManager.timeText(Weather.updatedAtMs))
        chevron: true
        onClicked: Weather.refresh()
    }
    SettingItem {
        width: parent.width
        icon: "cloud"
        title: qsTr("Weather data by Open-Meteo.com")
        info: true
    }
}
