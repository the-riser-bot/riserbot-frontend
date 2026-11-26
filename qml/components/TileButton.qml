import QtQuick
import RiserBot

// Launcher tile: rounded container with an icon over a label. `highlighted` is the short
// "just launched" flash; a disabled tile is dimmed.
Item {
    id: root

    property string icon: ""
    property string label: ""
    property bool highlighted: false
    signal clicked()

    opacity: enabled ? 1 : Theme.stateDisabled

    Box {
        anchors.fill: parent
        anchors.margins: 5
        radius: Theme.shapeLg
        fillColor: root.highlighted ? Theme.primary : (ma.pressed ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)
    }

    Column {
        anchors.centerIn: parent
        width: parent.width - 20
        spacing: 8

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: root.icon
            size: 36
            color: root.highlighted ? Theme.inkPrimary : Theme.primary
        }
        Text {
            width: parent.width
            text: root.label
            color: root.highlighted ? Theme.inkPrimary : Theme.inkSurface
            font.pixelSize: Theme.bodyM
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        onClicked: root.clicked()
    }
}
