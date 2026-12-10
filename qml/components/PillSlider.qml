import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import RiserBot

// Pill-shaped slider: a capsule track (trackHeight, 52 px by default), filled from the left in primary.
// The icon sits inside the left end; the part of it under the fill is drawn in the fill's ink colour,
// so it stays visible on both the filled and the empty track. No round handle.
// With iconClickable the left end is a button (iconClicked) and does not move the value.
//
//   drag or tap on the track
//    |
//    v
//   value follows the finger (visualPosition); committed() fires on release (see ReleaseSlider),
//   moved() on every step. Bind `level`, not `value`.
ReleaseSlider {
    id: control

    property string icon: ""
    property int trackHeight: 52
    property bool iconClickable: false
    signal iconClicked()
    readonly property real iconX: Math.max(14, (trackHeight - 24) / 2)   // centred in the round end when tall

    from: 0
    to: 100
    stepSize: 1
    implicitWidth: 200
    implicitHeight: trackHeight
    opacity: enabled ? 1 : Theme.stateDisabled
    Material.elevation: 0

    background: Rectangle {
        x: control.leftPadding
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: control.availableWidth
        height: control.trackHeight
        radius: height / 2
        color: Theme.secondaryContainer

        Icon {
            x: control.iconX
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
                x: control.iconX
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

    MouseArea {
        visible: control.iconClickable
        width: control.leftPadding + Math.max(52, control.iconX + 38)   // the icon plus a finger's worth around it
        height: control.height
        onClicked: control.iconClicked()
    }
}
