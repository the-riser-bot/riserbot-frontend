import QtQuick
import RiserBot

// Title + live value, slider underneath
Item {
    id: root

    property string icon: ""
    property string title: ""
    property int value: 0
    property int from: 0
    property int to: 100
    property string unit: "%"
    signal moved(int value)

    implicitHeight: 80

    Icon {
        id: ic
        visible: root.icon !== ""
        x: 12
        y: 10
        name: root.icon
        size: 22
        color: Theme.accent
    }
    Text {
        anchors.left: root.icon !== "" ? ic.right : parent.left
        anchors.leftMargin: root.icon !== "" ? 14 : 12
        y: 10
        text: root.title
        color: Theme.text
        font.pixelSize: Theme.fontMd
    }
    Text {
        anchors.right: parent.right
        anchors.rightMargin: 14
        y: 10
        text: root.value + root.unit
        color: Theme.accent
        font.pixelSize: Theme.fontMd
    }
    RbSlider {
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 4
        from: root.from
        to: root.to
        value: root.value
        onMoved: root.moved(Math.round(value))
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Theme.line
    }
}
