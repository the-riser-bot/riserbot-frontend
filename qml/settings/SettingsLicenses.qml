import QtQuick
import QtQuick.Controls
import RiserBot
import "LicenseData.js" as D

// Settings > Licences: GPL-family software, then fonts and icons. A row opens the full text.
SettingsDetail {
    id: root
    title: qsTr("Licences")
    icon: "key"

    Component { id: textPage; LicenseText {} }

    function show(entry) {
        StackView.view.push(textPage, { entry: entry })
    }

    component Group: Column {
        property alias heading: hdr.text
        property var entries: []
        width: parent.width

        SettingHeader { id: hdr; width: parent.width }
        Repeater {
            model: parent.entries
            SettingItem {
                required property var modelData
                width: parent.width
                icon: "key"
                title: modelData.name
                summary: modelData.license + " · " + modelData.holder
                chevron: true
                onClicked: root.show(modelData)
            }
        }
    }

    Group { heading: qsTr("Software"); entries: D.software }
    Group { heading: qsTr("Fonts"); entries: D.fonts }
    Group { heading: qsTr("Icons"); entries: D.icons }
}
