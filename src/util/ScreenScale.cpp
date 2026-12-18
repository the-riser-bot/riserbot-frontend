// ScreenScale.cpp - see ScreenScale.h. The DRM connectors are read from /sys/class/drm/card*-*/{status,modes}.
#include "ScreenScale.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>

#ifndef _WIN32
#  include <dirent.h>
#endif

namespace rb {

double scaleFor(int w, int h)
{
    if (w <= 0 || h <= 0) return 1.0;
    double s = std::min(double(w) / kDesignWidth, double(h) / kDesignHeight);
    s = std::clamp(std::round(s * 100.0) / 100.0, 0.5, 4.0);
    return std::fabs(s - 1.0) < 0.02 ? 1.0 : s;
}

bool parseMode(const std::string &line, int &w, int &h)
{
    char tail = 0;
    // "1280x800" and also "1920x1080i": the first two numbers are what matters
    return std::sscanf(line.c_str(), "%dx%d%c", &w, &h, &tail) >= 2 && w > 0 && h > 0;
}

#ifndef _WIN32
static std::string readFirstLine(const std::string &path)
{
    std::string line;
    if (std::FILE *f = std::fopen(path.c_str(), "r")) {
        char b[128];
        if (std::fgets(b, sizeof b, f)) line = b;
        std::fclose(f);
    }
    while (!line.empty() && (line.back() == '\n' || line.back() == '\r')) line.pop_back();
    return line;
}
#endif

double applyScreenScale()
{
#ifdef _WIN32
    return 0;
#else
    if (std::getenv("SLINT_SCALE_FACTOR")) return 0;   // set by hand: respect it
    const char *be = std::getenv("SLINT_BACKEND");
    if (!be || std::strncmp(be, "linuxkms", 8) != 0) return 0;   // desktop windows: the window system decides
    DIR *d = opendir("/sys/class/drm");
    if (!d) return 0;
    int w = 0, h = 0;
    while (dirent *e = readdir(d)) {
        if (std::strncmp(e->d_name, "card", 4) != 0 || !std::strchr(e->d_name, '-')) continue;   // card0-DSI-1, card1-HDMI-A-1, ...
        const std::string base = std::string("/sys/class/drm/") + e->d_name;
        int cw = 0, ch = 0;
        // the first mode listed is the preferred one, which is what the KMS backend sets
        if (readFirstLine(base + "/status") == "connected" && parseMode(readFirstLine(base + "/modes"), cw, ch)) {
            w = cw;
            h = ch;
            break;
        }
    }
    closedir(d);
    const double s = scaleFor(w, h);
    if (s == 1.0) return 0;
    char v[16];
    std::snprintf(v, sizeof v, "%.2f", s);
    setenv("SLINT_SCALE_FACTOR", v, 0);
    return s;
#endif
}

}   // namespace rb
