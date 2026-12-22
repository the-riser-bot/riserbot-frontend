// MockBackend.cpp - see MockBackend.h for the state flow and the demo data.
#include "MockBackend.h"
#include "TimeFormat.h"
#include "DebugLog.h"

#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <sstream>

using Phase = PomodoroSnapshot::Phase;

namespace {

// Demo cover for the now-playing card: a 96 x 96 JPEG (generated, no third-party artwork)
const unsigned char kDemoCover[] = {
    0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46, 0x00, 0x01, 0x01, 0x00, 0x00, 0x01,
    0x00, 0x01, 0x00, 0x00, 0xFF, 0xDB, 0x00, 0x43, 0x00, 0x0D, 0x09, 0x0A, 0x0B, 0x0A, 0x08, 0x0D,
    0x0B, 0x0A, 0x0B, 0x0E, 0x0E, 0x0D, 0x0F, 0x13, 0x20, 0x15, 0x13, 0x12, 0x12, 0x13, 0x27, 0x1C,
    0x1E, 0x17, 0x20, 0x2E, 0x29, 0x31, 0x30, 0x2E, 0x29, 0x2D, 0x2C, 0x33, 0x3A, 0x4A, 0x3E, 0x33,
    0x36, 0x46, 0x37, 0x2C, 0x2D, 0x40, 0x57, 0x41, 0x46, 0x4C, 0x4E, 0x52, 0x53, 0x52, 0x32, 0x3E,
    0x5A, 0x61, 0x5A, 0x50, 0x60, 0x4A, 0x51, 0x52, 0x4F, 0xFF, 0xDB, 0x00, 0x43, 0x01, 0x0E, 0x0E,
    0x0E, 0x13, 0x11, 0x13, 0x26, 0x15, 0x15, 0x26, 0x4F, 0x35, 0x2D, 0x35, 0x4F, 0x4F, 0x4F, 0x4F,
    0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F,
    0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F,
    0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0x4F, 0xFF, 0xC0,
    0x00, 0x11, 0x08, 0x00, 0x60, 0x00, 0x60, 0x03, 0x01, 0x22, 0x00, 0x02, 0x11, 0x01, 0x03, 0x11,
    0x01, 0xFF, 0xC4, 0x00, 0x1B, 0x00, 0x01, 0x00, 0x03, 0x00, 0x03, 0x01, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x04, 0x05, 0x06, 0x01, 0x02, 0x07, 0x03, 0xFF, 0xC4,
    0x00, 0x34, 0x10, 0x00, 0x02, 0x01, 0x03, 0x02, 0x02, 0x05, 0x0B, 0x04, 0x03, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x01, 0x02, 0x00, 0x03, 0x04, 0x11, 0x05, 0x21, 0x12, 0x31, 0x41, 0x61, 0x81,
    0x91, 0xC1, 0x06, 0x13, 0x14, 0x22, 0x32, 0x51, 0x52, 0x71, 0xA1, 0xE1, 0xF0, 0x24, 0x42, 0xB1,
    0xF1, 0x33, 0xA2, 0xD1, 0xFF, 0xC4, 0x00, 0x19, 0x01, 0x00, 0x03, 0x01, 0x01, 0x01, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x02, 0x03, 0x04, 0x01, 0x05, 0x00, 0xFF,
    0xC4, 0x00, 0x1D, 0x11, 0x01, 0x01, 0x01, 0x00, 0x03, 0x00, 0x03, 0x01, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x01, 0x00, 0x02, 0x03, 0x04, 0x11, 0x12, 0x21, 0x31, 0x13, 0xFF, 0xDA,
    0x00, 0x0C, 0x03, 0x01, 0x00, 0x02, 0x11, 0x03, 0x11, 0x00, 0x3F, 0x00, 0xAB, 0x88, 0x89, 0xD6,
    0x5A, 0x50, 0x91, 0x11, 0x05, 0x66, 0x84, 0x88, 0x88, 0x0B, 0x34, 0x24, 0x44, 0x41, 0x59, 0xA1,
    0x22, 0x22, 0x0A, 0xCD, 0x09, 0x11, 0x10, 0x56, 0x68, 0x48, 0x88, 0x94, 0xAD, 0xCB, 0x09, 0x38,
    0x24, 0x2A, 0x96, 0x62, 0x00, 0x1B, 0x92, 0x7A, 0x20, 0x90, 0xAA, 0x59, 0x88, 0x00, 0x6E, 0x49,
    0xE8, 0x94, 0x3A, 0x8E, 0xA0, 0x6E, 0x58, 0xD3, 0xA4, 0x48, 0xA2, 0x3F, 0xDB, 0xED, 0x15, 0xBD,
    0x99, 0x26, 0x87, 0x94, 0xDB, 0x9D, 0x5E, 0x95, 0x32, 0xC9, 0x45, 0x4D, 0x46, 0x1B, 0x71, 0x7E,
    0xDF, 0xBC, 0x82, 0xFA, 0xAD, 0xDB, 0x36, 0x55, 0xD5, 0x3A, 0x95, 0x47, 0x8C, 0x83, 0x12, 0x67,
    0x93, 0x4D, 0xEF, 0x69, 0xA9, 0xAA, 0xDE, 0x2B, 0x02, 0x6A, 0x06, 0x1E, 0xE2, 0xA3, 0x07, 0xBA,
    0x4C, 0xB7, 0xD6, 0x50, 0x80, 0x2E, 0x10, 0xA9, 0xCF, 0xB4, 0xBB, 0x8E, 0xEF, 0xEE, 0x53, 0x44,
    0xC3, 0x7A, 0x2D, 0x34, 0x96, 0xB5, 0x1D, 0x5D, 0x43, 0x23, 0x06, 0x53, 0xC8, 0x83, 0x91, 0x39,
    0x99, 0xCB, 0x0B, 0xD7, 0xB4, 0xA9, 0x83, 0x96, 0xA4, 0xDE, 0xD2, 0xF8, 0x8E, 0xB9, 0xA1, 0xA7,
    0x51, 0x2A, 0xD3, 0x57, 0xA6, 0xC1, 0x95, 0x86, 0x41, 0x11, 0x86, 0xBD, 0xAB, 0xE2, 0xD1, 0xAB,
    0xB4, 0x44, 0x4F, 0x2D, 0x48, 0x48, 0x88, 0x94, 0x2D, 0xCA, 0x0A, 0xB7, 0x5A, 0xB8, 0xF3, 0x74,
    0x16, 0x8A, 0x31, 0x0C, 0xFC, 0xF1, 0xF0, 0xFE, 0x78, 0xCA, 0x39, 0x3B, 0x58, 0x72, 0xD7, 0xEC,
    0xA7, 0x1E, 0xA0, 0x00, 0x77, 0x67, 0xC6, 0x41, 0x92, 0x72, 0x3E, 0xEA, 0xF3, 0x24, 0xBB, 0x2D,
    0x32, 0xF6, 0xFF, 0x00, 0x3E, 0x89, 0x6E, 0xF5, 0x00, 0xE6, 0xDB, 0x05, 0xF9, 0x64, 0xED, 0x9D,
    0xF9, 0x46, 0x95, 0x67, 0xE9, 0xFA, 0x95, 0x0B, 0x5E, 0x2E, 0x11, 0x51, 0xBD, 0x63, 0x9C, 0x6C,
    0x06, 0x4E, 0x3A, 0xF0, 0x0C, 0xF4, 0x5F, 0xD2, 0xE9, 0x96, 0x3F, 0xB2, 0x85, 0xB5, 0x15, 0xEC,
    0x03, 0xC4, 0xFD, 0x49, 0x90, 0xF6, 0x7B, 0x3F, 0xCB, 0xCC, 0xE4, 0xF5, 0x67, 0xF0, 0x70, 0x7F,
    0x4F, 0x55, 0xFA, 0xBC, 0xF6, 0xF3, 0x48, 0xD4, 0x2C, 0x69, 0x8A, 0x97, 0x36, 0xAE, 0x89, 0xF1,
    0x02, 0x18, 0x0F, 0x99, 0x19, 0xC7, 0x3E, 0x99, 0x06, 0x7A, 0x85, 0xB5, 0xCD, 0xAE, 0xA3, 0x6A,
    0x6A, 0x50, 0x74, 0xAD, 0x45, 0xB2, 0xAC, 0x08, 0xEF, 0x04, 0x1F, 0x19, 0x82, 0xF2, 0x87, 0x4E,
    0x4D, 0x37, 0x54, 0x6A, 0x54, 0xBF, 0xC4, 0xEA, 0x2A, 0x20, 0xCE, 0x48, 0x07, 0x6C, 0x77, 0x83,
    0xD9, 0x89, 0x9D, 0x7E, 0xCB, 0xC8, 0xB8, 0xD9, 0xE3, 0x6F, 0x37, 0x01, 0x83, 0xE5, 0x97, 0xD2,
    0xAC, 0x96, 0xDA, 0x25, 0xC7, 0xAC, 0xF6, 0xEE, 0xC7, 0x1C, 0xD0, 0x1F, 0xAF, 0xE7, 0xCE, 0x54,
    0xC9, 0x16, 0x0E, 0x69, 0xDF, 0x51, 0x61, 0x8C, 0x96, 0x03, 0x7E, 0xBD, 0xBC, 0x65, 0xA3, 0xE3,
    0x2B, 0x8B, 0x5F, 0x1D, 0x8D, 0xA6, 0x88, 0x88, 0x6B, 0x75, 0xC2, 0x44, 0x44, 0xA1, 0x6E, 0x50,
    0x59, 0xED, 0x5D, 0x59, 0x75, 0x07, 0x24, 0x6C, 0xC0, 0x11, 0xD6, 0x31, 0x8F, 0x09, 0x0A, 0x5C,
    0xEB, 0x94, 0x33, 0x4D, 0x2E, 0x00, 0x39, 0x53, 0xC2, 0xDB, 0x74, 0x74, 0x7E, 0x75, 0xCA, 0x69,
    0x2E, 0xCF, 0x35, 0x2F, 0x47, 0x8D, 0x3B, 0x45, 0xBB, 0x4B, 0x1D, 0x5A, 0xDE, 0xE6, 0xA8, 0xF5,
    0x15, 0xB0, 0xDD, 0x40, 0x82, 0x09, 0xEC, 0xCE, 0x67, 0xA1, 0x5D, 0x5B, 0xD0, 0xD4, 0x6C, 0x5A,
    0x8D, 0x43, 0xC7, 0x46, 0xB2, 0x83, 0xC4, 0x8D, 0xDA, 0x08, 0x3D, 0xC6, 0x79, 0x7C, 0xB3, 0xD3,
    0x75, 0xEB, 0xFD, 0x36, 0x9F, 0x9A, 0xA2, 0xC8, 0xF4, 0xB7, 0xC5, 0x3A, 0x83, 0x20, 0x13, 0xEE,
    0xE9, 0xF0, 0xDC, 0xC8, 0x7B, 0x3D, 0x77, 0x91, 0x37, 0x87, 0xEC, 0x9F, 0xC1, 0xCC, 0x60, 0x73,
    0xAF, 0xC6, 0xDD, 0x69, 0xBA, 0x75, 0x0D, 0x32, 0xD7, 0xD1, 0xED, 0xB8, 0xCA, 0x96, 0x2C, 0x4B,
    0x9C, 0x92, 0x4F, 0xF4, 0x26, 0x2B, 0xCA, 0x8B, 0xEA, 0x57, 0xDA, 0xB9, 0x6A, 0x04, 0x35, 0x3A,
    0x48, 0x29, 0x87, 0x07, 0x21, 0xB0, 0x49, 0x27, 0xBC, 0xE3, 0xB2, 0x2F, 0xFC, 0xA4, 0xD4, 0x6F,
    0xA8, 0x1A, 0x2C, 0xD4, 0xE9, 0x53, 0x60, 0x43, 0x8A, 0x4A, 0x47, 0x10, 0xF7, 0x12, 0x49, 0xFA,
    0x7B, 0xE5, 0x3C, 0xCE, 0xBF, 0x5F, 0x58, 0xD3, 0xBD, 0xBF, 0x76, 0xF3, 0x73, 0x67, 0x59, 0xF8,
    0x63, 0xF2, 0x4F, 0xBD, 0x8A, 0xB3, 0xDF, 0x51, 0x0A, 0x32, 0x78, 0xC1, 0xEC, 0x1B, 0x99, 0xF0,
    0x96, 0x9A, 0x25, 0x0E, 0x2A, 0xCF, 0x5D, 0x81, 0xC2, 0x6C, 0xBB, 0x74, 0x9F, 0xB7, 0xF3, 0x2D,
    0x25, 0x70, 0xE7, 0xE5, 0xB0, 0xAE, 0xA2, 0x22, 0x6A, 0xDD, 0xB0, 0x91, 0x11, 0x29, 0x5B, 0x94,
    0x17, 0x0E, 0xAA, 0xE8, 0xC8, 0xC3, 0x2A, 0xC3, 0x04, 0x75, 0x4C, 0xED, 0xFD, 0x93, 0xDA, 0x54,
    0xC8, 0xCB, 0x52, 0x6F, 0x65, 0xBC, 0x0F, 0x5C, 0xD1, 0xCE, 0xB5, 0x29, 0xA5, 0x5A, 0x66, 0x9D,
    0x45, 0x0C, 0xAC, 0x30, 0x41, 0x8B, 0xD1, 0xEC, 0x5A, 0xE2, 0xF9, 0x16, 0x4E, 0x25, 0xB5, 0xCE,
    0x8E, 0x72, 0xCD, 0x6C, 0xE3, 0x1C, 0xC2, 0x37, 0xFD, 0x90, 0x5E, 0xC6, 0xEA, 0x9B, 0x61, 0xA8,
    0x39, 0x3C, 0xFD, 0x51, 0xC5, 0xFC, 0x45, 0x22, 0x53, 0x6B, 0x8B, 0x79, 0xFD, 0x28, 0xF1, 0x3E,
    0xE9, 0x65, 0x74, 0xEC, 0x14, 0x5B, 0xD4, 0xC9, 0xF7, 0xAE, 0x07, 0x79, 0x93, 0x6D, 0xF4, 0x7A,
    0x8C, 0x03, 0x57, 0x71, 0x4C, 0x7C, 0x23, 0x73, 0xF9, 0xDF, 0x33, 0xCB, 0x73, 0xC3, 0xBD, 0x7E,
    0x14, 0x2B, 0x4B, 0x5A, 0x97, 0x75, 0x78, 0x13, 0x60, 0x3D, 0xA6, 0xE8, 0x02, 0x69, 0x28, 0x51,
    0x4A, 0x14, 0x56, 0x95, 0x3C, 0xF0, 0xAF, 0x2C, 0xC5, 0x1A, 0x34, 0xE8, 0x53, 0xE0, 0xA4, 0x81,
    0x57, 0x9E, 0x27, 0x79, 0xB7, 0x53, 0xAF, 0xD7, 0x38, 0xCF, 0x5F, 0xD9, 0x11, 0x10, 0x56, 0xB0,
    0x24, 0x44, 0x4A, 0x56, 0xE5, 0x04, 0x88, 0x88, 0x2B, 0x38, 0x24, 0x44, 0x41, 0x59, 0xA1, 0x22,
    0x22, 0x02, 0xCD, 0x09, 0x11, 0x10, 0x56, 0x68, 0x48, 0x88, 0x82, 0xB3, 0x42, 0xFF, 0xD9,
};

SettingsMap defaultSettings()
{
    using V = SettingValue;
    return {
        {"weather.units", V::ofString("metric")},
        {"weather.interval", V::ofInt(15)},
        {"weather.city", V::ofString("Taipei")},
        {"weather.lat", V::ofDouble(25.033)},
        {"weather.lon", V::ofDouble(121.565)},
        {"agent.tokenSet", V::ofBool(false)},
        {"calendar.google", V::ofBool(true)},
        {"calendar.outlook", V::ofBool(false)},
        {"calendar.caldav", V::ofBool(false)},
        {"calendar.remind", V::ofInt(10)},
        {"pomodoro.focus", V::ofInt(25)},
        {"pomodoro.short", V::ofInt(5)},
        {"pomodoro.long", V::ofInt(15)},
        {"pomodoro.rounds", V::ofInt(4)},
        {"pomodoro.autoNext", V::ofBool(true)},
        {"pc.confirmPower", V::ofBool(true)},
        {"appearance.mode", V::ofString("dark")},
        {"appearance.accent", V::ofString("blue")},
        {"appearance.clockFont", V::ofString("system")},
        {"home.panel", V::ofString("calendar")},
        {"system.brightness", V::ofInt(80)},
        {"system.nightDim", V::ofBool(true)},
        {"system.nightFrom", V::ofInt(22)},
        {"system.nightTo", V::ofInt(7)},
        {"system.lockAfter", V::ofInt(60)},
        {"system.timezone", V::ofString("Asia/Taipei")},
        {"locale", V::ofString("en")},
        {"system.backend", V::ofString("mock")},
    };
}

}   // namespace

MockBackend::MockBackend() : m_settings(defaultSettings())
{
    applySettings();
}

MockBackend::MockBackend(Durations d) : m_d(d), m_fixedDurations(true), m_settings(defaultSettings())
{
    m_settings["pomodoro.autoNext"] = SettingValue::ofBool(false);
}

void MockBackend::setStorePath(const std::string &path)
{
    m_storePath = path;
    std::ifstream in(path);
    if (in) {
        std::stringstream ss;
        ss << in.rdbuf();
        Json j;
        if (Json::parse(ss.str(), j) && j.isObject())
            for (auto &kv : m_settings) {   // only keys the app knows, typed like their defaults
                const Json &v = j[kv.first];
                SettingValue &s = kv.second;
                if (s.type == SettingValue::Type::Bool && v.isBool()) s.b = v.flag();
                else if (s.type == SettingValue::Type::Int && v.isNumber()) s.i = v.integer();
                else if (s.type == SettingValue::Type::Double && v.isNumber()) s.d = v.num();
                else if (s.type == SettingValue::Type::String && v.isString()) s.s = v.str();
            }
        applySettings();
        publishSettings();
    }
}

void MockBackend::saveSettings() const
{
    if (m_storePath.empty()) return;
    Json j = Json::object();
    for (const auto &kv : m_settings) {
        const SettingValue &s = kv.second;
        j.set(kv.first, s.type == SettingValue::Type::Bool ? Json(s.b) : s.type == SettingValue::Type::Int ? Json(s.i) : s.type == SettingValue::Type::Double ? Json(s.d) : Json(s.s));
    }
    std::error_code ec;
    std::filesystem::create_directories(std::filesystem::path(m_storePath).parent_path(), ec);
    std::ofstream(m_storePath) << j.dump() << "\n";
}

int MockBackend::settingInt(const char *key) const { return m_settings.at(key).i; }
bool MockBackend::settingBool(const char *key) const { return m_settings.at(key).b; }

void MockBackend::applySettings()
{
    if (m_fixedDurations)
        return;
    m_d.focus = settingInt("pomodoro.focus") * 60;
    m_d.shortBreak = settingInt("pomodoro.short") * 60;
    m_d.longBreak = settingInt("pomodoro.long") * 60;
}

void MockBackend::addSettingsListener(std::function<void(const SettingsMap &)> fn)
{
    m_settingsListeners.push_back(std::move(fn));
    m_settingsListeners.back()(m_settings);
}

void MockBackend::publishSettings()
{
    for (auto &l : m_settingsListeners)
        l(m_settings);
}

void MockBackend::setPomodoroListener(std::function<void(const PomodoroSnapshot &)> fn)
{
    m_listener = std::move(fn);
    publish();
}

void MockBackend::publish()
{
    if (m_listener)
        m_listener(m_s);
}

void MockBackend::enter(Phase p, int seconds)
{
    m_s.phase = p;
    m_s.remainingSec = seconds;
    m_s.totalSec = seconds;
}

void MockBackend::command(const std::string &type, const Args &args)
{
    {   // same shape the socket client sends, so the Debug log looks alike
        Json j = Json::object();
        j.set("type", type);
        for (const auto &kv : args) j.set(kv.first, kv.second);
        rb::logIpc("->", j);
    }
    if (type == "media.control") {   // the demo track only reacts: play/pause toggles, previous / next restart it
        auto a = args.find("action");
        if (a == args.end() || !m_media.active) return;
        if (a->second == "playPause") m_media.playing = !m_media.playing;
        else if (a->second == "previous" || a->second == "next") { m_media.positionMs = 0; m_media.playing = true; }
        if (m_mediaListener) m_mediaListener(m_media);
        return;
    }
    if (type == "config.reset") {
        m_settings = defaultSettings();
        applySettings();
        saveSettings();
        publishSettings();
        return;
    }
    if (type.rfind("network.", 0) == 0) {
        networkCommand(type, args);
        return;
    }
    if (type.rfind("module.", 0) == 0) {
        moduleCommand(type, args);
        return;
    }
    if (type == "settings.set") {
        auto k = args.find("key"), v = args.find("value");
        if (k != args.end() && k->second == "agent.token" && v != args.end()) {   // write-only: only a flag is kept
            m_settings["agent.tokenSet"].b = true;
            saveSettings();
            publishSettings();
            return;
        }
        auto cur = k == args.end() ? m_settings.end() : m_settings.find(k->second);
        if (cur == m_settings.end() || v == args.end())
            return;   // unknown key
        SettingValue &s = cur->second;
        if (s.type == SettingValue::Type::Bool) s.b = v->second == "true";
        else if (s.type == SettingValue::Type::Int) s.i = std::atoi(v->second.c_str());
        else s.s = v->second;
        applySettings();
        saveSettings();
        publishSettings();
        return;
    }
    if (type.rfind("pc.", 0) == 0) {
        pcCommand(type, args);
        return;
    }
    if (type == "pomodoro.start" && m_s.phase == Phase::Idle)
        enter(Phase::Focus, m_d.focus);
    else if (type == "pomodoro.pause" && m_s.phase == Phase::Focus)
        m_s.phase = Phase::Paused;
    else if (type == "pomodoro.resume" && m_s.phase == Phase::Paused)
        m_s.phase = Phase::Focus;
    else if (type == "pomodoro.stop" && m_s.phase != Phase::Idle) {
        m_s.phase = Phase::Idle;
        m_s.remainingSec = m_s.totalSec = 0;
    } else
        return;
    publish();
}

void MockBackend::tick()
{
    if (m_bootTicks > 0 && --m_bootTicks == 0) m_pc.online = true;
    walkPc();
    publishPc();
    if (m_scanTicks > 0 && --m_scanTicks == 0) {
        m_net.scanning = false;
        publishNetwork();
        if (m_netResultListener) m_netResultListener({"scan", "", true, "ok"});
    }
    bool moduleChanged = false;
    for (ModuleInfo &m : m_modules) {
        if (!m.updating) continue;
        moduleChanged = true;
        m.progress += 20;
        if (m.progress >= 100) { m.updating = false; m.progress = 0; m.fwVer = "1.3.0"; }
    }
    if (moduleChanged) publishModules();
    if (m_s.phase == Phase::Idle || m_s.phase == Phase::Paused)
        return;
    if (--m_s.remainingSec > 0) {
        publish();
        return;
    }
    if (m_s.phase == Phase::Focus) {
        ++m_s.todayCount;
        if (m_s.round % settingInt("pomodoro.rounds") == 0)
            enter(Phase::LongBreak, m_d.longBreak);
        else
            enter(Phase::ShortBreak, m_d.shortBreak);
    } else {   // a break ended
        ++m_s.round;
        if (settingBool("pomodoro.autoNext"))
            enter(Phase::Focus, m_d.focus);
        else {
            m_s.phase = Phase::Idle;
            m_s.remainingSec = m_s.totalSec = 0;
        }
    }
    publish();
}

// ---- demo data ----------------------------------------------------------------

void MockBackend::setWeatherListener(std::function<void(const WeatherSnapshot &)> fn)
{
    WeatherSnapshot w;
    w.tempC = 27.4; w.feelsC = 30.1; w.humidity = 72;
    w.condition = "partly"; w.description = "Partly cloudy"; w.city = "Taipei";
    w.updatedAtMs = rb::nowMs();
    static const struct { const char *code; int hi, lo; } days[] = {
        {"partly", 29, 24}, {"rain", 26, 23}, {"storm", 25, 22}, {"cloudy", 27, 23}, {"clear", 30, 24}, {"partly", 29, 25},
    };
    std::int64_t d = w.updatedAtMs;
    for (const auto &x : days) {
        w.forecast.push_back({d, x.code, x.hi, x.lo});
        d += 24LL * 3600 * 1000;
    }
    w.air = {true, 62, 18.4, 31.0};
    w.sun = {(w.updatedAtMs / 86400000) * 86400000 + (5 * 60 + 52) * 60000LL - 8 * 3600000LL, (w.updatedAtMs / 86400000) * 86400000 + (17 * 60 + 31) * 60000LL - 8 * 3600000LL};
    // the next 12 whole hours
    static const struct { const char *code; double temp; int rain; } hours[] = {
        {"partly", 28.0, 10}, {"cloudy", 26.6, 30}, {"rain", 25.2, 70}, {"rain", 24.1, 85}, {"cloudy", 24.6, 40}, {"partly", 25.8, 20},
        {"partly", 27.2, 10}, {"clear", 28.9, 5}, {"clear", 29.4, 0}, {"partly", 28.1, 10}, {"cloudy", 26.7, 35}, {"rain", 25.5, 60}};
    std::int64_t h = (w.updatedAtMs / 3600000 + 1) * 3600000;
    for (const auto &x : hours) {
        w.hourly.push_back({h, x.temp, x.code, x.rain});
        h += 3600000;
    }
    fn(w);
}

void MockBackend::setCalendarListener(std::function<void(const std::vector<CalendarEvent> &)> fn)
{
    const std::int64_t t0 = rb::nowMs(), min = 60 * 1000, day = 24 * 60 * min;
    fn({
        {"Sprint planning", t0 + 20 * min, t0 + 80 * min, "google", false},
        {"1:1 with Alex", t0 + 190 * min, t0 + 220 * min, "outlook", false},
        {"Prototype demo", t0 + day + 90 * min, t0 + day + 150 * min, "google", false},
        {"Supplier call", t0 + day + 300 * min, t0 + day + 390 * min, "outlook", false},
        {"Maker Faire Taipei", t0 + 2 * day, t0 + 3 * day, "google", true},
        {"Dentist", t0 + 4 * day, t0 + 4 * day + 60 * min, "outlook", false},
        {"Team lunch", t0 + 3 * day + 240 * min, t0 + 3 * day + 300 * min, "caldav", false},
    });
}

void MockBackend::setTodoListener(std::function<void(const TodoSnapshot &)> fn)
{
    const std::int64_t now = rb::nowMs(), min = 60 * 1000, hour = 60 * min, day = 24 * hour;
    // keep the "overdue" and "due today" demo rows on today's date whatever the time of day
    std::int64_t overdueAt = now - 2 * hour, laterAt = now + 3 * hour;
    if (rb::daysFromToday(overdueAt, now) != 0) overdueAt = now - min;
    if (rb::daysFromToday(laterAt, now) != 0) laterAt = now + 30 * 1000;
    TodoSnapshot t;
    t.received = true;
    t.items = {
        {"Send invoice to client", "urgent", "inProgress", true, overdueAt},   // overdue
        {"Review pull request", "high", "todo", true, laterAt},              // due today
        {"Order replacement filament for the printer", "normal", "todo", true, now + 2 * day},
        {"Water the plants", "low", "todo", false, 0},                             // no due date
        {"Prepare the quarterly planning document with the budget table, the risk list and the hiring plan", "normal", "todo", false, 0},
    };
    fn(t);
}

void MockBackend::setMediaListener(std::function<void(const MediaSnapshot &)> fn)
{
    m_mediaListener = std::move(fn);
    if (!m_media.received) {
        m_media.received = true;
        m_media.active = true;
        m_media.playing = true;
        m_media.app = "Spotify";
        m_media.title = "Midnight Drive";
        m_media.artist = "RiserBot Band";
        m_media.album = "Pi Sessions";
        m_media.durationMs = 200000;
        m_media.positionMs = 5000;
        m_media.artJpeg.assign(reinterpret_cast<const char *>(kDemoCover), sizeof kDemoCover);
    }
    m_mediaListener(m_media);
}

void MockBackend::setLauncherListener(std::function<void(const std::vector<LauncherApp> &)> fn)
{
    fn({{"calc", "Calculator", "calc"}, {"steam", "Steam", "gamepad"}, {"discord", "Discord", "chat"},
        {"browser", "Browser", "globe"}, {"notepad", "Notepad", "note"}, {"spotify", "Spotify", "music"}});
}

void MockBackend::setPcListener(std::function<void(const PcSnapshot &)> fn)
{
    m_pcListener = std::move(fn);
    if (m_pc.macros.empty()) {
        m_pc.infoName = "DESKTOP-RISER";
        m_pc.infoCpu = "AMD Ryzen 7 5800X";
        m_pc.infoGpu = "NVIDIA GeForce RTX 3070";
        m_pc.infoOs = "Windows 11 Pro 23H2";
        m_pc.ramTotalGB = 32;
        m_pc.volume = 45; m_pc.brightness = 70; m_pc.mic = 60;
        m_pc.macros = {{"mute", "Mute"}, {"screenshot", "Screenshot"}, {"lock", "Lock"}};
        walkPc();
    }
    publishPc();
}

void MockBackend::publishPc()
{
    if (m_pcListener)
        m_pcListener(m_pc);
}

// Random walk of the load numbers (a small LCG, so runs repeat)
void MockBackend::walkPc()
{
    auto step = [this](double v, double d, double lo, double hi) {
        m_seed = m_seed * 1664525u + 1013904223u;
        const double r = (double(m_seed >> 8) / double(1u << 24)) * 2 - 1;   // -1..1
        const double x = v + r * d;
        return x < lo ? lo : x > hi ? hi : x;
    };
    m_pc.cpu = step(m_pc.cpu ? m_pc.cpu : 30, 8, 3, 95);
    m_pc.gpu = step(m_pc.gpu ? m_pc.gpu : 20, 5, 1, 90);
    m_pc.ramUsedGB = step(m_pc.ramUsedGB ? m_pc.ramUsedGB : 14, 0.3, 8, 28);
    m_pc.cpuMHz = int(step(m_pc.cpuMHz ? m_pc.cpuMHz : 3800, 150, 2200, 4700));
    m_pc.gpuTemp = int(step(m_pc.gpuTemp > 0 ? m_pc.gpuTemp : 55, 2, 35, 85));
    m_pc.netDownMBs = step(m_pc.netDownMBs, 1.5, 0, 25);
    m_pc.netUpMBs = step(m_pc.netUpMBs, 0.5, 0, 6);
}

void MockBackend::pcCommand(const std::string &type, const Args &args)
{
    auto num = [&](const char *key) {
        auto it = args.find(key);
        return it == args.end() ? 0 : std::atoi(it->second.c_str());
    };
    if (type == "pc.volume") { m_pc.volume = num("value"); m_pc.muted = false; }
    else if (type == "pc.mic") { m_pc.mic = num("value"); m_pc.micMuted = false; }
    else if (type == "pc.micMute") { auto it = args.find("muted"); m_pc.micMuted = it != args.end() && it->second == "true"; }
    else if (type == "pc.brightness") m_pc.brightness = num("value");
    else if (type == "pc.shutdown" || type == "pc.reboot" || type == "pc.sleep") {
        m_pc.online = false;
        m_bootTicks = 6;
    } else if (type == "pc.lock" || type == "pc.logout") {
        // nothing to show in the mock
    } else if (type == "pc.macro") {
        auto it = args.find("id");
        if (it != args.end() && it->second == "mute")
            m_pc.muted = !m_pc.muted;
    } else
        return;
    publishPc();
}

// ---- network, modules, link -------------------------------------------------------

void MockBackend::setLinkListener(std::function<void(LinkState)> fn)
{
    fn(LinkState::Mock);
}

void MockBackend::setUpdateListener(std::function<void(const UpdateStatus &)> fn)
{
    m_updateListener = std::move(fn);
    m_updateListener(m_update);
}

void MockBackend::setUpdate(const UpdateStatus &u)
{
    m_update = u;
    if (m_updateListener) m_updateListener(m_update);
}

void MockBackend::setNetworkListener(std::function<void(const NetworkStatus &)> fn)
{
    m_netListener = std::move(fn);
    if (m_net.networks.empty()) {
        m_net.connected = true;
        m_net.ssid = "Home-5G";
        m_net.signal = 72;
        m_net.ip = "192.168.1.42";
        m_net.networks = {
            {"Home-5G", 72, "psk", true, true},
            {"Maker-Space", 55, "psk", true, false},
            {"Cafe", 38, "open", false, false},
            {"Neighbour-2.4", 21, "psk", false, false},
            {"Enterprise", 60, "unsupported", false, false},
        };
    }
    publishNetwork();
}

void MockBackend::setNetworkResultListener(std::function<void(const NetworkResult &)> fn)
{
    m_netResultListener = std::move(fn);
}

void MockBackend::publishNetwork()
{
    if (m_netListener)
        m_netListener(m_net);
}

void MockBackend::networkCommand(const std::string &type, const Args &args)
{
    auto get = [&](const char *k) {
        auto it = args.find(k);
        return it == args.end() ? std::string() : it->second;
    };
    auto result = [this](const char *op, const std::string &ssid, const char *code) {
        if (m_netResultListener)
            m_netResultListener({op, ssid, std::string(code) == "ok", code});
    };
    if (type == "network.scan") {
        m_net.scanning = true;
        m_scanTicks = 2;
        publishNetwork();
    } else if (type == "network.connect") {
        const std::string ssid = get("ssid"), pw = get("password");
        WifiNetwork *n = nullptr;
        for (WifiNetwork &w : m_net.networks) if (w.ssid == ssid) n = &w;
        if (!n) return result("connect", ssid, "not_found");
        if (n->security == "psk" && !n->saved && (pw.empty() || pw == "wrongpass"))
            return result("connect", ssid, "auth_failed");
        for (WifiNetwork &w : m_net.networks) w.active = false;
        n->active = n->saved = true;
        m_net.connected = true;
        m_net.wired = false;
        m_net.ssid = ssid;
        m_net.signal = n->signal;
        publishNetwork();
        result("connect", ssid, "ok");
    } else if (type == "network.forget") {
        const std::string ssid = get("ssid");
        for (WifiNetwork &w : m_net.networks) {
            if (w.ssid != ssid) continue;
            if (w.active) { m_net.connected = false; m_net.ssid.clear(); m_net.signal = 0; }
            w.saved = w.active = false;
        }
        publishNetwork();
        result("forget", ssid, "ok");
    }
}

void MockBackend::setModuleListener(std::function<void(const std::vector<ModuleInfo> &)> fn)
{
    m_moduleListener = std::move(fn);
    if (m_modules.empty())
    {
        m_modules.push_back({"usb-1.1", "Sensor hub", "1.0.3", false, 0});
        m_modules.push_back({"usb-1.2", "Light bar", "1.0.3", false, 0});
        m_modules.push_back({"usb-1.3", "Audio dock", "1.0.3", false, 0});
    }
    publishModules();
}

void MockBackend::publishModules()
{
    if (m_moduleListener)
        m_moduleListener(m_modules);
}

void MockBackend::moduleCommand(const std::string &type, const Args &args)
{
    auto it = args.find("id");
    if (type != "module.update" || it == args.end())
        return;
    for (ModuleInfo &m : m_modules)
        if (m.id == it->second && !m.updating) {
            m.updating = true;
            m.progress = 0;
        }
    publishModules();
}
