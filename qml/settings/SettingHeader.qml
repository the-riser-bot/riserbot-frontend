import QtQuick
import RiserBot

// Group label inside a settings page
Item {
    id: root

    property string text: ""

    implicitHeight: 34

    Rectangle {
        id: mark
        width: 6
        height: 14
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.accent
    }
    Text {
        id: label
        anchors.left: mark.right
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        color: Theme.accent
        font.pixelSize: Theme.fontSm
    }
    Rectangle {
        anchors.left: label.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: 1
        color: Theme.line
    }
}
