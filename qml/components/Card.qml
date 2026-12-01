import QtQuick
import RiserBot

// M3 filled card with a title (titleM, medium weight) at the top left.
Item {
    id: root

    property string title: ""
    property color titleColor: Theme.inkSurfaceVariant
    property color fillColor: Theme.surfaceContainer
    property int radius: Theme.shapeMd
    // Right-aligned header content (status text, timestamps)
    property alias headerContent: hdr.data
    default property alias content: body.data
    readonly property alias body: body

    // Tap the card background to open its page (inner buttons keep working: they sit above).
    signal clicked()
    property bool clickable: false
    property bool held: false           // content that handles the press itself shows it here

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.fillColor

        Rectangle {   // state layer
            anchors.fill: parent
            radius: parent.radius
            color: Theme.inkSurface
            opacity: root.clickable && (bgTap.pressed || root.held) ? Theme.statePressed : 0
        }
    }
    MouseArea {
        id: bgTap
        anchors.fill: parent
        enabled: root.clickable
        onClicked: root.clicked()
    }

    Text {
        id: tag
        visible: root.title !== ""
        x: Theme.pad
        y: 9
        height: 22
        verticalAlignment: Text.AlignVCenter
        text: root.title
        color: root.titleColor
        font.pixelSize: Theme.titleM
    }

    Row {
        id: hdr
        spacing: 6
        height: 22
        y: 9
        anchors.right: parent.right
        anchors.rightMargin: Theme.pad
        layoutDirection: Qt.RightToLeft
    }

    Item {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.top: tag.visible ? tag.bottom : parent.top
        anchors.leftMargin: Theme.pad
        anchors.rightMargin: Theme.pad
        anchors.bottomMargin: 12
        anchors.topMargin: tag.visible ? 8 : Theme.pad
    }
}
