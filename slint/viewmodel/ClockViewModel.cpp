// ClockViewModel.cpp - see ClockViewModel.h.
#include "ClockViewModel.h"
#include "app.h"

#include <chrono>
#include <ctime>

ClockViewModel::ClockViewModel(MainWindow &ui) : m_ui(ui)
{
    update();
    m_timer.start(slint::TimerMode::Repeated, std::chrono::seconds(1), [this] { update(); });
}

void ClockViewModel::update()
{
    const std::time_t now = std::time(nullptr);
    std::tm tm{};
#ifdef _WIN32
    localtime_s(&tm, &now);
#else
    localtime_r(&now, &tm);
#endif
    char t[8], d[32];
    std::strftime(t, sizeof t, "%H:%M", &tm);
    std::strftime(d, sizeof d, "%a %m/%d", &tm);
    auto &g = m_ui.global<ClockVM>();
    g.set_time(slint::SharedString(t));
    g.set_date(slint::SharedString(d));
}
