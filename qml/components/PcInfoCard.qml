import QtQuick
import QtQuick.Layouts
import RiserBot

// PC page card: basic facts about the PC (name, CPU, GPU, installed memory, operating system).
// The texts come from the PC itself (pc.info), so they are shown as they are; "-" while unknown.
Card {
    id: root

    title: qsTr("PC info")

    readonly property var rows: [
        { label: qsTr("Name"), value: Pc.infoName },
        { label: qsTr("CPU"), value: Pc.infoCpu },
        { label: qsTr("GPU"), value: Pc.infoGpu },
        { label: qsTr("Memory"), value: Pc.ramTotalGB > 0 ? qsTr("%1 GB").arg(Math.round(Pc.ramTotalGB)) : "" },
        { label: qsTr("System"), value: Pc.infoOs }
    ]

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Repeater {
            model: root.rows

            RowLayout {
                id: row
                required property var modelData
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                Text {
                    Layout.preferredWidth: 44
                    text: row.modelData.label
                    color: Theme.inkSurfaceVariant
                    font.pixelSize: Theme.labelM
                }
                Text {
                    Layout.fillWidth: true
                    text: row.modelData.value !== "" ? row.modelData.value : "-"
                    textFormat: Text.PlainText
                    color: Theme.inkSurface
                    font.pixelSize: Theme.bodyM
                    elide: Text.ElideRight
                }
            }
        }
    }
}
