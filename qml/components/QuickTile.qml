import QtQuick
import RiserBot

// Quick-setting tile (Android style): a 64 px circle with an icon, and one line of text under it.
// `active` fills the circle with the primary colour.
//
//   tap
//    |
//    v
//   clicked() -> the owner decides what to do
Item {
    id: root

    property string icon: ""
    property string label: ""
    property bool active: false
    signal clicked()

    implicitWidth: 64
    implicitHeight: disc.height + labelText.implicitHeight + 6

    Rectangle {
        id: disc
        anchors.horizontalCenter: parent.horizontalCenter
        width: 64
        height: 64
        radius: 32
        color: root.active ? Theme.primary : Theme.secondaryContainer

        // pressed state layer, same as IconButton
        Rectangle {
            anchors.fill: parent
            radius: 32
            color: root.active ? Theme.inkPrimary : Theme.inkSecondaryContainer
            opacity: ma.pressed ? Theme.statePressed : 0
        }
        Icon {
            anchors.centerIn: parent
            name: root.icon
            size: 28
            color: root.active ? Theme.inkPrimary : Theme.inkSecondaryContainer
        }
    }

    Text {
        id: labelText
        anchors.top: disc.bottom
        anchors.topMargin: 6
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.label
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Theme.inkSurface
        font.pixelSize: Theme.labelL
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        onClicked: root.clicked()
    }
}
