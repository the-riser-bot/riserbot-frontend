// IdleWatcher.h - how long since the last touch / key / mouse movement.
//
// Slint has no element that watches input without consuming it, so the idle time comes from the kernel's input
// devices instead: every /dev/input/event* is opened read-only and non-blocking, and anything that arrives on it
// counts as activity (the bytes themselves are thrown away). Linux only; elsewhere it simply has no devices.
#pragma once
#include <cstdint>
#include <string>
#include <vector>

namespace rb {

class IdleWatcher {
public:
    IdleWatcher() = default;
    ~IdleWatcher();
    IdleWatcher(const IdleWatcher &) = delete;
    IdleWatcher &operator=(const IdleWatcher &) = delete;

    // Opens every `dir`/event* it can read and has not opened yet (call it again now and then: devices come and go).
    // Returns how many were added.
    int scan(const std::string &dir = "/dev/input");
    void addFd(int fd);   // takes ownership of a readable, non-blocking descriptor (tests use pipes)
    size_t deviceCount() const { return m_fds.size(); }

    // Reads whatever is pending. Any data = activity at `nowMs`. A device that vanished (EOF / error) is dropped.
    bool poll(std::int64_t nowMs);
    void touch(std::int64_t nowMs) { m_lastMs = nowMs; }   // activity the devices do not show (e.g. an unlock)
    std::int64_t idleMs(std::int64_t nowMs) const { return nowMs - m_lastMs; }

private:
    std::vector<int> m_fds;
    std::vector<std::string> m_paths;   // what scan() opened, so it is not opened twice
    std::int64_t m_lastMs = 0;
};

}   // namespace rb
