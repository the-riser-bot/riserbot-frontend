import QtQuick
import QtQuick.Layouts
import RiserBot

// Today's weather.
//  - compact (home, default): left-aligned, small refresh button, tap opens the Weather page
//  - detailed (Weather page): everything centred, refresh button underneath
Card {
    id: root
    title: qsTr("Today's weather")
    clickable: !detailed

    property bool detailed: false

    readonly property var today: Weather.forecast.length > 0 ? Weather.forecast[0] : null
    readonly property int hAlign: detailed ? Qt.AlignHCenter : Qt.AlignLeft

    headerContent: [
        NumText {
            visible: Weather.stale
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("Offline · updated %1").arg(LocaleManager.timeText(Weather.updatedAtMs))
            color: Theme.orange
            font.pixelSize: Theme.fontXs
        },
        NumText {
            visible: !Weather.stale
            anchors.verticalCenter: parent.verticalCenter
            text: Settings.values["weather.city"]
            color: Theme.textDim
            font.pixelSize: Theme.fontXs
        }
    ]

    ColumnLayout {
        anchors.fill: parent
        spacing: root.detailed ? 4 : 0

        Item { Layout.fillHeight: true; visible: root.detailed }          // centre the block vertically

        RowLayout {
            Layout.fillWidth: !root.detailed
            Layout.alignment: root.hAlign
            spacing: 10

            WeatherIcon { code: Weather.condition; size: root.detailed ? 44 : 34; Layout.alignment: Qt.AlignVCenter }
            NumText {
                text: { Settings.values; return Settings.tempText(Weather.tempC) }
                color: Theme.text
                font.pixelSize: root.detailed ? 40 : 32
            }
            Item { Layout.fillWidth: true; visible: !root.detailed }

            // compact: small refresh button at the right of the temperature row
            RbButton {
                visible: !root.detailed
                Layout.preferredWidth: 44
                Layout.preferredHeight: 36
                Layout.alignment: Qt.AlignVCenter
                icon: "restart"
                onClicked: Weather.refresh()
            }
        }

        NumText {
            text: Weather.description
            color: Theme.accent
            font.pixelSize: Theme.fontMd
            elide: Text.ElideRight
            horizontalAlignment: root.detailed ? Text.AlignHCenter : Text.AlignLeft
            Layout.fillWidth: true
        }

        Item { Layout.fillHeight: true; visible: !root.detailed }         // compact: push the figures to the bottom

        NumText {
            text: { Settings.values; return qsTr("High %1 · Low %2").arg(root.today ? Settings.tempText(root.today.hi) : "–").arg(root.today ? Settings.tempText(root.today.lo) : "–") }
            color: Theme.textDim
            font.pixelSize: Theme.fontXs + 1
            elide: Text.ElideRight
            horizontalAlignment: root.detailed ? Text.AlignHCenter : Text.AlignLeft
            Layout.fillWidth: true
        }
        NumText {
            text: { Settings.values; return qsTr("Feels like %1 · Humidity %2%").arg(Settings.tempText(Weather.feelsC)).arg(Weather.humidity) }
            color: Theme.textDim
            font.pixelSize: Theme.fontXs + 1
            elide: Text.ElideRight
            horizontalAlignment: root.detailed ? Text.AlignHCenter : Text.AlignLeft
            Layout.fillWidth: true
        }

        // detailed: full-width-ish refresh button below the figures
        RbButton {
            visible: root.detailed
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 12
            Layout.preferredWidth: 190
            kind: "primary"
            icon: "restart"
            text: qsTr("Refresh")
            onClicked: Weather.refresh()
        }

        Item { Layout.fillHeight: true; visible: root.detailed }
    }
}
