import QtQuick
import RiserBot

// Bottom tab: icon only; the active one is filled with the accent colour.
Item {
    id: root

    property string icon: ""
    property bool active: false
    signal clicked()

    scale: ma.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 70 } }

    Box {
        anchors.fill: parent
        fillColor: root.active ? Theme.accent : Theme.panel
        strokeColor: Theme.line
        strokeWidth: root.active ? 0 : 2
    }

    Icon {
        anchors.centerIn: parent
        name: root.icon
        size: 24
        color: root.active ? Theme.accentInk : Theme.textDim
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        onClicked: root.clicked()
    }
}
