import QtQuick
import RiserBot

// M3 navigation rail on the left edge: icon with a pill indicator on the current page, and a
// small label underneath.
Item {
    id: root

    property var model: []                // [{ icon, label }]
    property int currentIndex: 0
    signal activated(int index)

    Rectangle { anchors.fill: parent; color: Theme.surface }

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

                Item {
                    id: group
                    anchors.fill: parent
                    scale: ma.pressed ? 0.92 : 1
                    Behavior on scale { NumberAnimation { duration: Theme.durShort } }

                    Rectangle {
                        id: pill
                        width: 48
                        height: 28
                        radius: height / 2
                        x: (parent.width - width) / 2
                        y: (parent.height - (height + 4 + label.implicitHeight)) / 2
                        color: cell.active ? Theme.secondaryContainer : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.durShort } }

                        Icon {
                            anchors.centerIn: parent
                            name: cell.modelData.icon
                            size: 22
                            color: cell.active ? Theme.inkSecondaryContainer : Theme.inkSurfaceVariant
                        }
                    }
                    Text {
                        id: label
                        width: parent.width - 4
                        x: 2
                        y: pill.y + pill.height + 4
                        horizontalAlignment: Text.AlignHCenter
                        text: cell.modelData.label
                        elide: Text.ElideRight
                        font.pixelSize: Theme.labelS
                        color: cell.active ? Theme.inkSurface : Theme.inkSurfaceVariant
                    }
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
