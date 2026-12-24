#pragma once

#include <cstdint>

extern "C"
{

bool SarpBridge_Initialize(const char *iniFilePath, const char *mappingJsonPath);
void SarpBridge_Shutdown();

int32_t SarpBridge_ResolveWeaponId(const char *weaponCode);
int32_t SarpBridge_ResolveSkinId(const char *outfitCode, int32_t gender);
int32_t SarpBridge_ResolveFightingStyleId(const char *styleCode);
int32_t SarpBridge_ResolveInteriorId(const char *interiorCode);
int32_t SarpBridge_ResolveVehicleModelId(const char *modelCode);
int32_t SarpBridge_ResolveMarkerModelId(const char *markerCode);
int32_t SarpBridge_ResolvePropModelId(const char *propCode);

} // extern "C"
