// WeatherViewModel.cpp - see WeatherViewModel.h.
#include "WeatherViewModel.h"
#include "TimeFormat.h"
#include "app.h"
#include "I18n.h"

#include <algorithm>
#include <cstdio>
#include <memory>

static constexpr size_t kShownHours = 6;   // the page shows the next 6 hours (the backend sends up to 12)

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

        // the next hours: one column each, a dot per hour at its temperature (0 = coldest of the shown hours) and a line through them
        std::vector<HourlyItem> hours;
        if (!w.hourly.empty()) {
            const size_t shown = std::min<size_t>(w.hourly.size(), kShownHours);
            double lo = w.hourly[0].tempC, hi = lo;
            for (size_t i = 0; i < shown; ++i) { lo = std::min(lo, w.hourly[i].tempC); hi = std::max(hi, w.hourly[i].tempC); }
            for (size_t i = 0; i < shown; ++i) {
                const WeatherHour &h = w.hourly[i];
                HourlyItem r{};
                r.time_text = slint::SharedString(rb::timeText(h.tMs));
                r.temp_text = temp(h.tempC);
                r.rain = h.rain;
                r.rain_text = slint::SharedString(h.rain < 0 ? std::string("-") : std::to_string(h.rain) + "%");
                r.condition = slint::SharedString(h.code);
                r.level = hi - lo < 0.5 ? 0.5f : float((h.tempC - lo) / (hi - lo));
                hours.push_back(r);
            }
        }
        g.set_hourly(std::make_shared<slint::VectorModel<HourlyItem>>(std::move(hours)));

        g.set_sunrise_text(slint::SharedString(w.sun.sunriseMs > 0 ? rb::timeText(w.sun.sunriseMs) : std::string("-")));
        g.set_sunset_text(slint::SharedString(w.sun.sunsetMs > 0 ? rb::timeText(w.sun.sunsetMs) : std::string("-")));

        // air quality: US AQI bands (0-50 good ... 301+ hazardous); the scale bar runs 0..400
        g.set_has_air(w.air.has);
        if (w.air.has) {
            const int a = w.air.aqi;
            const int level = a <= 50 ? 0 : a <= 100 ? 1 : a <= 150 ? 2 : a <= 200 ? 3 : a <= 300 ? 4 : 5;
            static const char *const kBands[] = {"Good", "Moderate", "Unhealthy for sensitive groups", "Unhealthy", "Very unhealthy", "Hazardous"};
            auto pm = [](double v) {
                if (v < 0) return std::string("-");
                char b[32];
                std::snprintf(b, sizeof b, "%.1f", v);
                return std::string(b);
            };
            g.set_aqi_text(slint::SharedString(std::to_string(a)));
            g.set_aqi_level(level);
            g.set_aqi_band_text(slint::SharedString(rb::tr(kBands[level])));
            g.set_aqi_pos(std::min(1.0f, float(a) / 400.0f));
            g.set_pm25_text(slint::SharedString(pm(w.air.pm25)));
            g.set_pm10_text(slint::SharedString(pm(w.air.pm10)));
        }
    }
}
