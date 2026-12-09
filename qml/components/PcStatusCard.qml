import QtQuick
import QtQuick.Layouts
import RiserBot

// Home card: PC status (the `PcDial`). Tap opens the PC page.
Card {
    id: root

    signal openPc()

    title: qsTr("PC controls")
    titleColor: Pc.online ? Theme.primary : Theme.inkSurfaceVariant
    clickable: true
    onClicked: openPc()

    headerContent: [
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Pc.waking ? qsTr("Waking…") : Pc.online ? qsTr("Online") : qsTr("Offline")
            color: Pc.online ? Theme.primary : Theme.inkSurfaceVariant
            font.pixelSize: Theme.labelM
        }
    ]

    PcDial {
        anchors.fill: parent
        visible: Pc.online
    }
    PcOffline { anchors.centerIn: parent; visible: !Pc.online }
}
