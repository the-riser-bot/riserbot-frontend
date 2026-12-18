// Backend.h - what the ViewModels know about the backend (the Model side of MVVM).
//
//   View (.slint) --callback--> ViewModel --command()--> IBackend
//   View (.slint) <--property-- ViewModel <--listener-- IBackend
//
// MockBackend implements it for the PC; the socket client (riserbotd, NDJSON) will implement it on the Pi.
#pragma once
#include <functional>
#include <string>

struct PomodoroSnapshot {
    enum class Phase { Idle, Focus, Paused, ShortBreak, LongBreak };
    Phase phase = Phase::Idle;
    int remainingSec = 0;
    int totalSec = 0;
    int round = 1;
    int todayCount = 0;
};

class IBackend {
public:
    virtual ~IBackend() = default;
    // UI -> backend. `type` is the protocol command name, e.g. "pomodoro.start".
    virtual void command(const std::string &type) = 0;
    // Backend -> UI. Called on every change and once right after it is set.
    virtual void setPomodoroListener(std::function<void(const PomodoroSnapshot &)> fn) = 0;
};
