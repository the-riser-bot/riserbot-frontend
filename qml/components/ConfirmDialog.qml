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
    Behavior on opacity { NumberAnimation { duration: Theme.durShort } }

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

    DialogSurface {
        anchors.fill: parent
        surfaceWidth: 460
        title: root.title
        onDismissed: root.close()

        Text {
            Layout.fillWidth: true
            text: root.message
            color: Theme.inkSurfaceVariant
            font.pixelSize: Theme.bodyL
            wrapMode: Text.WordWrap
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 8
            spacing: 8

            Item { Layout.fillWidth: true }
            RbButton {
                kind: "text"
                text: qsTr("Cancel")
                onClicked: root.close()
            }
            RbButton {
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
