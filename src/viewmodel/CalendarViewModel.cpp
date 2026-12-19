// CalendarViewModel.cpp - see CalendarViewModel.h.
#include "CalendarViewModel.h"
#include "TimeFormat.h"
#include "app.h"
#include "I18n.h"

#include <algorithm>
#include <chrono>
#include <memory>

namespace {

std::string dayLabel(std::int64_t ms, std::int64_t now, bool withDate)
{
    const int d = rb::daysFromToday(ms, now);
    if (d == 0) return withDate ? rb::tr("Today") + " \u00b7 " + rb::dateText(ms) : rb::tr("Today");
    if (d == 1) return withDate ? rb::tr("Tomorrow") + " \u00b7 " + rb::dateText(ms) : rb::tr("Tomorrow");
    return rb::dateText(ms);
}

std::string whenText(const CalendarEvent &e)
{
    return e.allDay ? rb::tr("All day") : rb::timeText(e.startMs) + "\u2013" + rb::timeText(e.endMs);
}

}   // namespace

CalendarViewModel::CalendarViewModel(MainWindow &ui, IBackend &backend) : m_ui(ui)
{
    backend.setCalendarListener([this](const std::vector<CalendarEvent> &ev) {
        m_events = ev;
        std::sort(m_events.begin(), m_events.end(),
                  [](const CalendarEvent &a, const CalendarEvent &b) { return a.startMs < b.startMs; });
        refresh();
    });
    backend.addSettingsListener([this](const SettingsMap &m) {
        auto it = m.find("calendar.remind");
        m_remindMin = it == m.end() ? 0 : it->second.i;
        updateReminder(rb::nowMs());
    });
    rb::onLocaleChanged([this] { refresh(); });
    m_timer.start(slint::TimerMode::Repeated, std::chrono::seconds( 15), [this] { refresh(); });
}

void CalendarViewModel::refresh()
{
    const std::int64_t now = rb::nowMs();
    std::vector<CalendarEntry> upcoming, rows;
    std::string lastDay;
    for (const CalendarEvent &e : m_events) {
        if (e.endMs <= now)
            continue;   // already over
        CalendarEntry c{};   // {} : Slint structs are not zero-initialised
        c.title = slint::SharedString(e.title);
        c.source = slint::SharedString(e.source);
        c.when_text = slint::SharedString(whenText(e));
        c.day_text = slint::SharedString(dayLabel(e.startMs, now, false) + " \u00b7 " + whenText(e));
        if (upcoming.size() < 3)
            upcoming.push_back(c);

        const std::string key = rb::dayKey(e.startMs);
        if (key != lastDay) {
            lastDay = key;
            CalendarEntry h{};
            h.is_header = true;
            h.is_today = rb::daysFromToday(e.startMs, now) == 0;
            h.title = slint::SharedString(dayLabel(e.startMs, now, true));
            rows.push_back(h);
        }
        rows.push_back(c);
    }
    // lock screen: the next timed event that has not started yet today ("14:05  Standup")
    std::string nextToday;
    for (const CalendarEvent &e : m_events)
        if (!e.allDay && e.startMs > now && rb::daysFromToday(e.startMs, now) == 0) {
            nextToday = rb::timeText(e.startMs) + "  " + e.title;
            break;
        }
    auto &g = m_ui.global<CalendarVM>();
    g.set_next_today_text(slint::SharedString(nextToday));
    g.set_upcoming(std::make_shared<slint::VectorModel<CalendarEntry>>(std::move(upcoming)));
    g.set_rows(std::make_shared<slint::VectorModel<CalendarEntry>>(std::move(rows)));
    updateReminder(now);
}

// The next event that starts within calendar.remind minutes (ReminderVM.key = "" when none)
void CalendarViewModel::updateReminder(std::int64_t now)
{
    auto &r = m_ui.global<ReminderVM>();
    for (const CalendarEvent &e : m_events) {
        const std::int64_t until = e.startMs - now;
        if (m_remindMin <= 0 || e.allDay || until <= 0 || until > std::int64_t(m_remindMin) * 60000)
            continue;
        const int mins = int(std::max<std::int64_t>(1, (until + 59999) / 60000));
        r.set_key(slint::SharedString(std::to_string(e.startMs) + e.title));
        r.set_title(slint::SharedString(e.title));
        r.set_time_text(slint::SharedString(whenText(e)));
        r.set_countdown_text(slint::SharedString(rb::trf("in {} min", std::to_string(mins))));
        return;
    }
    r.set_key("");
}
