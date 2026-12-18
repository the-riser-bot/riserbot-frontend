// tst_screenscale.cpp - scale factor for the screen sizes the UI may run on (design size 800x480).
#include "ScreenScale.h"

#include <cstdio>
#include <cstdlib>

#define CHECK(c) do { if (!(c)) { std::printf("FAIL line %d\n", __LINE__); std::exit(1); } } while (0)

int main()
{
    CHECK(rb::scaleFor(800, 480) == 1.0);
    CHECK(rb::scaleFor(0, 0) == 1.0 && rb::scaleFor(-1, 600) == 1.0);
    CHECK(rb::scaleFor(1280, 768) == 1.6);     // 5:3, exactly 1.6x
    CHECK(rb::scaleFor(1024, 600) == 1.25);    // the limit is the height (600/480)
    CHECK(rb::scaleFor(1920, 1080) == 2.25);   // 16:9: the height limits, the width gets extra room
    CHECK(rb::scaleFor(1024, 768) == 1.28);    // 4:3: the width limits (1024/800 = 1.28 < 768/480 = 1.6)
    CHECK(rb::scaleFor(100, 60) == 0.5);       // clamped
    CHECK(rb::scaleFor(9000, 6000) == 4.0);

    int w = 0, h = 0;
    CHECK(rb::parseMode("1280x800", w, h) && w == 1280 && h == 800);
    CHECK(rb::parseMode("1920x1080i", w, h) && w == 1920 && h == 1080);
    CHECK(!rb::parseMode("", w, h) && !rb::parseMode("abc", w, h) && !rb::parseMode("0x0", w, h));
    std::printf("screenscale ok\n");
    return 0;
}
