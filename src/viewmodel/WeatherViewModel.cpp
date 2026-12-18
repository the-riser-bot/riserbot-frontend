// WeatherViewModel.cpp - see WeatherViewModel.h.
#include "WeatherViewModel.h"
#include "TimeFormat.h"
#include "app.h"
#include "I18n.h"

#include <algorithm>
#include <cstdio>
#include <memory>

static std::string conditionText(const std::string &c)
{
    if (c == "clear") return rb::tr("Clear sky");
    if (c == "partly") return rb::tr("Partly cloudy");
    if (c == "cloudy") return rb::tr("Cloudy");
    if (c == "rain") return rb::tr("Rain");
    if (c == "storm") return rb::tr("Thunderstorm");
    if (c == "snow") return rb::tr("Snow");
    return rb::tr("Fog");
}

WeatherViewModel::WeatherViewModel(MainWindow &ui, IBackend &backend) : m_ui(ui)
{
    rb::onLocaleChanged([this] { if (m_hasData) render(); });
    ui.global<WeatherVM>().on_refresh([&backend] { backend.command("weather.refresh"); });

    backend.setWeatherListener([this](const WeatherSnapshot &w) {
        m_w = w;
        m_hasData = true;
        render();
    });
    backend.addSettingsListener([this](const SettingsMap &m) {
        auto it = m.find("weather.units");
        m_imperial = it != m.end() && it->second.s == "imperial";
        if (m_hasData)
            render();
    });
}

void WeatherViewModel::render()
{
    const WeatherSnapshot &w = m_w;
    // 27.4 -> "27\u00b0C" (or "81\u00b0F" with imperial units)
    auto temp = [this](double c) {
        char b[16];
        std::snprintf(b, sizeof b, "%.0f\u00b0%c", m_imperial ? c * 9.0 / 5.0 + 32.0 : c, m_imperial ? 'F' : 'C');
        return slint::SharedString(b);
    };
    {
        auto &g = m_ui.global<WeatherVM>();
        g.set_temp_text(temp(w.tempC));
        g.set_feels_text(temp(w.feelsC));
        g.set_humidity_text(slint::SharedString(std::to_string(w.humidity) + "%"));
        g.set_condition(slint::SharedString(w.condition));
        g.set_description(slint::SharedString(conditionText(w.condition)));
        g.set_city(slint::SharedString(w.city));
        g.set_stale(w.stale);
        const std::string at = rb::timeText(w.updatedAtMs);
        g.set_updated_text(slint::SharedString(w.stale ? rb::trf("Offline \u00b7 updated {}", at) : rb::trf("Updated {}", at)));
        if (!w.forecast.empty()) {
            g.set_high_text(temp(w.forecast[0].hi));
            g.set_low_text(temp(w.forecast[0].lo));
        }
        if (!w.forecast.empty())
            g.set_high_low_text(slint::SharedString(std::string(temp(w.forecast[0].hi).data()) + " / " + temp(w.forecast[0].lo).data()));

        // the next five days; the bars share one scale (lowest lo .. highest hi)
        std::vector<ForecastDay> rows;
        int minLo = 1000, maxHi = -1000;
        const size_t n = std::min<size_t>(w.forecast.size(), 6);
        for (size_t i = 1; i < n; ++i) {
            minLo = std::min(minLo, w.forecast[i].lo);
            maxHi = std::max(maxHi, w.forecast[i].hi);
        }
        const float span = float(std::max(1, maxHi - minLo));
        for (size_t i = 1; i < n; ++i) {
            const WeatherDay &d = w.forecast[i];
            ForecastDay r{};
            r.weekday = slint::SharedString(rb::weekdayText(d.dayMs));
            r.date = slint::SharedString(rb::monthDayText(d.dayMs));
            r.condition_text = slint::SharedString(conditionText(d.code));
            r.condition = slint::SharedString(d.code);
            r.lo_text = temp(d.lo);
            r.hi_text = temp(d.hi);
            r.bar_start = float(d.lo - minLo) / span;
            r.bar_width = std::max(0.08f, float(d.hi - d.lo) / span);
            rows.push_back(r);
        }
        g.set_forecast(std::make_shared<slint::VectorModel<ForecastDay>>(std::move(rows)));
    }
}
