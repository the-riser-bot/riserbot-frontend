// main.cpp - wires Model, ViewModels and View together.
//
//   MockBackend --- PomodoroViewModel --+
//                                       +-- MainWindow (ui/app.slint) --> run()
//   ClockViewModel ---------------------+
//   slint::Timer (1 s) --> backend.tick()
//
// Options: --exit-after <ms>  quit by itself (smoke test)
//          --snapshot <png>   save a screenshot after 700 ms and quit (window is placed off screen)
//          --screen <name>    open weather | calendar | settings | pomodoro | debuglog, or page apps | pc | modules | others, at start
//          --section <n>      Settings category to show (0 network ... 7 licences)
//          --quick            open the quick panel at start
//          --dialog <name>    open power | confirm | password at start
#include "ClockViewModel.h"
#include "MockBackend.h"
#include "CalendarViewModel.h"
#include "LauncherViewModel.h"
#include "PcViewModel.h"
#include "SettingsViewModel.h"
#include "PomodoroViewModel.h"
#include "WeatherViewModel.h"
#include "LinkViewModel.h"
#include "NetworkViewModel.h"
#include "ModulesViewModel.h"
#include "DebugLogViewModel.h"
#include "TextEntryViewModel.h"
#include "DebugLog.h"
#include "app.h"

#include "png.h"

#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>

int main(int argc, char **argv)
{
    int exitAfterMs = 0;
    std::string screen, snapshot, dialog;
    int section = 0;
    bool quick = false;
    for (int i = 1; i < argc; ++i)
        if (!std::strcmp(argv[i], "--quick")) quick = true;
    for (int i = 1; i + 1 < argc; ++i)
        if (!std::strcmp(argv[i], "--exit-after"))
            exitAfterMs = std::atoi(argv[i + 1]);
        else if (!std::strcmp(argv[i], "--screen"))
            screen = argv[i + 1];
        else if (!std::strcmp(argv[i], "--dialog"))
            dialog = argv[i + 1];
        else if (!std::strcmp(argv[i], "--section"))
            section = std::atoi(argv[i + 1]);
        else if (!std::strcmp(argv[i], "--snapshot"))
            snapshot = argv[i + 1];

    auto ui = MainWindow::create();
    if (screen == "weather") ui->global<Nav>().set_screen(Screen::Weather);
    else if (screen == "calendar") ui->global<Nav>().set_screen(Screen::Calendar);
    else if (screen == "debuglog") ui->global<Nav>().set_screen(Screen::Debuglog);
    else if (screen == "apps") ui->global<Nav>().set_page(2);
    else if (screen == "modules") ui->global<Nav>().set_page(3);
    else if (screen == "others") ui->global<Nav>().set_page(4);
    else if (screen == "settings") ui->global<Nav>().set_screen(Screen::Settings);
    else if (screen == "pomodoro") ui->global<Nav>().set_screen(Screen::Pomodoro);
    else if (screen == "pc") ui->global<Nav>().set_page(1);
    ui->global<Nav>().set_settings_section(section);
    ui->global<Nav>().set_quick_open(quick);
    if (dialog == "power") ui->global<Nav>().set_power_menu_open(true);
    else if (dialog == "confirm") ui->global<Confirm>().invoke_ask("Shut down PC?", "Unsaved work on the PC may be lost.", "Shut down", "power", "shutdown");
    else if (dialog == "password") ui->global<TextEntry>().invoke_ask_password("Cafe");
    MockBackend backend;
    ClockViewModel clock(*ui);
    PomodoroViewModel pomodoro(*ui, backend);
    WeatherViewModel weather(*ui, backend);
    CalendarViewModel calendar(*ui, backend);
    LauncherViewModel launcher(*ui, backend);
    PcViewModel pc(*ui, backend);
    SettingsViewModel settings(*ui, backend);
    LinkViewModel link(*ui, backend);
    NetworkViewModel network(*ui, backend);
    ModulesViewModel modules(*ui, backend);
    DebugLogViewModel debugLog(*ui);
    TextEntryViewModel textEntry(*ui);
    rb::log(rb::LogLevel::Info, "riserbot-slint started, backend: mock");
    rb::log(rb::LogLevel::Warning, "no riserbotd socket client yet (planned after the UI port)");
    backend.command("network.scan");   // shows an IPC line in the Debug log

    slint::Timer tick;
    tick.start(slint::TimerMode::Repeated, std::chrono::seconds(1), [&backend] { backend.tick(); });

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
