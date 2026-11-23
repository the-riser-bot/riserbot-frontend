cmake_minimum_required(VERSION 3.21)
project(riserbot-ui VERSION 0.2 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS Quick QuickControls2 LinguistTools)
qt_standard_project_setup(REQUIRES 6.5)

qt_add_executable(riserbot-ui src/main.cpp)

# QML singletons must be flagged before qt_add_qml_module
set_source_files_properties(
    qml/Clock.qml
    qml/theme/Theme.qml
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE
)

qt_add_qml_module(riserbot-ui
    URI RiserBot
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/Clock.qml
        qml/theme/Theme.qml
        qml/theme/Palette.js
        # building blocks
        qml/components/Box.qml
        qml/components/Icon.qml
        qml/components/IconButton.qml
        qml/components/TileButton.qml
        qml/components/AppScreen.qml
        qml/components/ScreenStack.qml
        qml/components/IconGlyphs.js
        qml/components/NetSpeed.qml
        qml/components/Card.qml
        qml/components/RbButton.qml
        qml/components/RbSlider.qml
        qml/components/RbSwitch.qml
        qml/components/RingTimer.qml
        qml/components/SpeedGauge.qml
        qml/components/PageDots.qml
        qml/components/LoopPages.qml
        qml/components/WeatherIcon.qml
        qml/components/DialogSurface.qml
        qml/components/ConfirmDialog.qml
        qml/components/ModuleDialog.qml
        qml/components/PickerDialog.qml
        qml/components/ReminderPopup.qml
        qml/components/QuickMenu.qml
        qml/components/ColorSwatches.qml
        # home cards
        qml/components/WeatherCard.qml
        qml/components/PomodoroCard.qml
        qml/components/LaunchCard.qml
        qml/components/PcCard.qml
        # pages
        qml/pages/HomePage.qml
        qml/pages/WeatherPage.qml
        qml/pages/PcPage.qml
        qml/pages/AppsPage.qml
        qml/pages/OthersPage.qml
        qml/pages/CalendarPage.qml
        qml/pages/ModulesPage.qml
        qml/pages/SettingsPage.qml
        # settings
        qml/settings/SettingItem.qml
        qml/settings/SettingHeader.qml
        qml/settings/SliderItem.qml
        qml/settings/SettingsDetail.qml
        qml/settings/SettingsList.qml
        qml/settings/SettingsWeather.qml
        qml/settings/SettingsCalendar.qml
        qml/settings/SettingsPomodoro.qml
        qml/settings/SettingsPc.qml
        qml/settings/SettingsAppearance.qml
        qml/settings/SettingsSystem.qml
        qml/settings/SettingsAbout.qml
    SOURCES
        src/Singleton.h
        src/PomodoroViewModel.h
        src/WeatherViewModel.h
        src/PcViewModel.h
        src/NetworkViewModel.h
        src/LauncherViewModel.h
        src/SettingsViewModel.h
        src/SettingsViewModel.cpp
        src/CalendarViewModel.h
        src/CalendarViewModel.cpp
        src/ModuleListModel.h
        src/ModuleListModel.cpp
        src/LocaleManager.h
        src/LocaleManager.cpp
        src/MockBackend.h
        src/MockBackend.cpp
)

qt_add_translations(riserbot-ui
    TS_FILES i18n/riserbot_zh_TW.ts
    RESOURCE_PREFIX /i18n
)

# Fonts (OFL / freebie licences in fonts/licenses) are loaded from <exe dir>/fonts
add_custom_command(TARGET riserbot-ui POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_directory
            ${CMAKE_CURRENT_SOURCE_DIR}/fonts $<TARGET_FILE_DIR:riserbot-ui>/fonts)

target_include_directories(riserbot-ui PRIVATE src)
target_link_libraries(riserbot-ui PRIVATE Qt6::Quick Qt6::QuickControls2)
