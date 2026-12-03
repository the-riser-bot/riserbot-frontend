import QtQuick
import RiserBot

// Launcher tile: rounded container with an icon over a label. `highlighted` is the short
// "just launched" flash; a disabled tile is dimmed.
Item {
    id: root

    property string icon: ""
    property string label: ""
    property bool highlighted: false
    property int iconSize: 36            // the home quick-launch strip uses smaller contents
    property int labelSize: Theme.bodyM
    signal clicked()

    opacity: enabled ? 1 : Theme.stateDisabled

    Surface {
        anchors.fill: parent
        anchors.margins: 5
        radius: Theme.shapeSm
        elevation: 0.4
        fillColor: root.highlighted ? Theme.primary : (ma.pressed ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)
    }

    Column {
        anchors.centerIn: parent
        width: parent.width - 20
        spacing: 8

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: root.icon
            size: root.iconSize
            color: root.highlighted ? Theme.inkPrimary : Theme.primary
        }
        Text {
            width: parent.width
            text: root.label
            color: root.highlighted ? Theme.inkPrimary : Theme.inkSurface
            font.pixelSize: root.labelSize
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
