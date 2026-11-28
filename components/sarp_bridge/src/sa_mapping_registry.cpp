#include "sa_mapping_registry.hpp"

#include <nlohmann/json.hpp>

#include <fstream>

namespace sarp::bridge
{

SaMappingRegistry &SaMappingRegistry::instance()
{
    static SaMappingRegistry reg;
    return reg;
}

SaMappingRegistry::SaMappingRegistry()
{
    weapons_["NONE"] = 0;
    weapons_["WEAPON_BRASS_KNUCKLES"] = 1;
    weapons_["WEAPON_NIGHTSTICK"] = 3;
    weapons_["WEAPON_KNIFE"] = 4;
    weapons_["WEAPON_BASEBALL_BAT"] = 5;
    weapons_["WEAPON_SHOVEL"] = 6;
    weapons_["WEAPON_KATANA"] = 8;
    weapons_["WEAPON_CHAINSAW"] = 9;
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
    interiors_["INT_LSPD_HQ"] = 6;
    interiors_["INT_SFPD_HQ"] = 10;
    interiors_["INT_LVPD_HQ"] = 3;
    interiors_["INT_FBI_COMMAND"] = 3;

    vehicles_["VEH_SULTAN"] = 560;
    vehicles_["VEH_ROADTRAIN"] = 515;
    vehicles_["VEH_POLICE_LS"] = 596;

    markers_["MARKER_HOUSE_GREEN"] = 1273;
    markers_["MARKER_HOUSE_BLUE"] = 1272;
    markers_["MARKER_DOLLAR_ICON"] = 1274;
    props_["PROP_DEFAULT_NODE"] = 1271;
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
    return (it != weapons_.end()) ? it->second : 0;
}

int32_t SaMappingRegistry::resolveSkinId(const std::string &outfitCode, int32_t defaultGender) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    auto it = outfits_.find(outfitCode);
    if (it != outfits_.end())
    {
        return it->second;
    }
    return (defaultGender == 2) ? 140 : 252;
}

int32_t SaMappingRegistry::resolveFightingStyleId(const std::string &styleCode) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    auto it = fightingStyles_.find(styleCode);
    return (it != fightingStyles_.end()) ? it->second : 4;
}

int32_t SaMappingRegistry::resolveInteriorId(const std::string &interiorCode) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    auto it = interiors_.find(interiorCode);
    return (it != interiors_.end()) ? it->second : 0;
}

int32_t SaMappingRegistry::resolveVehicleModelId(const std::string &modelCode) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    auto it = vehicles_.find(modelCode);
    return (it != vehicles_.end()) ? it->second : 400;
}

int32_t SaMappingRegistry::resolveMarkerModelId(const std::string &markerCode) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    auto it = markers_.find(markerCode);
    return (it != markers_.end()) ? it->second : 1274;
}

int32_t SaMappingRegistry::resolvePropModelId(const std::string &propCode) const
{
    std::lock_guard<std::mutex> lock(mutex_);
    auto it = props_.find(propCode);
    return (it != props_.end()) ? it->second : 1271;
}

} // namespace sarp::bridge
