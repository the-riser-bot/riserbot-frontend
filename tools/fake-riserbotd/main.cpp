#include <QCommandLineParser>
#include <QCoreApplication>
#include <QDebug>

#include "FakeServer.h"

// Fake riserbotd for trying `riserbot-frontend --backend socket=<name>` on a PC.
//   fake-riserbotd --name riserbot-dev [--drop-after 10]
int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);
    QCommandLineParser p;
    p.setApplicationDescription(QStringLiteral("Fake riserbotd: serves demo state to riserbot-frontend over a local socket."));
    p.addHelpOption();
    QCommandLineOption name{QStringLiteral("name"), QStringLiteral("Socket name or path (default /run/riserbot/frontend.sock)."),
                            QStringLiteral("name"), QStringLiteral("/run/riserbot/frontend.sock")};
    QCommandLineOption drop{QStringLiteral("drop-after"), QStringLiteral("Close each connection N seconds after hello (tests reconnect)."),
                            QStringLiteral("sec"), QStringLiteral("0")};
    p.addOptions({name, drop});
    p.process(app);

    FakeServer server(p.value(name), p.value(drop).toInt());
    if (!server.listen()) {
        qCritical().noquote() << "cannot listen on" << p.value(name);
        return 1;
    }
    qInfo().noquote() << "fake riserbotd listening on" << p.value(name);
    return app.exec();
}
