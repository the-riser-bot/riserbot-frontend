// CalendarViewModel.h - calendar events -> CalendarVM (next events for the card, day-grouped rows for the page).
//
//   events (sorted by start) --refresh every 30 s: drop ended events-->
//     upcoming: first 3 with "Today . 14:05-15:05"   rows: day header rows + event rows
#pragma once
#include "Backend.h"

#include <slint.h>
#include <vector>

class MainWindow;

class CalendarViewModel {
public:
    CalendarViewModel(MainWindow &ui, IBackend &backend);

private:
    void refresh();
    void updateReminder(std::int64_t now);

    MainWindow &m_ui;
    std::vector<CalendarEvent> m_events;
    int m_remindMin = 0;   // calendar.remind; 0 = off
    slint::Timer m_timer;
};
