import QtQuick
import QtQuick.Layouts
import RiserBot

// Home card: clock (font from Settings > Appearance), date under it, and a one-line weather summary.
// Tap opens the Weather page.
Card {
    id: root
    title: qsTr("Now")
    clickable: true
    fillColor: "transparent"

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
        // The date goes right under the drawn digits (ClockView.visualHeight), not under its box.
        Item {
            id: stage
            Layout.fillWidth: true
            Layout.fillHeight: true
            readonly property real gap: 4

            ClockView {
                id: clk
                width: stage.width
                height: stage.height - dateText.implicitHeight
                y: (stage.height - (visualHeight + stage.gap + dateText.implicitHeight)) / 2 + visualHeight / 2 - height / 2
                family: Settings.values["appearance.clockFont"] || "system"
                now: Clock.now
            }
            Text {
                id: dateText
                width: stage.width
                y: clk.y + clk.height / 2 + clk.visualHeight / 2 + stage.gap
                horizontalAlignment: Text.AlignHCenter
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
