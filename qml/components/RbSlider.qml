import QtQuick
import QtQuick.Controls.Basic
import RiserBot

Slider {
    id: control

    from: 0
    to: 100
    stepSize: 1
    implicitHeight: Theme.touchMin
    opacity: enabled ? 1 : 0.35

    background: Item {
        x: control.leftPadding
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: control.availableWidth
        height: 10

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 6
            color: Theme.panelHi
            border.width: 1
            border.color: Theme.line
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: control.visualPosition * parent.width
            height: 6
            color: Theme.accent
        }
    }

    handle: Box {
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: 22
        height: 30
        fillColor: control.pressed ? Qt.lighter(Theme.accent, 1.3) : Theme.accent
        strokeColor: Theme.bg
        strokeWidth: 2
    }
}
