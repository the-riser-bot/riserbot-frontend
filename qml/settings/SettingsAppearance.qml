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

    SettingItem {
        width: parent.width
        icon: "palette"
        title: qsTr("Accent color")
        valueText: Theme.accentLabel(root.s["appearance.accent"])
        onClicked: root.picker.pickColor(qsTr("Accent color"), root.s["appearance.accent"],
                                         name => Settings.set("appearance.accent", name))

        Rectangle {   // current accent
            width: 20
            height: 20
            radius: 10
            color: Theme.swatches.find(c => c.name === root.s["appearance.accent"])?.preview ?? "transparent"
            border.width: 1
            border.color: Theme.outlineVariant
        }
    }

    SettingHeader { width: parent.width; text: qsTr("Clock") }
    
    SettingItem {
        width: parent.width
        icon: "note"
        title: qsTr("Clock font")
        valueText: root.labelFor(root.fontOpts, root.s["appearance.clockFont"])
        onClicked: root.choose(qsTr("Clock font"), root.fontOpts, "appearance.clockFont")
    }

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
                now: Clock.now
            }
        }
    }
}
