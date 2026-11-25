import QtQuick
import RiserBot
import "../ClockMath.js" as ClockMath

// The home clock: horizontal "HH:mm", vertical "HH" over "mm", or an analog dial.
//  family: Theme.clockFonts key (unknown -> system font)   layout: horizontal | vertical | analog (unknown -> horizontal)
// Digits sit in fixed-width cells (the widest digit of the font), so the clock never jitters
// when the time changes, even in proportional fonts.
Item {
    id: root

    property string family: "system"
    property string layout: "horizontal"
    property real now: Clock.now
    property color color: Theme.inkSurface

    readonly property string lay: layout === "vertical" || layout === "analog" ? layout : "horizontal"
    readonly property var fontEntry: Theme.clockFont(family)
    readonly property int hour: new Date(now).getHours()
    readonly property int minute: new Date(now).getMinutes()
    readonly property string hh: ClockMath.pad2(hour)
    readonly property string mm: ClockMath.pad2(minute)

    // Font measurements as ratios of the pixel size, taken at 100 px with FontMetrics. They are re-measured
    // in measure(), queued after FontMetrics has settled: the family and weight are applied one after the
    // other, and binding straight to FontMetrics gave stale numbers when the font was switched at run time.
    //  cellR / colonR: width of the widest digit / of the colon      digitH: height of the digits
    //  digitShift: how far the digits sit above the centre of the text box (a font's line box is not centred on
    //  its digits, e.g. Press Start 2P, Bentham), so each Text is moved by digitShift * fs to centre the digits.
    FontMetrics {
        id: fm
        font.family: root.fontEntry.family
        font.pixelSize: 100
        font.weight: root.fontEntry.weight
        onFontChanged: Qt.callLater(root.measure)
    }
    property real cellR: 0.6
    property real colonR: 0.3
    property real digitH: 0.7
    property real digitShift: 0
    function measure() {
        let widest = 0
        for (const d of "0123456789")
            widest = Math.max(widest, fm.advanceWidth(d))
        const box = fm.tightBoundingRect("0123456789")
        cellR = widest / 100
        colonR = fm.advanceWidth(":") / 100
        digitH = box.height / 100
        digitShift = ((-box.y - box.height / 2) - (fm.ascent - fm.descent) / 2) / 100
    }
    Component.onCompleted: Qt.callLater(measure)

    // Pixel size that fits the area (then the per-font scale).
    readonly property real fs: {
        const s = fontEntry.scale
        if (lay === "vertical")
            return Math.min(height / 2 * 0.86, width / (2 * cellR)) * s
        return Math.min(height * 0.85, width / (4 * cellR + colonR)) * s
    }
    readonly property bool analog: lay === "analog"
    // Height of what is actually drawn (the digits), so a caller can put something right under them
    // instead of under the whole box.
    readonly property real visualHeight: analog ? height : (lay === "vertical" ? 1 + digitH : digitH) * fs

    implicitWidth: analog ? implicitHeight : lay === "vertical" ? 2 * cellR * fs : (4 * cellR + colonR) * fs
    implicitHeight: analog ? 120 : lay === "vertical" ? fs * 2 : fs

    // One line of fixed-width characters.
    component Line: Row {
        id: line
        property string text: ""
        Repeater {
            model: line.text.length
            Item {
                required property int index
                readonly property string ch: line.text.charAt(index)
                width: (ch === ":" ? root.colonR : root.cellR) * root.fs
                height: root.fs
                Text {
                    anchors.centerIn: parent
                    // some fonts draw the colon lower than the digits' middle (Theme.clockFonts.colonRaise)
                    anchors.verticalCenterOffset: (root.digitShift - (parent.ch === ":" ? root.fontEntry.colonRaise : 0)) * root.fs
                    text: parent.ch
                    color: root.color
                    font.family: root.fontEntry.family
                    font.pixelSize: root.fs
                    font.weight: root.fontEntry.weight
                }
            }
        }
    }

    Line {
        visible: root.lay === "horizontal"
        anchors.centerIn: parent
        text: root.hh + ":" + root.mm
    }
    Column {
        visible: root.lay === "vertical"
        anchors.centerIn: parent
        Line { anchors.horizontalCenter: parent.horizontalCenter; text: root.hh }
        Line { anchors.horizontalCenter: parent.horizontalCenter; text: root.mm }
    }
    ClockDial {
        visible: root.analog
        anchors.fill: parent
        hour: root.hour
        minute: root.minute
    }
}
