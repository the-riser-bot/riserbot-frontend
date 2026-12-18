// Json.h - small JSON value, parser and writer for the NDJSON link (no dependency; UTF-8 in, UTF-8 out).
//
//   text --parse--> Json tree --[] / str() / num() ...--> values        Json tree --dump--> one compact line
//
// Reading is forgiving: a missing key or a wrong type gives the default you pass, like the Qt client's toString().
// Objects keep insertion order (messages are small, lookups are linear).
#pragma once
#include <cstdint>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

class Json {
public:
    enum class Type { Null, Bool, Number, String, Array, Object };
    using Array = std::vector<Json>;
    using Object = std::vector<std::pair<std::string, Json>>;

    Json() = default;
    Json(std::nullptr_t) {}
    Json(bool v) : m_type(Type::Bool), m_bool(v) {}
    Json(int v) : m_type(Type::Number), m_num(v) {}
    Json(std::int64_t v) : m_type(Type::Number), m_num(double(v)) {}
    Json(double v) : m_type(Type::Number), m_num(v) {}
    Json(const char *v) : m_type(Type::String), m_str(v) {}
    Json(std::string v) : m_type(Type::String), m_str(std::move(v)) {}

    static Json array() { Json j; j.m_type = Type::Array; return j; }
    static Json object() { Json j; j.m_type = Type::Object; return j; }

    Type type() const { return m_type; }
    bool isNull() const { return m_type == Type::Null; }
    bool isBool() const { return m_type == Type::Bool; }
    bool isNumber() const { return m_type == Type::Number; }
    bool isString() const { return m_type == Type::String; }
    bool isArray() const { return m_type == Type::Array; }
    bool isObject() const { return m_type == Type::Object; }

    // Missing or wrong type -> the default
    std::string str(const std::string &def = {}) const { return m_type == Type::String ? m_str : def; }
    double num(double def = 0) const { return m_type == Type::Number ? m_num : def; }
    int integer(int def = 0) const { return m_type == Type::Number ? int(m_num) : def; }
    std::int64_t int64(std::int64_t def = 0) const { return m_type == Type::Number ? std::int64_t(m_num) : def; }
    bool flag(bool def = false) const { return m_type == Type::Bool ? m_bool : def; }
    // True for a number with no fractional part
    bool isIntegral() const { return m_type == Type::Number && m_num == double(std::int64_t(m_num)); }

    // Object member, or a null Json when missing (or when this is not an object)
    const Json &operator[](const std::string &key) const;
    const Array &items() const { return m_arr; }
    const Object &members() const { return m_obj; }
    size_t size() const { return m_type == Type::Array ? m_arr.size() : m_type == Type::Object ? m_obj.size() : 0; }

    // Building (turns a null into an object / array)
    Json &set(const std::string &key, Json value);
    Json &push(Json value);

    // False (and `out` untouched) on bad syntax, trailing text or nesting deeper than 64
    static bool parse(std::string_view text, Json &out);
    std::string dump() const;

private:
    Type m_type = Type::Null;
    bool m_bool = false;
    double m_num = 0;
    std::string m_str;
    Array m_arr;
    Object m_obj;
};
