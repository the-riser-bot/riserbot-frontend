// TextEntryViewModel.cpp - see TextEntryViewModel.h.
#include "TextEntryViewModel.h"
#include "NetworkViewModel.h"
#include "app.h"

namespace {
constexpr size_t kMaxBytes = 64;

bool validToken(const std::string &t)
{
    if (t.size() < 8 || t.size() > 63) return false;
    for (unsigned char c : t) if (c < 0x21 || c > 0x7E) return false;   // printable, no spaces
    return true;
}
}

TextEntryViewModel::TextEntryViewModel(MainWindow &ui) : m_ui(ui)
{
    auto &g = ui.global<TextEntryVM>();
    g.on_type([this](slint::SharedString s) {
        if (m_text.size() + s.size() <= kMaxBytes) {
            m_text += std::string(s);
            apply();
        }
    });
    g.on_backspace([this] {
        while (!m_text.empty()) {   // drop one whole UTF-8 character
            const unsigned char c = static_cast<unsigned char>(m_text.back());
            m_text.pop_back();
            if ((c & 0xC0) != 0x80) break;
        }
        apply();
    });
    g.on_set_mode([this](slint::SharedString m) {
        m_token = m == "token";
        m_text.clear();
        apply();
    });
    g.on_clear([this] {
        m_text.clear();
        apply();
    });
    apply();
}

void TextEntryViewModel::apply()
{
    auto &g = m_ui.global<TextEntryVM>();
    std::string masked;
    for (unsigned char c : m_text)
        if ((c & 0xC0) != 0x80) masked += "\xE2\x80\xA2";   // bullet, one per character
    g.set_text(slint::SharedString(m_text));
    g.set_masked(slint::SharedString(masked));
    g.set_valid(m_token ? validToken(m_text) : NetworkViewModel::validPassword(m_text));
}
