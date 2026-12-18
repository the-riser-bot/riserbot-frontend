// Json.cpp - see Json.h.
//
//   parse: skip space -> value (object | array | string | number | true | false | null), depth <= 64
//   dump : null | true | false | number (integers without ".0") | "string" (escaped) | [..] | {..}
#include "Json.h"

#include <cmath>
#include <cstdio>
#include <cstdlib>

namespace {

const Json kNull;

class Parser {
public:
    explicit Parser(std::string_view t) : m_t(t) {}

    bool parseDocument(Json &out)
    {
        Json v;
        if (!value(v, 0)) return false;
        skip();
        if (m_i != m_t.size()) return false;
        out = std::move(v);
        return true;
    }

private:
    void skip()
    {
        while (m_i < m_t.size() && (m_t[m_i] == ' ' || m_t[m_i] == '\t' || m_t[m_i] == '\n' || m_t[m_i] == '\r'))
            ++m_i;
    }
    bool lit(const char *w)
    {
        size_t n = 0;
        while (w[n]) ++n;
        if (m_t.compare(m_i, n, w) != 0) return false;
        m_i += n;
        return true;
    }

    bool value(Json &out, int depth)
    {
        if (depth > 64) return false;
        skip();
        if (m_i >= m_t.size()) return false;
        const char c = m_t[m_i];
        if (c == '{') return object(out, depth);
        if (c == '[') return array(out, depth);
        if (c == '"') { std::string s; if (!string(s)) return false; out = Json(std::move(s)); return true; }
        if (c == 't') { if (!lit("true")) return false; out = Json(true); return true; }
        if (c == 'f') { if (!lit("false")) return false; out = Json(false); return true; }
        if (c == 'n') { if (!lit("null")) return false; out = Json(); return true; }
        return number(out);
    }

    bool number(Json &out)
    {
        const size_t start = m_i;
        if (m_i < m_t.size() && m_t[m_i] == '-') ++m_i;
        while (m_i < m_t.size() && ((m_t[m_i] >= '0' && m_t[m_i] <= '9') || m_t[m_i] == '.' || m_t[m_i] == 'e'
                                    || m_t[m_i] == 'E' || m_t[m_i] == '+' || m_t[m_i] == '-'))
            ++m_i;
        if (m_i == start) return false;
        const std::string tok(m_t.substr(start, m_i - start));
        char *end = nullptr;
        const double d = std::strtod(tok.c_str(), &end);
        if (end != tok.c_str() + tok.size()) return false;
        out = Json(d);
        return true;
    }

    static void utf8(std::string &s, unsigned cp)
    {
        if (cp < 0x80) s += char(cp);
        else if (cp < 0x800) { s += char(0xC0 | (cp >> 6)); s += char(0x80 | (cp & 0x3F)); }
        else if (cp < 0x10000) { s += char(0xE0 | (cp >> 12)); s += char(0x80 | ((cp >> 6) & 0x3F)); s += char(0x80 | (cp & 0x3F)); }
        else { s += char(0xF0 | (cp >> 18)); s += char(0x80 | ((cp >> 12) & 0x3F)); s += char(0x80 | ((cp >> 6) & 0x3F)); s += char(0x80 | (cp & 0x3F)); }
    }

    bool hex4(unsigned &v)
    {
        if (m_i + 4 > m_t.size()) return false;
        v = 0;
        for (int k = 0; k < 4; ++k) {
            const char h = m_t[m_i++];
            v <<= 4;
            if (h >= '0' && h <= '9') v |= unsigned(h - '0');
            else if (h >= 'a' && h <= 'f') v |= unsigned(h - 'a' + 10);
            else if (h >= 'A' && h <= 'F') v |= unsigned(h - 'A' + 10);
            else return false;
        }
        return true;
    }

    bool string(std::string &s)
    {
        ++m_i;   // opening quote
        while (m_i < m_t.size()) {
            const char c = m_t[m_i++];
            if (c == '"') return true;
            if (static_cast<unsigned char>(c) < 0x20) return false;
            if (c != '\\') { s += c; continue; }
            if (m_i >= m_t.size()) return false;
            const char e = m_t[m_i++];
            switch (e) {
            case '"': s += '"'; break;
            case '\\': s += '\\'; break;
            case '/': s += '/'; break;
            case 'b': s += '\b'; break;
            case 'f': s += '\f'; break;
            case 'n': s += '\n'; break;
            case 'r': s += '\r'; break;
            case 't': s += '\t'; break;
            case 'u': {
                unsigned cp;
                if (!hex4(cp)) return false;
                if (cp >= 0xD800 && cp < 0xDC00) {   // high surrogate: a low one must follow
                    unsigned lo;
                    if (m_i + 2 > m_t.size() || m_t[m_i] != '\\' || m_t[m_i + 1] != 'u') return false;
                    m_i += 2;
                    if (!hex4(lo) || lo < 0xDC00 || lo >= 0xE000) return false;
                    cp = 0x10000 + ((cp - 0xD800) << 10) + (lo - 0xDC00);
                } else if (cp >= 0xDC00 && cp < 0xE000) {
                    return false;
                }
                utf8(s, cp);
                break;
            }
            default: return false;
            }
        }
        return false;   // no closing quote
    }

    bool array(Json &out, int depth)
    {
        ++m_i;
        Json a = Json::array();
        skip();
        if (m_i < m_t.size() && m_t[m_i] == ']') { ++m_i; out = std::move(a); return true; }
        for (;;) {
            Json v;
            if (!value(v, depth + 1)) return false;
            a.push(std::move(v));
            skip();
            if (m_i >= m_t.size()) return false;
            if (m_t[m_i] == ',') { ++m_i; continue; }
            if (m_t[m_i] == ']') { ++m_i; out = std::move(a); return true; }
            return false;
        }
    }

    bool object(Json &out, int depth)
    {
        ++m_i;
        Json o = Json::object();
        skip();
        if (m_i < m_t.size() && m_t[m_i] == '}') { ++m_i; out = std::move(o); return true; }
        for (;;) {
            skip();
            if (m_i >= m_t.size() || m_t[m_i] != '"') return false;
            std::string key;
            if (!string(key)) return false;
            skip();
            if (m_i >= m_t.size() || m_t[m_i] != ':') return false;
            ++m_i;
            Json v;
            if (!value(v, depth + 1)) return false;
            o.set(key, std::move(v));
            skip();
            if (m_i >= m_t.size()) return false;
            if (m_t[m_i] == ',') { ++m_i; continue; }
            if (m_t[m_i] == '}') { ++m_i; out = std::move(o); return true; }
            return false;
        }
    }

    std::string_view m_t;
    size_t m_i = 0;
};

void quote(std::string &out, const std::string &s)
{
    out += '"';
    for (const char ch : s) {
        const unsigned char c = static_cast<unsigned char>(ch);
        switch (c) {
        case '"': out += "\\\""; break;
        case '\\': out += "\\\\"; break;
        case '\n': out += "\\n"; break;
        case '\r': out += "\\r"; break;
        case '\t': out += "\\t"; break;
        default:
            if (c < 0x20) { char b[8]; std::snprintf(b, sizeof b, "\\u%04x", c); out += b; }
            else out += ch;   // UTF-8 bytes pass through
        }
    }
    out += '"';
}

void write(std::string &out, const Json &j)
{
    switch (j.type()) {
    case Json::Type::Null: out += "null"; break;
    case Json::Type::Bool: out += j.flag() ? "true" : "false"; break;
    case Json::Type::Number: {
        char b[40];
        if (j.isIntegral() && std::fabs(j.num()) < 9e15) std::snprintf(b, sizeof b, "%lld", static_cast<long long>(j.num()));
        else std::snprintf(b, sizeof b, "%.17g", j.num());
        out += b;
        break;
    }
    case Json::Type::String: quote(out, j.str()); break;
    case Json::Type::Array: {
        out += '[';
        bool first = true;
        for (const Json &v : j.items()) { if (!first) out += ','; first = false; write(out, v); }
        out += ']';
        break;
    }
    case Json::Type::Object: {
        out += '{';
        bool first = true;
        for (const auto &kv : j.members()) { if (!first) out += ','; first = false; quote(out, kv.first); out += ':'; write(out, kv.second); }
        out += '}';
        break;
    }
    }
}

}   // namespace

const Json &Json::operator[](const std::string &key) const
{
    if (m_type == Type::Object)
        for (const auto &kv : m_obj)
            if (kv.first == key) return kv.second;
    return kNull;
}

Json &Json::set(const std::string &key, Json value)
{
    if (m_type != Type::Object) { *this = Json::object(); }
    for (auto &kv : m_obj)
        if (kv.first == key) { kv.second = std::move(value); return *this; }
    m_obj.emplace_back(key, std::move(value));
    return *this;
}

Json &Json::push(Json value)
{
    if (m_type != Type::Array) { *this = Json::array(); }
    m_arr.push_back(std::move(value));
    return *this;
}

bool Json::parse(std::string_view text, Json &out) { return Parser(text).parseDocument(out); }

std::string Json::dump() const
{
    std::string s;
    write(s, *this);
    return s;
}
