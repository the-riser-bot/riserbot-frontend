import QtQuick
import RiserBot

// Launcher tile: an icon over a label. Rounded square container by default; `round` makes it a circle
// holding the icon with the label underneath (the home shortcuts). `highlighted` is the short
// "just launched" flash; a disabled tile is dimmed.
Item {
    id: root

    property string icon: ""
    property string label: ""
    property bool highlighted: false
    property bool round: false
    property int diameter: 56            // round only
    property int iconSize: 36            // the home quick-launch strip uses smaller contents
    property int labelSize: Theme.bodyM
    signal clicked()

    opacity: enabled ? 1 : Theme.stateDisabled

    Surface {
        visible: !root.round
        anchors.fill: parent
        anchors.margins: 5
        radius: Theme.shapeLg
        fillColor: root.highlighted ? Theme.primary : (ma.pressed ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)
    }

    Column {
        anchors.centerIn: parent
        width: root.round ? parent.width : parent.width - 20
        spacing: root.round ? 6 : 8

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.round ? root.diameter : root.iconSize
            height: width

            Rectangle {
                visible: root.round
                anchors.fill: parent
                radius: width / 2
                color: root.highlighted ? Theme.primary : (ma.pressed ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)
            }
            Icon {
                anchors.centerIn: parent
                name: root.icon
                size: root.round ? Math.round(root.diameter * 0.46) : root.iconSize
                color: root.highlighted ? Theme.inkPrimary : Theme.primary
            }
        }
        Text {
            width: parent.width
            text: root.label
            color: root.round || !root.highlighted ? Theme.inkSurface : Theme.inkPrimary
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
