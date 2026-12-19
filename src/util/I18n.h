// I18n.h - the UI language: translation lookup for the C++ side, locale-aware weekday names.
//
//   rb::setLocale("zh_TW") --> rb::tr("Today") == "今天"       (table: util/generated/zh_TW.inc, from the Qt .ts)
//   Slint's @tr() goes through the same table (see viewmodel/Translator.h), so both sides always agree.
// English is the source text: an unknown string or the "en" locale returns the string itself.
#pragma once
#include <functional>
#include <string>

namespace rb {

void setLocale(const std::string &locale);   // "en" | "zh_TW" | "zh_CN"; runs the onLocaleChanged callbacks when it changed
const std::string &locale();
void onLocaleChanged(std::function<void()> fn);

std::string tr(const std::string &english);   // "{}" placeholders stay in place
std::string trf(const std::string &english, const std::string &a0 = {}, const std::string &a1 = {});   // tr + fill "{}" in order

}   // namespace rb
