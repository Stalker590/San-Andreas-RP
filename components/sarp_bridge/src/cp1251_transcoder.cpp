#include "cp1251_transcoder.hpp"

#include <array>
#include <cstdint>

namespace sarp::bridge
{

namespace
{
// Full Windows-1251 (0x80..0xFF) to Unicode BMP codepoint table
constexpr std::array<uint16_t, 128> kCp1251ToUnicode = {
    0x0402, 0x0403, 0x201A, 0x0453, 0x201E, 0x2026, 0x2020, 0x2021,
    0x20AC, 0x2030, 0x0409, 0x2039, 0x040A, 0x040C, 0x040B, 0x040F,
    0x0452, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014,
    0x003F, 0x2122, 0x0459, 0x203A, 0x045A, 0x045C, 0x045B, 0x045F,
    0x00A0, 0x040E, 0x045E, 0x0408, 0x00A4, 0x0490, 0x00A6, 0x00A7,
    0x0401, 0x00A9, 0x0404, 0x00AB, 0x00AC, 0x00AD, 0x00AE, 0x0407,
    0x00B0, 0x00B1, 0x0406, 0x0456, 0x0491, 0x00B5, 0x00B6, 0x00B7,
    0x0451, 0x2116, 0x0454, 0x00BB, 0x0458, 0x0405, 0x0455, 0x0457,
    0x0410, 0x0411, 0x0412, 0x0413, 0x0414, 0x0415, 0x0416, 0x0417,
    0x0418, 0x0419, 0x041A, 0x041B, 0x041C, 0x041D, 0x041E, 0x041F,
    0x0420, 0x0421, 0x0422, 0x0423, 0x0424, 0x0425, 0x0426, 0x0427,
    0x0428, 0x0429, 0x042A, 0x042B, 0x042C, 0x042D, 0x042E, 0x042F,
    0x0430, 0x0431, 0x0432, 0x0433, 0x0434, 0x0435, 0x0436, 0x0437,
    0x0438, 0x0439, 0x043A, 0x043B, 0x043C, 0x043D, 0x043E, 0x043F,
    0x0440, 0x0441, 0x0442, 0x0443, 0x0444, 0x0445, 0x0446, 0x0447,
    0x0448, 0x0449, 0x044A, 0x044B, 0x044C, 0x044D, 0x044E, 0x044F
};

uint8_t unicodeToCp1251Byte(uint32_t cp)
{
    if (cp < 0x80)
    {
        return static_cast<uint8_t>(cp);
    }
    if (cp >= 0x0410 && cp <= 0x044F)
    {
        return static_cast<uint8_t>(0xC0 + (cp - 0x0410));
    }
    for (size_t i = 0; i < kCp1251ToUnicode.size(); ++i)
    {
        if (kCp1251ToUnicode[i] == cp)
        {
            return static_cast<uint8_t>(0x80 + i);
        }
    }
    return static_cast<uint8_t>('?');
}
} // namespace

std::string Cp1251ToUtf8(const std::string &cp1251Input)
{
    std::string out;
    out.reserve(cp1251Input.size() * 2);

    for (unsigned char ch : cp1251Input)
    {
        if (ch < 0x80)
        {
            out.push_back(static_cast<char>(ch));
            continue;
        }
        uint16_t uni = kCp1251ToUnicode[ch - 0x80];
        if (uni < 0x800)
        {
            out.push_back(static_cast<char>(0xC0 | (uni >> 6)));
            out.push_back(static_cast<char>(0x80 | (uni & 0x3F)));
        }
        else
        {
            out.push_back(static_cast<char>(0xE0 | (uni >> 12)));
            out.push_back(static_cast<char>(0x80 | ((uni >> 6) & 0x3F)));
            out.push_back(static_cast<char>(0x80 | (uni & 0x3F)));
        }
    }
    return out;
}

std::string Utf8ToCp1251(const std::string &utf8Input)
{
    std::string out;
    out.reserve(utf8Input.size());

    size_t i = 0;
    const size_t n = utf8Input.size();
    while (i < n)
    {
        unsigned char b0 = static_cast<unsigned char>(utf8Input[i]);
        if (b0 < 0x80)
        {
            out.push_back(static_cast<char>(b0));
            ++i;
        }
        else if ((b0 & 0xE0) == 0xC0 && i + 1 < n)
        {
            unsigned char b1 = static_cast<unsigned char>(utf8Input[i + 1]);
            uint32_t cp = ((static_cast<uint32_t>(b0 & 0x1F) << 6) |
                           static_cast<uint32_t>(b1 & 0x3F));
            out.push_back(static_cast<char>(unicodeToCp1251Byte(cp)));
            i += 2;
        }
        else if ((b0 & 0xF0) == 0xE0 && i + 2 < n)
        {
            unsigned char b1 = static_cast<unsigned char>(utf8Input[i + 1]);
            unsigned char b2 = static_cast<unsigned char>(utf8Input[i + 2]);
            uint32_t cp = ((static_cast<uint32_t>(b0 & 0x0F) << 12) |
                           (static_cast<uint32_t>(b1 & 0x3F) << 6) |
                           static_cast<uint32_t>(b2 & 0x3F));
            out.push_back(static_cast<char>(unicodeToCp1251Byte(cp)));
            i += 3;
        }
        else if ((b0 & 0xF8) == 0xF0 && i + 3 < n)
        {
            out.push_back('?');
            i += 4;
        }
        else
        {
            out.push_back(static_cast<char>(b0));
            ++i;
        }
    }
    return out;
}

} // namespace sarp::bridge
