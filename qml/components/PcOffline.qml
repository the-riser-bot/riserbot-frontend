import QtQuick
import QtQuick.Layouts
import RiserBot

// "PC is off" with a Power on button, for home card pages that need the PC.
ColumnLayout {
    spacing: 8

    Text {
        Layout.alignment: Qt.AlignHCenter
        text: Pc.waking ? qsTr("Waking up the PC…") : qsTr("PC is off")
        color: Theme.inkSurfaceVariant
        font.pixelSize: Theme.bodyL
    }
    RbButton {
        Layout.alignment: Qt.AlignHCenter
        kind: "primary"
        icon: "power"
        text: qsTr("Power on")
        enabled: !Pc.waking
        onClicked: Pc.wake()
    }
}
