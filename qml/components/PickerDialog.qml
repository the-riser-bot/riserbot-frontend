import QtQuick
import QtQuick.Layouts
import RiserBot

// Single-choice list (Android "radio dialog"). Use pick(title, options, current, cb)
// with options = [{ label, value }].
Item {
    id: root

    property string title: ""
    property var options: []
    property var current: null
    property var _cb: null

    visible: opacity > 0
    opacity: 0
    Behavior on opacity { NumberAnimation { duration: Theme.durShort } }

    function pick(title, options, current, cb) {
        root.title = title
        root.options = options
        root.current = current
        root._cb = cb
        list.positionViewAtBeginning()
        root.opacity = 1
    }
    function close() {
        root.opacity = 0
        root._cb = null
    }

    DialogSurface {
        anchors.fill: parent
        surfaceWidth: 420
        title: root.title
        onDismissed: root.close()

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(root.options.length * 48, 240)
            clip: true
            model: root.options
            interactive: contentHeight > height

            delegate: Item {
                id: row
                required property var modelData
                readonly property bool selected: modelData.value === root.current

                width: list.width
                height: 48

                Rectangle {   // state layer
                    anchors.fill: parent
                    radius: Theme.shapeMd
                    color: Theme.inkSurface
                    opacity: ma.pressed ? Theme.statePressed : 0
                }
                Rectangle {   // radio
                    id: radio
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20
                    height: 20
                    radius: 10
                    color: "transparent"
                    border.width: 2
                    border.color: row.selected ? Theme.primary : Theme.inkSurfaceVariant
                    Rectangle {
                        anchors.centerIn: parent
                        width: 10
                        height: 10
                        radius: 5
                        color: Theme.primary
                        visible: row.selected
                    }
                }
                Text {
                    anchors.left: radio.right
                    anchors.leftMargin: 16
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.label
                    color: Theme.inkSurface
                    font.pixelSize: Theme.bodyL
                    elide: Text.ElideRight
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    onClicked: {
                        const f = root._cb
                        const v = row.modelData.value
                        root.close()
                        if (f) f(v)
                    }
                }
            }
        }
    }
}
