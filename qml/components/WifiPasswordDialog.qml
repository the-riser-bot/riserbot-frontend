import QtQuick
import QtQuick.Layouts
import RiserBot

// Full-stage password entry for a Wi-Fi network, with the on-screen keyboard (a physical keyboard
// works too). Call open(ssid, onConnect); onConnect(password) runs when "Connect" is pressed.
// The typed text is cleared whenever the dialog closes.
Item {
    id: root

    property string ssid: ""
    property bool reveal: false
    property var _onConnect: null
    readonly property bool shown: opacity > 0

    visible: opacity > 0
    opacity: 0
    Behavior on opacity { NumberAnimation { duration: Theme.durShort } }

    function open(ssid, onConnect) {
        root.ssid = ssid
        root._onConnect = onConnect
        root.reveal = false
        field.clear()
        keys.reset()
        root.opacity = 1
        Qt.callLater(field.forceActiveFocus)
    }
    function close() {
        root.opacity = 0
        root._onConnect = null
        field.clear()
        field.focus = false
    }
    function _submit() {
        if (!Network.validPassword(field.text))
            return
        const f = root._onConnect
        const password = field.text
        root.close()
        if (f) f(password)
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.surface
        MouseArea { anchors.fill: parent }   // nothing reaches the pages below
    }

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: keys.top
        anchors.margins: 16
        spacing: 12

        Text {
            Layout.fillWidth: true
            text: qsTr("Password for %1").arg(root.ssid)
            textFormat: Text.PlainText
            color: Theme.inkSurface
            font.pixelSize: Theme.headlineS
            elide: Text.ElideRight
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Theme.touchMin
                radius: Theme.shapeSm
                color: Theme.surfaceContainerHighest
                border.color: Theme.outline

                TextInput {
                    id: field
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    maximumLength: 64
                    echoMode: root.reveal ? TextInput.Normal : TextInput.Password
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                    color: Theme.inkSurface
                    selectionColor: Theme.primary
                    selectedTextColor: Theme.inkPrimary
                    font.pixelSize: Theme.titleL
                    onAccepted: root._submit()
                }
            }
            RbButton {
                kind: "text"
                text: root.reveal ? qsTr("Hide") : qsTr("Show")
                onClicked: root.reveal = !root.reveal
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: qsTr("8 to 63 characters")
                color: Theme.inkSurfaceVariant
                font.pixelSize: Theme.bodyM
                elide: Text.ElideRight
            }
            RbButton {
                kind: "text"
                text: qsTr("Cancel")
                onClicked: root.close()
            }
            RbButton {
                kind: "primary"
                text: qsTr("Connect")
                enabled: Network.validPassword(field.text)
                onClicked: root._submit()
            }
        }
        Item { Layout.fillHeight: true }
    }

    OnScreenKeyboard {
        id: keys
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        onTyped: (text) => {
            field.remove(field.selectionStart, field.selectionEnd)
            if (field.length < field.maximumLength)
                field.insert(field.cursorPosition, text)
        }
        onBackspace: {
            if (field.selectionStart !== field.selectionEnd)
                field.remove(field.selectionStart, field.selectionEnd)
            else if (field.cursorPosition > 0)
                field.remove(field.cursorPosition - 1, field.cursorPosition)
        }
    }
}
