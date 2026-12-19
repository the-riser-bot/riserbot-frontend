// TimeFormat.cpp - see TimeFormat.h.
#include "TimeFormat.h"
#include "I18n.h"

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
std::string weekdayText(std::int64_t ms)
{
    if (rb::locale() == "zh_TW") {
        static const char *const kDays[] = {"\u9031\u65e5", "\u9031\u4e00", "\u9031\u4e8c", "\u9031\u4e09", "\u9031\u56db", "\u9031\u4e94", "\u9031\u516d"};
        return kDays[localTm(ms).tm_wday];
    }
    if (rb::locale() == "zh_CN") {   // mainland usage: \u5468 (not \u9031)
        static const char *const kDays[] = {"\u5468\u65e5", "\u5468\u4e00", "\u5468\u4e8c", "\u5468\u4e09", "\u5468\u56db", "\u5468\u4e94", "\u5468\u516d"};
        return kDays[localTm(ms).tm_wday];
    }
    return fmt(ms, "%a");
}
std::string monthDayText(std::int64_t ms)
{
    const std::tm tm = localTm(ms);
    return std::to_string(tm.tm_mon + 1) + "/" + std::to_string(tm.tm_mday);
}

// en: "Fri, Dec 18"   zh_TW: "12\u670818\u65e5 \u9031\u4e94" (what the Qt UI shows)
std::string dateText(std::int64_t ms)
{
    const std::tm tm = localTm(ms);
    if (rb::locale() != "en")
        return std::to_string(tm.tm_mon + 1) + "\u6708" + std::to_string(tm.tm_mday) + "\u65e5 " + weekdayText(ms);
    return weekdayText(ms) + ", " + fmt(ms, "%b") + " " + std::to_string(tm.tm_mday);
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
