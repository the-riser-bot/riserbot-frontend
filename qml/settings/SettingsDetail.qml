import QtQuick
import RiserBot

// Base for a settings category page: scrolling rows (the App screen provides the title bar).
Item {
    id: root

    property string title: ""
    property string icon: ""
    // Overlays handed in by SettingsPage
    property var picker: null
    property var dialog: null
    property var wifiDialog: null

    // App-screen contract (see ScreenStack)
    readonly property string screenTitle: title
    readonly property string screenIcon: icon

    default property alias rows: col.data

    // ---- helpers shared by the category pages ----
    function numOpts(list, unit) {
        return list.map(function (v) { return { label: unit !== "" ? v + " " + unit : "" + v, value: v } })
    }
    function hourOpts() {
        const out = []
        for (let h = 0; h < 24; ++h)
            out.push({ label: (h < 10 ? "0" : "") + h + ":00", value: h })
        return out
    }
    // Open the picker for a numeric/string setting and write the result back
    function choose(title, options, key) {
        root.picker.pick(title, options, Settings.values[key], function (v) { Settings.set(key, v) })
    }
    function labelFor(options, value) {
        for (let i = 0; i < options.length; ++i)
            if (options[i].value === value) return options[i].label
        return "" + value
    }

    Flickable {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        clip: true
        contentWidth: width
        contentHeight: col.implicitHeight + 8
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: col
            width: parent.width
        }
    }
}
