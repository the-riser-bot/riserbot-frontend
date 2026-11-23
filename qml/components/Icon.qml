import QtQuick
import QtQuick.Shapes
import RiserBot

// Font Awesome Free (solid) glyph, tinted with `color`. `name` is the app's own icon name
// (see `glyphs`). "wifi-0" .. "wifi-3" draw a dot + 3 arcs lit up to the signal level
// (0 = all dim and crossed out).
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

    // normal (non Wi-Fi) icon
    Text {
        visible: !root.isWifi
        anchors.fill: parent
        text: root.glyph(root.name)
        color: root.color
        font.family: root.family
        font.weight: Font.Black
        font.pixelSize: Math.round(root.size * 0.85)
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    // Wi-Fi: dot + 3 arcs; the parts up to the level are lit, the rest dimmed
    Shape {
        id: wifiShape
        visible: root.isWifi
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        readonly property real cx: root.width / 2
        readonly property real cy: root.height * 0.84
        readonly property real lw: Math.max(1.5, root.size * 0.11)
        readonly property color on: root.color
        readonly property color off: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.28)

        ShapePath {   // dot (level >= 1)
            fillColor: root.wifiLevel >= 1 ? wifiShape.on : wifiShape.off
            strokeColor: "transparent"
            PathAngleArc {
                centerX: wifiShape.cx; centerY: wifiShape.cy
                radiusX: wifiShape.lw * 0.75; radiusY: wifiShape.lw * 0.75
                startAngle: 0; sweepAngle: 360
            }
        }
        ShapePath {   // inner arc (level >= 1)
            fillColor: "transparent"
            strokeColor: root.wifiLevel >= 1 ? wifiShape.on : wifiShape.off
            strokeWidth: wifiShape.lw
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: wifiShape.cx; centerY: wifiShape.cy
                radiusX: root.size * 0.24; radiusY: root.size * 0.24
                startAngle: -135; sweepAngle: 90
            }
        }
        ShapePath {   // middle arc (level >= 2)
            fillColor: "transparent"
            strokeColor: root.wifiLevel >= 2 ? wifiShape.on : wifiShape.off
            strokeWidth: wifiShape.lw
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: wifiShape.cx; centerY: wifiShape.cy
                radiusX: root.size * 0.45; radiusY: root.size * 0.45
                startAngle: -135; sweepAngle: 90
            }
        }
        ShapePath {   // outer arc (level 3)
            fillColor: "transparent"
            strokeColor: root.wifiLevel >= 3 ? wifiShape.on : wifiShape.off
            strokeWidth: wifiShape.lw
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: wifiShape.cx; centerY: wifiShape.cy
                radiusX: root.size * 0.66; radiusY: root.size * 0.66
                startAngle: -135; sweepAngle: 90
            }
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
