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

#include "riserbot_version.h"
#include "DebugLog.h"
#include "LocaleManager.h"
#include "MockBackend.h"
#include "PomodoroViewModel.h"
#include "RiserbotClient.h"
#include "SettingsViewModel.h"

namespace {

// UI text: Google Sans Flex (Latin; Chinese falls back to Noto Sans TC), icons: Material Symbols Rounded.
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

    // Google Sans Flex has no CJK glyphs; Chinese comes from a Traditional-Chinese font, like
    // Android pairs Google Sans with Noto Sans CJK. Preferred names first; fonts dropped into
    // <exe dir>/fonts are loaded above and found here too. Only families that really exist are
    // used, and with none we say so (without a CJK font Chinese shows as empty boxes).
    const QStringList preferred{QStringLiteral("Noto Sans TC"), QStringLiteral("Noto Sans CJK TC"),
                                QStringLiteral("Microsoft JhengHei UI"), QStringLiteral("WenQuanYi Zen Hei"),
                                QStringLiteral("WenQuanYi Micro Hei"), QStringLiteral("Droid Sans Fallback"),
                                QStringLiteral("AR PL UMing TW")};
    const QStringList installed = QFontDatabase::families();
    QStringList cjk;
    for (const QString &family : preferred)
        if (installed.contains(family))
            cjk << family;
    if (cjk.isEmpty())
        cjk = QFontDatabase::families(QFontDatabase::TraditionalChinese);
    if (cjk.isEmpty())
        qWarning() << "no Traditional Chinese font found: Chinese text will not render."
                      " Pi/Linux: sudo apt install fonts-noto-cjk, or put a Noto Sans TC .ttf in fonts/";
    else
        qInfo().noquote() << "CJK fonts:" << cjk.join(QStringLiteral(", "));
    QFont font = app.font();
    font.setFamilies(QStringList{QStringLiteral("Google Sans Flex")} + cjk);
    // Qt lists only the italic named instances of this variable font; pin the slant axis upright
    font.setVariableAxis(QFont::Tag("slnt"), 0);
    app.setFont(font);
    // Text that sets its own family still gets Chinese glyphs
    for (const QString &family : cjk)
        QFontDatabase::addApplicationFallbackFontFamily(QChar::Script_Han, family);
}

// Development switches: they only affect the mock backend / the first screen of this run.
struct DevOptions
{
    QCommandLineOption fullscreen{QStringLiteral("fullscreen"), QStringLiteral("Start fullscreen.")};
    QCommandLineOption lang{QStringLiteral("lang"), QStringLiteral("UI language: zh_TW (default) or en."),
                            QStringLiteral("locale"), QStringLiteral("zh_TW")};
    QCommandLineOption page{QStringLiteral("page"), QStringLiteral("Start page index 0-4 (0 home, 1 PC, 2 apps, 3 modules, 4 others)."),
                            QStringLiteral("n"), QStringLiteral("0")};
    QCommandLineOption screen{QStringLiteral("screen"), QStringLiteral("Open an App screen on start: weather, calendar, settings or pomodoro."),
                              QStringLiteral("name")};
    QCommandLineOption section{QStringLiteral("section"), QStringLiteral("Open settings category 0-7 on start."),
                               QStringLiteral("n"), QStringLiteral("-1")};
    QCommandLineOption dialog{QStringLiteral("dialog"), QStringLiteral("Open a sample overlay (1 picker, 2 confirm, 3 quick menu, 4 Wi-Fi password, 5 quick panel)."),
                              QStringLiteral("n"), QStringLiteral("0")};
    QCommandLineOption screenshot{QStringLiteral("screenshot"), QStringLiteral("Save a PNG and exit."),
                                  QStringLiteral("file")};
    QCommandLineOption theme{QStringLiteral("theme"), QStringLiteral("dark | light | auto (this run only)."),
                             QStringLiteral("mode")};
    QCommandLineOption accent{QStringLiteral("accent"), QStringLiteral("Accent colour name (this run only)."),
                              QStringLiteral("name")};
    QCommandLineOption size{QStringLiteral("size"), QStringLiteral("Initial window size WxH, e.g. 1280x720 (default 800x480)."),
                            QStringLiteral("WxH")};
    QCommandLineOption clockFont{QStringLiteral("clock-font"),
                                 QStringLiteral("Home clock font: system | lcd | pixel | aldrich | bungee (this run only)."),
                                 QStringLiteral("key")};
    // Read by Clock.qml (from Qt.application.arguments); declared here so the parser accepts it.
    QCommandLineOption fixedTime{QStringLiteral("time"),
                                 QStringLiteral("Freeze the clock at today's HH:mm (for screenshots)."),
                                 QStringLiteral("HH:mm")};
    QCommandLineOption remind{QStringLiteral("remind"), QStringLiteral("Reminder lead time in minutes (this run only)."),
                              QStringLiteral("min")};
    QCommandLineOption backend{QStringLiteral("backend"),
                               QStringLiteral("Backend: mock (default) or socket[=name], the riserbotd socket (default /run/riserbot/frontend.sock)."),
                               QStringLiteral("mode"), QStringLiteral("mock")};
    QCommandLineOption lan{QStringLiteral("lan"), QStringLiteral("Mock: Ethernet cable plugged in.")};
    QCommandLineOption offline{QStringLiteral("offline"), QStringLiteral("Mock: PC off and network down.")};
    QCommandLineOption focus{QStringLiteral("focus"), QStringLiteral("Mock: start a pomodoro focus round.")};

    void addTo(QCommandLineParser &p)
    {
        p.addOptions({fullscreen, lang, page, screen, section, dialog, screenshot, theme, accent, clockFont, fixedTime, size, remind, backend, lan, offline, focus});
    }

    // "WxH" -> window size; anything malformed falls back to the 800x480 default with a warning.
    QSize windowSize(const QCommandLineParser &p) const
    {
        const QSize fallback(800, 480);
        if (!p.isSet(size))
            return fallback;
        const QStringList parts = p.value(size).split(QLatin1Char('x'), Qt::SkipEmptyParts, Qt::CaseInsensitive);
        bool okW = false, okH = false;
        const int w = parts.size() == 2 ? parts[0].toInt(&okW) : 0;
        const int h = parts.size() == 2 ? parts[1].toInt(&okH) : 0;
        if (!okW || !okH || w < 200 || h < 120) {
            qWarning() << "ignoring bad --size" << p.value(size);
            return fallback;
        }
        return QSize(w, h);
    }

    // "mock" -> true with no name; "socket" / "socket=name" -> false and the socket name;
    // anything else -> not valid.
    struct Backend { bool valid = false; bool mock = true; QString socketName; };
    Backend backendChoice(const QCommandLineParser &p) const
    {
        const QString v = p.value(backend);
        if (v == QLatin1String("mock"))
            return {true, true, {}};
        if (v == QLatin1String("socket"))
            return {true, false, QStringLiteral("/run/riserbot/frontend.sock")};
        if (v.startsWith(QLatin1String("socket=")) && v.size() > 7)
            return {true, false, v.mid(7)};
        return {};
    }

    void applyMock(const QCommandLineParser &p) const
    {
        auto *settings = SettingsViewModel::instance();
        if (p.isSet(theme))
            settings->apply({{QStringLiteral("appearance.mode"), p.value(theme)}});
        if (p.isSet(accent))
            settings->apply({{QStringLiteral("appearance.accent"), p.value(accent)}});
        if (p.isSet(clockFont))
            settings->apply({{QStringLiteral("appearance.clockFont"), p.value(clockFont)}});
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
    // MSAA off: it costs GPU time on the Pi, and only the dashed progress stroke in TrackTimer is not
    // antialiased by itself. Don't use 2 as a middle ground: the CM4's V3D only does 4x.
    // QSG_SAMPLES=4 turns it back on at runtime.
    QSurfaceFormat fmt;
    fmt.setSamples(0);
    QSurfaceFormat::setDefaultFormat(fmt);

    // Grayscale text AA: fontconfig may ask for subpixel (RGB) AA, which Qt Quick draws as coloured
    // fringes around text and icons. An explicit environment setting still wins.
    if (!qEnvironmentVariableIsSet("QSG_DISTANCEFIELD_ANTIALIASING"))
        qputenv("QSG_DISTANCEFIELD_ANTIALIASING", "gray");

    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("riserbot-frontend"));
    app.setApplicationVersion(QStringLiteral(RISERBOT_VERSION));   // sent to riserbotd in hello
    app.setOrganizationName(QStringLiteral("RiserBot"));   // QSettings location
    DebugLog::install();   // 之後所有訊息都進「其他 > 除錯記錄」

    QCommandLineParser parser;
    parser.setApplicationDescription(QStringLiteral("RiserBot dashboard (800x480 design, scaled to the panel; PC build uses a mock backend)"));
    parser.addHelpOption();
    DevOptions opt;
    opt.addTo(parser);
    parser.process(app);

    const auto backend = opt.backendChoice(parser);
    if (!backend.valid) {
        qCritical().noquote() << "bad --backend" << parser.value(opt.backend) << "(use mock, socket or socket=<name>)";
        return 2;
    }

    QQuickStyle::setStyle(QStringLiteral("Material"));
    loadFonts(app);

    QQmlApplicationEngine engine;
    LocaleManager::instance()->attach(&engine);
    LocaleManager::instance()->setLocale(parser.value(opt.lang));
    // Exactly one backend feeds the ViewModels: the mock (PC development) or riserbotd over a socket.
    if (backend.mock) {
        MockBackend::instance();
        opt.applyMock(parser);
    } else {
        auto *client = new RiserbotClient(backend.socketName, &app);
        auto *settings = SettingsViewModel::instance();
        settings->setBackendState(QStringLiteral("offline"));   // 還沒 hello.ack 之前就是離線
        QObject::connect(client, &RiserbotClient::connectionChanged, settings,
                        [settings](bool connected) {
                            settings->setBackendState(connected ? QStringLiteral("online")
                                                                : QStringLiteral("offline"));
                        });
        client->start();   // 先接線再 start，才不會漏掉第一次 connectionChanged
    }

    engine.setInitialProperties({
        {QStringLiteral("startPage"), parser.value(opt.page).toInt()},
        {QStringLiteral("startSection"), parser.value(opt.section).toInt()},
        {QStringLiteral("startDialog"), parser.value(opt.dialog).toInt()},
        {QStringLiteral("startScreen"), parser.value(opt.screen)},
        {QStringLiteral("startWidth"), opt.windowSize(parser).width()},
        {QStringLiteral("startHeight"), opt.windowSize(parser).height()},
        {QStringLiteral("fullscreen"), parser.isSet(opt.fullscreen)},
        {QStringLiteral("mockBackend"), backend.mock},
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
