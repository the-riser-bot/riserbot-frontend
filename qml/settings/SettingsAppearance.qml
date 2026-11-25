import QtQuick
import RiserBot

SettingsDetail {
    id: root
    title: qsTr("Appearance")
    icon: "palette"

    readonly property var s: Settings.values
    readonly property var modeOpts: [
        { label: qsTr("Dark"), value: "dark" },
        { label: qsTr("Light"), value: "light" },
        { label: qsTr("Auto (night hours)"), value: "auto" }
    ]

    SettingHeader { width: parent.width; text: qsTr("Theme") }
    SettingItem {
        width: parent.width
        icon: "moon"
        title: qsTr("Theme mode")
        summary: root.s["appearance.mode"] === "auto"
                 ? qsTr("Dark during the night hours set in System") : ""
        valueText: root.labelFor(root.modeOpts, root.s["appearance.mode"])
        onClicked: root.choose(qsTr("Theme mode"), root.modeOpts, "appearance.mode")
    }

    SettingHeader { width: parent.width; text: qsTr("Accent color") }
    ColorSwatches {
        width: parent.width
        current: root.s["appearance.accent"]
        onPicked: (name) => Settings.set("appearance.accent", name)
    }

    SettingHeader { width: parent.width; text: qsTr("Clock") }
    Item {   // live preview of the home clock
        width: parent.width
        height: 110
        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: Theme.pad
            anchors.rightMargin: Theme.pad
            radius: Theme.shapeMd
            color: Theme.surfaceContainer
            ClockView {
                anchors.fill: parent
                anchors.margins: 8
                family: root.s["appearance.clockFont"] || "system"
                layout: root.s["appearance.clockLayout"] || "horizontal"
                now: Clock.now
            }
        }
    }
    // TODO(contributor): clock layout and clock font items go here (see the contributor guide).
}
