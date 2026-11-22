import QtQuick
import RiserBot

SettingsDetail {
    id: root
    title: qsTr("About")
    icon: "info"

    readonly property var a: Settings.about

    Item {
        width: parent.width
        height: 78

        Text {
            id: brand
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            text: "RISERBOT"
            color: Theme.accent
            font.pixelSize: 38
        }
        Stripes {
            anchors.left: brand.right
            anchors.leftMargin: 16
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            height: 26
            color: Theme.line
            step: 8
        }
    }

    SettingHeader { width: parent.width; text: qsTr("Software") }
    SettingItem { width: parent.width; icon: "chip"; title: qsTr("Version"); valueText: root.a.version; info: true }
    SettingItem { width: parent.width; icon: "clock"; title: qsTr("Build date"); valueText: root.a.build; info: true }
    SettingItem { width: parent.width; icon: "apps"; title: "Qt"; valueText: root.a.qt; info: true }
    SettingItem { width: parent.width; icon: "server"; title: qsTr("Backend"); valueText: root.a.backend; info: true }

    SettingHeader { width: parent.width; text: qsTr("Device") }
    SettingItem { width: parent.width; icon: "monitor"; title: qsTr("Model"); valueText: root.a.device; info: true }
    SettingItem { width: parent.width; icon: "pin"; title: qsTr("Host name"); valueText: root.a.host; info: true }
    SettingItem { width: parent.width; icon: "gear"; title: qsTr("Operating system"); valueText: root.a.os; info: true }
}
