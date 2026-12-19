// UpdateViewModel.cpp - see UpdateViewModel.h.
#include "UpdateViewModel.h"
#include "I18n.h"
#include "app.h"

UpdateViewModel::UpdateViewModel(MainWindow &ui, IBackend &backend) : m_ui(ui)
{
    rb::onLocaleChanged([this] { render(); });
    backend.setUpdateListener([this](const UpdateStatus &u) {
        m_u = u;
        render();
    });
}

void UpdateViewModel::render()
{
    using St = UpdateStatus::State;
    auto &g = m_ui.global<UpdateVM>();
    const char *state = "idle";
    std::string text;
    switch (m_u.state) {
    case St::Updating:
        state = "updating";
        text = rb::trf("System update in progress {}%", std::to_string(m_u.percent));
        break;
    case St::Done:
        state = "done";
        text = rb::tr("Update installed \u2013 restart to apply");
        break;
    case St::Failed:
        state = "failed";
        text = rb::tr("System update failed");
        break;
    case St::Idle: break;
    }
    g.set_state(state);
    g.set_percent(m_u.percent);
    g.set_text(slint::SharedString(text));
}
