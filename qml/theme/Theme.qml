pragma Singleton
import QtQuick
import RiserBot

// Design tokens. 800x480 (5:3) design space; sizes are design pixels.
// Dark / light mode and one of nine accent colours (rainbow + white + black)
// come from Settings ("appearance.mode", "appearance.accent").
QtObject {
    id: root

    // ---- mode ----
    readonly property string modeSetting: Settings.values["appearance.mode"]
    readonly property bool isNight: {
        const h = new Date(Clock.now).getHours()
        const from = Settings.values["system.nightFrom"]
        const to = Settings.values["system.nightTo"]
        return from > to ? (h >= from || h < to) : (h >= from && h < to)
    }
    readonly property bool dark: modeSetting === "light" ? false : modeSetting === "auto" ? isNight : true

    // ---- accent ----
    // Swatch order = rainbow, then white, black. `preview` is the pure colour shown
    // in the picker. White / black adapt to the mode so they never vanish into the
    // background (white -> grey on light, black -> grey on dark).
    readonly property var swatches: [
        { name: "red",    preview: "#FF4D4D", dark: "#FF4D4D", light: "#D32F2F" },
        { name: "orange", preview: "#FF8A1F", dark: "#FF8A1F", light: "#D95A00" },
        { name: "yellow", preview: "#E4FF1A", dark: "#E4FF1A", light: "#A68F00" },
        { name: "green",  preview: "#3DDC84", dark: "#3DDC84", light: "#1E8E4E" },
        { name: "blue",   preview: "#2F9BFF", dark: "#2F9BFF", light: "#1565C0" },
        { name: "indigo", preview: "#7B6CFF", dark: "#7B6CFF", light: "#4338CA" },
        { name: "violet", preview: "#C264FF", dark: "#C264FF", light: "#8E24AA" },
        { name: "white",  preview: "#F2F2F2", dark: "#F2F2F2", light: "#9A9A9A" },
        { name: "black",  preview: "#111111", dark: "#8C8C8C", light: "#111111" }
    ]
    readonly property string accentName: Settings.values["appearance.accent"]
    readonly property var swatch: {
        for (let i = 0; i < swatches.length; ++i)
            if (swatches[i].name === accentName) return swatches[i]
        return swatches[2]
    }

    readonly property color accent: dark ? swatch.dark : swatch.light
    // readable text/icon colour on top of an accent fill
    readonly property color accentInk: (0.299 * accent.r + 0.587 * accent.g + 0.114 * accent.b) > 0.58
                                       ? "#0A0A0A" : "#FFFFFF"
    // second colour for charts / info; flips away when the accent is blue-ish
    readonly property bool coolAccent: accentName === "blue" || accentName === "indigo" || accentName === "green"
    readonly property color cyan: coolAccent ? orange : (dark ? "#27D3FF" : "#0A7EA4")

    function accentLabel(name) {
        switch (name) {
        case "red":    return qsTr("Red")
        case "orange": return qsTr("Orange")
        case "yellow": return qsTr("Yellow")
        case "green":  return qsTr("Green")
        case "blue":   return qsTr("Blue")
        case "indigo": return qsTr("Indigo")
        case "violet": return qsTr("Violet")
        case "white":  return qsTr("White")
        default:       return qsTr("Black")
        }
    }

    // ---- surfaces ----
    readonly property color bg: dark ? "#070707" : "#E9E9E9"
    readonly property color panel: dark ? "#141414" : "#FFFFFF"
    readonly property color panelHi: dark ? "#202020" : "#E2E2E2"
    readonly property color line: dark ? "#323232" : "#BEBEBE"
    readonly property color text: dark ? "#F4F4F4" : "#111111"
    readonly property color textDim: dark ? "#8F8F8F" : "#5A5A5A"

    readonly property color orange: dark ? "#FF7A1A" : "#D95A00"
    readonly property color red: dark ? "#FF3B3B" : "#D32F2F"

    // ---- metrics ----
    readonly property int gap: 10
    readonly property int pad: 14

    readonly property int fontXs: 12
    readonly property int fontSm: 14
    readonly property int fontMd: 17
    readonly property int fontLg: 24

    readonly property int statusBarH: 32
    readonly property int insetTop: statusBarH + 6      // page content starts below the status bar
    readonly property int insetBottom: gap              // ...and keeps a margin at the bottom
    readonly property int railW: 56                     // left nav rail
    readonly property int touchMin: 46
}
