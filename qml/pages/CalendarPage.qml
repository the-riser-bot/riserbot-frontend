import QtQuick
import QtQuick.Layouts
import RiserBot

Item {
    Card {
        anchors.fill: parent
        anchors.margins: Theme.gap
        anchors.topMargin: Theme.insetTop
        anchors.bottomMargin: Theme.insetBottom
        title: qsTr("Next 7 days")

        ListView {
            id: list
            anchors.fill: parent
            clip: true
            model: Calendar
            spacing: 0

            section.property: "dayKey"
            section.criteria: ViewSection.FullString
            section.delegate: Item {
                id: sec
                required property string section
                width: list.width
                height: 34

                Box {
                    id: dayTag
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 3
                    width: dayText.implicitWidth + 22
                    height: 22
                    fillColor: LocaleManager.daysFromToday(sec.section) === 0 ? Theme.accent : Theme.panelHi
                    strokeColor: Theme.line
                    strokeWidth: LocaleManager.daysFromToday(sec.section) === 0 ? 0 : 2

                    Text {
                        id: dayText
                        anchors.centerIn: parent
                        text: {
                            const d = LocaleManager.daysFromToday(sec.section)
                            const date = LocaleManager.dateTextIso(sec.section)
                            if (d === 0) return qsTr("Today") + " · " + date
                            if (d === 1) return qsTr("Tomorrow") + " · " + date
                            return date
                        }
                        color: LocaleManager.daysFromToday(sec.section) === 0 ? Theme.accentInk : Theme.text
                        font.pixelSize: Theme.fontSm
                    }
                }
                Rectangle {
                    anchors.left: dayTag.right
                    anchors.leftMargin: 8
                    anchors.right: parent.right
                    anchors.verticalCenter: dayTag.verticalCenter
                    height: 1
                    color: Theme.line
                }
            }

            delegate: Item {
                id: row
                required property string title
                required property real startMs
                required property real endMs
                required property string source
                required property bool allDay

                width: list.width
                height: 40

                Rectangle {
                    id: bar
                    width: 4
                    height: 24
                    anchors.verticalCenter: parent.verticalCenter
                    color: row.source === "google" ? Theme.accent : Theme.cyan
                }
                Text {
                    id: when
                    width: 120
                    anchors.left: bar.right
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.allDay ? qsTr("All day")
                        : LocaleManager.timeText(row.startMs) + "–" + LocaleManager.timeText(row.endMs)
                    color: Theme.textDim
                    font.pixelSize: Theme.fontSm
                }
                Text {
                    anchors.left: when.right
                    anchors.right: src.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.title
                    color: Theme.text
                    font.pixelSize: Theme.fontMd
                    elide: Text.ElideRight
                }
                Text {
                    id: src
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.source === "google" ? "Google" : "Outlook"
                    color: row.source === "google" ? Theme.accent : Theme.cyan
                    font.pixelSize: Theme.fontXs
                }
            }

            Text {
                visible: list.count === 0
                anchors.centerIn: parent
                text: qsTr("No upcoming events")
                color: Theme.textDim
                font.pixelSize: Theme.fontMd
            }
        }
    }
}
