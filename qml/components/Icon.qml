import QtQuick
import RiserBot

// Font Awesome Free (solid) glyph, tinted with `color`. `name` is the app's own icon name
// (see `glyphs`). "wifi-0" .. "wifi-3" draw the Wi-Fi glyph filled up to the signal level
// (0 = crossed out).
Item {
    id: root

    property string name: ""
    property int size: 24
    property color color: Theme.text

    implicitWidth: size
    implicitHeight: size

    readonly property bool isWifi: name.indexOf("wifi-") === 0
    readonly property int wifiLevel: isWifi ? parseInt(name.slice(5)) : 0
    readonly property string family: "Font Awesome 6 Free"

    readonly property var glyphs: ({
        "apps": "\uf58d",
        "arrow-down": "\uf063",
        "arrow-up": "\uf062",
        "bell": "\uf0f3",
        "calc": "\uf1ec",
        "calendar": "\uf073",
        "camera": "\uf030",
        "chat": "\uf075",
        "check": "\uf00c",
        "chevron-left": "\uf053",
        "chevron-right": "\uf054",
        "chip": "\uf2db",
        "clock": "\uf017",
        "cloud": "\uf0c2",
        "fog": "\uf75f",
        "gamepad": "\uf11b",
        "gear": "\uf013",
        "globe": "\uf0ac",
        "home": "\uf015",
        "info": "\uf05a",
        "key": "\uf084",
        "lan": "\uf796",
        "lock": "\uf023",
        "logout": "\uf2f5",
        "menu": "\uf0c9",
        "module": "\uf1e6",
        "monitor": "\uf390",
        "moon": "\uf186",
        "music": "\uf001",
        "mute": "\uf6a9",
        "note": "\uf249",
        "palette": "\uf53f",
        "partly": "\uf6c4",
        "pause": "\uf04c",
        "pin": "\uf3c5",
        "play": "\uf04b",
        "power": "\uf011",
        "rain": "\uf73d",
        "restart": "\uf2f9",
        "server": "\uf233",
        "slash": "\uf715",
        "sliders": "\uf1de",
        "snow": "\uf2dc",
        "stop": "\uf04d",
        "storm": "\uf76c",
        "sun": "\uf185",
        "sync": "\uf021",
        "timer": "\uf2f2",
        "volume": "\uf028",
        "wake": "\uf0e7",
        "wifi": "\uf1eb"
    })

    function glyph(n) { return glyphs[n] !== undefined ? glyphs[n] : "" }

    // normal icon, or the dim "empty" Wi-Fi fan
    Text {
        anchors.fill: parent
        text: root.isWifi ? root.glyph("wifi") : root.glyph(root.name)
        color: root.color
        opacity: root.isWifi ? 0.28 : 1
        font.family: root.family
        font.weight: Font.Black
        font.pixelSize: Math.round(root.size * 0.85)
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    // Wi-Fi: the lit part grows from the bottom with the level
    Item {
        visible: root.isWifi && root.wifiLevel > 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: parent.height * (root.wifiLevel === 1 ? 0.45 : root.wifiLevel === 2 ? 0.72 : 1)
        clip: true

        Text {
            anchors.bottom: parent.bottom
            width: root.width
            height: root.height
            text: root.glyph("wifi")
            color: root.color
            font.family: root.family
            font.weight: Font.Black
            font.pixelSize: Math.round(root.size * 0.85)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    // Wi-Fi off: strike through
    Text {
        visible: root.isWifi && root.wifiLevel === 0
        anchors.fill: parent
        text: root.glyph("slash")
        color: root.color
        font.family: root.family
        font.weight: Font.Black
        font.pixelSize: Math.round(root.size * 0.85)
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
