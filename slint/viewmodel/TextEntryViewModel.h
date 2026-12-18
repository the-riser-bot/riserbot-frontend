// TextEntryViewModel.h - the text typed in the password dialog <-> TextEntryVM.
//
//   View type(s) / backspace / clear --> text (max 64 bytes, UTF-8 safe backspace) --> text, masked, valid
// `valid` uses the Wi-Fi password rule of NetworkViewModel.
#pragma once
#include <string>

class MainWindow;

class TextEntryViewModel {
public:
    explicit TextEntryViewModel(MainWindow &ui);

private:
    void apply();

    MainWindow &m_ui;
    std::string m_text;
};
