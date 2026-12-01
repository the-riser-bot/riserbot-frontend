import QtQuick
import QtQuick.Layouts
import RiserBot

// The PC's three levels (speaker, microphone, screen brightness), shared by the PC page and the
// home card. Tap the microphone icon to mute it; moving a slider sends the new level.
ColumnLayout {
    id: root

    spacing: 0
    enabled: Pc.online

    component LevelRow: RowLayout {
        id: line

        property string icon: ""
        property int value: 0
        property bool tappable: false        // the icon is a button
        signal moved(int value)
        signal iconTapped()

        Layout.fillWidth: true

        IconButton {
            icon: line.icon
            color: Theme.primary
            enabled: line.tappable
            onClicked: line.iconTapped()
        }
        RbSlider {
            Layout.fillWidth: true
            value: line.value
            onMoved: line.moved(Math.round(value))
        }
        Text {
            Layout.preferredWidth: 34
            text: line.value
            color: Theme.inkSurface
            font.pixelSize: Theme.bodyM
            horizontalAlignment: Text.AlignRight
        }
    }

    LevelRow {
        icon: Pc.muted ? "mute" : "volume"
        value: Pc.volume
        onMoved: (v) => Pc.setVolume(v)
    }
    LevelRow {
        icon: Pc.micMuted ? "mic-off" : "mic"
        value: Pc.mic
        tappable: true
        onMoved: (v) => Pc.setMic(v)
        onIconTapped: Pc.toggleMicMute()
    }
    LevelRow {
        icon: "sun"
        value: Pc.brightness
        onMoved: (v) => Pc.setBrightness(v)
    }
}
