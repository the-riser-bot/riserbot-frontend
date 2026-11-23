import QtQuick
import QtQuick.Layouts
import RiserBot

// Today in detail on the left, the next five days on the right.
Item {
    id: root

    // App-screen contract (see ScreenStack); inside the carousel the defaults apply
    property int topInset: Theme.insetTop
    readonly property string screenTitle: qsTr("Weather")
    readonly property string screenIcon: "partly"

    function condText(code) {
        switch (code) {
        case "clear":  return qsTr("Clear")
        case "partly": return qsTr("Partly cloudy")
        case "cloudy": return qsTr("Cloudy")
        case "rain":   return qsTr("Rain")
        case "storm":  return qsTr("Thunderstorm")
        case "snow":   return qsTr("Snow")
        default:       return qsTr("Fog")
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.gap
        anchors.topMargin: root.topInset
        anchors.bottomMargin: Theme.insetBottom
        spacing: Theme.gap

        WeatherCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 2
            detailed: true
        }

        Card {
            id: forecast
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 3
            title: qsTr("Next 5 days")

            readonly property var days: Weather.forecast.slice(1, 6)
            readonly property real minLo: days.length ? Math.min.apply(null, days.map(d => d.lo)) : 0
            readonly property real maxHi: days.length ? Math.max.apply(null, days.map(d => d.hi)) : 1

            headerContent: [
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: { Settings.values; return Weather.stale ? qsTr("Offline · updated %1").arg(LocaleManager.timeText(Weather.updatedAtMs))
                                                                  : qsTr("Updated %1").arg(LocaleManager.timeText(Weather.updatedAtMs)) }
                    color: Weather.stale ? Theme.orange : Theme.inkSurfaceVariant
                    font.pixelSize: Theme.labelM
                }
            ]

            Column {
                anchors.fill: parent

                Repeater {
                    model: forecast.days

                    Item {
                        id: row
                        required property var modelData
                        required property int index

                        width: parent.width
                        height: parent.height / 5

                        readonly property date d: new Date(modelData.dayMs)

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 1
                            color: Theme.outlineVariant
                            visible: row.index < 4
                        }

                        RowLayout {
                            anchors.fill: parent
                            spacing: 10

                            Column {
                                Layout.preferredWidth: 78
                                Text {
                                    text: LocaleManager.weekdayText(row.modelData.dayMs)
                                    color: Theme.inkSurface
                                    font.pixelSize: Theme.bodyL
                                }
                                Text {
                                    text: (row.d.getMonth() + 1) + "/" + row.d.getDate()
                                    color: Theme.inkSurfaceVariant
                                    font.pixelSize: Theme.labelM + 1
                                }
                            }
                            WeatherIcon { code: row.modelData.code; size: 28 }
                            Text {
                                Layout.preferredWidth: 96
                                text: root.condText(row.modelData.code)
                                color: Theme.inkSurface
                                font.pixelSize: Theme.bodyM
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.preferredWidth: 46
                                horizontalAlignment: Text.AlignRight
                                text: { Settings.values; return Settings.tempText(row.modelData.lo) }
                                color: Theme.inkSurfaceVariant
                                font.pixelSize: Theme.bodyM
                            }
                            // temperature range bar
                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 10
                                Rectangle { anchors.fill: parent; color: Theme.surfaceContainerHigh }
                                Rectangle {
                                    readonly property real span: Math.max(1, forecast.maxHi - forecast.minLo)
                                    x: parent.width * (row.modelData.lo - forecast.minLo) / span
                                    width: Math.max(8, parent.width * (row.modelData.hi - row.modelData.lo) / span)
                                    height: parent.height
                                    color: Theme.primary
                                }
                            }
                            Text {
                                Layout.preferredWidth: 46
                                text: { Settings.values; return Settings.tempText(row.modelData.hi) }
                                color: Theme.inkSurface
                                font.pixelSize: Theme.bodyM
                            }
                        }
                    }
                }
            }

            Text {
                visible: forecast.days.length === 0
                anchors.centerIn: parent
                text: qsTr("No forecast data")
                color: Theme.inkSurfaceVariant
                font.pixelSize: Theme.bodyL
            }
        }
    }
}
