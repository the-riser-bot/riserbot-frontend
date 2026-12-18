// SettingsViewModel.h - backend settings <-> SettingsVM global, and the theme (Palette) that follows them.
//
//   SettingsMap (from backend) --> SettingsVM properties (one per key)
//                              --> Palette.dark / Palette.accent  ("auto" = dark during the night hours)
//   View set-bool / set-choice --> optimistic update --> backend.command("settings.set", {key, value})
#pragma once
#include "Backend.h"

#include <slint.h>

class MainWindow;

class SettingsViewModel {
public:
    SettingsViewModel(MainWindow &ui, IBackend &backend);

    // Other ViewModels read the current settings through this (units, ...)
    const SettingsMap &values() const { return m_s; }

private:
    void apply();
    void applyTheme();

    MainWindow &m_ui;
    IBackend &m_backend;
    SettingsMap m_s;
    slint::Timer m_timer;   // re-checks the night hours once a minute
};
