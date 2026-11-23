import QtQuick
import RiserBot

// Group label inside a settings page (M3 list subheader)
Item {
    id: root

    property string text: ""

    implicitHeight: 40

    Text {
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 4
        text: root.text
        color: Theme.primary
        font.pixelSize: Theme.labelL
    }
}
