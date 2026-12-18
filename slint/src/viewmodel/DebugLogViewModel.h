// DebugLogViewModel.h - DebugLog lines -> DebugLogVM, with the All / IPC / Other filter.
//
//   rb::DebugLog --listener--> filter --> DebugLogVM.lines ("14:05:09  -> {...}")     View set-filter / clear
#pragma once
#include <string>

class MainWindow;

class DebugLogViewModel {
public:
    explicit DebugLogViewModel(MainWindow &ui);

private:
    void refresh();

    MainWindow &m_ui;
    std::string m_filter = "all";
};
