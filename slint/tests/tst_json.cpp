// tst_json.cpp - JSON parser and writer used by the (later) socket client.
//
//   parse: nested values, escapes, \u surrogates, bad input   dump: round trip, integers without ".0"
#include "Json.h"

#include <cstdio>
#include <cstdlib>

#define CHECK(c) do { if (!(c)) { std::printf("FAIL line %d\n", __LINE__); std::exit(1); } } while (0)

int main()
{
    Json j;
    const char *text = R"({"type":"pc.stats","cpu":35.5,"ok":true,"n":null,"a":[1,2,{"x":"y"}],"s":"a\"b\n\u00e9\ud83d\ude00"})";
    CHECK(Json::parse(text, j));
    CHECK(j["type"].str() == "pc.stats");
    CHECK(j["cpu"].num() == 35.5);
    CHECK(j["ok"].flag() && j["n"].isNull() && j["missing"].isNull());
    CHECK(j["a"].size() == 3 && j["a"].items()[2]["x"].str() == "y");
    CHECK(j["s"].str() == "a\"b\n\xC3\xA9\xF0\x9F\x98\x80");   // e-acute and an emoji, as UTF-8
    CHECK(j["type"].integer(7) == 7);                           // wrong type -> default

    Json o = Json::object();
    o.set("type", "config.set").set("values", Json::object().set("pomodoro.focus", 50).set("x", 1.5).set("b", false));
    CHECK(o.dump() == R"({"type":"config.set","values":{"pomodoro.focus":50,"x":1.5,"b":false}})");
    Json back;
    CHECK(Json::parse(o.dump(), back) && back["values"]["pomodoro.focus"].integer() == 50);
    CHECK(Json("tab\t\x01").dump() == "\"tab\\t\\u0001\"");

    for (const char *bad : {"", "{", "{\"a\":}", "[1,]", "{\"a\":1} x", "\"\\ud800\"", "\"\\x\"", "tru", "{'a':1}"}) {
        Json x;
        CHECK(!Json::parse(bad, x));
    }
    std::string deep(70, '[');
    deep += std::string(70, ']');
    Json d;
    CHECK(!Json::parse(deep, d));   // deeper than 64

    std::puts("ok");
    return 0;
}
