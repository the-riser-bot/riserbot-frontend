// ClockViewModel.h - feeds the local time and date to the ClockVM global once a second.
//
//   slint::Timer (1 s) --> format with strftime --> ClockVM.time / ClockVM.date
#pragma once
#include <slint.h>

class MainWindow;

class ClockViewModel {
public:
    explicit ClockViewModel(MainWindow &ui);

private:
    void update();

    MainWindow &m_ui;
    slint::Timer m_timer;
};
