import QtQuick
import RiserBot

Item {
    id: root

    property string text: ""
    property string icon: ""
    property string kind: "secondary"   // primary | secondary | warn | danger
    signal clicked()

    readonly property color fg: kind === "primary" ? Theme.accentInk
                              : (kind === "danger" || kind === "warn") ? "#FFFFFF" : Theme.text

    implicitWidth: Math.max(content.implicitWidth + 40, 72)
    implicitHeight: Theme.touchMin
    opacity: enabled ? 1 : 0.35
    scale: ma.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 70 } }

    Box {
        anchors.fill: parent
        fillColor: {
            const base = root.kind === "primary" ? Theme.accent
                       : root.kind === "danger" ? Theme.red
                       : root.kind === "warn" ? Theme.orange : Theme.panelHi
            return ma.pressed ? (Theme.dark ? Qt.lighter(base, 1.25) : Qt.darker(base, 1.12)) : base
        }
        strokeColor: Theme.line
        strokeWidth: root.kind === "secondary" ? 2 : 0
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 6

        Icon {
            visible: root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            name: root.icon
            size: 18
            color: root.fg
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.width - 30 - (root.icon !== "" ? 24 : 0))
            text: root.text
            color: root.fg
            font.pixelSize: Theme.fontSm + 1
            elide: Text.ElideRight
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: root.enabled
        onClicked: root.clicked()
    }
}
