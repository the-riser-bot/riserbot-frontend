import QtQuick
import RiserBot

// Scattered stickers behind the pages (stage coordinates, 800x480).
// Every entry is a placeholder cross for now; give an entry a `source`
// (e.g. "qrc:/qt/qml/RiserBot/assets/collage/star.png") when its artwork is ready.
Item {
    id: root

    readonly property var stickers: [
        { kind: "ring",   x: -34, y: 70,  size: 150, rot: 0,   strength: 0.10 },
        { kind: "burst",  x: 700, y: -30, size: 150, rot: 12,  strength: 0.10 },
        { kind: "square", x: 372, y: 398, size: 92,  rot: 18,  strength: 0.10 },
        { kind: "ring",   x: 750, y: 350, size: 130, rot: 0,   strength: 0.14, accented: true },
        { kind: "cross",  x: 18,  y: 372, size: 76,  rot: 0,   strength: 0.12 },
        { kind: "burst",  x: 120, y: 214, size: 104, rot: 22,  strength: 0.08 },
        { kind: "square", x: 520, y: 14,  size: 64,  rot: -14, strength: 0.10 },
        { kind: "ring",   x: 290, y: -34, size: 104, rot: 0,   strength: 0.08 },
        { kind: "cross",  x: 610, y: 236, size: 54,  rot: 0,   strength: 0.12, accented: true },
        { kind: "square", x: 214, y: 330, size: 70,  rot: 32,  strength: 0.08 }
    ]

    Repeater {
        model: root.stickers

        CollageItem {
            required property var modelData
            x: modelData.x
            y: modelData.y
            width: modelData.size
            height: modelData.size
            rotation: modelData.rot
            kind: modelData.kind
            source: modelData.source !== undefined ? modelData.source : ""
            accented: modelData.accented === true
            strength: modelData.strength
        }
    }
}
