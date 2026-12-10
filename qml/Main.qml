import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import RiserBot

Window {
    id: win

    // Set from the command line (see main.cpp)
    property int startPage: pageHome
    property int startSection: -1
    property string startScreen: ""           // dev: --screen weather|calendar|settings|pomodoro
    property int startDialog: 0           // dev: 1 = picker, 2 = confirm, 3 = quick menu, 4 = Wi-Fi password, 5 = quick panel
    property bool fullscreen: false
    property int startWidth: 800              // dev: --size WxH
    property int startHeight: 480
    property bool mockBackend: true           // false with --backend socket: Dev.* shortcuts do nothing

    readonly property real designW: 800
    readonly property real designH: 480

    // Carousel pages (top to bottom)
    readonly property int pageHome: 0
    readonly property int pagePc: 1
    readonly property int pageApps: 2
    readonly property int pageModules: 3
    readonly property int pageOthers: 4

    function goTo(page) { pages.go(page) }

    // Real panel size 800x480; the 800x480 stage inside maps 1:1 (other sizes scale to fit)
    width: startWidth
    height: startHeight
    minimumWidth: 400
    minimumHeight: 240
    visible: true
    visibility: fullscreen ? Window.FullScreen : Window.Windowed
    color: Theme.surface
    title: "RiserBot"

    // Everything lives on an 800x480 stage that is scaled to fit and centred.
    Item {
        id: stage
        width: win.designW
        height: win.designH
        anchors.centerIn: parent
        scale: Math.min(win.width / win.designW, win.height / win.designH)
        clip: true

        // Qt Quick Controls Material style: every control below inherits these
        Material.theme: Theme.dark ? Material.Dark : Material.Light
        Material.accent: Theme.primary
        Material.primary: Theme.primary
        Material.background: Theme.surface
        Material.foreground: Theme.inkSurface

        Rectangle {
            anchors.fill: parent
            color: Theme.surface
        }

        // Lies under everything, so it never blocks a tap (see PullDownEdge)
        PullDownEdge { sheet: quickPanel }

        // ---- pages (each page insets itself from the top) ----
        // Swipe left/right to change page (loops); the dots along the bottom edge show and jump.
        LoopPages {
            id: pages
            swipeEnabled: !screens.active && !quickPanel.opened
            currentIndex: win.startPage
            anchors.fill: parent
            anchors.bottomMargin: Theme.dotsH

            HomePage {
                onOpenApps: win.goTo(win.pageApps)
                onOpenQuickMenu: quickMenu.open()
                onOpenScreen: name => screens.open(name, {})
            }
            PcPage { onOpenQuickMenu: quickMenu.open() }
            AppsPage { onOpenQuickMenu: quickMenu.open() }
            ModulesPage {}
            OthersPage { onOpenScreen: name => screens.open(name, {}) }
        }

        PageDots {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Theme.dotsH
            z: 10
            count: pages.count
            currentIndex: pages.currentIndex
            onActivated: index => pages.go(index)
        }

        // ---- App screens (slide in over the pages) ----
        ScreenStack {
            id: screens
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            z: 50
            picker: picker
            dialog: confirm
            wifiDialog: wifiPassword
        }

        // ---- backend offline banner (bottom, red); only the socket backend ever reports "offline" ----
        Rectangle {
            id: offlineBanner
            readonly property bool shown: Settings.backendState === "offline"
            z: 80
            height: 32
            anchors.left: parent.left
            anchors.right: parent.right
            y: shown ? parent.height - height : parent.height
            visible: y < parent.height
            color: "#B3261E"   // 亮、暗主題都用同一個鮮紅色

            Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            Row {
                anchors.centerIn: parent
                spacing: 8
                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "wifi-0"
                    size: 16
                    color: "white"
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Backend offline – cannot connect")
                    color: "white"
                    font.pixelSize: Theme.bodyM
                }
            }
        }

        // ---- overlays ----
        ReminderPopup {
            anchors.fill: parent
            z: 90
            onOpenCalendar: screens.open("calendar", {})
        }
        // pulled down from the top edge; the gesture waits until no dialog or menu is showing
        QuickPanel {
            id: quickPanel
            anchors.fill: parent
            z: 85
            gestureEnabled: !picker.visible && !confirm.visible && !quickMenu.visible && !wifiPassword.visible
            onOpenHome: {
                screens.shown = false
                win.goTo(win.pageHome)
            }
            onOpenSettings: section => screens.open("settings", { section: section })
            onOpenPowerMenu: quickMenu.open()
        }
        QuickMenu {
            id: quickMenu
            anchors.fill: parent
            dialog: confirm
            z: 95
        }
        PickerDialog {
            id: picker
            anchors.fill: parent
            z: 100
        }
        WifiPasswordDialog {
            id: wifiPassword
            anchors.fill: parent
            z: 103
        }
        ConfirmDialog {
            id: confirm
            anchors.fill: parent
            z: 110
        }
    }

    Component.onCompleted: {
        if (startScreen !== "")
            screens.open(startScreen, { section: startSection })
        if (startDialog === 1)
            picker.pick(qsTr("Update interval"), [5, 15, 30, 60].map(v => ({ label: v + " " + qsTr("min"), value: v })), 15, function () {})
        else if (startDialog === 2)
            confirm.ask(qsTr("Shut down PC?"), qsTr("Unsaved work on the PC may be lost."), qsTr("Shut down"), function () {})
        else if (startDialog === 3)
            quickMenu.open()
        else if (startDialog === 4)
            wifiPassword.open("Cafe", function () {})
        else if (startDialog === 5)
            quickPanel.open()
    }

    // ---- dev shortcuts (mock backend only) ----
    Shortcut { sequence: "F11"; onActivated: win.visibility = win.visibility === Window.FullScreen ? Window.Windowed : Window.FullScreen }
    Shortcut { sequence: "Escape"; onActivated: win.visibility = Window.Windowed }
    Shortcut { sequence: "Ctrl+L"; onActivated: LocaleManager.locale = LocaleManager.locale === "en" ? "zh_TW" : "en" }
    Shortcut { sequence: "Ctrl+O"; enabled: win.mockBackend; onActivated: Dev.toggleOnline() }
    Shortcut { sequence: "Ctrl+N"; enabled: win.mockBackend; onActivated: Dev.toggleNetwork() }
    Shortcut { sequence: "Ctrl+M"; enabled: win.mockBackend; onActivated: Dev.addModule() }
    Shortcut { sequence: "Ctrl+Shift+M"; enabled: win.mockBackend; onActivated: Dev.removeModule() }
    Shortcut { sequence: "Ctrl+E"; enabled: win.mockBackend; onActivated: Dev.toggleWired() }
    Shortcut { sequence: "Ctrl+R"; enabled: win.mockBackend; onActivated: Dev.seedCalendar(5) }
    Shortcut { sequence: "Alt+Left"; onActivated: wifiPassword.shown ? wifiPassword.close() : screens.back() }
}
