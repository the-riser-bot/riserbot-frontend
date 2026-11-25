import QtQuick
import QtQuick.Layouts
import RiserBot

// Today's weather for the Weather page: everything centred, refresh button underneath.
// (The home screen shows it inside ClockWeatherCard.)
Card {
    id: root
    title: qsTr("Today's weather")

    readonly property var today: Weather.forecast.length > 0 ? Weather.forecast[0] : null

    headerContent: [
        Text {
            visible: Weather.stale
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("Offline · updated %1").arg(LocaleManager.timeText(Weather.updatedAtMs))
            color: Theme.orange
            font.pixelSize: Theme.labelM
        },
        Text {
            visible: !Weather.stale
            anchors.verticalCenter: parent.verticalCenter
            text: Settings.values["weather.city"]
            color: Theme.inkSurfaceVariant
            font.pixelSize: Theme.labelM
        }
    ]

    ColumnLayout {
        anchors.fill: parent
        spacing: 4

        Item { Layout.fillHeight: true }          // centre the block vertically

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 10

            WeatherIcon { code: Weather.condition; size: 44; Layout.alignment: Qt.AlignVCenter }
            Text {
                text: { Settings.values; return Settings.tempText(Weather.tempC) }
                color: Theme.inkSurface
                font.pixelSize: 40
            }
        }

        Text {
            text: Weather.description
            color: Theme.primary
            font.pixelSize: Theme.bodyL
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
        }

        Text {
            text: { Settings.values; return qsTr("High %1 · Low %2").arg(root.today ? Settings.tempText(root.today.hi) : "–").arg(root.today ? Settings.tempText(root.today.lo) : "–") }
            color: Theme.inkSurfaceVariant
            font.pixelSize: Theme.labelM + 1
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
        }
        Text {
            text: { Settings.values; return qsTr("Feels like %1 · Humidity %2%").arg(Settings.tempText(Weather.feelsC)).arg(Weather.humidity) }
            color: Theme.inkSurfaceVariant
            font.pixelSize: Theme.labelM + 1
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
        }

        RbButton {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 12
            Layout.preferredWidth: 190
            kind: "primary"
            icon: "restart"
            text: qsTr("Refresh")
            onClicked: Weather.refresh()
        }

        Item { Layout.fillHeight: true }
    }
}
