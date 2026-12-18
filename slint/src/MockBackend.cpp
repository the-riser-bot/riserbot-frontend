// MockBackend.cpp - see MockBackend.h for the state flow.
#include "MockBackend.h"

using Phase = PomodoroSnapshot::Phase;

void MockBackend::setPomodoroListener(std::function<void(const PomodoroSnapshot &)> fn)
{
    m_listener = std::move(fn);
    publish();
}

void MockBackend::publish()
{
    if (m_listener)
        m_listener(m_s);
}

void MockBackend::enter(Phase p, int seconds)
{
    m_s.phase = p;
    m_s.remainingSec = seconds;
    m_s.totalSec = seconds;
}

void MockBackend::command(const std::string &type)
{
    if (type == "pomodoro.start" && m_s.phase == Phase::Idle)
        enter(Phase::Focus, m_d.focus);
    else if (type == "pomodoro.pause" && m_s.phase == Phase::Focus)
        m_s.phase = Phase::Paused;
    else if (type == "pomodoro.resume" && m_s.phase == Phase::Paused)
        m_s.phase = Phase::Focus;
    else if (type == "pomodoro.stop" && m_s.phase != Phase::Idle) {
        m_s.phase = Phase::Idle;
        m_s.remainingSec = m_s.totalSec = 0;
    } else
        return;
    publish();
}

void MockBackend::tick()
{
    if (m_s.phase == Phase::Idle || m_s.phase == Phase::Paused)
        return;
    if (--m_s.remainingSec > 0) {
        publish();
        return;
    }
    if (m_s.phase == Phase::Focus) {
        ++m_s.todayCount;
        if (m_s.round % 4 == 0)
            enter(Phase::LongBreak, m_d.longBreak);
        else
            enter(Phase::ShortBreak, m_d.shortBreak);
    } else {   // a break ended
        ++m_s.round;
        m_s.phase = Phase::Idle;
        m_s.remainingSec = m_s.totalSec = 0;
    }
    publish();
}
