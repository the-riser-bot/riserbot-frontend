import QtQuick
import RiserBot
import "../KeyboardLayout.js" as Keys

// Reusable ASCII on-screen keyboard. It only reports what was pressed (typed / backspace);
// the owner decides where the text goes. Key data and shift / layer rules: KeyboardLayout.js.
Item {
    id: root

    signal typed(string text)
    signal backspace()

    property int keyLayer: 0        // 0 letters, 1 symbols, 2 more symbols
    property bool shifted: false    // applies to the next letter only

    readonly property int keyH: 56
    readonly property int gapX: 6
    readonly property real unit: (width - 16 - 9 * gapX) / 10     // width of a character key

    implicitHeight: 4 * keyH + 3 * gapX + 16

    function reset() {
        root.keyLayer = 0
        root.shifted = false
    }
    function _press(key) {
        const r = Keys.press(root.keyLayer, root.shifted, key)
        root.keyLayer = r.layer
        root.shifted = r.shifted
        if (r.backspace)
            root.backspace()
        else if (r.text !== "")
            root.typed(r.text)
    }

    Column {
        anchors.centerIn: parent
        spacing: root.gapX

        Repeater {
            model: Keys.rows(root.keyLayer)

            Row {
                id: keyRow
                required property var modelData
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: root.gapX

                Repeater {
                    model: keyRow.modelData

                    Rectangle {
                        id: cap
                        required property var modelData
                        readonly property bool special: modelData.kind !== "char"
                        readonly property bool latched: modelData.kind === "shift" && root.shifted

                        width: modelData.kind === "space" ? 6 * root.unit + 5 * root.gapX
                             : special ? 1.5 * root.unit : root.unit
                        height: root.keyH
                        radius: Theme.shapeSm
                        color: latched ? Theme.primary
                             : special && modelData.kind !== "space" ? Theme.secondaryContainer
                             : Theme.surfaceContainerHighest

                        readonly property color ink: latched ? Theme.inkPrimary
                             : special && modelData.kind !== "space" ? Theme.inkSecondaryContainer
                             : Theme.inkSurface

                        Rectangle {   // state layer
                            anchors.fill: parent
                            radius: parent.radius
                            color: cap.ink
                            opacity: ma.pressed ? Theme.statePressed : 0
                        }
                        Icon {
                            visible: cap.modelData.kind === "shift"
                            anchors.centerIn: parent
                            name: "arrow-up"
                            size: 22
                            color: cap.ink
                        }
                        Text {
                            anchors.centerIn: parent
                            text: root.shifted && root.keyLayer === 0 && cap.modelData.kind === "char"
                                  ? cap.modelData.label.toUpperCase() : cap.modelData.label
                            textFormat: Text.PlainText
                            color: cap.ink
                            font.pixelSize: cap.modelData.kind === "layer" ? Theme.bodyL : Theme.titleL
                        }
                        MouseArea {
                            id: ma
                            anchors.fill: parent
                            // A layer key rebuilds the keys: defer it so this delegate is not destroyed mid-signal.
                            // (Characters must not be deferred: callLater merges repeated calls.)
                            onClicked: cap.modelData.kind === "layer" ? Qt.callLater(root._press, cap.modelData)
                                                                      : root._press(cap.modelData)
                        }
                    }
                }
            }
        }
    }
}
