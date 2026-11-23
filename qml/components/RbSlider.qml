import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import RiserBot

// M3 slider: active track in primary, inactive in secondaryContainer, circular handle.
Slider {
    id: control

    from: 0
    to: 100
    stepSize: 1
    implicitHeight: Theme.touchMin
    opacity: enabled ? 1 : Theme.stateDisabled
    Material.elevation: 0

    // lets ScreenStack know a horizontal drag here is ours, not a swipe-back
    readonly property bool blocksSwipeBack: true

    background: Item {
        x: control.leftPadding
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: control.availableWidth
        height: 20

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 6
            radius: height / 2
            color: Theme.secondaryContainer
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: control.visualPosition * parent.width
            height: 6
            radius: height / 2
            color: Theme.primary
        }
    }

    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: 22
        height: 22
        radius: 11
        color: Theme.primary
        scale: control.pressed ? 1.2 : 1
        Behavior on scale { NumberAnimation { duration: Theme.durShort } }
    }
}
