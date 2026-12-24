#include "sa_mapping_registry.hpp"

#include <nlohmann/json.hpp>

#include <cstdlib>
#include <fstream>

namespace sarp::bridge
{

namespace
{
bool tryParsePrefixedInt(const std::string &code, const std::string &prefix, int32_t &outVal)
{
    if (code.size() > prefix.size() && code.compare(0, prefix.size(), prefix) == 0)
    {
        char *endPtr = nullptr;
        long v = std::strtol(code.c_str() + prefix.size(), &endPtr, 10);
        if (endPtr != nullptr && *endPtr == '\0')
        {
            outVal = static_cast<int32_t>(v);
            return true;
        }
    }
    return false;
}

std::string reverseLookupOrPrefix(
    const std::unordered_map<std::string, int32_t> &table,
    int32_t id,
    const std::string &fallbackPrefix)
{
    for (const auto &kv : table)
    {
        if (kv.second == id)
        {
            return kv.first;
        }
    }
    return fallbackPrefix + std::to_string(id);
}
} // namespace

SaMappingRegistry &SaMappingRegistry::instance()
{
    static SaMappingRegistry reg;
    return reg;
}

SaMappingRegistry::SaMappingRegistry()
{
    weapons_["NONE"] = 0;
    weapons_["WEAPON_BRASS_KNUCKLES"] = 1;
    weapons_["WEAPON_GOLF_CLUB"] = 2;
    weapons_["WEAPON_NIGHTSTICK"] = 3;
    weapons_["WEAPON_KNIFE"] = 4;
    weapons_["WEAPON_BASEBALL_BAT"] = 5;
    weapons_["WEAPON_SHOVEL"] = 6;
    weapons_["WEAPON_POOL_CUE"] = 7;
    weapons_["WEAPON_KATANA"] = 8;
    weapons_["WEAPON_CHAINSAW"] = 9;
    weapons_["WEAPON_DILDO"] = 10;
    weapons_["WEAPON_FLOWERS"] = 14;
    weapons_["WEAPON_CANE"] = 15;
    weapons_["HEAVY_GRENADE"] = 16;
    weapons_["HEAVY_TEARGAS"] = 17;
    weapons_["HEAVY_MOLOTOV"] = 18;
    weapons_["WEAPON_PISTOL_9MM"] = 22;
    weapons_["WEAPON_SILENCED_9MM"] = 23;
    weapons_["WEAPON_DESERT_EAGLE"] = 24;
    weapons_["WEAPON_PUMP_SHOTGUN"] = 25;
    weapons_["WEAPON_SAWNOFF"] = 26;
    weapons_["WEAPON_SPAS12"] = 27;
    weapons_["WEAPON_MICRO_UZI"] = 28;
    weapons_["WEAPON_MP5"] = 29;
    weapons_["WEAPON_AK47"] = 30;
    weapons_["WEAPON_AK74"] = 30;
    weapons_["WEAPON_M4"] = 31;
    weapons_["WEAPON_TEC9"] = 32;
    weapons_["WEAPON_COUNTRY_RIFLE"] = 33;
    weapons_["WEAPON_SNIPER_RIFLE"] = 34;
    weapons_["HEAVY_RPG7"] = 35;
    weapons_["HEAVY_HS_ROCKET"] = 36;
    weapons_["HEAVY_FLAMETHROWER"] = 37;
    weapons_["HEAVY_MINIGUN"] = 38;
    weapons_["HEAVY_SATCHEL_CHARGE"] = 39;
    weapons_["SPEC_SPRAYCAN"] = 41;
    weapons_["SPEC_FIRE_EXT"] = 42;
    weapons_["SPEC_CAMERA"] = 43;
    weapons_["SPEC_NV_GOGGLES"] = 44;
    weapons_["SPEC_THERMAL_GOGGLES"] = 45;
    weapons_["SPEC_PARACHUTE"] = 46;

    outfits_["OUTFIT_UNDERWEAR_MALE"] = 252;
    outfits_["OUTFIT_UNDERWEAR_FEMALE"] = 140;
    outfits_["OUTFIT_CASUAL_MALE"] = 170;
    outfits_["OUTFIT_CASUAL_FEMALE"] = 192;
    outfits_["OUTFIT_VETERAN"] = 287;

    fightingStyles_["STYLE_NORMAL"] = 4;
    fightingStyles_["STYLE_BOXING"] = 5;
    fightingStyles_["STYLE_KUNG_FU"] = 6;
    fightingStyles_["STYLE_KNEEHEAD"] = 7;
    fightingStyles_["STYLE_GRABKICK"] = 15;
    fightingStyles_["STYLE_ELBOW"] = 16;

    interiors_["EXT_WORLD"] = 0;
    interiors_["INT_TRAILER_BASIC"] = 1;
    interiors_["INT_TRAILER_CLEAN"] = 2;
    interiors_["INT_APT_STUDIO"] = 5;
    interiors_["INT_APT_LOW"] = 8;
    interiors_["INT_ECONOMY_APT"] = 8;
    interiors_["INT_APT_MEDIUM"] = 10;
    interiors_["INT_APT_LUXURY"] = 6;
    interiors_["INT_SF_LUXURY_LOFT"] = 6;
    interiors_["INT_HOUSE_RYDER"] = 2;
    interiors_["INT_HOUSE_SWEET"] = 1;
    interiors_["INT_HOUSE_SUBURBAN"] = 6;
    interiors_["INT_MEDIUM_HOUSE"] = 6;
    interiors_["INT_HOUSE_COLONEL"] = 8;
    interiors_["INT_HOUSE_VICTORIAN"] = 5;
    interiors_["INT_MANSION_MADD_DOGG"] = 5;
    interiors_["INT_VINEWOOD_MANSION"] = 5;
    interiors_["INT_MANSION_EXECUTIVE"] = 12;
    interiors_["INT_LV_PENTHOUSE"] = 12;
    interiors_["INT_LSPD_HQ"] = 6;
    interiors_["INT_SFPD_HQ"] = 10;
    interiors_["INT_LVPD_HQ"] = 3;
    interiors_["INT_FBI_COMMAND"] = 3;

    vehicles_["VEH_LANDSTALKER"] = 400;
    vehicles_["VEH_SULTAN"] = 560;
    vehicles_["VEH_ROADTRAIN"] = 515;
    vehicles_["VEH_POLICE_LS"] = 596;

    markers_["MARKER_HOUSE_GREEN"] = 1273;
    markers_["MARKER_HOUSE_BLUE"] = 1272;
    markers_["MARKER_DOLLAR_ICON"] = 1274;
    markers_["MARKER_CRATE_BOX"] = 1271;
    markers_["MARKER_BRIEFCASE"] = 1210;
    markers_["MARKER_WRENCH_GARAGE"] = 3096;
    markers_["MARKER_EXPLOSIVE_BARREL"] = 1225;
    markers_["MARKER_BUSH_PLANT"] = 804;
    markers_["MARKER_VAULT_SAFE"] = 2332;
    markers_["MARKER_ARMORY_VEST"] = 1242;

    props_["PROP_DEFAULT_NODE"] = 1271;
    props_["PROP_ORE_ROCK"] = 897;
    props_["PROP_TIMBER_LOG"] = 1463;
    props_["PROP_HAY_BALE"] = 1454;
    props_["PROP_OIL_BARREL"] = 1225;
    props_["PROP_INDUSTRIAL_CRATE"] = 1271;
}

bool SaMappingRegistry::loadFromFile(const std::string &jsonFilePath)
{
    std::ifstream ifs(jsonFilePath);
    if (!ifs.is_open())
    {
        return false;
    }

    nlohmann::json root = nlohmann::json::parse(ifs, nullptr, false);
    if (root.is_discarded() || !root.is_object())
    {
        return false;
    }

    std::lock_guard<std::mutex> lock(mutex_);
    auto loadTable = [&root](const char *sectionName, std::unordered_map<std::string, int32_t> &target) {
        if (root.contains(sectionName) && root[sectionName].is_object())
        {
            for (auto it = root[sectionName].begin(); it != root[sectionName].end(); ++it)
            {
                if (it.value().is_number_integer())
                {
                    target[it.key()] = it.value().get<int32_t>();
                }
            }
        }
    };

    loadTable("weapons", weapons_);
    loadTable("outfits", outfits_);
    loadTable("fighting_styles", fightingStyles_);
    loadTable("interiors", interiors_);
    loadTable("vehicles", vehicles_);
    loadTable("markers", markers_);
    loadTable("props", props_);
    return true;
}

int32_t SaMappingRegistry::resolveWeaponId(const std::string &weaponCode) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    auto it = weapons_.find(weaponCode);
    if (it != weapons_.end()) return it->second;
    int32_t parsed = 0;
    if (tryParsePrefixedInt(weaponCode, "WEAPON_SA_", parsed)) return parsed;
    return 0;
}

int32_t SaMappingRegistry::resolveSkinId(const std::string &outfitCode, int32_t defaultGender) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    auto it = outfits_.find(outfitCode);
    if (it != outfits_.end()) return it->second;
    int32_t parsed = 0;
    if (tryParsePrefixedInt(outfitCode, "OUTFIT_SA_", parsed)) return parsed;
    return (defaultGender == 2) ? 140 : 252;
}

int32_t SaMappingRegistry::resolveFightingStyleId(const std::string &styleCode) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    auto it = fightingStyles_.find(styleCode);
    if (it != fightingStyles_.end()) return it->second;
    int32_t parsed = 4;
    if (tryParsePrefixedInt(styleCode, "STYLE_SA_", parsed)) return parsed;
    return 4;
}

int32_t SaMappingRegistry::resolveInteriorId(const std::string &interiorCode) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    auto it = interiors_.find(interiorCode);
    if (it != interiors_.end()) return it->second;
    int32_t parsed = 0;
    if (tryParsePrefixedInt(interiorCode, "INT_SA_", parsed)) return parsed;
    return 0;
}

int32_t SaMappingRegistry::resolveVehicleModelId(const std::string &modelCode) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    auto it = vehicles_.find(modelCode);
    if (it != vehicles_.end()) return it->second;
    int32_t parsed = 400;
    if (tryParsePrefixedInt(modelCode, "VEH_SA_", parsed)) return parsed;
    return 400;
}

int32_t SaMappingRegistry::resolveMarkerModelId(const std::string &markerCode) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    auto it = markers_.find(markerCode);
    if (it != markers_.end()) return it->second;
    int32_t parsed = 1274;
    if (tryParsePrefixedInt(markerCode, "MARKER_SA_", parsed)) return parsed;
    return 1274;
}

int32_t SaMappingRegistry::resolvePropModelId(const std::string &propCode) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    auto it = props_.find(propCode);
    if (it != props_.end()) return it->second;
    int32_t parsed = 1271;
    if (tryParsePrefixedInt(propCode, "PROP_SA_", parsed)) return parsed;
    return 1271;
}

std::string SaMappingRegistry::encodeWeaponCode(int32_t weaponId) const
{
    if (weaponId <= 0) return "NONE";
    std::lock_guard<std::mutex> lock(mutex_);
    return reverseLookupOrPrefix(weapons_, weaponId, "WEAPON_SA_");
}

std::string SaMappingRegistry::encodeSkinCode(int32_t skinId) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    for (const auto &kv : outfits_)
    {
        if (kv.second == skinId) return kv.first;
    }
    return "OUTFIT_SA_" + std::to_string(skinId);
}

std::string SaMappingRegistry::encodeFightingStyleCode(int32_t styleId) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    return reverseLookupOrPrefix(fightingStyles_, styleId, "STYLE_SA_");
}

std::string SaMappingRegistry::encodeInteriorCode(int32_t interiorId) const
{
    if (interiorId <= 0) return "EXT_WORLD";
    std::lock_guard<std::mutex> lock(mutex_);
    return "INT_SA_" + std::to_string(interiorId);
}

std::string SaMappingRegistry::encodeVehicleModelCode(int32_t modelId) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    for (const auto &kv : vehicles_)
    {
        if (kv.second == modelId) return kv.first;
    }
    return "VEH_SA_" + std::to_string(modelId);
}

std::string SaMappingRegistry::encodeMarkerCode(int32_t markerId) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    for (const auto &kv : markers_)
    {
        if (kv.second == markerId) return kv.first;
    }
    return "MARKER_SA_" + std::to_string(markerId);
}

std::string SaMappingRegistry::encodePropCode(int32_t propId) const
{
    if (propId <= 0) return "PROP_DEFAULT_NODE";
    std::lock_guard<std::mutex> lock(mutex_);
    for (const auto &kv : props_)
    {
        if (kv.second == propId) return kv.first;
    }
    return "PROP_SA_" + std::to_string(propId);
}

} // namespace sarp::bridge
