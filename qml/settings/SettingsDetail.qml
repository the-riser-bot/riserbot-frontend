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
        height: 52
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top

        Item {
            id: backBtn
            width: 60
            height: 38
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            scale: backMa.pressed ? 0.94 : 1

            Box {
                anchors.fill: parent
                fillColor: Theme.panelHi
                strokeColor: Theme.line
                strokeWidth: 2
            }
            Icon {
                anchors.centerIn: parent
                name: "chevron-left"
                size: 20
                color: Theme.accent
            }
            MouseArea {
                id: backMa
                anchors.fill: parent
                onClicked: if (root.goBack) root.goBack()
            }
        }

        Box {
            id: tag
            anchors.left: backBtn.right
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: tagRow.implicitWidth + 36
            height: 32
            fillColor: Theme.accent

            Row {
                id: tagRow
                anchors.centerIn: parent
                spacing: 8
                Icon { anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: 20; color: Theme.accentInk }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.title
                    color: Theme.accentInk
                    font.pixelSize: Theme.fontMd
                }
            }
        }

        Rectangle {
            anchors.left: tag.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            height: 2
            color: Theme.line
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
