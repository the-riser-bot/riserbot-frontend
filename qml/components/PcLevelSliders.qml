import QtQuick
import QtQuick.Layouts
import RiserBot

// The PC's three levels (speaker, microphone, screen brightness) on the PC page, drawn with the
// quick panel's PillSlider. Tap the microphone icon to mute it; a new level is sent when the slider is released.
ColumnLayout {
    id: root

    readonly property int trackHeight: 40

    spacing: 16
    enabled: Pc.online

    // speaker volume
    PillSlider {
        id: speaker
        Layout.fillWidth: true
        trackHeight: root.trackHeight
        icon: Pc.muted ? "mute" : "volume"
        level: Pc.volume
        onCommitted: (v) => Pc.setVolume(v)
    }

    // microphone level; its icon is the mute toggle
    PillSlider {
        id: mic
        Layout.fillWidth: true
        trackHeight: root.trackHeight
        icon: Pc.micMuted ? "mic-off" : "mic"
        iconClickable: true
        level: Pc.mic
        onCommitted: (v) => Pc.setMic(v)
        onIconClicked: Pc.toggleMicMute()
    }

    // screen brightness
    PillSlider {
        id: brightness
        Layout.fillWidth: true
        trackHeight: root.trackHeight
        icon: "sun"
        level: Pc.brightness
        onCommitted: (v) => Pc.setBrightness(v)
    }
}
