#include "sarp_bridge_component.hpp"
#include "cp1251_transcoder.hpp"
#include "http_worker_pool.hpp"
#include "sa_mapping_registry.hpp"

#include <cstdlib>
#include <fstream>
#include <sstream>
#include <string>

namespace
{
std::string trim(std::string s)
{
    while (!s.empty() && (s.front() == ' ' || s.front() == '\t' || s.front() == '\r' || s.front() == '\n'))
        s.erase(s.begin());
    while (!s.empty() && (s.back() == ' ' || s.back() == '\t' || s.back() == '\r' || s.back() == '\n'))
        s.pop_back();
    return s;
}
} // namespace

extern "C"
{

bool SarpBridge_Initialize(const char *iniFilePath, const char *mappingJsonPath)
{
    std::string engineUrl = "http://sarp-nginx:80/api/v1";
    std::string realmId = "sa_main";
    std::string bridgeSecret = "sarp_bridge_shared_hmac_secret_2026";
    size_t workers = 8;
    int64_t timeoutMs = 5000;
    std::string mappingPath = (mappingJsonPath != nullptr && mappingJsonPath[0] != '\0')
                                  ? std::string(mappingJsonPath)
                                  : "scriptfiles/sa_mapping.json";

    if (const char *envUrl = std::getenv("SARP_ENGINE_URL")) engineUrl = envUrl;
    if (const char *envRealm = std::getenv("SARP_REALM_ID")) realmId = envRealm;
    if (const char *envSecret = std::getenv("SARP_BRIDGE_SECRET")) bridgeSecret = envSecret;

    if (iniFilePath != nullptr && iniFilePath[0] != '\0')
    {
        std::ifstream ifs(iniFilePath);
        std::string line;
        while (std::getline(ifs, line))
        {
            auto eq = line.find('=');
            if (eq == std::string::npos) continue;
            std::string k = trim(line.substr(0, eq));
            std::string v = trim(line.substr(eq + 1));
            if (k == "engine_url" && !v.empty()) engineUrl = v;
            else if (k == "realm_id" && !v.empty()) realmId = v;
            else if (k == "bridge_secret" && !v.empty()) bridgeSecret = v;
            else if (k == "worker_threads" && !v.empty()) workers = static_cast<size_t>(std::stoul(v));
            else if (k == "timeout_ms" && !v.empty()) timeoutMs = std::stoll(v);
            else if (k == "mapping_file" && !v.empty()) mappingPath = v;
        }
    }

    (void)sarp::bridge::SaMappingRegistry::instance().loadFromFile(mappingPath);
    sarp::bridge::HttpWorkerPool::instance().start(engineUrl, realmId, bridgeSecret, workers, timeoutMs);
    return true;
}

void SarpBridge_Shutdown()
{
    sarp::bridge::HttpWorkerPool::instance().stop();
}

uint64_t SarpBridge_RequestAsync(
    int32_t playerId,
    int32_t sessionToken,
    const char *httpMethod,
    const char *endpoint,
    const char *payloadCp1251,
    const char *pawnCallback)
{
    return sarp::bridge::HttpWorkerPool::instance().enqueueRequest(
        playerId,
        sessionToken,
        httpMethod != nullptr ? httpMethod : "POST",
        endpoint != nullptr ? endpoint : "/health",
        payloadCp1251 != nullptr ? payloadCp1251 : "{}",
        pawnCallback != nullptr ? pawnCallback : "OnEngineBridgeResponse");
}

int32_t SarpBridge_ResolveWeaponId(const char *weaponCode)
{
    return sarp::bridge::SaMappingRegistry::instance().resolveWeaponId(weaponCode != nullptr ? weaponCode : "NONE");
}

int32_t SarpBridge_ResolveSkinId(const char *outfitCode, int32_t gender)
{
    return sarp::bridge::SaMappingRegistry::instance().resolveSkinId(
        outfitCode != nullptr ? outfitCode : "OUTFIT_UNDERWEAR_MALE", gender);
}

int32_t SarpBridge_ResolveFightingStyleId(const char *styleCode)
{
    return sarp::bridge::SaMappingRegistry::instance().resolveFightingStyleId(
        styleCode != nullptr ? styleCode : "STYLE_NORMAL");
}

int32_t SarpBridge_ResolveInteriorId(const char *interiorCode)
{
    return sarp::bridge::SaMappingRegistry::instance().resolveInteriorId(
        interiorCode != nullptr ? interiorCode : "EXT_WORLD");
}

int32_t SarpBridge_ResolveVehicleModelId(const char *modelCode)
{
    return sarp::bridge::SaMappingRegistry::instance().resolveVehicleModelId(
        modelCode != nullptr ? modelCode : "VEH_LANDSTALKER");
}

} // extern "C"
