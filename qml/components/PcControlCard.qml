import QtQuick
import RiserBot

// Home card: PC controls (speaker, microphone, brightness). Tap the background opens the PC page.
Card {
    id: root

    signal openPc()

    title: qsTr("PC controls")
    titleColor: Pc.online ? Theme.primary : Theme.inkSurfaceVariant
    clickable: true
    onClicked: openPc()

    PcLevelSliders {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: Pc.online
    }
    PcOffline { anchors.centerIn: parent; visible: !Pc.online }
}
