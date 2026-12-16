import QtQuick
import RiserBot

SettingsDetail {
    id: root
    title: qsTr("About")
    icon: "info"

    readonly property var a: Settings.about

    // The logo is drawn in one placeholder colour (#111); swap it for the accent before rendering.
    readonly property string logoSvg: Settings.licenseText("images/riserbot-logo.svg")

    Item {
        width: parent.width
        height: 156

        Image {
            anchors.centerIn: parent
            width: 240
            height: 156                      // the SVG is 400 x 260
            sourceSize: Qt.size(width * 2, height * 2)
            source: "data:image/svg+xml;utf8,"
                    + encodeURIComponent(root.logoSvg.replace(/#111/g, String(Theme.primary)))
        }
    }

    SettingHeader { width: parent.width; text: qsTr("Software") }
    SettingItem { width: parent.width; icon: "chip"; title: qsTr("Version"); valueText: root.a.version; info: true }
    SettingItem { width: parent.width; icon: "clock"; title: qsTr("Build date"); valueText: root.a.build; info: true }
    SettingItem { width: parent.width; icon: "apps"; title: "Qt"; valueText: root.a.qt; info: true }
    SettingItem {
        width: parent.width; icon: "server"; title: qsTr("Backend"); info: true
        valueText: Settings.backendState === "online"  ? qsTr("Connected")
                : Settings.backendState === "offline" ? qsTr("Offline")
                : qsTr("Mock")
    }
    SettingItem { width: parent.width; icon: "server"; title: qsTr("Backend version"); valueText: Settings.backendVersion || "—"; info: true }

    SettingHeader { width: parent.width; text: qsTr("Device") }
    SettingItem { width: parent.width; icon: "monitor"; title: qsTr("Model"); valueText: root.a.device; info: true }
    SettingItem { width: parent.width; icon: "pin"; title: qsTr("Host name"); valueText: root.a.host; info: true }
    SettingItem { width: parent.width; icon: "gear"; title: qsTr("Operating system"); valueText: root.a.os; info: true }
}
