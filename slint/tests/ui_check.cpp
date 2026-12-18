// ui_check.cpp - checks the real UI without showing a window (Slint testing backend, synthetic clicks).
//
// Clicks through the UI and asserts the ViewModel/backend state (ctest runs this).
// Screenshots are not possible with the testing backend (no renderer): use `riserbot-slint --snapshot`.
//
// Click positions are in window coordinates of the 800x480 layout.
#include "CalendarViewModel.h"
#include "ClockViewModel.h"
#include "LauncherViewModel.h"
#include "MockBackend.h"
#include "PcViewModel.h"
#include "PomodoroViewModel.h"
#include "SettingsViewModel.h"
#include "WeatherViewModel.h"
#include "app.h"

// Testing helpers of the SDK. The stable slint::testing API needs a Slint build with the testing and
// experimental features, which the prebuilt package may not have; the private helpers are there.
#include <private/slint_tests_helpers.h>

#include <cstdio>
#include <cstring>
#include <string>

#define CHECK(c) do { if (!(c)) { std::printf("FAIL line %d: %s\n", __LINE__, #c); return 1; } } while (0)

namespace {

struct Fixture {
    std::unique_ptr<slint::ComponentHandle<MainWindow>> handle;
    MockBackend backend;
    std::unique_ptr<ClockViewModel> clock;
    std::unique_ptr<PomodoroViewModel> pomodoro;
    std::unique_ptr<WeatherViewModel> weather;
    std::unique_ptr<CalendarViewModel> calendar;
    std::unique_ptr<LauncherViewModel> launcher;
    std::unique_ptr<PcViewModel> pc;
    std::unique_ptr<SettingsViewModel> settings;
    MainWindow &ui() { return **handle; }

    Fixture()
    {
        handle = std::make_unique<slint::ComponentHandle<MainWindow>>(MainWindow::create());
        clock = std::make_unique<ClockViewModel>(ui());
        pomodoro = std::make_unique<PomodoroViewModel>(ui(), backend);
        weather = std::make_unique<WeatherViewModel>(ui(), backend);
        calendar = std::make_unique<CalendarViewModel>(ui(), backend);
        launcher = std::make_unique<LauncherViewModel>(ui(), backend);
        pc = std::make_unique<PcViewModel>(ui(), backend);
        settings = std::make_unique<SettingsViewModel>(ui(), backend);
        ui().window().set_size(slint::LogicalSize({800, 480}));
        ui().show();
    }
    void click(float x, float y) { slint::private_api::testing::send_mouse_click(&ui(), x, y); }
};

}   // namespace

int main()
{
    slint::cbindgen_private::slint_testing_init_backend();   // windows stay off screen
    Fixture f;

    auto &pom = f.ui().global<PomodoroVM>();
    CHECK(pom.get_phase() == PomodoroPhase::Idle);
    f.click(657, 144);                                   // Start button on the Pomodoro card
    CHECK(pom.get_phase() == PomodoroPhase::Focus);
    f.click(657, 144);                                   // now the Pause button
    CHECK(pom.get_phase() == PomodoroPhase::Paused);

    // tap the clock card: the Weather screen opens, the back arrow closes it
    f.click(100, 120);
    CHECK(f.ui().global<Nav>().get_screen() == Screen::Weather);
    f.click(30, 26);
    CHECK(f.ui().global<Nav>().get_screen() == Screen::Home);

    // PC page: brightness slider at 30 %, the mute tile toggles mute
    f.ui().global<Nav>().set_page(1);
    slint::private_api::testing::mock_elapsed_time(500);   // page animation
    auto &pc = f.ui().global<PcVM>();
    f.click(556, 190);
    CHECK(pc.get_brightness() >= 28 && pc.get_brightness() <= 32);
    CHECK(!pc.get_muted());
    f.click(540, 255);
    CHECK(pc.get_muted());

    // settings: the gear opens the screen; choosing "light" switches the palette; durations reach the backend
    f.ui().global<Nav>().set_page(0);
    f.click(780, 466);
    CHECK(f.ui().global<Nav>().get_screen() == Screen::Settings);
    f.ui().global<Nav>().set_screen(Screen::Home);
    CHECK(f.ui().global<Palette>().get_dark());
    f.ui().global<SettingsVM>().invoke_set_choice("appearance.mode", "light");
    CHECK(!f.ui().global<Palette>().get_dark());
    f.ui().global<SettingsVM>().invoke_set_choice("pomodoro.focus", "50");
    CHECK(f.ui().global<SettingsVM>().get_pomodoro_focus() == 50);

    std::printf("ok\n");
    return 0;
}
