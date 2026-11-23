import QtQuick
import QtQuick.Layouts
import RiserBot

// In-scene modal (not a Popup, so it scales with the 800x480 stage).
Item {
    id: root

    property string title: ""
    property string message: ""
    property string confirmText: qsTr("Confirm")
    property var _onYes: null

    visible: opacity > 0
    opacity: 0
    Behavior on opacity { NumberAnimation { duration: 110 } }

    function ask(title, message, confirmText, onYes) {
        root.title = title
        root.message = message
        root.confirmText = confirmText
        root._onYes = onYes
        root.opacity = 1
    }
    function close() {
        root.opacity = 0
        root._onYes = null
    }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.72
        MouseArea { anchors.fill: parent }   // swallow touches
    }
    Stripes {
        anchors.fill: parent
        color: Theme.red
        opacity: 0.05
        step: 14
    }

    Card {
        width: 460
        height: col.implicitHeight + 38 + 24
        anchors.centerIn: parent
        title: qsTr("Confirm")
        titleColor: Theme.error

        ColumnLayout {
            id: col
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: 8

            Text {
                text: root.title
                color: Theme.text
                font.pixelSize: Theme.fontLg - 2
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
            Text {
                text: root.message
                color: Theme.textDim
                font.pixelSize: Theme.fontMd - 2
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 8
                spacing: 10

                RbButton {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    text: qsTr("Cancel")
                    onClicked: root.close()
                }
                RbButton {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    kind: "danger"
                    text: root.confirmText
                    onClicked: {
                        const f = root._onYes
                        root.close()
                        if (f) f()
                    }
                }
            }
        }
    }
}
