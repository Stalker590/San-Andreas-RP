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

#define Engine_RequestAsync                     SarpBridge_RequestAsync

// =============================================================================
//  2. ENUMERATIONS AND ENCAPSULATED STATE ARRAYS (static stock)
// =============================================================================

enum E_BRIDGE_CONFIG
{
    bool:E_BRIDGE_ENABLED,
    bool:E_BRIDGE_CONNECTED,
    E_BRIDGE_URL[BRIDGE_MAX_URL_LEN],
    E_BRIDGE_REALM_ID[BRIDGE_MAX_REALM_LEN],
    E_BRIDGE_SECRET[BRIDGE_MAX_SECRET_LEN],
    E_BRIDGE_WORKER_THREADS,
    E_BRIDGE_TIMEOUT_MS
};

static stock sBridgeConfig[E_BRIDGE_CONFIG];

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

stock bool:Engine_HealthCheck()
{
    new const bool:ok = (SarpBridge_HealthCheck() != 0);
    sBridgeConfig[E_BRIDGE_CONNECTED] = ok;
    return ok;
}

stock bool:Bridge_IsConnected()
{
    if (sBridgeConfig[E_BRIDGE_CONNECTED])
    {
        return true;
    }
    if (SarpBridge_IsConnected() != 0)
    {
        sBridgeConfig[E_BRIDGE_CONNECTED] = true;
        return true;
    }
    return false;
}

stock bool:Engine_CallSyncInit(const method[], const endpoint[], const json_payload_cp1251[] = "{}")
{
    new const status = SarpBridge_CallSyncInit(method, endpoint, json_payload_cp1251);
    if (status >= 200 && status < 300 && SarpBridge_RespOk() != 0)
    {
        sBridgeConfig[E_BRIDGE_CONNECTED] = true;
        return true;
    }
    return false;
}

stock Bridge_EscapeJson(const src[], dest[], max_len = sizeof(dest))
{
    return SarpBridge_EscapeJson(src, dest, max_len);
}

stock bool:Bridge_RespOk()
{
    return (SarpBridge_RespOk() != 0);
}

stock Bridge_RespStatus()
{
    return SarpBridge_RespStatus();
}

stock Bridge_RespInsertId()
{
    return SarpBridge_RespInsertId();
}

stock Bridge_RespGetInt(const key[], default_val = 0)
{
    return SarpBridge_RespGetInt(key, default_val);
}

stock Float:Bridge_RespGetFloat(const key[], Float:default_val = 0.0)
{
    return SarpBridge_RespGetFloat(key, default_val);
}

stock Bridge_RespGetString(const key[], dest[], max_len = sizeof(dest))
{
    return SarpBridge_RespGetString(key, dest, max_len);
}

stock Bridge_RespArraySize(const array_key[] = "rows")
{
    return SarpBridge_RespArraySize(array_key);
}

stock Bridge_RespArrayGetInt(const array_key[], index, const field[], default_val = 0)
{
    return SarpBridge_RespArrayGetInt(array_key, index, field, default_val);
}

stock Float:Bridge_RespArrayGetFloat(const array_key[], index, const field[], Float:default_val = 0.0)
{
    return SarpBridge_RespArrayGetFloat(array_key, index, field, default_val);
}

stock Bridge_RespArrayGetString(const array_key[], index, const field[], dest[], max_len = sizeof(dest))
{
    return SarpBridge_RespArrayGetString(array_key, index, field, dest, max_len);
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
    return SarpBridge_ResolveWeaponId(weapon_code);
}

stock Bridge_ResolveSkinId(const outfit_code[], gender = 1)
{
    return SarpBridge_ResolveSkinId(outfit_code, gender);
}

stock Bridge_ResolveFightingStyleId(const style_code[])
{
    return SarpBridge_ResolveFightingStyleId(style_code);
}

stock Bridge_ResolveInteriorId(const interior_code[])
{
    return SarpBridge_ResolveInteriorId(interior_code);
}

stock Bridge_ResolveVehicleModelId(const model_code[])
{
    return SarpBridge_ResolveVehicleModelId(model_code);
}

stock Bridge_ResolveMarkerModelId(const marker_code[])
{
    return SarpBridge_ResolveMarkerModelId(marker_code);
}

stock Bridge_ResolvePropModelId(const prop_code[])
{
    return SarpBridge_ResolvePropModelId(prop_code);
}

stock Bridge_EncodeWeaponCode(weapon_id, dest[], max_len = sizeof(dest))
{
    return SarpBridge_EncodeWeaponCode(weapon_id, dest, max_len);
}

stock Bridge_EncodeSkinCode(skin_id, dest[], max_len = sizeof(dest))
{
    return SarpBridge_EncodeSkinCode(skin_id, dest, max_len);
}

stock Bridge_EncodeFightingStyleCode(style_id, dest[], max_len = sizeof(dest))
{
    return SarpBridge_EncodeFightingStyleCode(style_id, dest, max_len);
}

stock Bridge_EncodeInteriorCode(interior_id, dest[], max_len = sizeof(dest))
{
    return SarpBridge_EncodeInteriorCode(interior_id, dest, max_len);
}

stock Bridge_EncodeVehicleModelCode(model_id, dest[], max_len = sizeof(dest))
{
    return SarpBridge_EncodeVehicleModelCode(model_id, dest, max_len);
}

stock Bridge_EncodeMarkerCode(marker_id, dest[], max_len = sizeof(dest))
{
    return SarpBridge_EncodeMarkerCode(marker_id, dest, max_len);
}

stock Bridge_EncodePropCode(prop_id, dest[], max_len = sizeof(dest))
{
    return SarpBridge_EncodePropCode(prop_id, dest, max_len);
}

stock Bridge_SavePropertyGarageAsync(
    playerid,
    property_id,
    const action[],
    Float:gx,
    Float:gy,
    Float:gz,
    Float:ga,
    const interior_code[],
    dimension_id,
    capacity,
    bool:is_locked,
    Float:exit_x,
    Float:exit_y,
    Float:exit_z)
{
    new payload[768];
    format(payload, sizeof(payload),
        "{\"property_id\":%d,\"action\":\"%s\",\"garage_x\":%.3f,\"garage_y\":%.3f,\"garage_z\":%.3f,\"garage_angle\":%.3f,\"garage_interior_code\":\"%s\",\"garage_dimension_id\":%d,\"garage_capacity\":%d,\"garage_is_locked\":%s,\"garage_exit_x\":%.3f,\"garage_exit_y\":%.3f,\"garage_exit_z\":%.3f}",
        property_id, action, gx, gy, gz, ga, interior_code, dimension_id, capacity,
        is_locked ? ("true") : ("false"), exit_x, exit_y, exit_z);
    return Engine_RequestAsync(playerid, gPlayerSessionToken[playerid], "POST", "/properties/garage", payload, "OnEngineBridgeResponse");
}

stock Bridge_AssignPropertyOwnerAsync(
    playerid,
    property_id,
    const ownership[],
    owner_player_id,
    owner_char_id,
    owner_org_id)
{
    new payload[384];
    format(payload, sizeof(payload),
        "{\"property_id\":%d,\"ownership\":\"%s\",\"owner_player_id\":%d,\"owner_char_id\":%d,\"owner_org_id\":%d}",
        property_id, ownership, owner_player_id, owner_char_id, owner_org_id);
    return Engine_RequestAsync(playerid, gPlayerSessionToken[playerid], "PATCH", "/properties/owner", payload, "OnEngineBridgeResponse");
}

stock Bridge_FetchInteriorsAsync(playerid, const category[], const callback[] = "OnEngineBridgeResponse")
{
    new endpoint[128];
    if (category[0] != '\0')
    {
        format(endpoint, sizeof(endpoint), "/properties/interiors?category=%s", category);
    }
    else
    {
        format(endpoint, sizeof(endpoint), "/properties/interiors");
    }
    return Engine_RequestAsync(playerid, gPlayerSessionToken[playerid], "GET", endpoint, "", callback);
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
    new const bool:healthy = Engine_HealthCheck();
    printf("[SA:RP] [Bridge] Initialized sarpEngine adapter (url='%s', realm='%s', workers=%d, health=%s).",
        sBridgeConfig[E_BRIDGE_URL],
        sBridgeConfig[E_BRIDGE_REALM_ID],
        sBridgeConfig[E_BRIDGE_WORKER_THREADS],
        healthy ? ("OK") : ("UNREACHABLE"));
    return 1;
}
