// ClockViewModel.cpp - see ClockViewModel.h.
#include "ClockViewModel.h"
#include "app.h"

#include <chrono>
#include <cstring>
#include <memory>
#include <string>
#include <vector>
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
    std::strftime(d, sizeof d, "%a, %b %d", &tm);
    if (d[std::strlen(d) - 2] == '0') std::memmove(d + std::strlen(d) - 2, d + std::strlen(d) - 1, 2);
    auto &g = m_ui.global<ClockVM>();
    g.set_time(slint::SharedString(t));
    g.set_digits(std::make_shared<slint::VectorModel<slint::SharedString>>(std::vector<slint::SharedString>{
        slint::SharedString(std::string(1, t[0])), slint::SharedString(std::string(1, t[1])),
        slint::SharedString(std::string(1, t[3])), slint::SharedString(std::string(1, t[4]))}));
    g.set_date(slint::SharedString(d));
}
