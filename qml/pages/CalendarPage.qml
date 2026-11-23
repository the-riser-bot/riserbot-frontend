import QtQuick
import QtQuick.Layouts
import RiserBot

Item {
    id: root

    // App-screen contract (see ScreenStack); inside the carousel the defaults apply
    property int topInset: Theme.insetTop
    readonly property string screenTitle: qsTr("Calendar")
    readonly property string screenIcon: "calendar"

    Card {
        anchors.fill: parent
        anchors.margins: Theme.gap
        anchors.topMargin: root.topInset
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
                    height: 24
                    radius: height / 2
                    fillColor: LocaleManager.daysFromToday(sec.section) === 0 ? Theme.primary : Theme.surfaceContainerHigh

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
                        color: LocaleManager.daysFromToday(sec.section) === 0 ? Theme.inkPrimary : Theme.inkSurface
                        font.pixelSize: Theme.bodyM
                    }
                }
                Rectangle {
                    anchors.left: dayTag.right
                    anchors.leftMargin: 8
                    anchors.right: parent.right
                    anchors.verticalCenter: dayTag.verticalCenter
                    height: 1
                    color: Theme.outlineVariant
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
                    color: row.source === "google" ? Theme.primary : Theme.tertiary
                }
                Text {
                    id: when
                    width: 120
                    anchors.left: bar.right
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.allDay ? qsTr("All day")
                        : LocaleManager.timeText(row.startMs) + "–" + LocaleManager.timeText(row.endMs)
                    color: Theme.inkSurfaceVariant
                    font.pixelSize: Theme.bodyM
                }
                Text {
                    anchors.left: when.right
                    anchors.right: src.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.title
                    color: Theme.inkSurface
                    font.pixelSize: Theme.bodyL
                    elide: Text.ElideRight
                }
                Text {
                    id: src
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.source === "google" ? "Google" : "Outlook"
                    color: row.source === "google" ? Theme.primary : Theme.tertiary
                    font.pixelSize: Theme.labelM
                }
            }

            Text {
                visible: list.count === 0
                anchors.centerIn: parent
                text: qsTr("No upcoming events")
                color: Theme.inkSurfaceVariant
                font.pixelSize: Theme.bodyL
            }
        }
    }
}
