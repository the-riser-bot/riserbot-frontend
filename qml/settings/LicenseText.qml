import QtQuick
import RiserBot

// Full licence text of one entry from LicenseData.js (files are read from the qrc module).
SettingsDetail {
    id: root

    property var entry: ({ name: "", files: [] })
    property string body: ""

    title: entry.name
    icon: "key"

    Component.onCompleted: body = entry.files.map(f => Settings.licenseText(f))
                                       .join("\n\n" + "=".repeat(40) + "\n\n")

    Text {
        x: 16
        width: parent.width - 32
        text: root.body
        color: Theme.inkSurface
        wrapMode: Text.Wrap
        font.pixelSize: Theme.labelM
    }
}
