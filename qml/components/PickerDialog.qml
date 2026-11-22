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
    Behavior on opacity { NumberAnimation { duration: 110 } }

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

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.72
        MouseArea { anchors.fill: parent; onClicked: root.close() }
    }

    Card {
        width: 420
        height: Math.min(root.options.length * 46, 230) + 38 + 18
        anchors.centerIn: parent
        title: root.title

        ListView {
            id: list
            anchors.fill: parent
            clip: true
            model: root.options
            interactive: contentHeight > height

            delegate: Item {
                id: row
                required property var modelData
                readonly property bool selected: modelData.value === root.current

                width: list.width
                height: 46

                Rectangle {
                    anchors.fill: parent
                    anchors.bottomMargin: 2
                    color: row.selected ? Qt.alpha(Theme.accent, 0.14) : (ma.pressed ? Theme.panelHi : "transparent")
                }
                Rectangle {
                    visible: row.selected
                    width: 4
                    height: parent.height - 2
                    color: Theme.accent
                }
                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.right: tick.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.label
                    color: row.selected ? Theme.accent : Theme.text
                    font.pixelSize: Theme.fontMd
                    elide: Text.ElideRight
                }
                Icon {
                    id: tick
                    visible: row.selected
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    name: "check"
                    size: 20
                    color: Theme.accent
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
