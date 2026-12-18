// SysInfo.cpp - see SysInfo.h.
//
//   readSysInfo --+-- /etc/os-release --> osReleaseValue (VERSION, PRETTY_NAME)
//                 +-- /proc/device-tree/model (NUL terminated) --> board
//                 +-- /proc/cpuinfo --> cpuName     +-- /proc/meminfo --> memoryText
//                 +-- gethostname --> host
#include "SysInfo.h"

#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <sstream>

#ifdef _WIN32
#  include <winsock2.h>
#else
#  include <unistd.h>
#endif

namespace rb {
namespace {

std::string slurp(const char *path)
{
    std::ifstream f(path, std::ios::binary);
    std::stringstream ss;
    ss << f.rdbuf();
    return ss.str();
}

std::string trim(std::string s)
{
    const char *ws = " \t\r\n";
    s.erase(0, s.find_first_not_of(ws) == std::string::npos ? s.size() : s.find_first_not_of(ws));
    s.erase(s.find_last_not_of(ws) == std::string::npos ? 0 : s.find_last_not_of(ws) + 1);
    return s;
}

// "key<spaces>: value" in /proc style text; the first line that starts with key
std::string procValue(const std::string &text, const std::string &key)
{
    std::istringstream in(text);
    std::string line;
    while (std::getline(in, line)) {
        if (line.compare(0, key.size(), key) != 0) continue;
        const auto colon = line.find(':');
        if (colon != std::string::npos && trim(line.substr(key.size(), colon - key.size())).empty()) return trim(line.substr(colon + 1));
    }
    return {};
}

const char *armPart(const std::string &part)
{
    static const struct { const char *id, *name; } kParts[] = {
        {"0xd03", "Cortex-A53"}, {"0xd04", "Cortex-A35"}, {"0xd05", "Cortex-A55"}, {"0xd07", "Cortex-A57"},
        {"0xd08", "Cortex-A72"}, {"0xd09", "Cortex-A73"}, {"0xd0a", "Cortex-A75"}, {"0xd0b", "Cortex-A76"},
        {"0xd0d", "Cortex-A77"}, {"0xd41", "Cortex-A78"}, {"0xd4b", "Cortex-A78C"}, {"0xc07", "Cortex-A7"},
        {"0xc0f", "Cortex-A15"},
    };
    for (const auto &p : kParts) if (part == p.id) return p.name;
    return nullptr;
}

}   // namespace

std::string osReleaseValue(const std::string &text, const std::string &key)
{
    std::istringstream in(text);
    std::string line;
    const std::string prefix = key + "=";
    while (std::getline(in, line)) {
        if (line.compare(0, prefix.size(), prefix) != 0) continue;
        std::string v = trim(line.substr(prefix.size()));
        if (v.size() >= 2 && (v.front() == '"' || v.front() == '\'') && v.back() == v.front()) v = v.substr(1, v.size() - 2);
        return v;
    }
    return {};
}

std::string cpuName(const std::string &cpuinfo)
{
    int cores = 0;
    std::istringstream in(cpuinfo);
    std::string line;
    while (std::getline(in, line)) if (line.compare(0, 9, "processor") == 0) ++cores;
    std::string name = procValue(cpuinfo, "model name");
    if (name.empty()) {
        const std::string part = procValue(cpuinfo, "CPU part");
        if (const char *n = armPart(part)) name = n;
        else name = procValue(cpuinfo, "Hardware");   // e.g. "BCM2835" on 32-bit Pi OS
    }
    if (name.empty()) return "-";
    return cores > 1 ? name + " x" + std::to_string(cores) : name;
}

std::string memoryText(const std::string &meminfo)
{
    const std::string v = procValue(meminfo, "MemTotal");   // "927392 kB"
    const long kb = std::atol(v.c_str());
    if (kb <= 0) return "-";
    char b[32];
    if (kb >= 1024 * 1024) std::snprintf(b, sizeof b, "%.1f GB", kb / 1024.0 / 1024.0);
    else std::snprintf(b, sizeof b, "%ld MB", kb / 1024);
    return b;
}

SysInfo readSysInfo()
{
    SysInfo s;
    const std::string os = slurp("/etc/os-release");
    s.osVersion = osReleaseValue(os, "VERSION");
    s.osName = osReleaseValue(os, "PRETTY_NAME");
    std::string board = slurp("/proc/device-tree/model");
    board = board.substr(0, board.find('\0'));
    s.board = trim(board);
    s.cpu = cpuName(slurp("/proc/cpuinfo"));
    s.memory = memoryText(slurp("/proc/meminfo"));
    char h[256] = {0};
    if (gethostname(h, sizeof h - 1) == 0) s.host = h;
#ifdef _WIN32
    if (s.osName.empty()) s.osName = "Windows";
    if (s.host.empty()) { const char *c = std::getenv("COMPUTERNAME"); s.host = c ? c : ""; }
#endif
    for (std::string *p : {&s.osVersion, &s.osName, &s.board, &s.cpu, &s.memory, &s.host})
        if (p->empty()) *p = "-";
    return s;
}

}   // namespace rb
