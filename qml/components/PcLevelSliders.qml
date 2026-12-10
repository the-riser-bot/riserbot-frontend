import QtQuick
import QtQuick.Layouts
import RiserBot

// The PC's three levels (speaker, microphone, screen brightness) on the PC page, drawn with the
// quick panel's PillSlider. Tap the microphone icon to mute it; moving a slider sends the new level.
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
        value: Pc.volume
        onMoved: Pc.setVolume(Math.round(speaker.value))
    }

    // microphone level; its icon is the mute toggle
    PillSlider {
        id: mic
        Layout.fillWidth: true
        trackHeight: root.trackHeight
        icon: Pc.micMuted ? "mic-off" : "mic"
        iconClickable: true
        value: Pc.mic
        onMoved: Pc.setMic(Math.round(mic.value))
        onIconClicked: Pc.toggleMicMute()
    }

    // screen brightness
    PillSlider {
        id: brightness
        Layout.fillWidth: true
        trackHeight: root.trackHeight
        icon: "sun"
        value: Pc.brightness
        onMoved: Pc.setBrightness(Math.round(brightness.value))
    }
}
