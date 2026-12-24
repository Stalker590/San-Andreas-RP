#include "sarp_bridge_component.hpp"
#include "cp1251_transcoder.hpp"
#include "http_worker_pool.hpp"
#include "sa_mapping_registry.hpp"

#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <string>
#include <vector>

// =============================================================================
//  1. MINIMAL SELF-CONTAINED SA-MP AMX PLUGIN SDK ABI DEFINITIONS (32-bit cell)
// =============================================================================

#if defined(__GNUC__)
    #define SARP_PLUGIN_EXPORT __attribute__((visibility("default")))
    #if defined(__i386__)
        #define SARP_CDECL __attribute__((cdecl))
    #else
        #define SARP_CDECL
    #endif
#else
    #define SARP_PLUGIN_EXPORT
    #define SARP_CDECL
#endif

using cell = int32_t;
using ucell = uint32_t;

struct tagAMX;
using AMX = tagAMX;
using AMX_NATIVE = cell(SARP_CDECL *)(AMX *amx, const cell *params);

#pragma pack(push, 1)
struct AMX_NATIVE_INFO
{
    const char *name;
    AMX_NATIVE func;
};
#pragma pack(pop)

enum
{
    SUPPORTS_VERSION = 0x0200,
    SUPPORTS_AMX_NATIVES = 0x10000,
    SUPPORTS_PROCESS_TICK = 0x20000,

    PLUGIN_DATA_LOGPRINTF = 0x00,
    PLUGIN_DATA_AMX_EXPORTS = 0x10,

    PLUGIN_AMX_EXPORT_Exec = 7,
    PLUGIN_AMX_EXPORT_FindPublic = 9,
    PLUGIN_AMX_EXPORT_GetAddr = 13,
    PLUGIN_AMX_EXPORT_GetString = 17,
    PLUGIN_AMX_EXPORT_Push = 29,
    PLUGIN_AMX_EXPORT_PushString = 31,
    PLUGIN_AMX_EXPORT_Register = 33,
    PLUGIN_AMX_EXPORT_Release = 34,
    PLUGIN_AMX_EXPORT_SetString = 37,
    PLUGIN_AMX_EXPORT_StrLen = 39,

    AMX_ERR_NONE = 0
};

using logprintf_t = void (*)(const char *format, ...);
using amx_Exec_t = int(SARP_CDECL *)(AMX *amx, cell *retval, int index);
using amx_FindPublic_t = int(SARP_CDECL *)(AMX *amx, const char *funcname, int *index);
using amx_GetAddr_t = int(SARP_CDECL *)(AMX *amx, cell amx_addr, cell **phys_addr);
using amx_GetString_t = int(SARP_CDECL *)(char *dest, const cell *source, int use_wchar, size_t size);
using amx_Push_t = int(SARP_CDECL *)(AMX *amx, cell value);
using amx_PushString_t = int(SARP_CDECL *)(AMX *amx, cell *amx_addr, cell **phys_addr, const char *string, int pack, int use_wchar);
using amx_Register_t = int(SARP_CDECL *)(AMX *amx, const AMX_NATIVE_INFO *nativelist, int number);
using amx_Release_t = int(SARP_CDECL *)(AMX *amx, cell amx_addr);
using amx_SetString_t = int(SARP_CDECL *)(cell *dest, const char *source, int pack, int use_wchar, size_t size);
using amx_StrLen_t = int(SARP_CDECL *)(const cell *cstring, int *length);

// =============================================================================
//  2. OPEN.MP v1.6.7 COMPONENT ABI WRAPPER (FOR /opt/omp-server/components/)
// =============================================================================

namespace
{

struct OmpStringView
{
    const char *data;
    size_t size;
};

struct OmpSemanticVersion
{
    uint8_t major;
    uint8_t minor;
    uint8_t patch;
    uint16_t prerel;
};

struct OmpIExtensible
{
    uint32_t rhHashLo{0x1a85ec53U};
    uint32_t rhHashHi{0xc4ceb9feU};
    void *rhKeyVals{nullptr};
    uint8_t *rhInfo{nullptr};
    uint32_t rhNumElements{0};
    uint32_t rhMask{0};
    uint32_t rhMaxNumElementsAllowed{0};
    uint32_t rhInfoInc{0x20U};
    uint32_t rhInfoHashShift{0};

    OmpIExtensible()
    {
        rhKeyVals = &rhMask;
        rhInfo = reinterpret_cast<uint8_t *>(&rhMask);
    }

    virtual void *getExtension(uint64_t) { return nullptr; }
    virtual bool addExtension(void *, bool) { return false; }
    virtual bool removeExtension(void *) { return false; }
    virtual bool removeExtension(uint64_t) { return false; }
    virtual ~OmpIExtensible() = default;
};
static_assert(sizeof(void *) != 4 || sizeof(OmpIExtensible) == 40, "32-bit open.mp IExtensible ABI size must be 40 bytes");

struct OmpIUIDProvider
{
    virtual uint64_t getUID() = 0;
};

struct OmpIComponent : public OmpIExtensible, public OmpIUIDProvider
{
    virtual int supportedVersion() const { return 1; }
    virtual OmpStringView componentName() const = 0;
    virtual int componentType() const { return 0; }
    virtual OmpSemanticVersion componentVersion() const = 0;
    virtual void onLoad(void *core) = 0;
    virtual void onInit(void *components) { (void)components; }
    virtual void onReady() {}
    virtual void onFree(OmpIComponent *component) { (void)component; }
    virtual void provideConfiguration(void *logger, void *config, bool reload)
    {
        (void)logger;
        (void)config;
        (void)reload;
    }
    virtual void free() = 0;
    virtual void reset() = 0;
};

class SarpBridgeOmpComponent final : public OmpIComponent
{
public:
    OmpStringView componentName() const override
    {
        static constexpr const char kName[] = "sarp_bridge";
        return OmpStringView{kName, sizeof(kName) - 1};
    }

    OmpSemanticVersion componentVersion() const override
    {
        return OmpSemanticVersion{1, 2, 0, 0};
    }

    void onLoad(void *core) override
    {
        (void)core;
        SarpBridge_Initialize("scriptfiles/sarp_bridge.ini", "scriptfiles/sa_mapping.json");
    }

    void free() override
    {
        delete this;
    }

    void reset() override {}

    uint64_t getUID() override
    {
        return 0x5341525042524447ULL; // "SARPBRDG"
    }
};

// =============================================================================
//  3. INTERNAL BRIDGE RUNTIME STATE & HELPERS
// =============================================================================

logprintf_t gLogPrintf = nullptr;
void **gAmxExports = nullptr;
std::vector<AMX *> gLoadedAmxList;
std::atomic<bool> gBridgeInitialized{false};
std::atomic<bool> gEngineConnected{false};
sarp::bridge::AsyncHttpResponse gSyncResponseHolder;
const sarp::bridge::AsyncHttpResponse *gActiveResponse = nullptr;

inline cell floatToCell(float val)
{
    cell out = 0;
    std::memcpy(&out, &val, sizeof(cell));
    return out;
}

inline float cellToFloat(cell val)
{
    float out = 0.0f;
    std::memcpy(&out, &val, sizeof(float));
    return out;
}

std::string trim(std::string s)
{
    while (!s.empty() && (s.front() == ' ' || s.front() == '\t' || s.front() == '\r' || s.front() == '\n'))
        s.erase(s.begin());
    while (!s.empty() && (s.back() == ' ' || s.back() == '\t' || s.back() == '\r' || s.back() == '\n'))
        s.pop_back();
    return s;
}

std::string readAmxString(AMX *amx, cell amxAddr)
{
    if (gAmxExports == nullptr) return {};
    auto getAddr = reinterpret_cast<amx_GetAddr_t>(gAmxExports[PLUGIN_AMX_EXPORT_GetAddr]);
    auto strLen = reinterpret_cast<amx_StrLen_t>(gAmxExports[PLUGIN_AMX_EXPORT_StrLen]);
    auto getStr = reinterpret_cast<amx_GetString_t>(gAmxExports[PLUGIN_AMX_EXPORT_GetString]);

    cell *physAddr = nullptr;
    if (getAddr(amx, amxAddr, &physAddr) != AMX_ERR_NONE || physAddr == nullptr)
    {
        return {};
    }
    int len = 0;
    strLen(physAddr, &len);
    if (len <= 0)
    {
        return {};
    }
    std::string buf(static_cast<size_t>(len) + 1, '\0');
    getStr(buf.data(), physAddr, 0, buf.size());
    buf.resize(std::strlen(buf.c_str()));
    return buf;
}

void writeAmxString(AMX *amx, cell destAddr, const std::string &str, cell maxLen)
{
    if (gAmxExports == nullptr || maxLen <= 0) return;
    auto getAddr = reinterpret_cast<amx_GetAddr_t>(gAmxExports[PLUGIN_AMX_EXPORT_GetAddr]);
    auto setStr = reinterpret_cast<amx_SetString_t>(gAmxExports[PLUGIN_AMX_EXPORT_SetString]);

    cell *physAddr = nullptr;
    if (getAddr(amx, destAddr, &physAddr) == AMX_ERR_NONE && physAddr != nullptr)
    {
        setStr(physAddr, str.c_str(), 0, 0, static_cast<size_t>(maxLen));
    }
}

const nlohmann::json *resolveJsonPath(const nlohmann::json &root, const std::string &path)
{
    if (!root.is_object() || path.empty()) return nullptr;
    auto dotPos = path.find('.');
    if (dotPos == std::string::npos)
    {
        auto it = root.find(path);
        return (it != root.end()) ? &(*it) : nullptr;
    }

    const nlohmann::json *cur = &root;
    size_t start = 0;
    while (start < path.size())
    {
        size_t nextDot = path.find('.', start);
        std::string part = (nextDot == std::string::npos)
                               ? path.substr(start)
                               : path.substr(start, nextDot - start);
        if (!cur->is_object()) return nullptr;
        auto it = cur->find(part);
        if (it == cur->end()) return nullptr;
        cur = &(*it);
        if (nextDot == std::string::npos) break;
        start = nextDot + 1;
    }
    return cur;
}

int32_t jsonToInt32(const nlohmann::json *j, int32_t defVal)
{
    if (j == nullptr || j->is_null()) return defVal;
    if (j->is_number_integer())
    {
        int64_t v = j->get<int64_t>();
        if (v > 2147483647LL) return 2147483647;
        if (v < -2147483648LL) return static_cast<int32_t>(-2147483648LL);
        return static_cast<int32_t>(v);
    }
    if (j->is_number_float())
    {
        return static_cast<int32_t>(std::llround(j->get<double>()));
    }
    if (j->is_boolean())
    {
        return j->get<bool>() ? 1 : 0;
    }
    if (j->is_string())
    {
        const std::string &s = j->get_ref<const std::string &>();
        if (s.empty()) return defVal;
        if (s == "true" || s == "TRUE" || s == "t") return 1;
        if (s == "false" || s == "FALSE" || s == "f") return 0;
        return static_cast<int32_t>(std::strtoll(s.c_str(), nullptr, 10));
    }
    return defVal;
}

float jsonToFloat(const nlohmann::json *j, float defVal)
{
    if (j == nullptr || j->is_null()) return defVal;
    if (j->is_number())
    {
        return static_cast<float>(j->get<double>());
    }
    if (j->is_string())
    {
        const std::string &s = j->get_ref<const std::string &>();
        if (s.empty()) return defVal;
        return std::strtof(s.c_str(), nullptr);
    }
    return defVal;
}

std::string jsonToCp1251String(const nlohmann::json *j)
{
    if (j == nullptr || j->is_null()) return {};
    if (j->is_string())
    {
        return sarp::bridge::Utf8ToCp1251(j->get_ref<const std::string &>());
    }
    if (j->is_boolean())
    {
        return j->get<bool>() ? "1" : "0";
    }
    if (j->is_number_integer())
    {
        return std::to_string(j->get<int64_t>());
    }
    if (j->is_number_float())
    {
        return std::to_string(j->get<double>());
    }
    return sarp::bridge::Utf8ToCp1251(j->dump());
}

std::string escapeCp1251ForJson(const std::string &src)
{
    std::string out;
    out.reserve(src.size() + 16);
    for (unsigned char ch : src)
    {
        switch (ch)
        {
            case '\"': out += "\\\""; break;
            case '\\': out += "\\\\"; break;
            case '\n': out += "\\n"; break;
            case '\r': out += "\\r"; break;
            case '\t': out += "\\t"; break;
            default:
                if (ch >= 0x20)
                {
                    out.push_back(static_cast<char>(ch));
                }
                break;
        }
    }
    return out;
}

// =============================================================================
//  4. PAWN NATIVE IMPLEMENTATIONS (SarpBridge_*)
// =============================================================================

cell SARP_CDECL n_SarpBridge_IsLoaded(AMX *, const cell *)
{
    return 1;
}

cell SARP_CDECL n_SarpBridge_HealthCheck(AMX *, const cell *)
{
    if (!gBridgeInitialized.load())
    {
        SarpBridge_Initialize("scriptfiles/sarp_bridge.ini", "scriptfiles/sa_mapping.json");
    }
    gSyncResponseHolder = sarp::bridge::HttpWorkerPool::instance().performSyncRequest("GET", "/health", "");
    gActiveResponse = &gSyncResponseHolder;
    bool ok = (gSyncResponseHolder.httpStatus >= 200 &&
               gSyncResponseHolder.httpStatus < 300 &&
               gSyncResponseHolder.parsedJson.is_object() &&
               gSyncResponseHolder.parsedJson.value("ok", false));
    gEngineConnected.store(ok);
    return ok ? 1 : 0;
}

cell SARP_CDECL n_SarpBridge_IsConnected(AMX *, const cell *)
{
    return gEngineConnected.load() ? 1 : 0;
}

cell SARP_CDECL n_SarpBridge_PendingCount(AMX *, const cell *)
{
    return static_cast<cell>(sarp::bridge::HttpWorkerPool::instance().pendingCount());
}

// native SarpBridge_CallSyncInit(const method[], const endpoint[], const json_payload_cp1251[] = "{}");
cell SARP_CDECL n_SarpBridge_CallSyncInit(AMX *amx, const cell *params)
{
    if (params[0] < static_cast<cell>(3 * sizeof(cell))) return 0;
    if (!gBridgeInitialized.load())
    {
        SarpBridge_Initialize("scriptfiles/sarp_bridge.ini", "scriptfiles/sa_mapping.json");
    }

    std::string method = readAmxString(amx, params[1]);
    std::string endpoint = readAmxString(amx, params[2]);
    std::string payload = readAmxString(amx, params[3]);

    gSyncResponseHolder = sarp::bridge::HttpWorkerPool::instance().performSyncRequest(method, endpoint, payload);
    gActiveResponse = &gSyncResponseHolder;
    if (gSyncResponseHolder.httpStatus >= 200 && gSyncResponseHolder.httpStatus < 500)
    {
        gEngineConnected.store(true);
    }
    return static_cast<cell>(gSyncResponseHolder.httpStatus);
}

// native SarpBridge_RequestAsync(playerid, session_token, const method[], const endpoint[], const json_payload_cp1251[], const callback[] = "", const format[] = "", {Float,_}:...);
cell SARP_CDECL n_SarpBridge_RequestAsync(AMX *amx, const cell *params)
{
    if (params[0] < static_cast<cell>(5 * sizeof(cell))) return 0;
    if (!gBridgeInitialized.load())
    {
        SarpBridge_Initialize("scriptfiles/sarp_bridge.ini", "scriptfiles/sa_mapping.json");
    }

    const int numArgs = static_cast<int>(params[0] / sizeof(cell));
    sarp::bridge::AsyncHttpRequest req;
    req.playerId = static_cast<int32_t>(params[1]);
    req.sessionToken = static_cast<int32_t>(params[2]);
    req.httpMethod = readAmxString(amx, params[3]);
    req.endpoint = readAmxString(amx, params[4]);
    req.payloadCp1251 = readAmxString(amx, params[5]);
    if (numArgs >= 6)
    {
        req.pawnCallback = readAmxString(amx, params[6]);
    }
    if (numArgs >= 7)
    {
        std::string fmt = readAmxString(amx, params[7]);
        if (!fmt.empty())
        {
            req.hasCustomArgs = true;
            auto getAddr = reinterpret_cast<amx_GetAddr_t>(gAmxExports[PLUGIN_AMX_EXPORT_GetAddr]);
            int paramIdx = 8;
            for (char spec : fmt)
            {
                if (paramIdx > numArgs) break;
                sarp::bridge::CallbackParam cp;
                if (spec == 's' || spec == 'S')
                {
                    cp.kind = sarp::bridge::CallbackParam::Kind::String;
                    cp.strValue = readAmxString(amx, params[paramIdx]);
                }
                else
                {
                    cp.kind = sarp::bridge::CallbackParam::Kind::Cell;
                    cell *phys = nullptr;
                    if (getAddr(amx, params[paramIdx], &phys) == AMX_ERR_NONE && phys != nullptr)
                    {
                        cp.cellValue = *phys;
                    }
                }
                req.customArgs.push_back(std::move(cp));
                ++paramIdx;
            }
        }
    }

    uint64_t reqId = sarp::bridge::HttpWorkerPool::instance().enqueueRequest(std::move(req));
    return static_cast<cell>(reqId & 0x7FFFFFFFULL);
}

cell SARP_CDECL n_SarpBridge_RespOk(AMX *, const cell *)
{
    if (gActiveResponse == nullptr) return 0;
    bool ok = (gActiveResponse->httpStatus >= 200 &&
               gActiveResponse->httpStatus < 300 &&
               gActiveResponse->parsedJson.is_object() &&
               gActiveResponse->parsedJson.value("ok", false));
    return ok ? 1 : 0;
}

cell SARP_CDECL n_SarpBridge_RespStatus(AMX *, const cell *)
{
    return (gActiveResponse != nullptr) ? static_cast<cell>(gActiveResponse->httpStatus) : 0;
}

cell SARP_CDECL n_SarpBridge_RespInsertId(AMX *, const cell *)
{
    if (gActiveResponse == nullptr || !gActiveResponse->parsedJson.is_object()) return 0;
    static constexpr const char *kIdKeys[] = {
        "insert_id", "id", "account_id", "char_id", "storage_id",
        "item_instance_id", "dst_item_id", "session_id", "enterprise_id",
        "property_id", "vehicle_id", "org_id", "role_id", "punishment_id", "contract_id"
    };
    for (const char *k : kIdKeys)
    {
        auto it = gActiveResponse->parsedJson.find(k);
        if (it != gActiveResponse->parsedJson.end() && !it->is_null())
        {
            int32_t v = jsonToInt32(&(*it), 0);
            if (v > 0) return v;
        }
    }
    return 0;
}

cell SARP_CDECL n_SarpBridge_RespGetInt(AMX *amx, const cell *params)
{
    if (params[0] < static_cast<cell>(1 * sizeof(cell))) return 0;
    int32_t defVal = (params[0] >= static_cast<cell>(2 * sizeof(cell))) ? params[2] : 0;
    if (gActiveResponse == nullptr) return defVal;
    std::string key = readAmxString(amx, params[1]);
    return jsonToInt32(resolveJsonPath(gActiveResponse->parsedJson, key), defVal);
}

cell SARP_CDECL n_SarpBridge_RespGetFloat(AMX *amx, const cell *params)
{
    if (params[0] < static_cast<cell>(1 * sizeof(cell))) return floatToCell(0.0f);
    float defVal = (params[0] >= static_cast<cell>(2 * sizeof(cell))) ? cellToFloat(params[2]) : 0.0f;
    if (gActiveResponse == nullptr) return floatToCell(defVal);
    std::string key = readAmxString(amx, params[1]);
    return floatToCell(jsonToFloat(resolveJsonPath(gActiveResponse->parsedJson, key), defVal));
}

cell SARP_CDECL n_SarpBridge_RespGetString(AMX *amx, const cell *params)
{
    if (params[0] < static_cast<cell>(3 * sizeof(cell))) return 0;
    std::string val;
    if (gActiveResponse != nullptr)
    {
        std::string key = readAmxString(amx, params[1]);
        val = jsonToCp1251String(resolveJsonPath(gActiveResponse->parsedJson, key));
    }
    writeAmxString(amx, params[2], val, params[3]);
    return static_cast<cell>(val.size());
}

cell SARP_CDECL n_SarpBridge_RespArraySize(AMX *amx, const cell *params)
{
    if (gActiveResponse == nullptr || !gActiveResponse->parsedJson.is_object()) return 0;
    std::string arrKey = (params[0] >= static_cast<cell>(1 * sizeof(cell))) ? readAmxString(amx, params[1]) : "rows";
    if (arrKey.empty()) arrKey = "rows";
    const nlohmann::json *arr = resolveJsonPath(gActiveResponse->parsedJson, arrKey);
    if (arr != nullptr && arr->is_array())
    {
        return static_cast<cell>(arr->size());
    }
    return 0;
}

cell SARP_CDECL n_SarpBridge_RespArrayGetInt(AMX *amx, const cell *params)
{
    if (params[0] < static_cast<cell>(3 * sizeof(cell))) return 0;
    int32_t defVal = (params[0] >= static_cast<cell>(4 * sizeof(cell))) ? params[4] : 0;
    if (gActiveResponse == nullptr) return defVal;

    std::string arrKey = readAmxString(amx, params[1]);
    if (arrKey.empty()) arrKey = "rows";
    int idx = static_cast<int>(params[2]);
    std::string field = readAmxString(amx, params[3]);

    const nlohmann::json *arr = resolveJsonPath(gActiveResponse->parsedJson, arrKey);
    if (arr == nullptr || !arr->is_array() || idx < 0 || static_cast<size_t>(idx) >= arr->size())
    {
        return defVal;
    }
    return jsonToInt32(resolveJsonPath((*arr)[static_cast<size_t>(idx)], field), defVal);
}

cell SARP_CDECL n_SarpBridge_RespArrayGetFloat(AMX *amx, const cell *params)
{
    if (params[0] < static_cast<cell>(3 * sizeof(cell))) return floatToCell(0.0f);
    float defVal = (params[0] >= static_cast<cell>(4 * sizeof(cell))) ? cellToFloat(params[4]) : 0.0f;
    if (gActiveResponse == nullptr) return floatToCell(defVal);

    std::string arrKey = readAmxString(amx, params[1]);
    if (arrKey.empty()) arrKey = "rows";
    int idx = static_cast<int>(params[2]);
    std::string field = readAmxString(amx, params[3]);

    const nlohmann::json *arr = resolveJsonPath(gActiveResponse->parsedJson, arrKey);
    if (arr == nullptr || !arr->is_array() || idx < 0 || static_cast<size_t>(idx) >= arr->size())
    {
        return floatToCell(defVal);
    }
    return floatToCell(jsonToFloat(resolveJsonPath((*arr)[static_cast<size_t>(idx)], field), defVal));
}

cell SARP_CDECL n_SarpBridge_RespArrayGetString(AMX *amx, const cell *params)
{
    if (params[0] < static_cast<cell>(5 * sizeof(cell))) return 0;
    std::string val;
    if (gActiveResponse != nullptr)
    {
        std::string arrKey = readAmxString(amx, params[1]);
        if (arrKey.empty()) arrKey = "rows";
        int idx = static_cast<int>(params[2]);
        std::string field = readAmxString(amx, params[3]);

        const nlohmann::json *arr = resolveJsonPath(gActiveResponse->parsedJson, arrKey);
        if (arr != nullptr && arr->is_array() && idx >= 0 && static_cast<size_t>(idx) < arr->size())
        {
            val = jsonToCp1251String(resolveJsonPath((*arr)[static_cast<size_t>(idx)], field));
        }
    }
    writeAmxString(amx, params[4], val, params[5]);
    return static_cast<cell>(val.size());
}

cell SARP_CDECL n_SarpBridge_EscapeJson(AMX *amx, const cell *params)
{
    if (params[0] < static_cast<cell>(3 * sizeof(cell))) return 0;
    std::string escaped = escapeCp1251ForJson(readAmxString(amx, params[1]));
    writeAmxString(amx, params[2], escaped, params[3]);
    return static_cast<cell>(escaped.size());
}

cell SARP_CDECL n_SarpBridge_ResolveWeaponId(AMX *amx, const cell *params)
{
    return SarpBridge_ResolveWeaponId(readAmxString(amx, params[1]).c_str());
}

cell SARP_CDECL n_SarpBridge_ResolveSkinId(AMX *amx, const cell *params)
{
    int32_t gender = (params[0] >= static_cast<cell>(2 * sizeof(cell))) ? params[2] : 1;
    return SarpBridge_ResolveSkinId(readAmxString(amx, params[1]).c_str(), gender);
}

cell SARP_CDECL n_SarpBridge_ResolveFightingStyleId(AMX *amx, const cell *params)
{
    return SarpBridge_ResolveFightingStyleId(readAmxString(amx, params[1]).c_str());
}

cell SARP_CDECL n_SarpBridge_ResolveInteriorId(AMX *amx, const cell *params)
{
    return SarpBridge_ResolveInteriorId(readAmxString(amx, params[1]).c_str());
}

cell SARP_CDECL n_SarpBridge_ResolveVehicleModelId(AMX *amx, const cell *params)
{
    return SarpBridge_ResolveVehicleModelId(readAmxString(amx, params[1]).c_str());
}

cell SARP_CDECL n_SarpBridge_ResolveMarkerModelId(AMX *amx, const cell *params)
{
    return SarpBridge_ResolveMarkerModelId(readAmxString(amx, params[1]).c_str());
}

cell SARP_CDECL n_SarpBridge_ResolvePropModelId(AMX *amx, const cell *params)
{
    return SarpBridge_ResolvePropModelId(readAmxString(amx, params[1]).c_str());
}

cell SARP_CDECL n_SarpBridge_EncodeWeaponCode(AMX *amx, const cell *params)
{
    std::string code = sarp::bridge::SaMappingRegistry::instance().encodeWeaponCode(params[1]);
    writeAmxString(amx, params[2], code, params[3]);
    return 1;
}

cell SARP_CDECL n_SarpBridge_EncodeSkinCode(AMX *amx, const cell *params)
{
    std::string code = sarp::bridge::SaMappingRegistry::instance().encodeSkinCode(params[1]);
    writeAmxString(amx, params[2], code, params[3]);
    return 1;
}

cell SARP_CDECL n_SarpBridge_EncodeFightingStyleCode(AMX *amx, const cell *params)
{
    std::string code = sarp::bridge::SaMappingRegistry::instance().encodeFightingStyleCode(params[1]);
    writeAmxString(amx, params[2], code, params[3]);
    return 1;
}

cell SARP_CDECL n_SarpBridge_EncodeInteriorCode(AMX *amx, const cell *params)
{
    std::string code = sarp::bridge::SaMappingRegistry::instance().encodeInteriorCode(params[1]);
    writeAmxString(amx, params[2], code, params[3]);
    return 1;
}

cell SARP_CDECL n_SarpBridge_EncodeVehicleModelCode(AMX *amx, const cell *params)
{
    std::string code = sarp::bridge::SaMappingRegistry::instance().encodeVehicleModelCode(params[1]);
    writeAmxString(amx, params[2], code, params[3]);
    return 1;
}

cell SARP_CDECL n_SarpBridge_EncodeMarkerCode(AMX *amx, const cell *params)
{
    std::string code = sarp::bridge::SaMappingRegistry::instance().encodeMarkerCode(params[1]);
    writeAmxString(amx, params[2], code, params[3]);
    return 1;
}

cell SARP_CDECL n_SarpBridge_EncodePropCode(AMX *amx, const cell *params)
{
    std::string code = sarp::bridge::SaMappingRegistry::instance().encodePropCode(params[1]);
    writeAmxString(amx, params[2], code, params[3]);
    return 1;
}

const AMX_NATIVE_INFO kBridgeNatives[] = {
    {"SarpBridge_IsLoaded", n_SarpBridge_IsLoaded},
    {"SarpBridge_HealthCheck", n_SarpBridge_HealthCheck},
    {"SarpBridge_IsConnected", n_SarpBridge_IsConnected},
    {"SarpBridge_PendingCount", n_SarpBridge_PendingCount},
    {"SarpBridge_CallSyncInit", n_SarpBridge_CallSyncInit},
    {"SarpBridge_RequestAsync", n_SarpBridge_RequestAsync},
    {"SarpBridge_RespOk", n_SarpBridge_RespOk},
    {"SarpBridge_RespStatus", n_SarpBridge_RespStatus},
    {"SarpBridge_RespInsertId", n_SarpBridge_RespInsertId},
    {"SarpBridge_RespGetInt", n_SarpBridge_RespGetInt},
    {"SarpBridge_RespGetFloat", n_SarpBridge_RespGetFloat},
    {"SarpBridge_RespGetString", n_SarpBridge_RespGetString},
    {"SarpBridge_RespArraySize", n_SarpBridge_RespArraySize},
    {"SarpBridge_RespArrayGetInt", n_SarpBridge_RespArrayGetInt},
    {"SarpBridge_RespArrayGetFloat", n_SarpBridge_RespArrayGetFloat},
    {"SarpBridge_RespArrayGetString", n_SarpBridge_RespArrayGetString},
    {"SarpBridge_EscapeJson", n_SarpBridge_EscapeJson},
    {"SarpBridge_ResolveWeaponId", n_SarpBridge_ResolveWeaponId},
    {"SarpBridge_ResolveSkinId", n_SarpBridge_ResolveSkinId},
    {"SarpBridge_ResolveFightingStyleId", n_SarpBridge_ResolveFightingStyleId},
    {"SarpBridge_ResolveInteriorId", n_SarpBridge_ResolveInteriorId},
    {"SarpBridge_ResolveVehicleModelId", n_SarpBridge_ResolveVehicleModelId},
    {"SarpBridge_ResolveMarkerModelId", n_SarpBridge_ResolveMarkerModelId},
    {"SarpBridge_ResolvePropModelId", n_SarpBridge_ResolvePropModelId},
    {"SarpBridge_EncodeWeaponCode", n_SarpBridge_EncodeWeaponCode},
    {"SarpBridge_EncodeSkinCode", n_SarpBridge_EncodeSkinCode},
    {"SarpBridge_EncodeFightingStyleCode", n_SarpBridge_EncodeFightingStyleCode},
    {"SarpBridge_EncodeInteriorCode", n_SarpBridge_EncodeInteriorCode},
    {"SarpBridge_EncodeVehicleModelCode", n_SarpBridge_EncodeVehicleModelCode},
    {"SarpBridge_EncodeMarkerCode", n_SarpBridge_EncodeMarkerCode},
    {"SarpBridge_EncodePropCode", n_SarpBridge_EncodePropCode},
    {nullptr, nullptr}
};

} // namespace

// =============================================================================
//  5. EXPORTED C ENTRY POINTS (OPEN.MP COMPONENT + SA-MP AMX PLUGIN + C API)
// =============================================================================

extern "C"
{

SARP_PLUGIN_EXPORT OmpIComponent *ComponentEntryPoint()
{
    return new SarpBridgeOmpComponent();
}

SARP_PLUGIN_EXPORT unsigned int SARP_CDECL Supports()
{
    return SUPPORTS_VERSION | SUPPORTS_AMX_NATIVES | SUPPORTS_PROCESS_TICK;
}

SARP_PLUGIN_EXPORT bool SARP_CDECL Load(void **ppData)
{
    if (ppData != nullptr)
    {
        gLogPrintf = reinterpret_cast<logprintf_t>(ppData[PLUGIN_DATA_LOGPRINTF]);
        gAmxExports = static_cast<void **>(ppData[PLUGIN_DATA_AMX_EXPORTS]);
    }
    SarpBridge_Initialize("scriptfiles/sarp_bridge.ini", "scriptfiles/sa_mapping.json");
    if (gLogPrintf != nullptr)
    {
        gLogPrintf(
            "[sarp_bridge] Loaded C++20 async HTTP bridge v1.2.0 (url=%s, realm=%s).",
            sarp::bridge::HttpWorkerPool::instance().baseUrl().c_str(),
            sarp::bridge::HttpWorkerPool::instance().realmId().c_str());
    }
    return true;
}

SARP_PLUGIN_EXPORT void SARP_CDECL Unload()
{
    gLoadedAmxList.clear();
    SarpBridge_Shutdown();
}

SARP_PLUGIN_EXPORT int SARP_CDECL AmxLoad(AMX *amx)
{
    if (amx == nullptr || gAmxExports == nullptr) return 0;
    gLoadedAmxList.push_back(amx);
    auto reg = reinterpret_cast<amx_Register_t>(gAmxExports[PLUGIN_AMX_EXPORT_Register]);
    return reg(amx, kBridgeNatives, -1);
}

SARP_PLUGIN_EXPORT int SARP_CDECL AmxUnload(AMX *amx)
{
    gLoadedAmxList.erase(
        std::remove(gLoadedAmxList.begin(), gLoadedAmxList.end(), amx),
        gLoadedAmxList.end());
    return AMX_ERR_NONE;
}

SARP_PLUGIN_EXPORT void SARP_CDECL ProcessTick()
{
    if (gAmxExports == nullptr || gLoadedAmxList.empty())
    {
        return;
    }

    auto completed = sarp::bridge::HttpWorkerPool::instance().drainCompletedResponses(64);
    if (completed.empty())
    {
        return;
    }

    auto findPub = reinterpret_cast<amx_FindPublic_t>(gAmxExports[PLUGIN_AMX_EXPORT_FindPublic]);
    auto pushCell = reinterpret_cast<amx_Push_t>(gAmxExports[PLUGIN_AMX_EXPORT_Push]);
    auto pushStr = reinterpret_cast<amx_PushString_t>(gAmxExports[PLUGIN_AMX_EXPORT_PushString]);
    auto execAmx = reinterpret_cast<amx_Exec_t>(gAmxExports[PLUGIN_AMX_EXPORT_Exec]);
    auto releaseAmx = reinterpret_cast<amx_Release_t>(gAmxExports[PLUGIN_AMX_EXPORT_Release]);

    for (const auto &resp : completed)
    {
        if (resp.pawnCallback.empty())
        {
            continue;
        }

        gActiveResponse = &resp;
        for (AMX *amx : gLoadedAmxList)
        {
            int pubIdx = 0;
            if (findPub(amx, resp.pawnCallback.c_str(), &pubIdx) != AMX_ERR_NONE)
            {
                continue;
            }

            std::vector<cell> heapAddrs;
            if (resp.hasCustomArgs)
            {
                for (int i = static_cast<int>(resp.customArgs.size()) - 1; i >= 0; --i)
                {
                    const auto &arg = resp.customArgs[static_cast<size_t>(i)];
                    if (arg.kind == sarp::bridge::CallbackParam::Kind::String)
                    {
                        cell amxAddr = 0;
                        cell *phys = nullptr;
                        pushStr(amx, &amxAddr, &phys, arg.strValue.c_str(), 0, 0);
                        heapAddrs.push_back(amxAddr);
                    }
                    else
                    {
                        pushCell(amx, arg.cellValue);
                    }
                }
            }
            else
            {
                cell bodyAddr = 0;
                cell endpAddr = 0;
                cell *phys = nullptr;
                pushStr(amx, &bodyAddr, &phys, resp.bodyCp1251.c_str(), 0, 0);
                heapAddrs.push_back(bodyAddr);
                pushStr(amx, &endpAddr, &phys, resp.endpoint.c_str(), 0, 0);
                heapAddrs.push_back(endpAddr);
                pushCell(amx, static_cast<cell>(resp.httpStatus));
                pushCell(amx, static_cast<cell>(resp.sessionToken));
                pushCell(amx, static_cast<cell>(resp.playerId));
            }

            cell retVal = 0;
            execAmx(amx, &retVal, pubIdx);

            // Release in LIFO order (first allocated = lowest heap addr)
            if (!heapAddrs.empty())
            {
                releaseAmx(amx, heapAddrs.front());
            }
            break;
        }
        gActiveResponse = nullptr;
    }
}

bool SarpBridge_Initialize(const char *iniFilePath, const char *mappingJsonPath)
{
    if (gBridgeInitialized.exchange(true))
    {
        return true;
    }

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

    auto tryParseIni = [&](const std::string &path) -> bool {
        std::ifstream ifs(path);
        if (!ifs.is_open()) return false;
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
        return true;
    };

    if (iniFilePath == nullptr || !tryParseIni(iniFilePath))
    {
        (void)tryParseIni("sarp_bridge.ini");
    }

    (void)sarp::bridge::SaMappingRegistry::instance().loadFromFile(mappingPath);
    sarp::bridge::HttpWorkerPool::instance().start(engineUrl, realmId, bridgeSecret, workers, timeoutMs);
    return true;
}

void SarpBridge_Shutdown()
{
    if (!gBridgeInitialized.exchange(false))
    {
        return;
    }
    gEngineConnected.store(false);
    sarp::bridge::HttpWorkerPool::instance().stop();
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

int32_t SarpBridge_ResolveMarkerModelId(const char *markerCode)
{
    return sarp::bridge::SaMappingRegistry::instance().resolveMarkerModelId(
        markerCode != nullptr ? markerCode : "MARKER_DOLLAR_ICON");
}

int32_t SarpBridge_ResolvePropModelId(const char *propCode)
{
    return sarp::bridge::SaMappingRegistry::instance().resolvePropModelId(
        propCode != nullptr ? propCode : "PROP_DEFAULT_NODE");
}

} // extern "C"
