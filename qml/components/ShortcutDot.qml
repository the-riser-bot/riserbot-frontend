import QtQuick
import RiserBot

// Round launcher button: a circle holding the icon, the label underneath. `highlighted` is the short
// "just launched" flash; a disabled one is dimmed.
Item {
    id: root

    property string icon: ""
    property string label: ""
    property bool highlighted: false
    property int diameter: 56
    signal clicked()

    opacity: enabled ? 1 : Theme.stateDisabled

    Column {
        anchors.centerIn: parent
        width: parent.width
        spacing: 6

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.diameter
            height: root.diameter
            radius: width / 2
            color: root.highlighted ? Theme.primary : (ma.pressed ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)

            Icon {
                anchors.centerIn: parent
                name: root.icon
                size: Math.round(root.diameter * 0.46)
                color: root.highlighted ? Theme.inkPrimary : Theme.primary
            }
        }
        Text {
            width: parent.width
            text: root.label
            color: Theme.inkSurface
            font.pixelSize: Theme.labelM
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
