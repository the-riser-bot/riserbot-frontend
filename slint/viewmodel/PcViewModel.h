// PcViewModel.h - PC status, levels and macros <-> PcVM global.
//
//   PcSnapshot --> texts ("12.3 GB", "62 C"), percents --> PcVM properties
//   View set-volume / set-mic / toggle-mic-mute / set-brightness / run-macro
//     --> optimistic update of the snapshot (the slider does not jump back) --> backend.command("pc.xxx")
#pragma once
#include "Backend.h"

class MainWindow;

class PcViewModel {
public:
    PcViewModel(MainWindow &ui, IBackend &backend);

private:
    void apply();
    void setVolume(int v);
    void setMic(int v);

    MainWindow &m_ui;
    IBackend &m_backend;
    PcSnapshot m_s;
    int m_lastVolume = 30;   // restored when unmuting from 0
    int m_lastMic = 30;
};
