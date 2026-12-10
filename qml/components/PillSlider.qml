import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import RiserBot

// Pill-shaped slider for the quick panel: a 52 px capsule track, filled from the left in primary.
// The icon sits inside the left end; the part of it under the fill is drawn in the fill's ink colour,
// so it stays visible on both the filled and the empty track. No round handle.
//
//   drag or tap on the track
//    |
//    v
//   value follows the finger (visualPosition), moved() fires on user input only
Slider {
    id: control

    property string icon: ""

    from: 0
    to: 100
    stepSize: 1
    implicitWidth: 200
    implicitHeight: 52
    opacity: enabled ? 1 : Theme.stateDisabled
    Material.elevation: 0

    background: Rectangle {
        x: control.leftPadding
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: control.availableWidth
        height: 52
        radius: height / 2
        color: Theme.secondaryContainer

        Icon {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            name: control.icon
            size: 24
            color: Theme.inkSecondaryContainer
        }

        // filled part: the inner rectangle is always the full track width and the wrapper cuts it
        // at the current position, so the rounded ends stay round
        Item {
            width: control.visualPosition * parent.width
            height: parent.height
            clip: true

            Rectangle {
                width: control.availableWidth
                height: parent.height
                radius: height / 2
                color: Theme.primary
            }
            Icon {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                name: control.icon
                size: 24
                color: Theme.inkPrimary
            }
        }
    }

    handle: Item {
        width: 0
        height: 0
    }
}
