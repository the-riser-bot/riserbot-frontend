import QtQuick
import RiserBot

// Frame of one App screen (Android-app style): opaque surface, a 52 px title bar with a back
// arrow, icon and title, and the content area below. Content goes into the default slot.
Item {
    id: root

    property string title: ""
    property string icon: ""
    signal backRequested()

    default property alias content: body.data

    Rectangle {
        anchors.fill: parent
        color: Theme.surface
        MouseArea { anchors.fill: parent }      // swallow touches so nothing reaches the pages below
    }

    Item {
        id: header
        height: 52
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top

        IconButton {
            id: backBtn
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            icon: "chevron-left"
            color: Theme.inkSurface
            onClicked: root.backRequested()
        }
        Row {
            anchors.left: backBtn.right
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Icon { anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: 24; color: Theme.primary }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.title
                color: Theme.inkSurface
                font.pixelSize: Theme.titleL
            }
        }
    }

    Item {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
    }
}
