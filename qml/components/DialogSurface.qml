import QtQuick
import QtQuick.Layouts
import RiserBot

// Dialog layer: scrim + centred `Surface` (28 px corners) with a headline. Lives inside the
// 800x480 stage (not a Popup) so it scales with the stage. Content goes into the default slot,
// a ColumnLayout, so children can use Layout.* properties. The owner fades the whole item
// (opacity) and decides visibility.
Item {
    id: root

    property string title: ""
    property int surfaceWidth: 420
    property bool dismissable: true      // tapping the scrim emits dismissed()
    property real surfaceScale: 1
    signal dismissed()

    default property alias content: body.data

    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
        MouseArea {
            anchors.fill: parent
            onClicked: if (root.dismissable) root.dismissed()
        }
    }

    Surface {
        id: surface
        width: root.surfaceWidth
        height: col.implicitHeight + 48
        anchors.centerIn: parent
        radius: Theme.shapeXl
        fillColor: Theme.surfaceContainerHigh
        elevation: 3
        scale: root.surfaceScale

        MouseArea { anchors.fill: parent }   // taps on the surface must not reach the scrim

        ColumnLayout {
            id: col
            x: 24
            y: 24
            width: parent.width - 48
            spacing: 16

            Text {
                visible: root.title !== ""
                Layout.fillWidth: true
                text: root.title
                textFormat: Text.PlainText
                color: Theme.inkSurface
                font.pixelSize: Theme.headlineS
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            ColumnLayout {
                id: body
                Layout.fillWidth: true
                spacing: 12
            }
        }
    }
}
