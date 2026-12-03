import QtQuick
import QtQuick.Layouts
import RiserBot

// Home card: clock (font and layout from Settings > Appearance), date, and a one-line weather summary.
// Analog layout puts the date beside the dial; the other layouts put it under the clock. Tap opens the Weather page.
Card {
    id: root
    title: qsTr("Now")
    clickable: true
    fillColor: "transparent"

    readonly property bool analog: layoutKey === "analog"
    readonly property string layoutKey: Settings.values["appearance.clockLayout"] || "horizontal"
    readonly property var today: Weather.forecast.length > 0 ? Weather.forecast[0] : null

    // Date text; follows the language like the status bar does.
    readonly property string dateLine: { LocaleManager.locale; return LocaleManager.dateText(Clock.now) }

    headerContent: Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Weather.stale ? qsTr("Offline · updated %1").arg(LocaleManager.timeText(Weather.updatedAtMs))
                            : Settings.values["weather.city"]
        color: Weather.stale ? Theme.orange : Theme.inkSurfaceVariant
        font.pixelSize: Theme.labelM
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 2

        // Clock + date sit together as one group, centred in the space above the weather line.
        // Digital layouts: the date goes right under the drawn digits (ClockView.visualHeight), not under its box.
        // Analog: dial and date sit side by side as one group, centred both ways.
        Item {
            id: stage
            Layout.fillWidth: true
            Layout.fillHeight: true
            // Layout.alignment: Qt.AlignVCenter
            readonly property real gap: 4
            // analog only
            readonly property real dial: height * 0.95
            readonly property real dateW: Math.min(dateText.implicitWidth, width - dial - Theme.pad)
            readonly property real groupX: (width - (dial + Theme.pad + dateW)) / 2

            ClockView {
                id: clk
                width: root.analog ? stage.dial : stage.width
                height: root.analog ? stage.dial : stage.height - dateText.implicitHeight
                x: root.analog ? stage.groupX : 0
                y: root.analog ? (stage.height - height) / 2
                   : (stage.height - (visualHeight + stage.gap + dateText.implicitHeight)) / 2 + visualHeight / 2 - height / 2
                family: Settings.values["appearance.clockFont"] || "system"
                layout: root.layoutKey
                now: Clock.now
            }
            Text {
                id: dateText
                x: root.analog ? stage.groupX + stage.dial + Theme.pad : 0
                width: root.analog ? stage.dateW : stage.width
                y: root.analog ? (stage.height - height) / 2 : clk.y + clk.height / 2 + clk.visualHeight / 2 + stage.gap
                horizontalAlignment: root.analog ? Text.AlignLeft : Text.AlignHCenter
                text: root.dateLine
                color: Theme.inkSurfaceVariant
                font.pixelSize: Theme.bodyM
                elide: Text.ElideRight
            }
        }

        RowLayout {   // weather summary
            Layout.fillWidth: true
            spacing: 8
            WeatherIcon { code: Weather.condition; size: 24; Layout.alignment: Qt.AlignVCenter }
            Text {
                text: { Settings.values; return Settings.tempText(Weather.tempC) }
                color: Theme.inkSurface
                font.pixelSize: Theme.titleM
            }
            Text {   // description, elided first when space is short
                Layout.fillWidth: true
                text: Weather.description
                color: Theme.primary
                font.pixelSize: Theme.labelM + 1
                elide: Text.ElideRight
            }
            Text {   // high / low, kept whole
                text: { Settings.values; return (root.today ? Settings.tempText(root.today.hi) : "–")
                        + " / " + (root.today ? Settings.tempText(root.today.lo) : "–") }
                color: Theme.inkSurfaceVariant
                font.pixelSize: Theme.labelM + 1
            }
        }
    }
}
