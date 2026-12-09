import QtQuick
import RiserBot

// M3 filled card with a title (labelL) at the top left on a `Surface`.
Item {
    id: root

    property string title: ""
    property color titleColor: Theme.inkSurfaceVariant
    property color fillColor: Theme.cardFill
    property int radius: Theme.shapeSm
    // Countdown outline (the Pomodoro card only): 0..1 fills a thick border clockwise from the top centre
    // in `progressColor`. Below 0 (default) the card keeps the thin hairline border.
    property real progress: -1
    property color progressColor: Theme.primary
    // Right-aligned header content (status text, timestamps)
    property alias headerContent: hdr.data
    default property alias content: body.data
    readonly property alias body: body

    // Tap the card background to open its page (inner buttons keep working: they sit above).
    signal clicked()
    property bool clickable: false
    property bool held: false           // content that handles the press itself shows it here

    Surface {
        anchors.fill: parent
        fillColor: root.fillColor
        radius: root.radius
        borderWidth: root.progress >= 0 ? 0 : 1
        pressedOpacity: root.clickable && (bgTap.pressed || root.held) ? Theme.statePressed : 0
    }
    TrackTimer {
        visible: root.progress >= 0
        anchors.fill: parent
        thickness: Theme.cardBorder
        margin: 0
        cornerRadius: root.radius
        trackColor: Theme.outlineVariant
        color: root.progressColor
        progress: root.progress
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
        font.pixelSize: Theme.labelL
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
