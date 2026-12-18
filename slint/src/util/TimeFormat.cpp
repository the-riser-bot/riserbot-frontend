// TimeFormat.cpp - see TimeFormat.h.
#include "TimeFormat.h"

#include <chrono>
#include <ctime>

namespace rb {

namespace {

std::tm localTm(std::int64_t ms)
{
    const std::time_t t = static_cast<std::time_t>(ms / 1000);
    std::tm tm{};
#ifdef _WIN32
    localtime_s(&tm, &t);
#else
    localtime_r(&t, &tm);
#endif
    return tm;
}

std::string fmt(std::int64_t ms, const char *f)
{
    const std::tm tm = localTm(ms);
    char buf[32];
    std::strftime(buf, sizeof buf, f, &tm);
    return buf;
}

}   // namespace

std::int64_t nowMs()
{
    using namespace std::chrono;
    return duration_cast<milliseconds>(system_clock::now().time_since_epoch()).count();
}

std::string timeText(std::int64_t ms) { return fmt(ms, "%H:%M"); }
std::string weekdayText(std::int64_t ms) { return fmt(ms, "%a"); }
std::string monthDayText(std::int64_t ms)
{
    const std::tm tm = localTm(ms);
    return std::to_string(tm.tm_mon + 1) + "/" + std::to_string(tm.tm_mday);
}

// "Fri, Dec 18" (the Qt UI's English date; the zh_TW form comes with the translations)
std::string dateText(std::int64_t ms)
{
    std::string d = fmt(ms, "%a, %b %d");
    const size_t p = d.size() - 2;
    if (d[p] == '0') d.erase(p, 1);   // no leading zero on the day
    return d;
}
std::string dayKey(std::int64_t ms) { return fmt(ms, "%Y-%m-%d"); }

int daysFromToday(std::int64_t ms, std::int64_t now)
{
    auto dayNumber = [](std::int64_t t) {
        std::tm tm = localTm(t);
        tm.tm_hour = 12; tm.tm_min = tm.tm_sec = 0;   // noon avoids DST edges
        return static_cast<int>(std::mktime(&tm) / 86400);
    };
    return dayNumber(ms) - dayNumber(now);
}

}   // namespace rb
