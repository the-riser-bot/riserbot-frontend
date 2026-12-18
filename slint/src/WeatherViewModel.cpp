// WeatherViewModel.cpp - see WeatherViewModel.h.
#include "WeatherViewModel.h"
#include "TimeFormat.h"
#include "app.h"

#include <algorithm>
#include <cstdio>
#include <memory>

namespace {

slint::SharedString temp(double c)
{
    char b[16];
    std::snprintf(b, sizeof b, "%.0f\u00b0", c);
    return slint::SharedString(b);
}

}   // namespace

WeatherViewModel::WeatherViewModel(MainWindow &ui, IBackend &backend)
{
    ui.global<WeatherVM>().on_refresh([&backend] { backend.command("weather.refresh"); });

    backend.setWeatherListener([&ui](const WeatherSnapshot &w) {
        auto &g = ui.global<WeatherVM>();
        g.set_temp_text(temp(w.tempC));
        g.set_feels_text(temp(w.feelsC));
        g.set_humidity_text(slint::SharedString(std::to_string(w.humidity) + "%"));
        g.set_condition(slint::SharedString(w.condition));
        g.set_description(slint::SharedString(w.description));
        g.set_city(slint::SharedString(w.city));
        g.set_stale(w.stale);
        const std::string at = rb::timeText(w.updatedAtMs);
        g.set_updated_text(slint::SharedString((w.stale ? "Offline \u00b7 updated " : "Updated ") + at));
        if (!w.forecast.empty())
            g.set_high_low_text(slint::SharedString(
                std::to_string(w.forecast[0].hi) + "\u00b0 / " + std::to_string(w.forecast[0].lo) + "\u00b0"));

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
            r.date = slint::SharedString(rb::dateText(d.dayMs));
            r.condition = slint::SharedString(d.code);
            r.lo_text = temp(d.lo);
            r.hi_text = temp(d.hi);
            r.bar_start = float(d.lo - minLo) / span;
            r.bar_width = std::max(0.08f, float(d.hi - d.lo) / span);
            rows.push_back(r);
        }
        g.set_forecast(std::make_shared<slint::VectorModel<ForecastDay>>(std::move(rows)));
    });
}
