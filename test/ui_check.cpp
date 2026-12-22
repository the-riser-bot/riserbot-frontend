// ui_check.cpp - checks the real UI without showing a window (Slint testing backend, synthetic clicks).
//
// Clicks through the UI and asserts the ViewModel/backend state (ctest runs this).
// Screenshots are not possible with the testing backend (no renderer): use `riserbot-frontend --snapshot`.
//
// Click positions are in window coordinates of the 800x480 layout.
#include "CalendarViewModel.h"
#include "ClockViewModel.h"
#include "LauncherViewModel.h"
#include "MediaViewModel.h"
#include "MockBackend.h"
#include "PcViewModel.h"
#include "PomodoroViewModel.h"
#include "SettingsViewModel.h"
#include "WeatherViewModel.h"
#include "LinkViewModel.h"
#include "UpdateViewModel.h"
#include "NetworkViewModel.h"
#include "ModulesViewModel.h"
#include "DebugLogViewModel.h"
#include "TextEntryViewModel.h"
#include "TodoViewModel.h"
#include "TimeFormat.h"
#include "app.h"

// Testing helpers of the SDK. The stable slint::testing API needs a Slint build with the testing and
// experimental features, which the prebuilt package may not have; the private helpers are there.
#include <private/slint_tests_helpers.h>

#include <cstdio>
#include <cstring>
#include <functional>
#include <string>
#include <vector>

#define CHECK(c) do { if (!(c)) { std::printf("FAIL line %d: %s\n", __LINE__, #c); return 1; } } while (0)

namespace {

// Stub backend for the todo checks: keeps the todo listener so the test can push its own snapshots.
// Every other pure virtual is a no-op.
class TodoStub : public IBackend {
public:
    void command(const std::string &, const Args & = {}) override {}
    void setPomodoroListener(std::function<void(const PomodoroSnapshot &)>) override {}
    void setWeatherListener(std::function<void(const WeatherSnapshot &)>) override {}
    void setCalendarListener(std::function<void(const std::vector<CalendarEvent> &)>) override {}
    void setTodoListener(std::function<void(const TodoSnapshot &)> fn) override { m_fn = std::move(fn); }
    void setMediaListener(std::function<void(const MediaSnapshot &)>) override {}
    void setLauncherListener(std::function<void(const std::vector<LauncherApp> &)>) override {}
    void setPcListener(std::function<void(const PcSnapshot &)>) override {}
    void addSettingsListener(std::function<void(const SettingsMap &)>) override {}
    void setNetworkListener(std::function<void(const NetworkStatus &)>) override {}
    void setNetworkResultListener(std::function<void(const NetworkResult &)>) override {}
    void setModuleListener(std::function<void(const std::vector<ModuleInfo> &)>) override {}
    void setLinkListener(std::function<void(LinkState)>) override {}
    void setUpdateListener(std::function<void(const UpdateStatus &)>) override {}

    void push(const TodoSnapshot &s) { m_fn(s); }

private:
    std::function<void(const TodoSnapshot &)> m_fn;
};

// Same for the now-playing checks: keeps the media listener so the test can push its own snapshots.
class MediaStub : public TodoStub {
public:
    void setMediaListener(std::function<void(const MediaSnapshot &)> fn) override { m_media = std::move(fn); }
    void push(const MediaSnapshot &s) { m_media(s); }

private:
    std::function<void(const MediaSnapshot &)> m_media;
};

TodoItem todo(const char *title, const char *priority, const char *status, bool hasDue, std::int64_t dueMs)
{
    TodoItem t;
    t.title = title;
    t.priority = priority;
    t.status = status;
    t.hasDue = hasDue;
    t.dueMs = dueMs;
    return t;
}

struct Fixture {
    std::unique_ptr<slint::ComponentHandle<MainWindow>> handle;
    MockBackend backend;
    std::unique_ptr<ClockViewModel> clock;
    std::unique_ptr<PomodoroViewModel> pomodoro;
    std::unique_ptr<WeatherViewModel> weather;
    std::unique_ptr<CalendarViewModel> calendar;
    std::unique_ptr<TodoViewModel> todo;
    std::unique_ptr<MediaViewModel> media;
    std::unique_ptr<LauncherViewModel> launcher;
    std::unique_ptr<PcViewModel> pc;
    std::unique_ptr<SettingsViewModel> settings;
    std::unique_ptr<LinkViewModel> link;
    std::unique_ptr<UpdateViewModel> update;
    std::unique_ptr<NetworkViewModel> network;
    std::unique_ptr<ModulesViewModel> modules;
    std::unique_ptr<DebugLogViewModel> debugLog;
    std::unique_ptr<TextEntryViewModel> textEntry;
    MainWindow &ui() { return **handle; }

    Fixture()
    {
        handle = std::make_unique<slint::ComponentHandle<MainWindow>>(MainWindow::create());
        clock = std::make_unique<ClockViewModel>(ui());
        pomodoro = std::make_unique<PomodoroViewModel>(ui(), backend);
        weather = std::make_unique<WeatherViewModel>(ui(), backend);
        calendar = std::make_unique<CalendarViewModel>(ui(), backend);
        todo = std::make_unique<TodoViewModel>(ui(), backend);
        media = std::make_unique<MediaViewModel>(ui(), backend);
        launcher = std::make_unique<LauncherViewModel>(ui(), backend);
        pc = std::make_unique<PcViewModel>(ui(), backend);
        settings = std::make_unique<SettingsViewModel>(ui(), backend);
        link = std::make_unique<LinkViewModel>(ui(), backend);
        update = std::make_unique<UpdateViewModel>(ui(), backend);
        network = std::make_unique<NetworkViewModel>(ui(), backend);
        modules = std::make_unique<ModulesViewModel>(ui(), backend);
        debugLog = std::make_unique<DebugLogViewModel>(ui());
        textEntry = std::make_unique<TextEntryViewModel>(ui());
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

    // others: five tiles per row; the Todo tile (third in row 1) opens the todo page,
    // the sixth tile (Debug log) wraps to the first place of row 2
    f.ui().global<Nav>().set_page(4);
    slint::private_api::testing::mock_elapsed_time(500);
    f.click(400, 101);
    CHECK(f.ui().global<Nav>().get_screen() == Screen::Todo);
    f.ui().global<Nav>().set_screen(Screen::Home);
    f.ui().global<Nav>().set_page(4);
    slint::private_api::testing::mock_elapsed_time(500);
    f.click(100, 205);
    CHECK(f.ui().global<Nav>().get_screen() == Screen::Debuglog);
    f.ui().global<Nav>().set_screen(Screen::Home);
    f.ui().global<Nav>().set_page(0);
    slint::private_api::testing::mock_elapsed_time(500);
    slint::private_api::testing::mock_elapsed_time(1000);   // the wrap-around page animation (4 -> 0) needs longer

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
    slint::private_api::testing::mock_elapsed_time(1000);
    auto &pc = f.ui().global<PcVM>();
    f.click(465, 181);
    CHECK(pc.get_brightness() >= 28 && pc.get_brightness() <= 32);
    CHECK(!pc.get_muted());
    f.click(528, 262);
    CHECK(pc.get_muted());

    // slider ends (the M3 handle must not change what a tap commits): scanning the brightness slider
    // from end to end reaches both 0 and 100, and every tap lands in 0..100
    {
        int lo = 100, hi = 0;
        for (int x = 300; x <= 790; ++x) {
            f.click(float(x), 181);
            int v = pc.get_brightness();
            CHECK(v >= 0 && v <= 100);
            if (v < lo) lo = v;
            if (v > hi) hi = v;
        }
        CHECK(lo <= 1 && hi >= 99);
        f.click(465, 181);   // back to about 30 % for the rest of the test
    }

    // quick panel: opens from Nav, its backlight and tiles reach the settings
    f.ui().global<Nav>().set_page(0);
    f.ui().global<Nav>().set_quick_open(true);
    slint::private_api::testing::mock_elapsed_time(500);
    CHECK(f.ui().global<SettingsVM>().get_system_brightness() == 80);
    f.click(540, 150);   // backlight slider, about 60 %
    CHECK(f.ui().global<SettingsVM>().get_system_brightness() >= 50);
    f.ui().global<Nav>().set_quick_open(false);
    slint::private_api::testing::mock_elapsed_time(500);
    f.ui().global<Nav>().invoke_open_settings(0);
    CHECK(f.ui().global<Nav>().get_screen() == Screen::Settings);
    f.ui().global<Nav>().set_screen(Screen::Home);
    CHECK(f.ui().global<Palette>().get_dark());
    f.ui().global<SettingsVM>().invoke_set_choice("appearance.mode", "light");
    CHECK(!f.ui().global<Palette>().get_dark());
    f.ui().global<SettingsVM>().invoke_set_choice("pomodoro.focus", "50");
    CHECK(f.ui().global<SettingsVM>().get_pomodoro_focus() == 50);

    // power: shutdown asks first (confirm on), the PC goes offline after "yes"
    auto &confirm = f.ui().global<Confirm>();
    CHECK(f.ui().global<PcVM>().get_online());
    f.ui().global<Nav>().set_power_menu_open(true);
    slint::private_api::testing::mock_elapsed_time(100);
    f.click(400, 240 - 130 + 26);   // first row of the menu: Shut down
    CHECK(confirm.get_open() && confirm.get_kind() == "power" && confirm.get_arg() == "shutdown");
    CHECK(f.ui().global<PcVM>().get_online());
    f.ui().global<PcVM>().invoke_power("shutdown");
    for (int i = 0; i < 1; ++i) f.backend.tick();
    CHECK(!f.ui().global<PcVM>().get_online());
    for (int i = 0; i < 6; ++i) f.backend.tick();   // the mock PC boots again
    CHECK(f.ui().global<PcVM>().get_online());

    // network: scan, a wrong password asks again, the right one connects, forget removes it
    auto &net = f.ui().global<NetworkVM>();
    CHECK(net.get_connected() && net.get_networks()->row_count() == 5);
    net.invoke_scan();
    CHECK(net.get_scanning());
    f.backend.tick(); f.backend.tick();
    CHECK(!net.get_scanning());
    net.invoke_connect("Neighbour-2.4", "wrongpass");
    CHECK(net.get_auth_failed_ssid() == "Neighbour-2.4");
    net.invoke_connect("Neighbour-2.4", "goodpassword");
    CHECK(net.get_ssid() == "Neighbour-2.4" && net.get_auth_failed_ssid() == "");
    net.invoke_forget("Neighbour-2.4");
    CHECK(!net.get_connected());
    CHECK(net.invoke_valid_password("12345678") && !net.invoke_valid_password("short"));

    // password dialog text
    auto &te = f.ui().global<TextEntryVM>();
    te.invoke_type("abcd"); te.invoke_type("efgh");
    CHECK(te.get_valid() && te.get_text() == "abcdefgh");
    te.invoke_backspace();
    CHECK(!te.get_valid());
    te.invoke_clear();
    CHECK(te.get_text() == "");

    // modules: firmware update runs and ends with the new version
    auto &mods = f.ui().global<ModulesVM>();
    CHECK(mods.get_items()->row_count() == 3);
    mods.invoke_update_firmware("usb-1.1");
    CHECK(mods.get_items()->row_data(0)->updating);
    for (int i = 0; i < 5; ++i) f.backend.tick();
    CHECK(!mods.get_items()->row_data(0)->updating && mods.get_items()->row_data(0)->fw_text == "Firmware v1.3.0" && mods.get_items()->row_data(1)->fw_text == "Firmware v1.0.3");

    // language: the setting switches the ViewModel texts (the .slint @tr texts need the bundled catalogue of the real app)
    f.ui().global<SettingsVM>().invoke_set_choice("locale", "zh_TW");
    CHECK(std::string(f.ui().global<ClockVM>().get_date().data()).find("\xE6\x97\xA5") != std::string::npos);
    f.ui().global<SettingsVM>().invoke_set_choice("locale", "en");
    CHECK(std::string(f.ui().global<ClockVM>().get_date().data()).find(",") != std::string::npos);

    // reminder: the first demo event starts in 20 min; 30 min before shows it, off hides it
    auto &rem = f.ui().global<ReminderVM>();
    CHECK(rem.get_key() == "");
    f.ui().global<SettingsVM>().invoke_set_choice("calendar.remind", "30");
    CHECK(rem.get_key() != "" && rem.get_title() == "Sprint planning");
    f.ui().global<SettingsVM>().invoke_set_choice("calendar.remind", "0");
    CHECK(rem.get_key() == "");

    // debug log: commands appear as IPC lines; the filter and clear work
    auto &dl = f.ui().global<DebugLogVM>();
    CHECK(dl.get_lines()->row_count() > 0);
    dl.invoke_set_filter("other");
    CHECK(dl.get_lines()->row_count() == 0);
    dl.invoke_set_filter("ipc");
    CHECK(dl.get_lines()->row_count() > 0);
    dl.invoke_clear();
    CHECK(dl.get_lines()->row_count() == 0);

    // reset defaults
    f.ui().global<SettingsVM>().invoke_set_int("system.brightness", 20);
    CHECK(f.ui().global<SettingsVM>().get_system_brightness() == 20);
    f.ui().global<SettingsVM>().invoke_reset_defaults();
    CHECK(f.ui().global<SettingsVM>().get_system_brightness() == 80);

    // todo: the mock's demo list (5 rows, in the order the backend sends them)
    {
        auto &tv = f.ui().global<TodoVM>();
        const std::int64_t now = rb::nowMs(), day = 24 * 3600 * 1000LL;
        auto rows = tv.get_rows();
        CHECK(tv.get_received());
        CHECK(rows->row_count() == 5);
        CHECK(rows->row_data(0)->title == "Send invoice to client");
        CHECK(rows->row_data(0)->priority == "urgent");
        CHECK(rows->row_data(0)->in_progress);
        CHECK(rows->row_data(0)->overdue);                  // due 2 h ago
        CHECK(rows->row_data(0)->due_text != "");
        CHECK(rows->row_data(1)->title == "Review pull request");
        CHECK(rows->row_data(1)->priority == "high");
        CHECK(!rows->row_data(1)->in_progress);
        CHECK(!rows->row_data(1)->overdue);                 // due in 3 h
        CHECK(std::string(rows->row_data(1)->due_text.data()).find(':') != std::string::npos);   // time only
        CHECK(rows->row_data(2)->priority == "normal");
        CHECK(!rows->row_data(2)->overdue);
        CHECK(std::string(rows->row_data(2)->due_text.data()) == rb::dateText(now + 2 * day));   // month/day
        CHECK(rows->row_data(3)->title == "Water the plants");
        CHECK(rows->row_data(3)->priority == "low");
        CHECK(rows->row_data(3)->due_text == "");           // no dueMs
        CHECK(!rows->row_data(3)->overdue);
        CHECK(std::string(rows->row_data(4)->title.data()).size() > 80);   // long title, display only
    }

    // todo: stub backend pushes the edge cases (the TodoVM global is shared, so this runs last)
    {
        TodoStub stub;
        TodoViewModel stubVm(f.ui(), stub);
        auto &tv = f.ui().global<TodoVM>();
        const std::int64_t now = rb::nowMs(), day = 24 * 3600 * 1000LL;

        // never received -> not received, no rows
        stub.push(TodoSnapshot{});
        CHECK(!tv.get_received());
        CHECK(tv.get_rows()->row_count() == 0);

        // received but empty -> received, no rows (the page says "no unfinished todos")
        TodoSnapshot empty;
        empty.received = true;
        stub.push(empty);
        CHECK(tv.get_received());
        CHECK(tv.get_rows()->row_count() == 0);

        // order kept, unknown priority normalised to "normal", status mapped, no dueMs -> no due text
        TodoSnapshot s;
        s.received = true;
        s.items = {
            todo("B first", "weird", "todo", false, 0),
            todo("A second", "urgent", "inProgress", false, 0),
            todo("C third", "low", "todo", false, 0),
        };
        stub.push(s);
        auto rows = tv.get_rows();
        CHECK(rows->row_count() == 3);
        CHECK(rows->row_data(0)->title == "B first" && rows->row_data(0)->priority == "normal");
        CHECK(rows->row_data(0)->due_text == "" && !rows->row_data(0)->in_progress);
        CHECK(rows->row_data(1)->title == "A second" && rows->row_data(1)->priority == "urgent");
        CHECK(rows->row_data(1)->in_progress);
        CHECK(rows->row_data(2)->title == "C third" && rows->row_data(2)->priority == "low");

        // dueMs boundaries (approximate: `now` is read before the ViewModel reads its own clock, so "exact"
        // is at most a few ms in the past; it cannot distinguish < from <= without an injectable clock): 1 ms ago and exactly now are overdue, 1 min ahead is not
        s.items = {
            todo("ago", "normal", "todo", true, now - 1),
            todo("exact", "normal", "todo", true, now),
            todo("ahead", "normal", "todo", true, now + 60000),
            todo("yesterday", "normal", "todo", true, now - day),
        };
        stub.push(s);
        rows = tv.get_rows();
        CHECK(rows->row_count() == 4);
        CHECK(rows->row_data(0)->overdue);
        CHECK(rows->row_data(1)->overdue);
        CHECK(!rows->row_data(2)->overdue);
        CHECK(rows->row_data(3)->overdue);
        CHECK(std::string(rows->row_data(3)->due_text.data()) == rb::dateText(now - day));   // not today: month/day
        CHECK(rows->row_data(2)->due_text != "");
    }

    // media: the mock plays a demo track with a cover (decoded from the JPEG), a length and a position
    {
        auto &mv = f.ui().global<MediaVM>();
        CHECK(mv.get_received() && mv.get_active() && mv.get_playing());
        CHECK(mv.get_title() == "Midnight Drive" && mv.get_artist() == "RiserBot Band" && mv.get_app() == "Spotify");
        CHECK(mv.get_has_art() && mv.get_art().size().width > 0);
        CHECK(mv.get_has_duration() && mv.get_duration_text() == "3:20" && mv.get_position_text() == "0:05");
        CHECK(mv.get_progress() > 0.02f && mv.get_progress() < 0.03f);   // 5 s of 200 s
    }

    // media: stub backend pushes the edge cases (shares the MediaVM global, so this runs last)
    {
        MediaStub stub;
        MediaViewModel stubVm(f.ui(), stub);
        auto &mv = f.ui().global<MediaVM>();

        stub.push(MediaSnapshot{});   // nothing received yet
        CHECK(!mv.get_received() && !mv.get_active() && !mv.get_playing() && !mv.get_has_art());

        MediaSnapshot off;
        off.received = true;   // active:false = nothing is playing
        stub.push(off);
        CHECK(mv.get_received() && !mv.get_active() && !mv.get_has_duration() && mv.get_title() == "");

        MediaSnapshot s;       // live stream, no cover, no artist, paused
        s.received = s.active = true;
        s.title = "Live radio";
        stub.push(s);
        CHECK(mv.get_active() && !mv.get_playing() && !mv.get_has_art() && !mv.get_has_duration() && mv.get_artist() == "");
        CHECK(mv.get_position_text() == "" && mv.get_progress() == 0);

        s.playing = true;      // paused -> playing
        s.durationMs = 3725000;   // 1:02:05
        s.positionMs = 3725000 - 1;
        stub.push(s);
        CHECK(mv.get_playing() && mv.get_duration_text() == "1:02:05");
        CHECK(mv.get_progress() > 0.99f && mv.get_progress() <= 1.0f);   // never past the end

        s.stale = true;        // desktop app gone: shown paused
        stub.push(s);
        CHECK(!mv.get_playing() && mv.get_active());

        s.stale = false;       // bytes that are not a JPEG: text stays, default cover
        s.artJpeg = "not an image";
        stub.push(s);
        CHECK(mv.get_title() == "Live radio" && !mv.get_has_art());
    }

    std::printf("ok\n");
    return 0;
}
