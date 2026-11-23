import QtQuick
import RiserBot

// Vertical icon rail on the left edge. The current page's icon is lit in the accent colour.
Item {
    id: root

    property var model: []                // [{ icon, label }]
    property int currentIndex: 0
    signal activated(int index)

    // same dark translucent look as the status bar, in both themes
    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.78) }

    Column {
        anchors.fill: parent

        Repeater {
            model: root.model

            Item {
                id: cell
                required property var modelData
                required property int index
                readonly property bool active: index === root.currentIndex

                width: root.width
                height: root.height / root.model.length

                Icon {
                    anchors.centerIn: parent
                    name: cell.modelData.icon
                    size: 24
                    color: cell.active ? Theme.accent : "#ffffff"
                    opacity: cell.active ? 1 : 0.6
                    scale: ma.pressed ? 0.85 : 1
                    Behavior on scale { NumberAnimation { duration: 80 } }
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    onClicked: root.activated(cell.index)
                }
            }
        }
    }
}
