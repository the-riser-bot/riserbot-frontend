import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import RiserBot

// Master-detail (cards like the modules page): a narrow icon rail on the left, the selected category
// on the right. The right card has its own stack for sub-pages (licence text); the title bar names
// the page shown there.
Item {
    id: root

    // Overlays living in Main.qml's stage
    required property var dialog
    required property var picker
    property var wifiDialog: null
    property int current: -1                  // selected category, -1 until the first one opens

    // App-screen contract (see ScreenStack)
    property int topInset: Theme.gap
    readonly property string screenTitle: stack.currentItem ? qsTr("Settings - %1").arg(stack.currentItem.title)
                                                            : qsTr("Settings")
    readonly property string screenIcon: "gear"
    function back() {
        if (stack.depth > 1) {
            stack.pop()
            return true
        }
        return false
    }

    // Category order: 0 network, 1 weather, 2 calendar, 3 PC, 4 appearance, 5 system, 6 about, 7 licences
    readonly property var details: [settingsNetwork, settingsWeather, settingsCalendar,
                                    settingsPc, settingsAppearance, settingsSystem, settingsAbout, settingsLicenses]

    // Show category i; picking the current one again only drops its sub-pages.
    function openSection(i) {
        if (i === root.current) {
            stack.pop(null)
            return
        }
        root.current = i
        stack.replace(null, details[i], { picker: root.picker, dialog: root.dialog, wifiDialog: root.wifiDialog },
                      StackView.Immediate)
    }

    Component { id: settingsNetwork;  SettingsNetwork {} }
    Component { id: settingsWeather;  SettingsWeather {} }
    Component { id: settingsCalendar; SettingsCalendar {} }
    Component { id: settingsPc;       SettingsPc {} }
    Component { id: settingsAppearance; SettingsAppearance {} }
    Component { id: settingsSystem;   SettingsSystem {} }
    Component { id: settingsAbout;    SettingsAbout {} }
    Component { id: settingsLicenses; SettingsLicenses {} }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.gap
        anchors.topMargin: root.topInset
        anchors.bottomMargin: Theme.insetBottom
        spacing: Theme.gap

        // ---- categories ----
        Box {
            Layout.preferredWidth: 64
            Layout.fillHeight: true
            radius: Theme.shapeMd

            SettingsList {
                anchors.fill: parent
                anchors.margins: 6
                currentIndex: root.current
                onOpen: (i) => root.openSection(i)
            }
        }

        // ---- the selected category ----
        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true

            StackView {
                id: stack
                anchors.fill: parent
                clip: true

                pushEnter: Transition {
                    ParallelAnimation {
                        NumberAnimation { property: "x"; from: 70; to: 0; duration: 170; easing.type: Easing.OutCubic }
                        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 170 }
                    }
                }
                pushExit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 100 } }
                popEnter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 150 } }
                popExit: Transition {
                    ParallelAnimation {
                        NumberAnimation { property: "x"; from: 0; to: 70; duration: 150; easing.type: Easing.InCubic }
                        NumberAnimation { property: "opacity"; to: 0; duration: 150 }
                    }
                }
            }
        }
    }

    // Later: ScreenStack asks for a section right after loading; do not build (and scan) the default first.
    Component.onCompleted: Qt.callLater(function () { if (root.current < 0) root.openSection(0) })
}
