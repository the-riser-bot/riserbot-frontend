// MockBackend.h - in-process stand-in for riserbotd, runs the Pomodoro state machine.
//
//   command("pomodoro.start") -> Focus --tick x total--> ShortBreak (LongBreak every 4th) --tick--> Idle, round++
//   pause/resume toggle Focus <-> Paused; stop returns to Idle from anywhere
//
// No Slint, no Qt: the owner calls tick() once a second.
#pragma once
#include "Backend.h"

class MockBackend : public IBackend {
public:
    struct Durations { int focus = 25 * 60; int shortBreak = 5 * 60; int longBreak = 15 * 60; };

    MockBackend() = default;
    explicit MockBackend(Durations d) : m_d(d) {}

    void command(const std::string &type) override;
    void setPomodoroListener(std::function<void(const PomodoroSnapshot &)> fn) override;
    void tick();   // one second passed

private:
    void publish();
    void enter(PomodoroSnapshot::Phase p, int seconds);

    Durations m_d;
    PomodoroSnapshot m_s;
    std::function<void(const PomodoroSnapshot &)> m_listener;
};
