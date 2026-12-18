// DebugLog.cpp - see DebugLog.h.
#include "DebugLog.h"
#include "TimeFormat.h"

namespace rb {

namespace {
constexpr size_t kMaxLines = 500;
}

DebugLog &DebugLog::instance()
{
    static DebugLog d;
    return d;
}

void DebugLog::add(LogLevel level, bool ipc, std::string text)
{
    if (m_lines.size() >= kMaxLines)
        m_lines.erase(m_lines.begin(), m_lines.begin() + 50);
    m_lines.push_back({nowMs(), level, ipc, std::move(text)});
    if (m_listener)
        m_listener();
}

void DebugLog::clear()
{
    m_lines.clear();
    if (m_listener)
        m_listener();
}

void log(LogLevel level, const std::string &text) { DebugLog::instance().add(level, false, text); }

Json redacted(const Json &m)
{
    if (!m.isObject())
        return m;
    const bool pairing = m["type"].str().rfind("pair.", 0) == 0;
    Json out = Json::object();
    for (const auto &kv : m.members()) {
        const std::string &k = kv.first;
        if (k == "password" || k == "agent.token" || (pairing && k == "code"))
            out.set(k, "***");
        else if (kv.second.isObject())
            out.set(k, redacted(kv.second));
        else
            out.set(k, kv.second);
    }
    return out;
}

void logIpc(const char *direction, const Json &message)
{
    DebugLog::instance().add(LogLevel::Info, true, std::string(direction) + " " + redacted(message).dump());
}

}   // namespace rb
