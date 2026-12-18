// ScreenScale.h - scale the whole UI to the screen (the UI is designed for 800x480 logical pixels).
//
//   DRM connector mode (e.g. 1280x800) --> scaleFor() = min(w / 800, h / 480) --> SLINT_SCALE_FACTOR
//   Slint then draws every px (fonts, icons, spacing) larger; the window's logical size stays >= 800x480,
//   and the flexible layouts take up the extra length when the aspect ratio is not 5:3.
#pragma once
#include <string>

namespace rb {
// Design size of the UI.
constexpr int kDesignWidth = 800;
constexpr int kDesignHeight = 480;

// The scale factor for a screen of w x h physical pixels; 1.0 when the screen is unknown, near the design size,
// or the result would be silly (clamped to 0.5 .. 4). Rounded to 2 decimals.
double scaleFor(int w, int h);

// Parses the first line of a DRM "modes" file ("1280x800"); false when it is not "<w>x<h>".
bool parseMode(const std::string &line, int &w, int &h);

// Linux KMS only (SLINT_BACKEND=linuxkms): finds the connected DRM output, and when SLINT_SCALE_FACTOR is not set yet,
// sets it from the output's preferred mode. Call before the window is created. Returns the factor set, or 0 if nothing was set.
double applyScreenScale();
}
