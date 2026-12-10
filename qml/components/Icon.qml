import QtQuick
import RiserBot
import "IconGlyphs.js" as G

// Material Symbols Rounded glyph (static subset, see external/ui-common/scripts/gen_icons.py), tinted with `color`.
// `name` is the app's own icon name (external/ui-common/scripts/icons.json); "wifi-0" .. "wifi-3" are the Wi-Fi
// signal levels (0 = off).
Item {
    id: root

    property string name: ""
    property int size: 24
    property color color: Theme.inkSurface

    implicitWidth: size
    implicitHeight: size

    readonly property string glyph: {
        const g = G.glyphs[name]
        if (g === undefined && name !== "")
            console.warn("Icon: unknown name '" + name + "'")
        return g === undefined ? "" : g
    }

    Text {
        anchors.fill: parent
        text: root.glyph
        color: root.color
        font.family: "Material Symbols Rounded"
        font.pixelSize: root.size
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
