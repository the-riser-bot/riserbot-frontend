import QtQuick
import RiserBot

// Base for a settings category page: back button + title, then scrolling rows.
Item {
    id: root

    property string title: ""
    property string icon: ""
    // Overlays handed in by SettingsPage
    property var picker: null
    property var dialog: null
    property var goBack: null
    // false when hosted by an App screen (its title bar replaces this one)
    property bool showHeader: true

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

    Item {
        id: header
        visible: root.showHeader
        height: root.showHeader ? 52 : 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top

        Item {
            id: backBtn
            width: 40
            height: 40
            x: 8
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {   // state layer
                anchors.fill: parent
                radius: width / 2
                color: Theme.inkSurface
                opacity: backMa.pressed ? Theme.statePressed : 0
            }
            Icon {
                anchors.centerIn: parent
                name: "chevron-left"
                size: 24
                color: Theme.inkSurface
            }
            MouseArea {
                id: backMa
                anchors.fill: parent
                onClicked: if (root.goBack) root.goBack()
            }
        }

        Row {
            anchors.left: backBtn.right
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            Icon { anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: 24; color: Theme.primary }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.title
                color: Theme.inkSurface
                font.pixelSize: Theme.titleL
            }
        }
    }

    Flickable {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        anchors.topMargin: 2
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
