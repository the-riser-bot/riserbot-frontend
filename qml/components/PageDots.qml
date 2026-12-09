import QtQuick
import RiserBot

// Android-launcher style page indicator: a horizontal strip of dots, the current page is an
// elongated pill. Tapping a dot jumps to that page (touch area wider than the dot).
Item {
    id: root

    property int count: 0
    property int currentIndex: 0
    signal activated(int index)

    implicitHeight: Theme.dotsH

    Row {
        anchors.centerIn: parent

        Repeater {
            model: root.count

            Item {
                id: dot
                required property int index
                readonly property bool active: index === root.currentIndex

                width: 28
                height: root.height

                Rectangle {
                    anchors.centerIn: parent
                    width: dot.active ? 20 : 8
                    height: 8
                    radius: 4
                    color: dot.active ? Theme.primary : Theme.outlineVariant
                    Behavior on width { NumberAnimation { duration: Theme.durShort } }
                }
                MouseArea {
                    y: (parent.height - height) / 2
                    width: parent.width
                    height: 32
                    onClicked: root.activated(dot.index)
                }
            }
        }
    }
}
