#pragma once

#include <string>

namespace sarp::bridge
{

// Converts Windows-1251 (CP1251) single-byte Pawn string into valid UTF-8 for sarpEngine REST API
std::string Cp1251ToUtf8(const std::string &cp1251Input);

// Converts UTF-8 response from sarpEngine into Windows-1251 (CP1251) for GTA SA / open.mp client
std::string Utf8ToCp1251(const std::string &utf8Input);

} // namespace sarp::bridge
