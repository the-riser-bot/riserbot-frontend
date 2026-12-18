// tst_sysinfo.cpp - SysInfo helpers on sample /proc and os-release text.
#include "SysInfo.h"
#include <cstdio>
#include <string>
static int fails = 0;
#define EXPECT_EQ(a, b) do { std::string x = (a), y = (b); if (x != y) { std::printf("FAIL line %d: '%s' != '%s'\n", __LINE__, x.c_str(), y.c_str()); ++fails; } } while (0)
int main()
{
    const std::string os = "PRETTY_NAME=\"Debian GNU/Linux 13 (trixie)\"\nVERSION_ID=\"13\"\nVERSION=\"13 (trixie)\"\nID=debian\n";
    EXPECT_EQ(rb::osReleaseValue(os, "VERSION"), "13 (trixie)");
    EXPECT_EQ(rb::osReleaseValue(os, "ID"), "debian");
    EXPECT_EQ(rb::osReleaseValue(os, "NOPE"), "");
    const std::string pi = "processor\t: 0\nBogoMIPS\t: 38.40\nCPU part\t: 0xd03\n\nprocessor\t: 1\nCPU part\t: 0xd03\n\nprocessor\t: 2\n\nprocessor\t: 3\n";
    EXPECT_EQ(rb::cpuName(pi), "Cortex-A53 x4");
    EXPECT_EQ(rb::cpuName("processor\t: 0\nmodel name\t: Intel i7\n"), "Intel i7");
    EXPECT_EQ(rb::cpuName(""), "-");
    EXPECT_EQ(rb::memoryText("MemTotal:         927392 kB\n"), "905 MB");
    EXPECT_EQ(rb::memoryText("MemTotal:        4046848 kB\n"), "3.9 GB");
    EXPECT_EQ(rb::memoryText(""), "-");
    return fails ? 1 : 0;
}
