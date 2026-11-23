import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import RiserBot

Window {
    id: win

    // Set from the command line (see main.cpp)
    property int startPage: 3                 // home
    property int startSection: -1
    property string startScreen: ""           // dev: --screen weather|calendar|settings|pomodoro
    property int startDialog: 0           // dev: 1 = picker, 2 = confirm, 3 = quick menu
    property bool fullscreen: false
    property int startWidth: 800              // dev: --size WxH
    property int startHeight: 480

    readonly property real designW: 800
    readonly property real designH: 480
    readonly property int settingsIndex: 6

    // Open a page; for Settings optionally jump straight into a category.
    function goTo(page, section) {
        pages.go(page)
        if (page === settingsIndex && section >= 0) {
            settingsPage.reset()
            settingsPage.openSection(section)
        }
    }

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

        // ---- pages (right of the nav rail; each page insets itself below the status bar) ----
        // Swipe up/down to change page (loops); the rail on the left jumps straight to a page.
        LoopPages {
            id: pages
            currentIndex: win.startPage
            anchors.fill: parent
            anchors.leftMargin: Theme.railW

            onCurrentIndexChanged: if (currentIndex !== win.settingsIndex) settingsPage.reset()

            CalendarPage {}
            WeatherPage {}
            AppsPage { onOpenQuickMenu: quickMenu.open() }
            HomePage {
                onNavigate: (page, section) => win.goTo(page, section)
                onOpenQuickMenu: quickMenu.open()
                onOpenScreen: name => screens.open(name, {})
            }
            PcPage { dialog: confirm }
            ModulesPage { dialog: moduleDialog }
            SettingsPage {
                id: settingsPage
                dialog: confirm
                picker: picker
                startSection: win.startSection
            }
            OthersPage { onOpenScreen: name => screens.open(name, {}) }   // temporary 8th page (Task 4 moves it)
        }

        // ---- status bar (Android style): clock + date on the left, Wi-Fi + PC on the right ----
        Item {
            id: topBar
            z: 60
            height: Theme.statusBarH
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top

            Rectangle { anchors.fill: parent; color: Theme.surface }

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Text {
                    id: clockText
                    anchors.verticalCenter: parent.verticalCenter
                    text: LocaleManager.timeText(Clock.now)
                    color: Theme.inkSurface
                    font.pixelSize: 18
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: { LocaleManager.locale; return LocaleManager.dateText(Clock.now) }
                    color: Theme.inkSurfaceVariant
                    font.pixelSize: Theme.bodyM
                }
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter

                // Wi-Fi / LAN -> Settings > System
                Item {
                    width: 38
                    height: topBar.height
                    Icon {
                        anchors.centerIn: parent
                        name: Network.wired ? "lan" : "wifi-" + Network.level
                        size: 16
                        color: Network.level === 1 && !Network.wired ? Theme.orange : Theme.inkSurface
                        opacity: Network.level === 0 && !Network.wired ? 0.4 : 1
                    }
                    MouseArea { anchors.fill: parent; onClicked: screens.open("settings", { section: 4 }) }
                }
                // PC state: bright = online, blinking = waking, dim = off -> PC page
                Item {
                    width: 38
                    height: topBar.height
                    Icon {
                        id: pcIcon
                        anchors.centerIn: parent
                        name: "monitor"
                        size: 16
                        color: Theme.inkSurface
                        opacity: Pc.online ? 1 : 0.4

                        SequentialAnimation on opacity {
                            running: Pc.waking
                            loops: Animation.Infinite
                            onRunningChanged: if (!running) pcIcon.opacity = Pc.online ? 1 : 0.4
                            NumberAnimation { to: 0.25; duration: 450 }
                            NumberAnimation { to: 1; duration: 450 }
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: win.goTo(4, -1) }
                }
            }
        }

        // ---- nav rail (left edge, below the status bar) ----
        NavRail {
            id: rail
            anchors.left: parent.left
            anchors.top: topBar.bottom
            anchors.bottom: parent.bottom
            width: Theme.railW
            currentIndex: pages.currentIndex
            model: [
                { icon: "calendar", label: qsTr("Calendar") },
                { icon: "partly",   label: qsTr("Weather") },
                { icon: "apps",     label: qsTr("Apps") },
                { icon: "home",     label: qsTr("Home") },
                { icon: "monitor",  label: qsTr("PC") },
                { icon: "module",   label: qsTr("Modules") },
                { icon: "gear",     label: qsTr("Settings") }
            ]
            onActivated: index => pages.go(index)
        }

        // ---- App screens (slide in over the pages, below the status bar) ----
        ScreenStack {
            id: screens
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: topBar.bottom
            anchors.bottom: parent.bottom
            z: 50
            picker: picker
            dialog: confirm
        }

        // ---- overlays ----
        ReminderPopup {
            anchors.fill: parent
            z: 90
            onOpenCalendar: win.goTo(0, -1)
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
        ModuleDialog {
            id: moduleDialog
            anchors.fill: parent
            z: 105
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
            moduleDialog.open(0)
    }

    // ---- dev shortcuts (mock backend only) ----
    Shortcut { sequence: "F11"; onActivated: win.visibility = win.visibility === Window.FullScreen ? Window.Windowed : Window.FullScreen }
    Shortcut { sequence: "Escape"; onActivated: win.visibility = Window.Windowed }
    Shortcut { sequence: "Ctrl+L"; onActivated: LocaleManager.locale = LocaleManager.locale === "en" ? "zh_TW" : "en" }
    Shortcut { sequence: "Ctrl+O"; onActivated: Dev.toggleOnline() }
    Shortcut { sequence: "Ctrl+N"; onActivated: Dev.toggleNetwork() }
    Shortcut { sequence: "Ctrl+M"; onActivated: Dev.toggleModule(0) }
    Shortcut { sequence: "Ctrl+Shift+M"; onActivated: Dev.toggleModule(1) }
    Shortcut { sequence: "Ctrl+E"; onActivated: Dev.toggleWired() }
    Shortcut { sequence: "Alt+Left"; onActivated: screens.back() }
}
