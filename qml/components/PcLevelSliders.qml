import QtQuick
import QtQuick.Layouts
import RiserBot

// The PC's three levels (speaker, microphone, screen brightness) on the PC page, drawn with the
// quick panel's PillSlider. The microphone row has a square button on its right that mutes the mic;
// the other two rows get an empty spacer of the same width so the three sliders line up.
// Moving a slider sends the new level.
//
//   [ (vol)  speaker ............................ ]  [ spacer ]
//   [ (mic)  microphone ......................... ]  [ mute ]
//   [ (sun)  brightness ......................... ]  [ spacer ]
ColumnLayout {
    id: root

    readonly property int trackHeight: 40

    spacing: 6
    enabled: Pc.online

    // speaker volume
    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        PillSlider {
            id: speaker
            Layout.fillWidth: true
            trackHeight: root.trackHeight
            icon: Pc.muted ? "mute" : "volume"
            value: Pc.volume
            onMoved: Pc.setVolume(Math.round(speaker.value))
        }
        Item {   // same width as the mute button below
            implicitWidth: root.trackHeight
            implicitHeight: root.trackHeight
        }
    }

    // microphone level, with the mute toggle
    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        PillSlider {
            id: mic
            Layout.fillWidth: true
            trackHeight: root.trackHeight
            icon: Pc.micMuted ? "mic-off" : "mic"
            value: Pc.mic
            onMoved: Pc.setMic(Math.round(mic.value))
        }
        // mute toggle, same look as the night-dim button in the quick panel
        Rectangle {
            implicitWidth: root.trackHeight
            implicitHeight: root.trackHeight
            radius: Theme.shapeLg
            color: Pc.micMuted ? Theme.primary : Theme.secondaryContainer
            Icon {
                anchors.centerIn: parent
                name: Pc.micMuted ? "mic-off" : "mic"
                size: 24
                color: Pc.micMuted ? Theme.inkPrimary : Theme.inkSecondaryContainer
            }
            MouseArea {
                anchors.fill: parent
                onClicked: Pc.toggleMicMute()
            }
        }
    }

    // screen brightness
    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        PillSlider {
            id: brightness
            Layout.fillWidth: true
            trackHeight: root.trackHeight
            icon: "sun"
            value: Pc.brightness
            onMoved: Pc.setBrightness(Math.round(brightness.value))
        }
        Item {   // same width as the mute button above
            implicitWidth: root.trackHeight
            implicitHeight: root.trackHeight
        }
    }
}
