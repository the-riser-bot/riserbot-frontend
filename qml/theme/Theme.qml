pragma Singleton
import QtQuick
import RiserBot
import "Palette.js" as Palette

// Design tokens (Material 3). 800x480 (5:3) design space; sizes are design pixels.
// Dark / light mode and one of nine accents (rainbow + white + black) come from Settings
// ("appearance.mode", "appearance.accent"). Colour roles come from the generated Palette.js
// (external/ui-common/scripts/gen_palette.py).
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
    // `preview` is the pure colour shown in the picker; the real roles come from Palette.js.
    readonly property var swatches: [
        { name: "red",    preview: "#FF4D4D" },
        { name: "orange", preview: "#FF8A1F" },
        { name: "yellow", preview: "#E4FF1A" },
        { name: "green",  preview: "#3DDC84" },
        { name: "blue",   preview: "#2F9BFF" },
        { name: "indigo", preview: "#7B6CFF" },
        { name: "violet", preview: "#C264FF" },
        { name: "white",  preview: "#F2F2F2" },
        { name: "black",  preview: "#111111" }
    ]
    readonly property string accentName: Settings.values["appearance.accent"]
    readonly property var roles: {
        const set = Palette.palettes[accentName] || Palette.palettes["yellow"]
        return dark ? set.dark : set.light
    }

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

    // ---- M3 colour roles ----
    // "on-X" roles are named inkX: QML reserves property names of the form onX (signal handlers).
    readonly property color primary: roles.primary
    readonly property color inkPrimary: roles.onPrimary
    readonly property color primaryContainer: roles.primaryContainer
    readonly property color inkPrimaryContainer: roles.onPrimaryContainer
    readonly property color secondary: roles.secondary
    readonly property color secondaryContainer: roles.secondaryContainer
    readonly property color inkSecondaryContainer: roles.onSecondaryContainer
    readonly property color tertiary: roles.tertiary
    readonly property color error: roles.error
    readonly property color inkError: roles.onError
    readonly property color errorContainer: roles.errorContainer
    readonly property color inkErrorContainer: roles.onErrorContainer
    readonly property color surface: roles.surface
    readonly property color surfaceContainerLow: roles.surfaceContainerLow
    readonly property color surfaceContainer: roles.surfaceContainer
    // Card and surface fill: a tonal container in both themes (a light tint of the accent in the light theme).
    readonly property color cardFill: dark ? roles.surfaceContainer : roles.surfaceContainerLow
    readonly property color surfaceContainerHigh: roles.surfaceContainerHigh
    readonly property color surfaceContainerHighest: roles.surfaceContainerHighest
    readonly property color inkSurface: roles.onSurface
    readonly property color inkSurfaceVariant: roles.onSurfaceVariant
    readonly property color outline: roles.outline
    readonly property color outlineVariant: roles.outlineVariant
    // Inverse card (the home "next event" card): dark on a light theme, light on a dark one
    readonly property color inverseSurface: roles.onSurface
    readonly property color inkInverse: roles.surface
    readonly property color inkInverseVariant: Qt.alpha(roles.surface, 0.75)
    readonly property int cardBorder: 9          // thick outline of a Card with a countdown (the Pomodoro card)
    readonly property color scrim: Qt.rgba(0, 0, 0, 0.5)

    // warning colour (not an M3 role) and the ink that reads on it
    readonly property color orange: dark ? "#FF7A1A" : "#D95A00"
    readonly property color warn: orange
    readonly property color inkWarn: dark ? "#2B1200" : "#FFFFFF"

    // ---- shape ----
    readonly property int shapeXs: 4
    readonly property int shapeSm: 8
    readonly property int shapeMd: 12
    readonly property int shapeLg: 16
    readonly property int shapeXl: 28
    readonly property int shapeFull: 999

    // ---- type scale (px, tuned for 800x480) ----
    readonly property int labelS: 11
    readonly property int labelM: 12
    readonly property int labelL: 14
    readonly property int bodyM: 14
    readonly property int bodyL: 16
    readonly property int titleM: 16
    readonly property int titleL: 22
    readonly property int headlineS: 24

    // ---- home clock fonts (Settings: appearance.clockFont) ----
    // key = setting value, family = font family name, scale = size factor tuned per font
    // (pixel fonts are wider), weight = the weight of the bundled file, colonRaise = how far (fraction of the
    // pixel size) the colon is lifted so it sits at the digits' mid height (TRS Million, Aldrich and Bungee draw it low).
    // Files: fonts/, licences: fonts/licenses/ (Google Sans Flex: external/ui-common/fonts/).
    readonly property var clockFonts: [
        { key: "system", family: "Google Sans Flex", scale: 0.85, weight: Font.Normal, colonRaise: 0, label: qsTr("System font") },
        { key: "lcd",    family: "TRS Million",   scale: 1.0, weight: Font.Normal, colonRaise: 0.16, label: qsTr("LCD dot matrix") },
        { key: "pixel",  family: "Press Start 2P",   scale: 1.0, weight: Font.Normal, colonRaise: 0, label: qsTr("Retro console") },
        { key: "aldrich", family: "Aldrich",         scale: 1.0, weight: Font.Normal, colonRaise: 0.09, label: qsTr("Aldrich") },
        { key: "bungee", family: "Bungee",           scale: 1.0, weight: Font.Normal, colonRaise: 0.045, label: qsTr("Bungee") }
    ]
    // Entry for `key`; an unknown or missing key gives the system font.
    function clockFont(key) {
        for (let i = 0; i < clockFonts.length; ++i)
            if (clockFonts[i].key === key) return clockFonts[i]
        return clockFonts[0]
    }

    // ---- state layers / motion ----
    readonly property real statePressed: 0.10
    readonly property real stateDisabled: 0.38
    readonly property int durShort: 100
    readonly property int durMedium: 250
    readonly property var easeStandard: [0.2, 0, 0, 1, 1, 1]   // easing.bezierCurve

    // ---- metrics ----
    readonly property int gap: 10
    readonly property int pad: 14

    readonly property int insetTop: gap                 // top margin of the page content
    readonly property int insetBottom: gap              // ...and keeps a margin at the bottom
    readonly property int dotsH: 20                     // page-indicator strip along the bottom edge
    readonly property int touchMin: 46
}
