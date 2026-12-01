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
    property int startDialog: 0           // dev: 1 = picker, 2 = confirm, 3 = quick menu, 4 = Wi-Fi password
    property int startCard: 0             // dev: --card 0-2 (calendar, PC status, PC controls)
    property bool fullscreen: false
    property int startWidth: 800              // dev: --size WxH
    property int startHeight: 480
    property bool mockBackend: true           // false with --backend socket: Dev.* shortcuts do nothing

    readonly property real designW: 800
    readonly property real designH: 480

    // Carousel pages (top to bottom) and the settings category opened by the Wi-Fi icon
    readonly property int pageHome: 0
    readonly property int pagePc: 1
    readonly property int pageApps: 2
    readonly property int pageModules: 3
    readonly property int pageOthers: 4
    readonly property int settingsSectionNetwork: 0

    readonly property int homePage: 0   // first page; its clock card already shows the time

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

        // ---- pages (each page insets itself below the status bar) ----
        // Swipe up/down to change page (loops); the dots on the right edge show and jump.
        LoopPages {
            id: pages
            currentIndex: win.startPage
            anchors.fill: parent
            anchors.rightMargin: Theme.dotsW

            HomePage {
                startCardPage: win.startCard
                onOpenPc: win.goTo(win.pagePc)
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
            anchors.right: parent.right
            anchors.rightMargin: Theme.gap / 2    // centre between the page content and the screen edge
            anchors.top: topBar.bottom
            anchors.bottom: parent.bottom
            width: Theme.dotsW
            z: 10
            count: pages.count
            currentIndex: pages.currentIndex
            onActivated: index => pages.go(index)
        }

        // ---- status bar (Android style): clock + date on the left, Wi-Fi + PC on the right ----
        Item {
            id: topBar
            z: 60
            height: Theme.statusBarH
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top

            Rectangle {   // darker than the pages below
                anchors.fill: parent
                color: Qt.darker(Theme.surface, Theme.dark ? 1.35 : 1.05)
            }
            Rectangle {   // separator under the status bar
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: Theme.outlineVariant
            }

            Row {
                // Hidden on the home page (its clock card shows time and date), unless an App screen covers it.
                visible: pages.currentIndex !== win.homePage || screens.active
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

                // Wi-Fi / LAN -> Settings > Network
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
                    MouseArea { anchors.fill: parent; onClicked: screens.open("settings", { section: win.settingsSectionNetwork }) }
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
                    MouseArea { anchors.fill: parent; onClicked: win.goTo(win.pagePc) }
                }
            }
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
            wifiDialog: wifiPassword
            swipeLocked: wifiPassword.shown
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
            color: Theme.error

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
