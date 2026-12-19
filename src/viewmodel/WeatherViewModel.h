// WeatherViewModel.h - weather snapshot -> WeatherVM global (texts, next-5-days rows with range bars, the next hours).
//
//   WeatherSnapshot + weather.units --> "27 C" or "81 F", "Offline - updated 14:05", forecast rows (bar 0..1)
//   View refresh() --> backend.command("weather.refresh")
#pragma once
#include "Backend.h"

class MainWindow;

class WeatherViewModel {
public:
    WeatherViewModel(MainWindow &ui, IBackend &backend);

private:
    void render();

    MainWindow &m_ui;
    WeatherSnapshot m_w;
    bool m_hasData = false;
    bool m_imperial = false;
};
