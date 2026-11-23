import QtQuick
import QtQuick.Controls
import RiserBot

// Android-style settings: category list -> detail page (push / back).
Item {
    id: root

    // Overlays living in Main.qml's stage
    required property var dialog
    required property var picker
    property int startSection: -1

    // App-screen contract (see ScreenStack); inside the carousel the defaults apply
    property int topInset: Theme.insetTop
    property bool hosted: false          // true inside an App screen: no per-page title bar
    readonly property string screenTitle: stack.depth > 1 && stack.currentItem ? stack.currentItem.title : qsTr("Settings")
    readonly property string screenIcon: stack.depth > 1 && stack.currentItem ? stack.currentItem.icon : "gear"
    function back() {
        if (stack.depth > 1) {
            stack.pop()
            return true
        }
        return false
    }

    // Category order: 0 weather, 1 calendar, 2 PC, 3 appearance, 4 system, 5 about
    readonly property var details: [settingsWeather, settingsCalendar,
                                    settingsPc, settingsAppearance, settingsSystem, settingsAbout]

    function openSection(i) {
        stack.push(details[i], { picker: root.picker, dialog: root.dialog,
                                 showHeader: !root.hosted,
                                 goBack: function () { stack.pop() } })
    }

    Component { id: settingsWeather;  SettingsWeather {} }
    Component { id: settingsCalendar; SettingsCalendar {} }
    Component { id: settingsPc;       SettingsPc {} }
    Component { id: settingsAppearance; SettingsAppearance {} }
    Component { id: settingsSystem;   SettingsSystem {} }
    Component { id: settingsAbout;    SettingsAbout {} }

    // Back to the list whenever the user leaves this tab
    function reset() { stack.pop(null) }

    StackView {
        id: stack
        anchors.fill: parent
        anchors.margins: Theme.gap
        anchors.topMargin: root.topInset
        anchors.bottomMargin: Theme.insetBottom
        clip: true

        initialItem: SettingsList { onOpen: (i) => root.openSection(i) }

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

    Component.onCompleted: if (startSection >= 0) openSection(startSection)
}
