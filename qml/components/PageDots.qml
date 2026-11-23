import QtQuick
import RiserBot

// Android-launcher style page indicator: a vertical strip of dots, the current page is an
// elongated pill. Tapping a dot jumps to that page (touch area wider than the dot).
Item {
    id: root

    property int count: 0
    property int currentIndex: 0
    signal activated(int index)

    implicitWidth: Theme.dotsW

    Column {
        anchors.centerIn: parent

        Repeater {
            model: root.count

            Item {
                id: dot
                required property int index
                readonly property bool active: index === root.currentIndex

                width: root.width
                height: 28

                Rectangle {
                    anchors.centerIn: parent
                    width: 8
                    height: dot.active ? 20 : 8
                    radius: 4
                    color: dot.active ? Theme.primary : Theme.outlineVariant
                    Behavior on height { NumberAnimation { duration: Theme.durShort } }
                }
                MouseArea {
                    x: -12
                    width: 32
                    height: parent.height
                    onClicked: root.activated(dot.index)
                }
            }
        }
    }
}
