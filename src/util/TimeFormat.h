// TimeFormat.h - local-time text helpers for the ViewModels (English names for now; translation comes last).
//
//   ms since epoch --localtime--> "14:05" / "Fri" / "12/18" / "2026-12-18", whole days from today
#pragma once
#include <cstdint>
#include <string>

namespace rb {

std::int64_t nowMs();
std::string timeText(std::int64_t ms);      // 14:05
std::string weekdayText(std::int64_t ms);   // Fri
std::string monthDayText(std::int64_t ms);  // 12/9
std::string dateText(std::int64_t ms);      // 12/18
std::string dayKey(std::int64_t ms);        // 2026-12-18
int daysFromToday(std::int64_t ms, std::int64_t nowMs);

}   // namespace rb
