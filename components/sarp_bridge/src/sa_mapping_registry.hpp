#pragma once

#include <cstdint>
#include <mutex>
#include <string>
#include <unordered_map>

namespace sarp::bridge
{

class SaMappingRegistry
{
public:
    static SaMappingRegistry &instance();

    bool loadFromFile(const std::string &jsonFilePath);

    int32_t resolveWeaponId(const std::string &weaponCode) const;
    int32_t resolveSkinId(const std::string &outfitCode, int32_t defaultGender = 1) const;
    int32_t resolveFightingStyleId(const std::string &styleCode) const;
    int32_t resolveInteriorId(const std::string &interiorCode) const;
    int32_t resolveVehicleModelId(const std::string &modelCode) const;
    int32_t resolveMarkerModelId(const std::string &markerCode) const;
    int32_t resolvePropModelId(const std::string &propCode) const;

    std::string encodeWeaponCode(int32_t weaponId) const;
    std::string encodeSkinCode(int32_t skinId) const;
    std::string encodeFightingStyleCode(int32_t styleId) const;
    std::string encodeInteriorCode(int32_t interiorId) const;
    std::string encodeVehicleModelCode(int32_t modelId) const;
    std::string encodeMarkerCode(int32_t markerId) const;
    std::string encodePropCode(int32_t propId) const;

private:
    SaMappingRegistry();

    mutable std::mutex mutex_;
    std::unordered_map<std::string, int32_t> weapons_;
    std::unordered_map<std::string, int32_t> outfits_;
    std::unordered_map<std::string, int32_t> fightingStyles_;
    std::unordered_map<std::string, int32_t> interiors_;
    std::unordered_map<std::string, int32_t> vehicles_;
    std::unordered_map<std::string, int32_t> markers_;
    std::unordered_map<std::string, int32_t> props_;
};

} // namespace sarp::bridge
