import QtQuick
import RiserBot

// One settings row (M3 list item): leading icon, headline + supporting text, and on the right a
// value, a switch, a chevron or any custom trailing control.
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
    property bool clickable: false      // press feedback without a value, switch or chevron
    property color summaryColor: Theme.inkSurfaceVariant
    default property alias trailing: trail.data

    signal clicked()
    signal toggled(bool on)

    implicitHeight: summary !== "" ? 72 : 56
    opacity: enabled ? 1 : Theme.stateDisabled

    Rectangle {   // state layer
        anchors.fill: parent
        color: Theme.inkSurface
        opacity: ma.pressed ? Theme.statePressed : 0
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: !root.info && (root.clickable || root.isSwitch || root.chevron || root.valueText !== "")
        onClicked: root.isSwitch ? root.toggled(!root.checked) : root.clicked()
    }

    Icon {
        id: ic
        visible: root.icon !== ""
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        size: 24
        color: Theme.inkSurfaceVariant
    }

    Column {
        anchors.left: root.icon !== "" ? ic.right : parent.left
        anchors.leftMargin: root.icon !== "" ? 16 : 16
        anchors.right: right.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: root.title
            textFormat: Text.PlainText
            color: Theme.inkSurface
            font.pixelSize: Theme.bodyL
            elide: Text.ElideRight
        }
        Text {
            visible: root.summary !== ""
            width: parent.width
            text: root.summary
            color: root.summaryColor
            font.pixelSize: Theme.bodyM
            elide: Text.ElideRight
        }
    }

    Row {
        id: right
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Row { id: trail; spacing: 8; anchors.verticalCenter: parent.verticalCenter }

        Text {
            visible: root.valueText !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.valueText
            textFormat: Text.PlainText
            color: root.info ? Theme.inkSurfaceVariant : Theme.primary
            font.pixelSize: Theme.bodyM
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
            size: 24
            color: Theme.inkSurfaceVariant
        }
    }
}
