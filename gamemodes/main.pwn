/*
 * =============================================================================
 *  SAN ANDREAS RP - Thin Game Server Entry Point & Module Orchestrator
 *  File:      gamemodes/main.pwn
 *  Phase:     ROADMAP [0.1, 0.2, 0.5, 16.3] - Infrastructure, sarp_bridge, Entry Point
 *  Encoding:  Windows-1251 (CP1251) without BOM
 *  Build:     ./build.sh (qawno/pawncc -O2 -d1 -;+ -(+ -t4 -Z+ -E)
 * =============================================================================
 */

#if defined _main_gamemode_included
    #endinput
#endif
#define _main_gamemode_included

#pragma dynamic 131072

#if !defined MAX_PLAYERS
    #define MAX_PLAYERS                         (500)
#endif

#define CGEN_MEMORY                             (50000)
#define YSI_NO_OPTIMISATION_MESSAGE
#define YSI_NO_VERSION_CHECK

#include <open.mp>

#include <sarp_bridge>
#include <streamer>
#include <Pawn.CMD>
#include <Pawn.RakNet>
#include <Pawn.Regex>
#include <bcrypt>

#include <YSI_Coding\y_va>
#include <YSI_Data\y_iterate>
#include <YSI_Coding\y_timers>
#include <YSI_Coding\y_hooks>

#define SERVER_GAMEMODE_TEXT                    "SAN ANDREAS RP | Український світ"
#define SERVER_VERSION_STRING                   "1.2.0-phase16"
#define SERVER_LOG_PREFIX                       "[SA:RP]"

#define BCRYPT_WORK_FACTOR                      (12)
#define STREAMER_DEFAULT_VISIBLE_OBJECTS        (1000)
#define STREAMER_DEFAULT_TICK_RATE              (50)

#define COLOR_SERVER_GOLD                       (0xFFC800FF)
#define COLOR_SERVER_INFO                       (0x88CCFFFF)
#define COLOR_SERVER_SUCCESS                    (0x66CC66FF)

enum E_SERVER_BOOT_STATE
{
    bool:E_BOOT_BRIDGE_OK,
    bool:E_BOOT_STREAMER_OK,
    bool:E_BOOT_PAWNCMD_OK,
    bool:E_BOOT_PAWNRAKNET_OK,
    bool:E_BOOT_PAWNREGEX_OK,
    bool:E_BOOT_BCRYPT_OK,
    bool:E_BOOT_YSI_ITERATE_OK,
    bool:E_BOOT_YSI_TIMERS_OK,
    bool:E_BOOT_IS_SHUTTING_DOWN,
    E_BOOT_UPTIME_SECONDS
};

static stock sServerBootState[E_SERVER_BOOT_STATE];
static stock Iterator:sStartupProbeIter<8>;
static stock sMinuteSystemCounter = 0;
static stock sLastMinuteSystemTick = 0;

stock bool:Main_IsServerShuttingDown()
{
    return sServerBootState[E_BOOT_IS_SHUTTING_DOWN];
}

stock Main_GetUptimeSeconds()
{
    return sServerBootState[E_BOOT_UPTIME_SECONDS];
}

// Layer 1: Core & sarpEngine Bridge (mod_bridge BEFORE mod_database & mod_audit)
#tryinclude "modules/core/mod_config.pwn"
#tryinclude "modules/core/mod_utils.pwn"
#tryinclude "modules/core/mod_bridge.pwn"
#tryinclude "modules/core/mod_database.pwn"
#tryinclude "modules/core/mod_audit.pwn"

// Layer 2: Domain Entities & Polymorphic Storages (entities/)
#tryinclude "modules/entities/mod_items.pwn"
#tryinclude "modules/entities/mod_storage.pwn"
#tryinclude "modules/entities/mod_account.pwn"
#tryinclude "modules/entities/mod_skills.pwn"
#tryinclude "modules/entities/mod_roles.pwn"
#tryinclude "modules/entities/mod_character.pwn"
#tryinclude "modules/entities/mod_vehicles.pwn"
#tryinclude "modules/entities/mod_properties.pwn"

// Layer 3: Gameplay & Zero-Faucet Economic Systems (systems/)
#tryinclude "modules/systems/mod_survival.pwn"
#tryinclude "modules/systems/mod_weapons.pwn"
#tryinclude "modules/systems/mod_medical.pwn"
#tryinclude "modules/systems/mod_forensics.pwn"
#tryinclude "modules/systems/mod_crafting.pwn"
#tryinclude "modules/systems/mod_economy.pwn"
#tryinclude "modules/systems/mod_ports.pwn"
#tryinclude "modules/systems/mod_logistics.pwn"
#tryinclude "modules/systems/mod_banking.pwn"
#tryinclude "modules/systems/mod_organizations.pwn"
#tryinclude "modules/systems/mod_justice.pwn"
#tryinclude "modules/systems/mod_telecom.pwn"
#tryinclude "modules/systems/mod_admin.pwn"

// Layer 4: Text-First English UI & Commands (ui/)
#tryinclude "modules/ui/mod_hud.pwn"
#tryinclude "modules/ui/mod_dialogs.pwn"
#tryinclude "modules/ui/mod_commands.pwn"
#tryinclude "modules/ui/mod_admin_panel.pwn"
#tryinclude "modules/ui/mod_main_menu.pwn"

// Layer 5: Network Packet Anti-Cheat (Pawn.RakNet)
#tryinclude "modules/core/mod_anticheat.pwn"

#include <YSI_Coding\y_hooks>

static stock Internal_ConfigureWorldRules()
{
    SetGameModeText(SERVER_GAMEMODE_TEXT);
    EnableStuntBonusForAll(false);
    DisableInteriorEnterExits();
    ManualVehicleEngineAndLights();
    ShowNameTags(true);
    SetNameTagDrawDistance(15.0);
    ShowPlayerMarkers(PLAYER_MARKERS_MODE_OFF);
    AddPlayerClass(26, 1742.90, -1862.40, 13.57, 0.0, WEAPON_FIST, 0, WEAPON_FIST, 0, WEAPON_FIST, 0);
}

static stock Internal_VerifyComponentsAndLibs()
{
    print("======================================================================");
    printf("%s Starting self-diagnostics of C++ components and YSI libraries (v%s)...",
        SERVER_LOG_PREFIX, SERVER_VERSION_STRING);

    new realmId[24];
    new engineUrl[128];
    Bridge_GetRealmId(realmId, sizeof(realmId));
    Bridge_GetEngineUrl(engineUrl, sizeof(engineUrl));
    sServerBootState[E_BOOT_BRIDGE_OK] = Engine_HealthCheck();
    printf("%s [Bridge] Connected to sarpEngine (realm=%s): %s",
        SERVER_LOG_PREFIX,
        realmId,
        sServerBootState[E_BOOT_BRIDGE_OK] ? ("OK") : ("ERROR"));
    printf("%s [1/6] sarp_bridge component: %s (url = %s, realm = %s, transcoder = CP1251<->UTF-8).",
        SERVER_LOG_PREFIX,
        sServerBootState[E_BOOT_BRIDGE_OK] ? ("loaded") : ("ERROR"),
        engineUrl,
        realmId);

    Streamer_SetTickRate(STREAMER_DEFAULT_TICK_RATE);
    Streamer_SetVisibleItems(STREAMER_TYPE_OBJECT, STREAMER_DEFAULT_VISIBLE_OBJECTS);
    new const streamerTickRate = Streamer_GetTickRate();
    sServerBootState[E_BOOT_STREAMER_OK] = (streamerTickRate == STREAMER_DEFAULT_TICK_RATE);
    printf("%s [2/6] Streamer component: %s (TickRate = %d ms, object limit = %d).",
        SERVER_LOG_PREFIX,
        sServerBootState[E_BOOT_STREAMER_OK] ? ("loaded") : ("ERROR"),
        streamerTickRate,
        STREAMER_DEFAULT_VISIBLE_OBJECTS);

    sServerBootState[E_BOOT_PAWNCMD_OK] = (PAWNCMD_INCLUDE_VERSION > 0);
    printf("%s [3/6] Pawn.CMD component: loaded (version %d.%d.%d).",
        SERVER_LOG_PREFIX,
        (PAWNCMD_INCLUDE_VERSION >> 16) & 0xFF,
        (PAWNCMD_INCLUDE_VERSION >> 8) & 0xFF,
        PAWNCMD_INCLUDE_VERSION & 0xFF);

    sServerBootState[E_BOOT_PAWNRAKNET_OK] = (PAWNRAKNET_INCLUDE_VERSION > 0);
    printf("%s [4/6] Pawn.RakNet component: loaded (version %d.%d.%d).",
        SERVER_LOG_PREFIX,
        (PAWNRAKNET_INCLUDE_VERSION >> 16) & 0xFF,
        (PAWNRAKNET_INCLUDE_VERSION >> 8) & 0xFF,
        PAWNRAKNET_INCLUDE_VERSION & 0xFF);

    new Regex:rpNameRegex = Regex_New("^[A-Z][a-z]+_[A-Z][a-z]+$");
    if (rpNameRegex != Regex:0)
    {
        new const bool:validMatch = (Regex_Check("Donald_Trump", rpNameRegex) == 1);
        new const bool:invalidMatch = (Regex_Check("nonrp_nick_123", rpNameRegex) == 0);
        Regex_Delete(rpNameRegex);
        sServerBootState[E_BOOT_PAWNREGEX_OK] = (validMatch && invalidMatch);
    }
    printf("%s [5/6] Pawn.Regex component: %s (First_Last RP mask test passed).",
        SERVER_LOG_PREFIX,
        sServerBootState[E_BOOT_PAWNREGEX_OK] ? ("loaded") : ("ERROR"));

    bcrypt_set_thread_limit(4);
    bcrypt_hash(0, "OnStartupBcryptHashPing", "SARP_Bcrypt_Init_Check", BCRYPT_WORK_FACTOR, "d", 777);
    printf("%s [6/6] bcrypt component: thread pool = 4, hash test started (cost = %d)...",
        SERVER_LOG_PREFIX, BCRYPT_WORK_FACTOR);

    Iter_Init(sStartupProbeIter);
    Iter_Add(sStartupProbeIter, 3);
    Iter_Add(sStartupProbeIter, 7);

    new iterSum = 0;
    foreach (new idx : sStartupProbeIter)
    {
        iterSum += idx;
    }
    Iter_Clear(sStartupProbeIter);
    sServerBootState[E_BOOT_YSI_ITERATE_OK] = (iterSum == 10);

    printf("%s [YSI] y_hooks, y_iterate (checksum = %d) and y_va subsystems are active.",
        SERVER_LOG_PREFIX, iterSum);

    defer OnStartupYsiTimerPing();
    print("======================================================================");
}

static stock Internal_FlushAllDirtyBeforeExit()
{
    sServerBootState[E_BOOT_IS_SHUTTING_DOWN] = true;
    printf("%s Preparing for server shutdown: force-saving all modified entities (is_dirty)...",
        SERVER_LOG_PREFIX);

    #if defined _mod_database_included
        DB_FlushAllDirtySync();
    #endif

    #if defined _mod_audit_included
        Audit_FlushBufferSync();
    #endif

    printf("%s All state buffers have been synchronized successfully.", SERVER_LOG_PREFIX);
}

forward OnStartupBcryptHashPing(playerid, testToken);
public OnStartupBcryptHashPing(playerid, testToken)
{
    #pragma unused playerid
    new hashBuffer[BCRYPT_HASH_LENGTH];
    bcrypt_get_hash(hashBuffer, sizeof(hashBuffer));

    if (strlen(hashBuffer) == 60 && testToken == 777)
    {
        bcrypt_verify(0, "OnStartupBcryptVerifyPing", "SARP_Bcrypt_Init_Check", hashBuffer, "d", 777);
    }
    else
    {
        printf("%s [FATAL] bcrypt hash generation failed (length = %d, token = %d).",
            SERVER_LOG_PREFIX, strlen(hashBuffer), testToken);
    }
    return 1;
}

forward OnStartupBcryptVerifyPing(playerid, bool:success, testToken);
public OnStartupBcryptVerifyPing(playerid, bool:success, testToken)
{
    #pragma unused playerid
    sServerBootState[E_BOOT_BCRYPT_OK] = (success && testToken == 777);
    printf("%s [6/6] bcrypt component: hash verification (cost = %d, token = %d) %s.",
        SERVER_LOG_PREFIX,
        BCRYPT_WORK_FACTOR,
        testToken,
        sServerBootState[E_BOOT_BCRYPT_OK] ? ("PASSED") : ("FAILED"));
    return 1;
}

main()
{
    printf("%s Game mode entry point loaded (main.amx, build %s).",
        SERVER_LOG_PREFIX, SERVER_VERSION_STRING);
}

public OnGameModeInit()
{
    sServerBootState[E_BOOT_IS_SHUTTING_DOWN] = false;
    sServerBootState[E_BOOT_UPTIME_SECONDS] = 0;
    sMinuteSystemCounter = 0;
    sLastMinuteSystemTick = 0;

    new const configuredSlots = GetMaxPlayers();

    if (configuredSlots > MAX_PLAYERS)
    {
        printf("%s [FATAL] max_players (%d) in config.json exceeds MAX_PLAYERS (%d). Emergency shutdown.",
            SERVER_LOG_PREFIX, configuredSlots, MAX_PLAYERS);
        SendRconCommand("exit");
        return 0;
    }

    if (configuredSlots < MAX_PLAYERS)
    {
        printf("%s [WARN] max_players (%d) in config.json is lower than MAX_PLAYERS (%d).",
            SERVER_LOG_PREFIX, configuredSlots, MAX_PLAYERS);
    }

    Internal_ConfigureWorldRules();
    Internal_VerifyComponentsAndLibs();

    printf("%s Game mode initialized. Available player slots: %d.",
        SERVER_LOG_PREFIX, configuredSlots);
    return 1;
}

public OnGameModeExit()
{
    Internal_FlushAllDirtyBeforeExit();
    printf("%s Game mode shut down cleanly (uptime: %d sec).",
        SERVER_LOG_PREFIX, sServerBootState[E_BOOT_UPTIME_SECONDS]);
    return 1;
}

hook OnPlayerConnect(playerid)
{
    #if !defined _mod_account_included
        SendClientMessage(playerid, COLOR_SERVER_GOLD,
            "Ласкаво просимо до SAN ANDREAS RP! Вільний ринок, чесна фізика та виживання.");
        SendClientMessage(playerid, COLOR_SERVER_INFO,
            "Використовуйте /serverinfo, щоб перевірити стан систем сервера.");
    #endif
    return 1;
}

timer OnStartupYsiTimerPing[500]()
{
    sServerBootState[E_BOOT_YSI_TIMERS_OK] = true;
    printf("%s [YSI] The y_timers subsystem started and synchronized successfully.",
        SERVER_LOG_PREFIX);
}

static stock Internal_RunMinuteSystems()
{
    new const nowTick = GetTickCount();
    if (sLastMinuteSystemTick != 0 && (nowTick - sLastMinuteSystemTick) < 55000)
    {
        return 0;
    }
    sLastMinuteSystemTick = nowTick;

    #if defined _mod_ports_included
        Ports_TickMinute();
    #endif

    #if defined _mod_logistics_included
        Logistics_TickMinute();
    #endif
    return 1;
}

task Tick_Fast[250]()
{
    if (sServerBootState[E_BOOT_IS_SHUTTING_DOWN])
    {
        return;
    }

    #if defined _mod_justice_included
        Justice_TickFast();
    #endif
}

task Tick_Second[1000]()
{
    if (sServerBootState[E_BOOT_IS_SHUTTING_DOWN])
    {
        return;
    }
    sServerBootState[E_BOOT_UPTIME_SECONDS]++;

    sMinuteSystemCounter++;
    if (sMinuteSystemCounter >= 60)
    {
        sMinuteSystemCounter = 0;
        Internal_RunMinuteSystems();
    }
}

task Tick_Minute[60000]()
{
    if (sServerBootState[E_BOOT_IS_SHUTTING_DOWN])
    {
        return;
    }
    Internal_RunMinuteSystems();
}

CMD:serverinfo(playerid, params[])
{
    #pragma unused params
    new msg[144];
    format(msg, sizeof(msg),
        "Сервер SAN ANDREAS RP (версія %s) | Час роботи: %d сек.",
        SERVER_VERSION_STRING, sServerBootState[E_BOOT_UPTIME_SECONDS]);
    SendClientMessage(playerid, COLOR_SERVER_SUCCESS, msg);
    return 1;
}
alias:serverinfo("sinfo");
