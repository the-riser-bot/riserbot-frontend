// TodoViewModel.h - desktop todos (todo.list) -> TodoVM (read-only rows for the Todo page).
//
//   todo.list snapshot (order as received, never sorted) --refresh-->
//     priority: unknown -> "normal"   due: dueMs <= now -> overdue; "14:30" if due today, else "12/18"; no dueMs -> ""
//   refresh: on every snapshot, on locale change, and every 30 s (overdue flips as time passes)
#pragma once
#include "Backend.h"

#include <slint.h>

class MainWindow;

class TodoViewModel {
public:
    TodoViewModel(MainWindow &ui, IBackend &backend);

private:
    void refresh();

    MainWindow &m_ui;
    TodoSnapshot m_snapshot;
    slint::Timer m_timer;
};
