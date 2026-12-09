import QtQuick
import RiserBot

// The next `rows` events that have not ended yet, one row each.
Item {
    id: root

    property int rows: 3
    property color ink: Theme.inkSurface
    property color inkVariant: Theme.inkSurfaceVariant
    property color barColor: "transparent"   // transparent = by source (primary / tertiary)
    property int revision: 0            // upcomingEvents() is a call, so a model reset must re-run it
    readonly property var events: { revision; return Calendar.upcomingEvents(Clock.now, rows) }

    function dayText(ms) {
        const iso = Qt.formatDate(new Date(ms), "yyyy-MM-dd")
        const d = LocaleManager.daysFromToday(iso)
        if (d === 0) return qsTr("Today")
        if (d === 1) return qsTr("Tomorrow")
        return LocaleManager.dateTextIso(iso)
    }

    Connections {
        target: Calendar
        function onModelReset() { root.revision++ }
    }

    Column {
        anchors.fill: parent

        Repeater {
            model: root.events

            Item {
                id: row
                required property var modelData
                width: parent.width
                height: root.height / root.rows

                Rectangle {
                    id: bar
                    width: 4
                    height: 32
                    anchors.verticalCenter: parent.verticalCenter
                    color: root.barColor.a > 0 ? root.barColor : (row.modelData.source === "google" ? Theme.primary : Theme.tertiary)
                }
                Column {
                    anchors.left: bar.right
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        width: parent.width
                        text: row.modelData.title
                        textFormat: Text.PlainText
                        color: root.ink
                        font.pixelSize: Theme.bodyL
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: {
                            LocaleManager.locale     // re-translate on language change
                            const when = row.modelData.allDay ? qsTr("All day")
                                : LocaleManager.timeText(row.modelData.startMs) + "–"
                                  + LocaleManager.timeText(row.modelData.endMs)
                            return root.dayText(row.modelData.startMs) + " · " + when
                        }
                        color: root.inkVariant
                        font.pixelSize: Theme.labelM
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    Text {
        visible: root.events.length === 0
        anchors.centerIn: parent
        text: qsTr("No upcoming events")
        color: root.inkVariant
        font.pixelSize: Theme.bodyL
    }
}
