#if defined _sarp_bridge_inc_included
    #endinput
#endif
#define _sarp_bridge_inc_included

// =============================================================================
//  SAN ANDREAS RP — sarpEngine C++ Bridge Component Native Declarations
//  File: qawno/include/sarp_bridge.inc
// =============================================================================

#define SARP_BRIDGE_DEFAULT_URL                 "http://sarp-nginx:80/api/v1"
#define SARP_BRIDGE_DEFAULT_REALM               "sa_main"

forward OnEngineBridgeResponse(playerid, session_token, status_code, const endpoint[], const response_cp1251[]);
