import QtQuick
import RiserBot

// Panel with a title tag (accent-coloured label at the top left).
Item {
    id: root

    property string title: ""
    property color tagColor: Theme.accent
    // Right-aligned header content (status text, timestamps)
    property alias headerContent: hdr.data
    default property alias content: body.data
    readonly property alias body: body

    Box {
        anchors.fill: parent
        fillColor: Qt.alpha(Theme.panel, 0.9)
        strokeColor: Theme.line
        strokeWidth: 2
    }

    // Tap the card background to open its page (inner buttons keep working: they sit above).
    signal clicked()
    property bool clickable: false

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        visible: root.clickable
        color: Theme.accent
        opacity: bgTap.pressed ? 0.12 : 0
    }
    MouseArea {
        id: bgTap
        anchors.fill: parent
        enabled: root.clickable
        onClicked: root.clicked()
    }

    Box {
        id: tag
        visible: root.title !== ""
        fillColor: root.tagColor
        x: 12
        y: 9
        width: tagText.implicitWidth + 28
        height: 22

        Text {
            id: tagText
            anchors.centerIn: parent
            text: root.title
            color: Theme.accentInk
            font.pixelSize: Theme.fontSm
        }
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
