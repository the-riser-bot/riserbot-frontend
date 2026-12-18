// MockBackend.cpp - see MockBackend.h for the state flow and the demo data.
#include "MockBackend.h"
#include "TimeFormat.h"

using Phase = PomodoroSnapshot::Phase;

void MockBackend::setPomodoroListener(std::function<void(const PomodoroSnapshot &)> fn)
{
    m_listener = std::move(fn);
    publish();
}

void MockBackend::publish()
{
    if (m_listener)
        m_listener(m_s);
}

void MockBackend::enter(Phase p, int seconds)
{
    m_s.phase = p;
    m_s.remainingSec = seconds;
    m_s.totalSec = seconds;
}

void MockBackend::command(const std::string &type, const Args &)
{
    if (type == "pomodoro.start" && m_s.phase == Phase::Idle)
        enter(Phase::Focus, m_d.focus);
    else if (type == "pomodoro.pause" && m_s.phase == Phase::Focus)
        m_s.phase = Phase::Paused;
    else if (type == "pomodoro.resume" && m_s.phase == Phase::Paused)
        m_s.phase = Phase::Focus;
    else if (type == "pomodoro.stop" && m_s.phase != Phase::Idle) {
        m_s.phase = Phase::Idle;
        m_s.remainingSec = m_s.totalSec = 0;
    } else
        return;
    publish();
}

void MockBackend::tick()
{
    if (m_s.phase == Phase::Idle || m_s.phase == Phase::Paused)
        return;
    if (--m_s.remainingSec > 0) {
        publish();
        return;
    }
    if (m_s.phase == Phase::Focus) {
        ++m_s.todayCount;
        if (m_s.round % 4 == 0)
            enter(Phase::LongBreak, m_d.longBreak);
        else
            enter(Phase::ShortBreak, m_d.shortBreak);
    } else {   // a break ended
        ++m_s.round;
        m_s.phase = Phase::Idle;
        m_s.remainingSec = m_s.totalSec = 0;
    }
    publish();
}

// ---- demo data ----------------------------------------------------------------

void MockBackend::setWeatherListener(std::function<void(const WeatherSnapshot &)> fn)
{
    WeatherSnapshot w;
    w.tempC = 27.4; w.feelsC = 30.1; w.humidity = 72;
    w.condition = "partly"; w.description = "Partly cloudy"; w.city = "Taipei";
    w.updatedAtMs = rb::nowMs();
    static const struct { const char *code; int hi, lo; } days[] = {
        {"partly", 29, 24}, {"rain", 26, 23}, {"storm", 25, 22}, {"cloudy", 27, 23}, {"clear", 30, 24}, {"partly", 29, 25},
    };
    std::int64_t d = w.updatedAtMs;
    for (const auto &x : days) {
        w.forecast.push_back({d, x.code, x.hi, x.lo});
        d += 24LL * 3600 * 1000;
    }
    fn(w);
}

void MockBackend::setCalendarListener(std::function<void(const std::vector<CalendarEvent> &)> fn)
{
    const std::int64_t t0 = rb::nowMs(), min = 60 * 1000, day = 24 * 60 * min;
    fn({
        {"Sprint planning", t0 + 20 * min, t0 + 80 * min, "google", false},
        {"1:1 with Alex", t0 + 190 * min, t0 + 220 * min, "outlook", false},
        {"Prototype demo", t0 + day + 90 * min, t0 + day + 150 * min, "google", false},
        {"Supplier call", t0 + day + 300 * min, t0 + day + 390 * min, "outlook", false},
        {"Maker Faire Taipei", t0 + 2 * day, t0 + 3 * day, "google", true},
        {"Dentist", t0 + 4 * day, t0 + 4 * day + 60 * min, "outlook", false},
    });
}

void MockBackend::setLauncherListener(std::function<void(const std::vector<LauncherApp> &)> fn)
{
    fn({{"calc", "Calculator", "calc"}, {"steam", "Steam", "gamepad"}, {"discord", "Discord", "chat"},
        {"browser", "Browser", "globe"}, {"notepad", "Notepad", "note"}, {"spotify", "Spotify", "music"}});
}

void MockBackend::setPcListener(std::function<void(const PcSnapshot &)> fn)
{
    fn(PcSnapshot{true});
}
