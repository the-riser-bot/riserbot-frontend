// DebugLog.h - ring buffer of log lines for the Debug log screen.
//
//   rb::log(level, text) / rb::logIpc("->", json)  -->  DebugLog (last 500 lines)  --listener-->  DebugLogViewModel
//
// IPC lines go through logIpc(): password, agent.token and pair.* codes are replaced by "***" first.
// No Slint, no Qt. Not thread-safe: call from the UI thread (a reader thread must hand lines over first).
#pragma once
#include "Json.h"

#include <cstdint>
#include <functional>
#include <string>
#include <vector>

namespace rb {

enum class LogLevel { Debug, Info, Warning, Error };

struct LogLine {
    std::int64_t ms = 0;
    LogLevel level = LogLevel::Info;
    bool ipc = false;
    std::string text;
};

class DebugLog {
public:
    static DebugLog &instance();
    void add(LogLevel level, bool ipc, std::string text);
    const std::vector<LogLine> &lines() const { return m_lines; }
    void clear();
    void setListener(std::function<void()> fn) { m_listener = std::move(fn); }

private:
    std::vector<LogLine> m_lines;
    std::function<void()> m_listener;
};

void log(LogLevel level, const std::string &text);
// direction: "->" sent to riserbotd, "<-" received
void logIpc(const char *direction, const Json &message);
// Copy of a message that is safe to show on screen
Json redacted(const Json &message);

}   // namespace rb
