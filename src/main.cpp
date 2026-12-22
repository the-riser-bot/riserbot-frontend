// main.cpp - wires Model, ViewModels and View together.
//
//   MockBackend --- PomodoroViewModel --+
//                                       +-- MainWindow (view/app.slint) --> run()
//   ClockViewModel ---------------------+
//   slint::Timer (1 s) --> backend.tick()
//
// Options: --exit-after <ms>  quit by itself (smoke test)
//          --lang en|zh_TW|zh_CN    mock: set the UI language
//          --snapshot <png>   save a screenshot after 700 ms and quit (window is placed off screen)
//          --screen <name>    open weather | calendar | todo | settings | pomodoro | debuglog, or page apps | pc | modules | others, at start
//          --section <n>      Settings category to show (0 network ... 7 licences)
//          --quick            open the quick panel at start
//          --dock             open the page dock at start (Home)
//          --backend socket[=path]   talk to riserbotd (default path /run/riserbot/frontend.sock); default is the mock
//          --settings <file>  mock backend: keep settings in this JSON file (default: user config dir)
//          --dialog <name>    open power | confirm | password at start
//          --lock             start with the lock screen up
//          --update <state>   mock: show the update banner: updating | done | failed (updating shows 42%)
#include "ClockViewModel.h"
#include "MockBackend.h"
#include "SocketBackend.h"
#include "CalendarViewModel.h"
#include "TodoViewModel.h"
#include "MediaViewModel.h"
#include "LauncherViewModel.h"
#include "PcViewModel.h"
#include "SettingsViewModel.h"
#include "PomodoroViewModel.h"
#include "WeatherViewModel.h"
#include "LinkViewModel.h"
#include "UpdateViewModel.h"
#include "LockViewModel.h"
#include "NetworkViewModel.h"
#include "ModulesViewModel.h"
#include "DebugLogViewModel.h"
#include "LicenseViewModel.h"
#include "TextEntryViewModel.h"
#include "DebugLog.h"
#include "I18n.h"
#include "ScreenScale.h"
#include "app.h"

#include "png.h"

#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <memory>
#include <string>

int main(int argc, char **argv)
{
    int exitAfterMs = 0;
    std::string screen, snapshot, dialog;
    int section = 0;
    std::string socketPath, settingsFile, lang, update;   // empty = mock backend
    bool quick = false, dock = false, lockAtStart = false;
    for (int i = 1; i < argc; ++i)
        if (!std::strcmp(argv[i], "--quick")) quick = true;
        else if (!std::strcmp(argv[i], "--dock")) dock = true;
        else if (!std::strcmp(argv[i], "--lock")) lockAtStart = true;
    for (int i = 1; i + 1 < argc; ++i)
        if (!std::strcmp(argv[i], "--exit-after"))
            exitAfterMs = std::atoi(argv[i + 1]);
        else if (!std::strcmp(argv[i], "--screen"))
            screen = argv[i + 1];
        else if (!std::strcmp(argv[i], "--backend")) {
            const std::string v = argv[i + 1];
            if (v.rfind("socket", 0) == 0)
                socketPath = v.size() > 7 && v[6] == '=' ? v.substr(7) : "/run/riserbot/frontend.sock";
        } else if (!std::strcmp(argv[i], "--dialog"))
            dialog = argv[i + 1];
        else if (!std::strcmp(argv[i], "--settings"))
            settingsFile = argv[i + 1];
        else if (!std::strcmp(argv[i], "--lang"))
            lang = argv[i + 1];
        else if (!std::strcmp(argv[i], "--update"))
            update = argv[i + 1];
        else if (!std::strcmp(argv[i], "--section"))
            section = std::atoi(argv[i + 1]);
        else if (!std::strcmp(argv[i], "--snapshot"))
            snapshot = argv[i + 1];

    // Bigger screen: scale the whole UI (designed for 800x480). Before the window exists; not for screenshots (fixed size)
    if (snapshot.empty()) {
        const double s = rb::applyScreenScale();
        if (s > 0) rb::log(rb::LogLevel::Info, "screen scale factor " + std::to_string(s));
    }
    auto ui = MainWindow::create();
    // @tr() texts come from the bundled .po (i18n/); the ViewModel texts from rb::tr(): both follow the locale
    rb::onLocaleChanged([] { slint::select_bundled_translation(rb::locale() == "en" ? "" : rb::locale()); });
    if (screen == "weather") ui->global<Nav>().set_screen(Screen::Weather);
    else if (screen == "calendar") ui->global<Nav>().set_screen(Screen::Calendar);
    else if (screen == "todo") ui->global<Nav>().set_screen(Screen::Todo);
    else if (screen == "debuglog") ui->global<Nav>().set_screen(Screen::Debuglog);
    else if (screen == "apps") ui->global<Nav>().set_page(2);
    else if (screen == "modules") ui->global<Nav>().set_page(3);
    else if (screen == "others") ui->global<Nav>().set_page(4);
    else if (screen == "settings") ui->global<Nav>().set_screen(Screen::Settings);
    else if (screen == "pomodoro") ui->global<Nav>().set_screen(Screen::Pomodoro);
    else if (screen == "pc") ui->global<Nav>().set_page(1);
    ui->global<Nav>().set_settings_section(section);
    ui->global<Nav>().set_quick_open(quick);
    ui->global<Nav>().set_dock_open(dock);
    if (dialog == "power") ui->global<Nav>().set_power_menu_open(true);
    else if (dialog == "confirm") ui->global<Confirm>().invoke_ask("Shut down PC?", "Unsaved work on the PC may be lost.", "Shut down", "power", "shutdown");
    else if (dialog == "password") ui->global<TextEntry>().invoke_ask_password("Cafe");
    MockBackend mock;
    if (socketPath.empty()) {
        if (settingsFile.empty()) {   // %APPDATA%\\riserbot-frontend or ~/.config/riserbot-frontend
            const char *base = std::getenv("APPDATA");
            const char *home = std::getenv("HOME");
            settingsFile = base ? std::string(base) + "/riserbot-frontend/settings.json"
                         : home ? std::string(home) + "/.config/riserbot-frontend/settings.json" : "";
        }
        if (!settingsFile.empty()) mock.setStorePath(settingsFile);
    }
    SocketBackend socketBackend(socketPath.empty() ? "unused" : socketPath, RB_VERSION);
    IBackend &backend = socketPath.empty() ? static_cast<IBackend &>(mock) : socketBackend;
    ClockViewModel clock(*ui);
    PomodoroViewModel pomodoro(*ui, backend);
    WeatherViewModel weather(*ui, backend);
    CalendarViewModel calendar(*ui, backend);
    TodoViewModel todo(*ui, backend);
    MediaViewModel media(*ui, backend);
    LauncherViewModel launcher(*ui, backend);
    PcViewModel pc(*ui, backend);
    SettingsViewModel settings(*ui, backend);
    LinkViewModel link(*ui, backend);
    UpdateViewModel updateVm(*ui, backend);
    // idle time from /dev/input: only with the real backend (the mock runs on a PC, where there are no such devices)
    LockViewModel lockVm(*ui, backend, socketPath.empty() ? nullptr : std::make_unique<rb::IdleWatcher>());
    if (lockAtStart) lockVm.lockNow();
    if (socketPath.empty() && !update.empty())
        mock.setUpdate({update == "done" ? UpdateStatus::State::Done : update == "failed" ? UpdateStatus::State::Failed : UpdateStatus::State::Updating, 42});
    NetworkViewModel network(*ui, backend);
    ModulesViewModel modules(*ui, backend);
    DebugLogViewModel debugLog(*ui);
    LicenseViewModel license(*ui, RB_REPO_DIR);
    TextEntryViewModel textEntry(*ui);
    if (!lang.empty() && socketPath.empty())
        backend.command("settings.set", {{"key", "locale"}, {"value", lang}});   // mock only; riserbotd owns the setting
    rb::log(rb::LogLevel::Info, socketPath.empty() ? "riserbot-frontend started, backend: mock" : "riserbot-frontend started, backend: socket " + socketPath);
    if (socketPath.empty())
        backend.command("network.scan");   // shows an IPC line in the Debug log

    slint::Timer tick;
    if (socketPath.empty())
        tick.start(slint::TimerMode::Repeated, std::chrono::seconds(1), [&mock] { mock.tick(); });
    else
        tick.start(slint::TimerMode::Repeated, std::chrono::milliseconds(50), [&socketBackend] {
            socketBackend.poll(std::chrono::duration_cast<std::chrono::milliseconds>(
                std::chrono::steady_clock::now().time_since_epoch()).count());
        });

    slint::Timer quit;
    if (exitAfterMs > 0)
        quit.start(slint::TimerMode::SingleShot, std::chrono::milliseconds(exitAfterMs), [] { slint::quit_event_loop(); });

    slint::Timer snap;
    if (!snapshot.empty()) {   // screenshot without a visible window or any input
        ui->window().set_position(slint::PhysicalPosition({-4000, 0}));
        snap.start(slint::TimerMode::SingleShot, std::chrono::milliseconds(700), [&] {
            if (auto buf = ui->window().take_snapshot())
                png::write(snapshot, reinterpret_cast<const std::uint8_t *>(buf->begin()), int(buf->width()), int(buf->height()));
            else
                std::fprintf(stderr, "snapshot not available\n");
            slint::quit_event_loop();
        });
    }

    ui->run();
    return 0;
}
