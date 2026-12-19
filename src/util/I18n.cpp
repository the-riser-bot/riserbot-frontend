// I18n.cpp - see I18n.h.
#include "I18n.h"

#include <unordered_map>
#include <vector>

namespace rb {

namespace {

struct Entry { const char *en, *zh; };
const Entry kZhTw[] = {
#include "generated/zh_TW.inc"
};
const Entry kZhCn[] = {
#include "generated/zh_CN.inc"
};

std::string g_locale = "en";
std::vector<std::function<void()>> g_listeners;

using Table = std::unordered_map<std::string, std::string>;
template <size_t N> Table makeTable(const Entry (&entries)[N])
{
    Table m;
    for (const Entry &e : entries) m.emplace(e.en, e.zh);
    return m;
}
const Table &zhTable()
{
    static const Table tw = makeTable(kZhTw), cn = makeTable(kZhCn);
    return g_locale == "zh_CN" ? cn : tw;
}

}   // namespace

void setLocale(const std::string &l)
{
    const std::string next = (l == "zh_TW" || l == "zh_CN") ? l : "en";
    if (next == g_locale) return;
    g_locale = next;
    for (auto &fn : g_listeners) fn();
}

const std::string &locale() { return g_locale; }

void onLocaleChanged(std::function<void()> fn) { g_listeners.push_back(std::move(fn)); }

std::string tr(const std::string &english)
{
    if (g_locale == "en") return english;
    const auto &t = zhTable();
    auto it = t.find(english);
    return it == t.end() ? english : it->second;
}

std::string trf(const std::string &english, const std::string &a0, const std::string &a1)
{
    std::string s = tr(english);
    const std::string *args[] = {&a0, &a1};
    size_t pos = 0;
    for (const std::string *a : args) {
        pos = s.find("{}", pos);
        if (pos == std::string::npos) break;
        s.replace(pos, 2, *a);
        pos += a->size();
    }
    return s;
}

}   // namespace rb
