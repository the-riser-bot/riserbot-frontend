// tst_mockbackend.cpp - Pomodoro state machine of the mock backend.
//
//   start -> Focus -> ticks -> ShortBreak, todayCount 1 -> ticks -> Idle, round 2
//   pause/resume/stop, and a long break on round 4
#include "MockBackend.h"

#include <cstdio>
#include <cstdlib>

using Phase = PomodoroSnapshot::Phase;

#define CHECK(c) do { if (!(c)) { std::printf("FAIL line %d: %s\n", __LINE__, #c); std::exit(1); } } while (0)

static void ticks(MockBackend &b, int n) { while (n--) b.tick(); }

int main()
{
    MockBackend b({3, 2, 4});
    PomodoroSnapshot s;
    int calls = 0;
    b.setPomodoroListener([&](const PomodoroSnapshot &x) { s = x; ++calls; });
    CHECK(s.phase == Phase::Idle && calls == 1);   // initial state is published

    b.command("pomodoro.pause");                   // ignored while idle
    CHECK(s.phase == Phase::Idle);

    b.command("pomodoro.start");
    CHECK(s.phase == Phase::Focus && s.remainingSec == 3 && s.totalSec == 3);
    ticks(b, 1);
    CHECK(s.remainingSec == 2);
    b.command("pomodoro.pause");
    ticks(b, 5);
    CHECK(s.phase == Phase::Paused && s.remainingSec == 2);   // time stands still
    b.command("pomodoro.resume");
    ticks(b, 2);
    CHECK(s.phase == Phase::ShortBreak && s.todayCount == 1 && s.remainingSec == 2);
    ticks(b, 2);
    CHECK(s.phase == Phase::Idle && s.round == 2);

    b.command("pomodoro.start");
    b.command("pomodoro.stop");
    CHECK(s.phase == Phase::Idle && s.remainingSec == 0);

    for (int r = 2; r < 4; ++r) {                  // finish rounds 2 and 3
        b.command("pomodoro.start"); ticks(b, 3 + 2);
    }
    CHECK(s.round == 4);
    b.command("pomodoro.start"); ticks(b, 3);
    CHECK(s.phase == Phase::LongBreak && s.remainingSec == 4);   // every 4th round

    // settings reach the state machine: focus 2 min
    MockBackend m;
    PomodoroSnapshot t;
    m.setPomodoroListener([&](const PomodoroSnapshot &x) { t = x; });
    m.command("settings.set", {{"key", "pomodoro.focus"}, {"value", "2"}});
    m.command("pomodoro.start");
    CHECK(t.totalSec == 120);
    m.command("settings.set", {{"key", "no.such.key"}, {"value", "1"}});   // unknown key: ignored

    // write-only token: only the flag comes back, and numbers keep their fraction
    SettingsMap last;
    m.addSettingsListener([&](const SettingsMap &x) { last = x; });
    CHECK(!last["agent.tokenSet"].b);
    m.command("settings.set", {{"key", "agent.token"}, {"value", "secret-token-1"}});
    CHECK(last["agent.tokenSet"].b);
    CHECK(last.count("agent.token") == 0);
    CHECK(last["weather.lat"].type == SettingValue::Type::Double && last["weather.lat"].d > 25.0 && last["weather.lat"].d < 25.1);

    // todo: demo list, published once when the listener is set; all four priorities, one in progress, one without due
    MockBackend td;
    TodoSnapshot todo;
    int todoCalls = 0;
    td.setTodoListener([&](const TodoSnapshot &x) { todo = x; ++todoCalls; });
    CHECK(todoCalls == 1 && todo.received && todo.items.size() >= 4 && todo.items.size() <= 6);
    bool hasPri[4] = {false, false, false, false}, inProgress = false, noDue = false;
    for (const TodoItem &it : todo.items) {
        if (it.priority == "low") hasPri[0] = true;
        if (it.priority == "normal") hasPri[1] = true;
        if (it.priority == "high") hasPri[2] = true;
        if (it.priority == "urgent") hasPri[3] = true;
        if (it.status == "inProgress") inProgress = true;
        if (!it.hasDue) noDue = true;
    }
    CHECK(hasPri[0] && hasPri[1] && hasPri[2] && hasPri[3] && inProgress && noDue);

    // media: demo track with cover and length, published once when the listener is set
    MockBackend md;
    MediaSnapshot media;
    int mediaCalls = 0;
    md.setMediaListener([&](const MediaSnapshot &x) { media = x; ++mediaCalls; });
    CHECK(mediaCalls == 1 && media.received && media.active && media.playing && !media.stale);
    CHECK(!media.title.empty() && media.durationMs > 0 && media.positionMs < media.durationMs && media.artJpeg.size() > 100);
    CHECK((unsigned char)media.artJpeg[0] == 0xFF && (unsigned char)media.artJpeg[1] == 0xD8);   // JPEG start marker

    std::puts("ok");
    return 0;
}
