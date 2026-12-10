#pragma once
#include <QByteArray>
#include <QList>

// Demo state the fake riserbotd pushes after `hello.ack` and before `sync.done`, one NDJSON
// object per entry (no trailing newline), in the order ipc.schema.json lists:
// config.snapshot, network.status, pc.connection, pc.levels, pc.macros, pc.info, pc.stats, pc.history,
// pomodoro.state, weather.current, weather.forecast, weather.updated, calendar.events,
// launcher.catalog, module.attached.
//
// Every line is a valid ("OK") message of external/contracts/*.schema.json.
inline QList<QByteArray> fakeSnapshotLines()
{
    return {
        // ipc.schema.json
        R"({"type":"config.snapshot","values":{"locale":"zh_TW","weather.units":"metric","weather.interval":15,"weather.city":"Taipei","weather.lat":25.033,"weather.lon":121.565,"weather.apiKeySet":true,"calendar.google":true,"calendar.outlook":false,"calendar.remind":10,"calendar.sound":true,"calendar.sync":5,"pomodoro.focus":25,"pomodoro.short":5,"pomodoro.long":15,"pomodoro.rounds":4,"pomodoro.autoNext":true,"pomodoro.sound":true,"pc.mac":"AA:BB:CC:DD:EE:FF","pc.confirmPower":true,"pc.wakeRetries":3,"pc.wakeTimeout":90,"appearance.mode":"light","appearance.accent":"blue","system.brightness":80,"system.nightDim":true,"system.nightFrom":22,"system.nightTo":7,"system.backend":"/run/riserbot/frontend.sock"}})",
        // ipc.schema.json
        R"({"type":"network.status","connected":true,"wired":false,"ssid":"WIFI","signal":72})",
        // pc.schema.json
        R"({"type":"pc.connection","online":true,"waking":false})",
        // pc.schema.json
        R"({"type":"pc.levels","volume":40,"brightness":70,"muted":false,"mic":60,"micMuted":false})",
        // pc.schema.json
        R"({"type":"pc.macros","macros":[{"id":"work","name":"Work mode"},{"id":"game","name":"Game mode"},{"id":"meeting","name":"Meeting"},{"id":"night","name":"Night"}]})",
        // pc.schema.json
        R"({"type":"pc.stats","cpu":35,"gpu":20,"ramUsedGB":24.5,"ramTotalGB":64,"diskUsedGB":1024,"diskTotalGB":4096,"cpuMHz":3600,"cpuTemp":52,"gpuTemp":48,"down":1.5,"up":0.3})",
        // pc.schema.json
        R"({"type":"pc.info","name":"DESKTOP-RISER","cpu":"AMD Ryzen 7 5800X","gpu":"NVIDIA GeForce RTX 3070","os":"Windows 11 Pro 23H2"})",
        // pc.schema.json
        R"({"type":"pc.history","cpu":[20,25,30,28,35,40,38,33,30,35],"gpu":[10,12,15,20,18,22,25,20,18,20]})",
        // pomodoro.schema.json
        R"({"type":"pomodoro.state","state":"idle","remaining":0,"total":0,"round":1,"today":3})",
        // weather.schema.json
        R"({"type":"weather.current","temp":26.5,"feels":28,"humidity":65,"condition":"partly","description":"Partly cloudy"})",
        // weather.schema.json
        R"({"type":"weather.forecast","days":[{"dayMs":1795600800000,"code":"partly","hi":28,"lo":22},{"dayMs":1795687200000,"code":"rain","hi":25,"lo":20},{"dayMs":1795773600000,"code":"cloudy","hi":24,"lo":19},{"dayMs":1795860000000,"code":"clear","hi":29,"lo":22},{"dayMs":1795946400000,"code":"storm","hi":26,"lo":21}]})",
        // weather.schema.json
        R"({"type":"weather.updated","updatedMs":1795592400000,"stale":false})",
        // calendar.schema.json
        R"({"type":"calendar.events","events":[{"title":"Team standup","startMs":1795593600000,"endMs":1795595400000,"source":"google","allDay":false},{"title":"Design review","startMs":1795604400000,"endMs":1795608000000,"source":"outlook","allDay":false},{"title":"Holiday","startMs":1795622400000,"endMs":1795708800000,"source":"google","allDay":true}]})",
        // launcher.schema.json
        R"({"type":"launcher.catalog","apps":[{"id":"calc","name":"Calculator","icon":"calc"},{"id":"steam","name":"Steam","icon":"gamepad"},{"id":"discord","name":"Discord","icon":"chat"},{"id":"browser","name":"Browser","icon":"globe"}]})",
        // module.schema.json
        R"({"type":"module.attached","slot":0,"moduleType":"Sensor hub","fwVer":"1.0.0"})",
    };
}
