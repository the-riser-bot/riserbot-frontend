// SysInfo.h - facts about the machine for the About page. Linux reads /proc, /etc/os-release and the device tree;
// every value is "-" when it cannot be found (and on Windows PC mock builds some are generic).
#pragma once
#include <string>

namespace rb {
struct SysInfo {
    std::string osVersion;   // /etc/os-release VERSION, e.g. "13 (trixie)"
    std::string osName;      // /etc/os-release PRETTY_NAME, e.g. "Debian GNU/Linux 13 (trixie)"
    std::string board;       // /proc/device-tree/model, e.g. "Raspberry Pi 3 Model B Plus Rev 1.3"
    std::string cpu;         // e.g. "Cortex-A53 x4"
    std::string memory;      // total RAM, e.g. "906 MB"
    std::string host;        // host name
};
SysInfo readSysInfo();

// Pure helpers (unit-testable)
std::string osReleaseValue(const std::string &text, const std::string &key);   // KEY="value" or KEY=value; "" when absent
std::string cpuName(const std::string &cpuinfo);                                // "model name", else ARM "CPU part" name, x core count
std::string memoryText(const std::string &meminfo);                             // MemTotal line -> "906 MB" / "1.9 GB"
}
