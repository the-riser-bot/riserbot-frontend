import QtQuick
import RiserBot

Item {
    id: root

    property bool checked: false
    signal toggled(bool checked)

    implicitWidth: 64
    implicitHeight: Theme.touchMin
    opacity: enabled ? 1 : 0.35

    Box {
        id: track
        width: 56
        height: 28
        anchors.centerIn: parent
        fillColor: root.checked ? Theme.accent : Theme.panelHi
        strokeColor: root.checked ? Theme.accent : Theme.line
        strokeWidth: 2

        Box {
            width: 20
            height: 20
            y: 4
            x: root.checked ? parent.width - width - 9 : 9
            fillColor: root.checked ? Theme.accentInk : Theme.textDim
            Behavior on x { NumberAnimation { duration: 110 } }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.toggled(!root.checked)
    }
}
