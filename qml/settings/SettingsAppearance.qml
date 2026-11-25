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

    readonly property var layoutOpts: [
        { label: qsTr("Horizontal"), value: "horizontal" },
        { label: qsTr("Vertical"), value: "vertical" },
        { label: qsTr("Analog"), value: "analog" }
    ]
    // Labels come from Theme.clockFonts so the font table stays the single source.
    readonly property var fontOpts: Theme.clockFonts.map(f => ({ label: f.label, value: f.key }))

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

    SettingItem {
        width: parent.width
        icon: "clock"
        title: qsTr("Clock layout")
        valueText: root.labelFor(root.layoutOpts, root.s["appearance.clockLayout"])
        onClicked: root.choose(qsTr("Clock layout"), root.layoutOpts, "appearance.clockLayout")
    }

    SettingItem {
        width: parent.width
        icon: "note"
        title: qsTr("Clock font")
        enabled: !(root.s["appearance.clockLayout"] === "analog")   // disable when select analog
        valueText: root.labelFor(root.fontOpts, root.s["appearance.clockFont"])
        onClicked: root.choose(qsTr("Clock font"), root.fontOpts, "appearance.clockFont")
    }
}
