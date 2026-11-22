#include <QCommandLineParser>
#include <QDebug>
#include <QDir>
#include <QFileInfo>
#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QSurfaceFormat>
#include <QTimer>

#include "LocaleManager.h"
#include "MockBackend.h"
#include "PomodoroViewModel.h"
#include "SettingsViewModel.h"

namespace {

// UI text: LINE Seed TW (Latin + Traditional Chinese), numbers: Monobloco, icons: Font Awesome.
// The files live in <exe dir>/fonts (copied there by CMake).
void loadFonts(QGuiApplication &app)
{
    const QDir dir(QCoreApplication::applicationDirPath() + QStringLiteral("/fonts"));
    QStringList loaded;
    for (const QFileInfo &fi : dir.entryInfoList({QStringLiteral("*.ttf"), QStringLiteral("*.otf")}, QDir::Files)) {
        const int id = QFontDatabase::addApplicationFont(fi.absoluteFilePath());
        if (id < 0) {
            qWarning() << "font failed:" << fi.fileName();
            continue;
        }
        loaded << QFontDatabase::applicationFontFamilies(id);
    }
    loaded.removeDuplicates();
    qInfo().noquote() << "fonts:" << loaded.join(QStringLiteral(", "));

    const QString tw = QStringLiteral("LINE Seed TW_OTF");   // family name inside the font file
    QFont font = app.font();
    font.setFamilies({tw, QStringLiteral("LINE Seed Sans"), QStringLiteral("Noto Sans CJK TC"),
                      QStringLiteral("Microsoft JhengHei UI")});
    app.setFont(font);
    // Text that sets its own family (Monobloco) still gets Chinese glyphs from LINE Seed TW
    QFontDatabase::addApplicationFallbackFontFamily(QChar::Script_Han, tw);
}

// Development switches: they only affect the mock backend / the first screen of this run.
struct DevOptions
{
    QCommandLineOption fullscreen{QStringLiteral("fullscreen"), QStringLiteral("Start fullscreen.")};
    QCommandLineOption lang{QStringLiteral("lang"), QStringLiteral("UI language: zh_TW (default) or en."),
                            QStringLiteral("locale"), QStringLiteral("zh_TW")};
    QCommandLineOption page{QStringLiteral("page"), QStringLiteral("Start page index 0-6."),
                            QStringLiteral("n"), QStringLiteral("0")};
    QCommandLineOption section{QStringLiteral("section"), QStringLiteral("Open settings category 0-6 on start."),
                               QStringLiteral("n"), QStringLiteral("-1")};
    QCommandLineOption dialog{QStringLiteral("dialog"), QStringLiteral("Open a sample overlay (1 picker, 2 confirm, 3 quick menu)."),
                              QStringLiteral("n"), QStringLiteral("0")};
    QCommandLineOption screenshot{QStringLiteral("screenshot"), QStringLiteral("Save a PNG and exit."),
                                  QStringLiteral("file")};
    QCommandLineOption theme{QStringLiteral("theme"), QStringLiteral("dark | light | auto (this run only)."),
                             QStringLiteral("mode")};
    QCommandLineOption accent{QStringLiteral("accent"), QStringLiteral("Accent colour name (this run only)."),
                              QStringLiteral("name")};
    QCommandLineOption remind{QStringLiteral("remind"), QStringLiteral("Reminder lead time in minutes (this run only)."),
                              QStringLiteral("min")};
    QCommandLineOption lan{QStringLiteral("lan"), QStringLiteral("Mock: Ethernet cable plugged in.")};
    QCommandLineOption offline{QStringLiteral("offline"), QStringLiteral("Mock: PC off and network down.")};
    QCommandLineOption focus{QStringLiteral("focus"), QStringLiteral("Mock: start a pomodoro focus round.")};

    void addTo(QCommandLineParser &p)
    {
        p.addOptions({fullscreen, lang, page, section, dialog, screenshot, theme, accent, remind, lan, offline, focus});
    }

    void applyMock(const QCommandLineParser &p) const
    {
        auto *settings = SettingsViewModel::instance();
        if (p.isSet(theme))
            settings->apply({{QStringLiteral("appearance.mode"), p.value(theme)}});
        if (p.isSet(accent))
            settings->apply({{QStringLiteral("appearance.accent"), p.value(accent)}});
        if (p.isSet(remind))
            settings->apply({{QStringLiteral("calendar.remind"), p.value(remind).toInt()}});
        if (p.isSet(offline)) {
            MockBackend::instance()->toggleOnline();
            MockBackend::instance()->toggleNetwork();
        }
        if (p.isSet(lan))
            MockBackend::instance()->toggleWired();
        if (p.isSet(focus))
            PomodoroViewModel::instance()->start();
    }
};

} // namespace

int main(int argc, char *argv[])
{
    // 4x MSAA keeps Shape-drawn charts and rings smooth.
    QSurfaceFormat fmt;
    fmt.setSamples(4);
    QSurfaceFormat::setDefaultFormat(fmt);

    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("riserbot-ui"));
    app.setOrganizationName(QStringLiteral("RiserBot"));   // QSettings location

    QCommandLineParser parser;
    parser.setApplicationDescription(QStringLiteral("RiserBot dashboard (854x480 design, scaled to the panel; PC build uses a mock backend)"));
    parser.addHelpOption();
    DevOptions opt;
    opt.addTo(parser);
    parser.process(app);

    QQuickStyle::setStyle(QStringLiteral("Basic"));
    loadFonts(app);

    QQmlApplicationEngine engine;
    LocaleManager::instance()->attach(&engine);
    LocaleManager::instance()->setLocale(parser.value(opt.lang));
    MockBackend::instance();
    opt.applyMock(parser);

    engine.setInitialProperties({
        {QStringLiteral("startPage"), parser.value(opt.page).toInt()},
        {QStringLiteral("startSection"), parser.value(opt.section).toInt()},
        {QStringLiteral("startDialog"), parser.value(opt.dialog).toInt()},
        {QStringLiteral("fullscreen"), parser.isSet(opt.fullscreen)},
    });
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(-1); }, Qt::QueuedConnection);
    engine.loadFromModule("RiserBot", "Main");

    if (parser.isSet(opt.screenshot)) {
        const QString path = parser.value(opt.screenshot);
        QTimer::singleShot(1500, &app, [&engine, path] {
            auto *win = qobject_cast<QQuickWindow *>(engine.rootObjects().value(0));
            const bool ok = win && win->grabWindow().save(path);
            qInfo().noquote() << (ok ? "screenshot saved:" : "screenshot FAILED:") << path;
            QCoreApplication::exit(ok ? 0 : 1);
        });
    }
    return app.exec();
}
