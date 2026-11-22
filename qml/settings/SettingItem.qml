import QtQuick
import RiserBot

// One settings row: icon, title/summary, and on the right a value, a switch,
// a chevron or any custom trailing control.
Item {
    id: root

    property string icon: ""
    property string title: ""
    property string summary: ""
    property string valueText: ""
    property bool isSwitch: false
    property bool checked: false
    property bool chevron: false
    property bool info: false           // read-only fact: no press feedback, dim value
    default property alias trailing: trail.data

    signal clicked()
    signal toggled(bool on)

    implicitHeight: summary !== "" ? 50 : 46
    opacity: enabled ? 1 : 0.4

    Rectangle {
        anchors.fill: parent
        color: Theme.panelHi
        opacity: ma.pressed ? 1 : 0
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: !root.info && (root.isSwitch || root.chevron || root.valueText !== "")
        onClicked: root.isSwitch ? root.toggled(!root.checked) : root.clicked()
    }

    Icon {
        id: ic
        visible: root.icon !== ""
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        size: 22
        color: Theme.accent
    }

    Column {
        anchors.left: root.icon !== "" ? ic.right : parent.left
        anchors.leftMargin: root.icon !== "" ? 14 : 12
        anchors.right: right.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: root.title
            color: Theme.text
            font.pixelSize: Theme.fontMd
            elide: Text.ElideRight
        }
        Text {
            visible: root.summary !== ""
            width: parent.width
            text: root.summary
            color: Theme.textDim
            font.pixelSize: Theme.fontXs + 1
            elide: Text.ElideRight
        }
    }

    Row {
        id: right
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Row { id: trail; spacing: 8; anchors.verticalCenter: parent.verticalCenter }

        Text {
            visible: root.valueText !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.valueText
            color: root.info ? Theme.textDim : Theme.accent
            font.pixelSize: Theme.fontSm + 1
        }
        RbSwitch {
            visible: root.isSwitch
            anchors.verticalCenter: parent.verticalCenter
            checked: root.checked
            onToggled: (on) => root.toggled(on)
        }
        Icon {
            visible: root.chevron
            anchors.verticalCenter: parent.verticalCenter
            name: "chevron-right"
            size: 18
            color: Theme.textDim
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Theme.line
    }
}
