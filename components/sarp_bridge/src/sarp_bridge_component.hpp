#pragma once

#include <cstdint>

extern "C"
{

bool SarpBridge_Initialize(const char *iniFilePath, const char *mappingJsonPath);
void SarpBridge_Shutdown();

uint64_t SarpBridge_RequestAsync(
    int32_t playerId,
    int32_t sessionToken,
    const char *httpMethod,
    const char *endpoint,
    const char *payloadCp1251,
    const char *pawnCallback);

int32_t SarpBridge_ResolveWeaponId(const char *weaponCode);
int32_t SarpBridge_ResolveSkinId(const char *outfitCode, int32_t gender);
int32_t SarpBridge_ResolveFightingStyleId(const char *styleCode);
int32_t SarpBridge_ResolveInteriorId(const char *interiorCode);
int32_t SarpBridge_ResolveVehicleModelId(const char *modelCode);

} // extern "C"
