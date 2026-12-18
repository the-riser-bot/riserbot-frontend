// WeatherViewModel.h - weather snapshot -> WeatherVM global (texts, next-5-days rows with range bars).
//
//   WeatherSnapshot --> "27°", "Offline · updated 14:05", forecast rows (bar 0..1 of the 5-day range)
//   View refresh() --> backend.command("weather.refresh")
#pragma once
#include "Backend.h"

class MainWindow;

class WeatherViewModel {
public:
    WeatherViewModel(MainWindow &ui, IBackend &backend);
};
