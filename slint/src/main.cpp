// main.cpp - wires Model, ViewModels and View together.
//
//   MockBackend --- PomodoroViewModel --+
//                                       +-- MainWindow (ui/app.slint) --> run()
//   ClockViewModel ---------------------+
//   slint::Timer (1 s) --> backend.tick()
//
// Options: --exit-after <ms>  quit by itself (smoke test)
//          --screen <name>    open weather | calendar | apps at start
#include "ClockViewModel.h"
#include "MockBackend.h"
#include "CalendarViewModel.h"
#include "LauncherViewModel.h"
#include "PomodoroViewModel.h"
#include "WeatherViewModel.h"
#include "app.h"

#include <chrono>
#include <cstdlib>
#include <cstring>
#include <string>

int main(int argc, char **argv)
{
    int exitAfterMs = 0;
    std::string screen;
    for (int i = 1; i + 1 < argc; ++i)
        if (!std::strcmp(argv[i], "--exit-after"))
            exitAfterMs = std::atoi(argv[i + 1]);
        else if (!std::strcmp(argv[i], "--screen"))
            screen = argv[i + 1];

    auto ui = MainWindow::create();
    if (screen == "weather") ui->global<Nav>().set_screen(Screen::Weather);
    else if (screen == "calendar") ui->global<Nav>().set_screen(Screen::Calendar);
    else if (screen == "apps") ui->global<Nav>().set_screen(Screen::Apps);
    MockBackend backend;
    ClockViewModel clock(*ui);
    PomodoroViewModel pomodoro(*ui, backend);
    WeatherViewModel weather(*ui, backend);
    CalendarViewModel calendar(*ui, backend);
    LauncherViewModel launcher(*ui, backend);

    slint::Timer tick;
    tick.start(slint::TimerMode::Repeated, std::chrono::seconds(1), [&backend] { backend.tick(); });

    slint::Timer quit;
    if (exitAfterMs > 0)
        quit.start(slint::TimerMode::SingleShot, std::chrono::milliseconds(exitAfterMs), [] { slint::quit_event_loop(); });

    ui->run();
    return 0;
}
