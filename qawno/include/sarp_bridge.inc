#if defined _sarp_bridge_inc_included
    #endinput
#endif
#define _sarp_bridge_inc_included

// =============================================================================
//  SAN ANDREAS RP - sarpEngine C++ Bridge Component Native Declarations
//  File: qawno/include/sarp_bridge.inc
// =============================================================================

#define SARP_BRIDGE_DEFAULT_URL                 "http://sarp-nginx:80/api/v1"
#define SARP_BRIDGE_DEFAULT_REALM               "sa_main"

native SarpBridge_IsLoaded();
native SarpBridge_HealthCheck();
native SarpBridge_IsConnected();
native SarpBridge_PendingCount();
native SarpBridge_CallSyncInit(const method[], const endpoint[], const json_payload_cp1251[] = "{}");
native SarpBridge_RequestAsync(playerid, session_token, const method[], const endpoint[], const json_payload_cp1251[], const callback[] = "", const format[] = "", {Float,_}:...);

native SarpBridge_RespOk();
native SarpBridge_RespStatus();
native SarpBridge_RespInsertId();
native SarpBridge_RespGetInt(const key[], default_val = 0);
native Float:SarpBridge_RespGetFloat(const key[], Float:default_val = 0.0);
native SarpBridge_RespGetString(const key[], dest[], max_len = sizeof(dest));
native SarpBridge_RespArraySize(const array_key[] = "rows");
native SarpBridge_RespArrayGetInt(const array_key[], index, const field[], default_val = 0);
native Float:SarpBridge_RespArrayGetFloat(const array_key[], index, const field[], Float:default_val = 0.0);
native SarpBridge_RespArrayGetString(const array_key[], index, const field[], dest[], max_len = sizeof(dest));

native SarpBridge_EscapeJson(const src_cp1251[], dest[], max_len = sizeof(dest));

native SarpBridge_ResolveWeaponId(const weapon_code[]);
native SarpBridge_ResolveSkinId(const outfit_code[], gender = 1);
native SarpBridge_ResolveFightingStyleId(const style_code[]);
native SarpBridge_ResolveInteriorId(const interior_code[]);
native SarpBridge_ResolveVehicleModelId(const model_code[]);
native SarpBridge_ResolveMarkerModelId(const marker_code[]);
native SarpBridge_ResolvePropModelId(const prop_code[]);

native SarpBridge_EncodeWeaponCode(weapon_id, dest[], max_len = sizeof(dest));
native SarpBridge_EncodeSkinCode(skin_id, dest[], max_len = sizeof(dest));
native SarpBridge_EncodeFightingStyleCode(style_id, dest[], max_len = sizeof(dest));
native SarpBridge_EncodeInteriorCode(interior_id, dest[], max_len = sizeof(dest));
native SarpBridge_EncodeVehicleModelCode(model_id, dest[], max_len = sizeof(dest));
native SarpBridge_EncodeMarkerCode(marker_id, dest[], max_len = sizeof(dest));
native SarpBridge_EncodePropCode(prop_id, dest[], max_len = sizeof(dest));

forward OnEngineBridgeResponse(playerid, session_token, status_code, const endpoint[], const response_cp1251[]);
