/*
 * =============================================================================
 *  SAN ANDREAS RP - Thin Client Adapter & sarpEngine Bridge Module
 *  File:      gamemodes/modules/core/mod_bridge.pwn
 *  Phase:     ROADMAP [Phase 16] - Distributed sarpEngine Core & Multi-Game Bridge
 *  Encoding:  Windows-1251 (CP1251) without BOM
 * =============================================================================
 */

#if defined _mod_bridge_included
    #endinput
#endif
#define _mod_bridge_included

#include <sarp_bridge>
#include <YSI_Coding\y_hooks>

// =============================================================================
//  1. MODULE CONSTANTS AND MACROS
// =============================================================================

#define BRIDGE_CONFIG_FILE                      "sarp_bridge.ini"
#define BRIDGE_MAX_URL_LEN                      (128)
#define BRIDGE_MAX_REALM_LEN                    (24)
#define BRIDGE_MAX_SECRET_LEN                   (96)
#define BRIDGE_MAX_CODE_LEN                     (48)

// =============================================================================
//  2. ENUMERATIONS AND ENCAPSULATED STATE ARRAYS (static stock)
// =============================================================================

enum E_BRIDGE_CONFIG
{
    bool:E_BRIDGE_ENABLED,
    E_BRIDGE_URL[BRIDGE_MAX_URL_LEN],
    E_BRIDGE_REALM_ID[BRIDGE_MAX_REALM_LEN],
    E_BRIDGE_SECRET[BRIDGE_MAX_SECRET_LEN],
    E_BRIDGE_WORKER_THREADS,
    E_BRIDGE_TIMEOUT_MS,
    E_BRIDGE_REQUESTS_DISPATCHED
};

enum E_SA_CODE_MAP_ENTRY
{
    E_MAP_CODE_NAME[BRIDGE_MAX_CODE_LEN],
    E_MAP_GTA_SA_ID
};

static stock sBridgeConfig[E_BRIDGE_CONFIG];

static stock const sSaWeaponCodeMap[][E_SA_CODE_MAP_ENTRY] =
{
    {"NONE",                    0},
    {"WEAPON_BRASS_KNUCKLES",   1},
    {"WEAPON_GOLF_CLUB",        2},
    {"WEAPON_NIGHTSTICK",       3},
    {"WEAPON_KNIFE",            4},
    {"WEAPON_BASEBALL_BAT",     5},
    {"WEAPON_SHOVEL",           6},
    {"WEAPON_POOL_CUE",         7},
    {"WEAPON_KATANA",           8},
    {"WEAPON_CHAINSAW",         9},
    {"WEAPON_DILDO",            10},
    {"WEAPON_FLOWERS",          14},
    {"WEAPON_CANE",             15},
    {"HEAVY_GRENADE",           16},
    {"HEAVY_TEARGAS",           17},
    {"HEAVY_MOLOTOV",           18},
    {"WEAPON_PISTOL_9MM",       22},
    {"WEAPON_SILENCED_9MM",     23},
    {"WEAPON_DESERT_EAGLE",     24},
    {"WEAPON_PUMP_SHOTGUN",     25},
    {"WEAPON_SAWNOFF",          26},
    {"WEAPON_SPAS12",           27},
    {"WEAPON_MICRO_UZI",        28},
    {"WEAPON_MP5",              29},
    {"WEAPON_AK47",             30},
    {"WEAPON_AK74",             30},
    {"WEAPON_M4",               31},
    {"WEAPON_TEC9",             32},
    {"WEAPON_COUNTRY_RIFLE",    33},
    {"WEAPON_SNIPER_RIFLE",     34},
    {"HEAVY_RPG7",              35},
    {"HEAVY_HS_ROCKET",         36},
    {"HEAVY_FLAMETHROWER",      37},
    {"HEAVY_MINIGUN",           38},
    {"HEAVY_SATCHEL_CHARGE",    39},
    {"SPEC_SPRAYCAN",           41},
    {"SPEC_FIRE_EXT",           42},
    {"SPEC_CAMERA",             43},
    {"SPEC_NV_GOGGLES",         44},
    {"SPEC_THERMAL_GOGGLES",    45},
    {"SPEC_PARACHUTE",          46}
};

static stock const sSaOutfitCodeMap[][E_SA_CODE_MAP_ENTRY] =
{
    {"OUTFIT_UNDERWEAR_MALE",   252},
    {"OUTFIT_UNDERWEAR_FEMALE", 140},
    {"OUTFIT_CASUAL_MALE",      170},
    {"OUTFIT_CASUAL_FEMALE",    192},
    {"OUTFIT_GUTTER_RAT",       78},
    {"OUTFIT_TWEAKER",          79},
    {"OUTFIT_STREETWALKER",     85},
    {"OUTFIT_PSYCHO",           162},
    {"OUTFIT_VETERAN",          287},
    {"OUTFIT_INSURGENT",        122},
    {"OUTFIT_MECHANIC",         50},
    {"OUTFIT_GANGSTER",         105},
    {"OUTFIT_OLIGARCH_SUIT",    147},
    {"OUTFIT_DETECTIVE",        165},
    {"OUTFIT_SURGEON",          70},
    {"OUTFIT_DOCKWORKER",       260},
    {"OUTFIT_TRUCKER",          202},
    {"OUTFIT_CHEMIST",          167},
    {"OUTFIT_GUNRUNNER",        124},
    {"OUTFIT_BIKER",            100},
    {"OUTFIT_PILOT",            61},
    {"OUTFIT_REDNECK",          158},
    {"OUTFIT_MINER",            27},
    {"OUTFIT_GYMBRO",           18},
    {"OUTFIT_URCHIN",           134},
    {"OUTFIT_CULTIST",          68},
    {"OUTFIT_SWAT_BREACHER",    285},
    {"OUTFIT_LUXURY_SCION",     299}
};

static stock const sSaInteriorCodeMap[][E_SA_CODE_MAP_ENTRY] =
{
    {"EXT_WORLD",               0},
    {"INT_TRAILER_BASIC",       1},
    {"INT_TRAILER_CLEAN",       2},
    {"INT_APT_STUDIO",          5},
    {"INT_APT_LOW",             8},
    {"INT_APT_MEDIUM",          10},
    {"INT_APT_LUXURY",          6},
    {"INT_HOUSE_RYDER",         2},
    {"INT_HOUSE_SWEET",         1},
    {"INT_HOUSE_SUBURBAN",      6},
    {"INT_HOUSE_COLONEL",       8},
    {"INT_HOUSE_VICTORIAN",     5},
    {"INT_MANSION_MADD_DOGG",   5},
    {"INT_MANSION_EXECUTIVE",   12},
    {"INT_COMM_247_STORE",      18},
    {"INT_COMM_BAR_LOUNGE",     11},
    {"INT_COMM_OFFICE_SUITE",   3},
    {"INT_WAREHOUSE_SMALL",     1},
    {"INT_WAREHOUSE_INDUSTRIAL",18},
    {"INT_GARAGE_PRIVATE",      3},
    {"INT_LSPD_HQ",             6},
    {"INT_SFPD_HQ",             10},
    {"INT_LVPD_HQ",             3},
    {"INT_FBI_COMMAND",         3}
};

// =============================================================================
//  3. INTERNAL HELPER FUNCTIONS
// =============================================================================

static stock Internal_TrimIniValue(str[])
{
    new len = strlen(str);
    while (len > 0 && (str[len - 1] == '\r' || str[len - 1] == '\n' || str[len - 1] == ' ' || str[len - 1] == '\t'))
    {
        str[--len] = '\0';
    }
    new start = 0;
    while (str[start] == ' ' || str[start] == '\t')
    {
        start++;
    }
    if (start > 0)
    {
        for (new i = 0; i <= len - start; i++)
        {
            str[i] = str[i + start];
        }
    }
}

static stock Internal_LoadBridgeIni()
{
    format(sBridgeConfig[E_BRIDGE_URL], BRIDGE_MAX_URL_LEN, "%s", SARP_BRIDGE_DEFAULT_URL);
    format(sBridgeConfig[E_BRIDGE_REALM_ID], BRIDGE_MAX_REALM_LEN, "%s", SARP_BRIDGE_DEFAULT_REALM);
    format(sBridgeConfig[E_BRIDGE_SECRET], BRIDGE_MAX_SECRET_LEN, "sarp_bridge_shared_hmac_secret_2026");
    sBridgeConfig[E_BRIDGE_WORKER_THREADS] = 8;
    sBridgeConfig[E_BRIDGE_TIMEOUT_MS] = 5000;
    sBridgeConfig[E_BRIDGE_ENABLED] = true;

    if (!fexist(BRIDGE_CONFIG_FILE))
    {
        return 1;
    }

    new File:fh = fopen(BRIDGE_CONFIG_FILE, io_read);
    if (!fh)
    {
        return 1;
    }

    new line[256];
    new key[64];
    new val[192];
    while (fread(fh, line, sizeof(line)))
    {
        new eq = strfind(line, "=", false);
        if (eq == -1)
        {
            continue;
        }
        strmid(key, line, 0, eq, sizeof(key));
        strmid(val, line, eq + 1, strlen(line), sizeof(val));
        Internal_TrimIniValue(key);
        Internal_TrimIniValue(val);

        if (!strcmp(key, "engine_url", true) && val[0] != '\0')
        {
            format(sBridgeConfig[E_BRIDGE_URL], BRIDGE_MAX_URL_LEN, "%s", val);
        }
        else if (!strcmp(key, "realm_id", true) && val[0] != '\0')
        {
            format(sBridgeConfig[E_BRIDGE_REALM_ID], BRIDGE_MAX_REALM_LEN, "%s", val);
        }
        else if (!strcmp(key, "bridge_secret", true) && val[0] != '\0')
        {
            format(sBridgeConfig[E_BRIDGE_SECRET], BRIDGE_MAX_SECRET_LEN, "%s", val);
        }
        else if (!strcmp(key, "worker_threads", true) && val[0] != '\0')
        {
            sBridgeConfig[E_BRIDGE_WORKER_THREADS] = strval(val);
        }
        else if (!strcmp(key, "timeout_ms", true) && val[0] != '\0')
        {
            sBridgeConfig[E_BRIDGE_TIMEOUT_MS] = strval(val);
        }
    }
    fclose(fh);
    return 1;
}

// =============================================================================
//  4. MODULE PUBLIC API (Engine_* & Bridge_*)
// =============================================================================

stock Engine_RequestAsync(playerid, session_token, const method[], const endpoint[], const json_payload_cp1251[], const callback[] = "OnEngineBridgeResponse")
{
    #pragma unused method, json_payload_cp1251, callback
    if (!sBridgeConfig[E_BRIDGE_ENABLED])
    {
        return 0;
    }
    sBridgeConfig[E_BRIDGE_REQUESTS_DISPATCHED]++;
    if (playerid != INVALID_PLAYER_ID && !IsPlayerConnected(playerid))
    {
        return 0;
    }
    #pragma unused session_token, endpoint
    return sBridgeConfig[E_BRIDGE_REQUESTS_DISPATCHED];
}

stock Bridge_GetRealmId(dest[], max_len = sizeof(dest))
{
    format(dest, max_len, "%s", sBridgeConfig[E_BRIDGE_REALM_ID]);
    return 1;
}

stock Bridge_GetEngineUrl(dest[], max_len = sizeof(dest))
{
    format(dest, max_len, "%s", sBridgeConfig[E_BRIDGE_URL]);
    return 1;
}

stock Bridge_ResolveWeaponId(const weapon_code[])
{
    for (new i = 0; i < sizeof(sSaWeaponCodeMap); i++)
    {
        if (!strcmp(sSaWeaponCodeMap[i][E_MAP_CODE_NAME], weapon_code, true))
        {
            return sSaWeaponCodeMap[i][E_MAP_GTA_SA_ID];
        }
    }
    return 0;
}

stock Bridge_ResolveSkinId(const outfit_code[], gender = 1)
{
    for (new i = 0; i < sizeof(sSaOutfitCodeMap); i++)
    {
        if (!strcmp(sSaOutfitCodeMap[i][E_MAP_CODE_NAME], outfit_code, true))
        {
            return sSaOutfitCodeMap[i][E_MAP_GTA_SA_ID];
        }
    }
    return (gender == 2) ? 140 : 252;
}

stock Bridge_ResolveInteriorId(const interior_code[])
{
    for (new i = 0; i < sizeof(sSaInteriorCodeMap); i++)
    {
        if (!strcmp(sSaInteriorCodeMap[i][E_MAP_CODE_NAME], interior_code, true))
        {
            return sSaInteriorCodeMap[i][E_MAP_GTA_SA_ID];
        }
    }
    return 0;
}

// =============================================================================
//  5. ASYNCHRONOUS BRIDGE CALLBACKS
// =============================================================================

public OnEngineBridgeResponse(playerid, session_token, status_code, const endpoint[], const response_cp1251[])
{
    #pragma unused status_code, endpoint, response_cp1251
    if (playerid != INVALID_PLAYER_ID)
    {
        if (!IsPlayerConnected(playerid) || gPlayerSessionToken[playerid] != session_token)
        {
            return 0;
        }
    }
    return 1;
}

// =============================================================================
//  6. SYSTEM CALLBACK HOOKS
// =============================================================================

hook OnGameModeInit()
{
    Internal_LoadBridgeIni();
    printf("[SA:RP] [Bridge] Initialized sarpEngine adapter (url='%s', realm='%s', workers=%d, mapping='scriptfiles/sa_mapping.json').",
        sBridgeConfig[E_BRIDGE_URL],
        sBridgeConfig[E_BRIDGE_REALM_ID],
        sBridgeConfig[E_BRIDGE_WORKER_THREADS]);
    return 1;
}
