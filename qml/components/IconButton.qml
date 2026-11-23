import QtQuick
import RiserBot

// Round 40 px icon button (M3 standard icon button) with a press state layer.
Item {
    id: root

    property string icon: ""
    property color color: Theme.inkSurfaceVariant
    signal clicked()

    implicitWidth: 40
    implicitHeight: 40

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Theme.inkSurface
        opacity: ma.pressed ? Theme.statePressed : 0
    }
    Icon {
        anchors.centerIn: parent
        name: root.icon
        size: 22
        color: root.color
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        onClicked: root.clicked()
    }
}
