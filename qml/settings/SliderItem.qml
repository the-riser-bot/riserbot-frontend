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

    implicitHeight: 84

    Icon {
        id: ic
        visible: root.icon !== ""
        x: 16
        y: 12
        name: root.icon
        size: 24
        color: Theme.inkSurfaceVariant
    }
    Text {
        anchors.left: root.icon !== "" ? ic.right : parent.left
        anchors.leftMargin: 16
        y: 14
        text: root.title
        color: Theme.inkSurface
        font.pixelSize: Theme.bodyL
    }
    Text {
        anchors.right: parent.right
        anchors.rightMargin: 16
        y: 14
        text: root.value + root.unit
        color: Theme.primary
        font.pixelSize: Theme.bodyL
    }
    RbSlider {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 4
        from: root.from
        to: root.to
        value: root.value
        onMoved: root.moved(Math.round(value))
    }
}
