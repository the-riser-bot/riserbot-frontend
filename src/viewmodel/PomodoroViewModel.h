// PomodoroViewModel.h - binds the Pomodoro backend state to the PomodoroVM global in viewmodels.slint.
//
//   backend snapshot --> format text / progress --> PomodoroVM properties (View redraws)
//   View callback (start, pause, ...) --> backend.command("pomodoro.xxx")
#pragma once
#include "Backend.h"

class MainWindow;

class PomodoroViewModel {
public:
    PomodoroViewModel(MainWindow &ui, IBackend &backend);

private:
    void render();

    MainWindow &m_ui;
    PomodoroSnapshot m_s;
    int m_focusMin = 25, m_rounds = 4;
};
