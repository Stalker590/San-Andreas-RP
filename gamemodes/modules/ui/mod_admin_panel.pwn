/*
 * =============================================================================
 *  SAN ANDREAS RP — Многофункциональная админ-панель, /ahelp и HUD слежки
 *  Файл:      gamemodes/modules/ui/mod_admin_panel.pwn
 *  Пункты:    ROADMAP [10.2], [10.3], [10.4]
 *  Кодировка: Windows-1251 (CP1251) без BOM
 * =============================================================================
 */

#if defined _mod_admin_panel_included
    #endinput
#endif
#define _mod_admin_panel_included

#include <YSI_Coding\y_hooks>

forward bool:AC_AreIntegrationTestsPassed();
forward AdminReports_GetActiveCount();
forward AdminReports_OpenQueueDialog(playerid);
timer Admin_DelayedRestart[250]()
{
    SendRconCommand("gmx");
}

// =============================================================================
//  1. ДИАЛОГИ, ЛИМИТЫ КОМАНД И ПЕРЕЧИСЛЕНИЯ ДЕЙСТВИЙ
// =============================================================================

#define DIALOG_ADMIN_MAIN                       (2000)
#define DIALOG_ADMIN_TARGETS                    (2001)
#define DIALOG_ADMIN_PLAYER_ACTIONS             (2002)
#define DIALOG_ADMIN_INPUT                      (2003)
#define DIALOG_ADMIN_ITEM_INPUT                 (2004)
#define DIALOG_ADMIN_CONFIRM                    (2005)
#define DIALOG_ADMIN_ORGS                       (2006)
#define DIALOG_ADMIN_ORG_RANKS                  (2007)
#define DIALOG_ADMIN_VEHICLES                   (2008)
#define DIALOG_ADMIN_WORLD                      (2009)
#define DIALOG_ADMIN_ROLES                      (2010)
#define DIALOG_ADMIN_ROLE_ACTIONS               (2011)
#define DIALOG_ADMIN_ROLE_PERMS                 (2012)
#define DIALOG_ADMIN_ROLE_INPUT                 (2013)
#define DIALOG_ADMIN_ROLE_OFFLINE               (2014)
#define DIALOG_ADMIN_AUDIT                      (2015)
#define DIALOG_ADMIN_ANTICHEAT                  (2016)
#define DIALOG_ADMIN_PROPERTIES                 (2017)
#define DIALOG_ADMIN_HELP                       (2018)
#define DIALOG_ADMIN_SKILLS                     (2019)
#define DIALOG_ADMIN_ECONOMY                    (2020)
#define DIALOG_ADMIN_INVENTORY                  (2021)
#define DIALOG_ADMIN_SPAWN_CATEGORIES           (2022)
#define DIALOG_ADMIN_SPAWN_CATALOG              (2023)
#define DIALOG_ADMIN_SPAWN_SEARCH               (2024)
#define DIALOG_ADMIN_SPAWN_INSPECTOR            (2025)
#define DIALOG_ADMIN_SPAWN_PARAM_INPUT          (2026)

#define MAX_ADMIN_MENU_ROWS                     (80)
#define MAX_APANEL_ITEMS                        (32)
#define ADMIN_SPAWN_PAGE_SIZE                   (25)
#define ADMIN_VEHICLE_MODEL_MIN                 (400)
#define ADMIN_VEHICLE_MODEL_MAX                 (611)
#define ADMIN_VEHICLE_MODEL_COUNT               (212)

#define ADMIN_MAP_SEARCH_ROW                    (-100)
#define ADMIN_MAP_PREV_PAGE                     (-101)
#define ADMIN_MAP_NEXT_PAGE                     (-102)
#define ADMIN_MAP_CHANGE_TARGET                 (-103)
#define ADMIN_MAP_BACK_CATEGORIES               (-104)
#define MAX_ADMIN_TARGET_ROWS                   (128)
#define MAX_ADMIN_PROPERTY_ROWS                 (64)
#define MAX_ADMIN_DIALOG_BUFFER                 (8192)
#define ADMIN_COMMAND_COOLDOWN_MS               (300)

enum E_ADMIN_MAIN_ACTION
{
    AM_MAIN_NONE = 0,
    AM_MAIN_PLAYERS,
    AM_MAIN_ORGS,
    AM_MAIN_ECONOMY,
    AM_MAIN_INVENTORY,
    AM_MAIN_VEHICLES,
    AM_MAIN_WORLD,
    AM_MAIN_ROLES,
    AM_MAIN_AUDIT,
    AM_MAIN_ANTICHEAT,
    AM_MAIN_SPECTATE,
    AM_MAIN_REPORTS
};

enum E_ADMIN_PLAYER_ACTION
{
    AP_ACTION_NONE = 0,
    AP_TELEPORT,
    AP_GET_HERE,
    AP_SPECTATE,
    AP_FREEZE,
    AP_SLAP,
    AP_SET_HP,
    AP_SET_ARMOUR,
    AP_SET_HUNGER,
    AP_SET_THIRST,
    AP_SET_STAMINA,
    AP_SET_STRESS,
    AP_SET_SKIN,
    AP_KICK,
    AP_QUIET_KICK,
    AP_BAN_TEMP,
    AP_BAN_PERM,
    AP_MUTE,
    AP_WARN,
    AP_JAIL,
    AP_SET_WANTED,
    AP_SET_LEVEL,
    AP_SET_EXP,
    AP_SKILLS,
    AP_LICENSES,
    AP_CASH,
    AP_BANK,
    AP_DEBT,
    AP_INVENTORY,
    AP_CLEAR_INV,
    AP_GIVE_ITEM,
    AP_VEH_SPAWN,
    AP_VEH_KEYS,
    AP_ORG,
    AP_PROPERTY
};

enum E_ADMIN_ECON_ACTION
{
    AE_ACTION_NONE = 0,
    AE_CASH,
    AE_BANK,
    AE_DEBT,
    AE_CLEAR_DEBT,
    AE_ENT_CONSTRUCTOR,
    AE_ENT_BROWSER,
    AE_SELECT_TARGET
};

enum E_ADMIN_INV_ACTION
{
    AI_ACTION_NONE = 0,
    AI_VIEW,
    AI_GIVE,
    AI_CLEAR
};

enum E_ADMIN_VEH_ACTION
{
    AV_ACTION_NONE = 0,
    AV_SPAWN_SELF,
    AV_SPAWN_TARGET,
    AV_KEYS_TARGET,
    AV_REPAIR,
    AV_REFUEL,
    AV_FLIP,
    AV_DESPAWN,
    AV_RESPAWN,
    AV_TELEPORT
};

enum E_ADMIN_WORLD_ACTION
{
    AW_ACTION_NONE = 0,
    AW_TELEPORT,
    AW_WEATHER,
    AW_TIME,
    AW_ANNOUNCE,
    AW_SAVE,
    AW_AUDIT,
    AW_ANTICHEAT,
    AW_RESTART
};

enum E_ADMIN_ROLE_ACTION
{
    AR_ACTION_NONE = 0,
    AR_PERMISSIONS,
    AR_DELETE,
    AR_ASSIGN_ONLINE,
    AR_ASSIGN_OFFLINE,
    AR_REMOVE
};

enum E_ADMIN_TARGET_MODE
{
    ATM_NONE = 0,
    ATM_PLAYER_ACTIONS,
    ATM_ECONOMY,
    ATM_INVENTORY,
    ATM_ORG_TARGET,
    ATM_VEH_SPAWN,
    ATM_VEH_KEYS,
    ATM_SPECTATE,
    ATM_TELEPORT,
    ATM_GET_HERE,
    ATM_ROLE_ASSIGN,
    ATM_ROLE_REMOVE,
    ATM_PROPERTY,
    ATM_SPAWN_DRAFT_TARGET
};

enum E_ADMIN_SPAWN_KIND
{
    ADMIN_SPAWN_KIND_NONE = 0,
    ADMIN_SPAWN_KIND_ITEM,
    ADMIN_SPAWN_KIND_VEHICLE
};

enum E_ADMIN_VEH_CLASS
{
    ADMIN_VCLASS_ALL = 0,
    ADMIN_VCLASS_SPORTS,
    ADMIN_VCLASS_SEDANS,
    ADMIN_VCLASS_SUVS_PICKUPS,
    ADMIN_VCLASS_TRUCKS_VANS,
    ADMIN_VCLASS_BIKES,
    ADMIN_VCLASS_EMERGENCY_GOV,
    ADMIN_VCLASS_AIRCRAFT,
    ADMIN_VCLASS_BOATS_TRAINS
};

enum E_ADMIN_INSPECTOR_FIELD
{
    AIF_NONE = 0,
    AIF_SPAWN_NOW,
    AIF_TARGET_PLAYER,
    AIF_ENTITY_SELECT,
    AIF_ITEM_QUANTITY,
    AIF_ITEM_DURABILITY,
    AIF_ITEM_AMMO,
    AIF_ITEM_META1,
    AIF_ITEM_META2,
    AIF_ITEM_DELIVERY,
    AIF_VEH_COLORS,
    AIF_VEH_FUEL_TYPE,
    AIF_VEH_FUEL_LEVEL,
    AIF_VEH_HEALTH,
    AIF_VEH_PLATE,
    AIF_VEH_PERSISTENCE
};

enum E_ADMIN_SPAWN_DRAFT
{
    E_ADMIN_SPAWN_KIND:E_ASD_KIND,
    E_ASD_TARGET_ID,
    E_ASD_CATEGORY_FILTER,
    E_ASD_SEARCH_QUERY[48],
    bool:E_ASD_FROM_INSPECTOR,
    E_ADMIN_INSPECTOR_FIELD:E_ASD_EDIT_FIELD,

    // Item draft parameters
    E_ASD_ITEM_DEF_ID,
    E_ASD_ITEM_AMOUNT,
    Float:E_ASD_ITEM_DURABILITY,
    E_ASD_ITEM_AMMO,
    E_ASD_ITEM_META1,
    E_ASD_ITEM_META2,
    E_ASD_ITEM_META_STR[STORAGE_ITEM_META_STR_LEN],
    E_ASD_ITEM_DELIVERY,

    // Vehicle draft parameters
    E_ASD_VEH_MODEL_ID,
    E_ASD_VEH_COLOR1,
    E_ASD_VEH_COLOR2,
    E_FUEL_TYPE:E_ASD_VEH_FUEL_TYPE,
    E_ASD_VEH_FUEL_PERCENT,
    Float:E_ASD_VEH_ENGINE_HP,
    Float:E_ASD_VEH_BODY_HP,
    E_ASD_VEH_PLATE[VEHICLE_PLATE_LEN],
    E_ASD_VEH_PERSISTENCE,
    E_ASD_VEH_ORG_ID
};

enum E_GTA_VEHICLE_MODEL_INFO
{
    E_GVM_NAME[32],
    E_ADMIN_VEH_CLASS:E_GVM_CLASS
};

enum E_ADMIN_INPUT_ACTION
{
    AI_INPUT_NONE = 0,
    AI_INPUT_HP,
    AI_INPUT_ARMOUR,
    AI_INPUT_HUNGER,
    AI_INPUT_THIRST,
    AI_INPUT_STAMINA,
    AI_INPUT_STRESS,
    AI_INPUT_SKIN,
    AI_INPUT_BAN_TEMP,
    AI_INPUT_BAN_PERM,
    AI_INPUT_MUTE,
    AI_INPUT_WARN,
    AI_INPUT_JAIL,
    AI_INPUT_WANTED,
    AI_INPUT_LEVEL,
    AI_INPUT_EXP,
    AI_INPUT_CASH,
    AI_INPUT_BANK,
    AI_INPUT_DEBT,
    AI_INPUT_VEH_MODEL,
    AI_INPUT_WEATHER,
    AI_INPUT_TIME,
    AI_INPUT_ANNOUNCE,
    AI_INPUT_TP,
    AI_INPUT_ROLE_OFFLINE,
    AI_INPUT_SKILL_VALUE
};

enum E_ADMIN_CONFIRM_ACTION
{
    AC_ACTION_NONE = 0,
    AC_CLEAR_INVENTORY,
    AC_DELETE_ROLE,
    AC_CLEAR_PROPERTY,
    AC_RESTART_SERVER
};

// =============================================================================
//  2. СОСТОЯНИЕ UI, HUD СЛЕЖКИ И МАППИНГИ ДИАЛОГОВ
// =============================================================================

static stock sAdminMenuAction[MAX_PLAYERS][MAX_ADMIN_MENU_ROWS];
static stock sAdminMenuCount[MAX_PLAYERS];

static stock sAdminTarget[MAX_PLAYERS];
static stock E_ADMIN_TARGET_MODE:sAdminTargetMode[MAX_PLAYERS];
static stock sAdminTargets[MAX_PLAYERS][MAX_ADMIN_TARGET_ROWS];
static stock sAdminTargetCount[MAX_PLAYERS];

static stock sAdminPendingAction[MAX_PLAYERS];
static stock sAdminPendingTarget[MAX_PLAYERS];
static stock sAdminPendingRole[MAX_PLAYERS];
static stock sAdminPendingOrg[MAX_PLAYERS];
static stock sAdminPendingProperty[MAX_PLAYERS];
static stock sAdminPendingSkill[MAX_PLAYERS];
static stock E_ADMIN_CONFIRM_ACTION:sAdminConfirmAction[MAX_PLAYERS];

static stock sAdminRoleList[MAX_PLAYERS][MAX_ADMIN_ROLES + 1];
static stock sAdminPermList[MAX_PLAYERS][MAX_ADMIN_PERMISSIONS];
static stock sAdminOrgList[MAX_PLAYERS][32];
static stock sAdminRankList[MAX_PLAYERS][MAX_ORG_RANKS];
static stock sAdminPropertyList[MAX_PLAYERS][MAX_ADMIN_PROPERTY_ROWS];

static stock bool:sAdminSpectating[MAX_PLAYERS];
static stock sAdminSpectateTarget[MAX_PLAYERS];
static stock Float:sAdminSavedX[MAX_PLAYERS];
static stock Float:sAdminSavedY[MAX_PLAYERS];
static stock Float:sAdminSavedZ[MAX_PLAYERS];
static stock sAdminSavedInterior[MAX_PLAYERS];
static stock sAdminSavedVW[MAX_PLAYERS];
static stock bool:sAdminFrozen[MAX_PLAYERS];

static stock PlayerText:sAdminHudBox[MAX_PLAYERS];
static stock PlayerText:sAdminHudInfo[MAX_PLAYERS];
static stock PlayerText:sAdminHudFreeze[MAX_PLAYERS];
static stock PlayerText:sAdminHudSlap[MAX_PLAYERS];
static stock PlayerText:sAdminHudKick[MAX_PLAYERS];
static stock PlayerText:sAdminHudClose[MAX_PLAYERS];

static stock sAdminLastCommandTick[MAX_PLAYERS];

static stock sAdminSpawnDraft[MAX_PLAYERS][E_ADMIN_SPAWN_DRAFT];
static stock sPlayerApanelPage[MAX_PLAYERS];
static stock sPlayerAdminDialogMap[MAX_PLAYERS][MAX_APANEL_ITEMS];
static stock sPlayerAdminDialogRowCount[MAX_PLAYERS];

// Complete 212-entry GTA SA vehicle model registry (Model IDs 400..611)
static stock const sGtaVehicleModels[ADMIN_VEHICLE_MODEL_COUNT][E_GTA_VEHICLE_MODEL_INFO] =
{
    { "Landstalker",          ADMIN_VCLASS_SUVS_PICKUPS },  // 400
    { "Bravura",              ADMIN_VCLASS_SEDANS },        // 401
    { "Buffalo",              ADMIN_VCLASS_SPORTS },        // 402
    { "Linerunner",           ADMIN_VCLASS_TRUCKS_VANS },   // 403
    { "Perennial",            ADMIN_VCLASS_SEDANS },        // 404
    { "Sentinel",             ADMIN_VCLASS_SEDANS },        // 405
    { "Dumper",               ADMIN_VCLASS_TRUCKS_VANS },   // 406
    { "Firetruck",            ADMIN_VCLASS_EMERGENCY_GOV }, // 407
    { "Trashmaster",          ADMIN_VCLASS_TRUCKS_VANS },   // 408
    { "Stretch",              ADMIN_VCLASS_SEDANS },        // 409
    { "Manana",               ADMIN_VCLASS_SEDANS },        // 410
    { "Infernus",             ADMIN_VCLASS_SPORTS },        // 411
    { "Voodoo",               ADMIN_VCLASS_SEDANS },        // 412
    { "Pony",                 ADMIN_VCLASS_TRUCKS_VANS },   // 413
    { "Mule",                 ADMIN_VCLASS_TRUCKS_VANS },   // 414
    { "Cheetah",              ADMIN_VCLASS_SPORTS },        // 415
    { "Ambulance",            ADMIN_VCLASS_EMERGENCY_GOV }, // 416
    { "Leviathan",            ADMIN_VCLASS_AIRCRAFT },      // 417
    { "Moonbeam",             ADMIN_VCLASS_TRUCKS_VANS },   // 418
    { "Esperanto",            ADMIN_VCLASS_SEDANS },        // 419
    { "Taxi",                 ADMIN_VCLASS_EMERGENCY_GOV }, // 420
    { "Washington",           ADMIN_VCLASS_SEDANS },        // 421
    { "Bobcat",               ADMIN_VCLASS_SUVS_PICKUPS },  // 422
    { "Mr. Whoopee",          ADMIN_VCLASS_TRUCKS_VANS },   // 423
    { "BF Injection",         ADMIN_VCLASS_SUVS_PICKUPS },  // 424
    { "Hunter",               ADMIN_VCLASS_AIRCRAFT },      // 425
    { "Premier",              ADMIN_VCLASS_SEDANS },        // 426
    { "Enforcer",             ADMIN_VCLASS_EMERGENCY_GOV }, // 427
    { "Securicar",            ADMIN_VCLASS_EMERGENCY_GOV }, // 428
    { "Banshee",              ADMIN_VCLASS_SPORTS },        // 429
    { "Predator",             ADMIN_VCLASS_BOATS_TRAINS },  // 430
    { "Bus",                  ADMIN_VCLASS_TRUCKS_VANS },   // 431
    { "Rhino",                ADMIN_VCLASS_EMERGENCY_GOV }, // 432
    { "Barracks",             ADMIN_VCLASS_EMERGENCY_GOV }, // 433
    { "Hotknife",             ADMIN_VCLASS_SPORTS },        // 434
    { "Article Trailer",      ADMIN_VCLASS_TRUCKS_VANS },   // 435
    { "Previon",              ADMIN_VCLASS_SEDANS },        // 436
    { "Coach",                ADMIN_VCLASS_TRUCKS_VANS },   // 437
    { "Cabbie",               ADMIN_VCLASS_EMERGENCY_GOV }, // 438
    { "Stallion",             ADMIN_VCLASS_SPORTS },        // 439
    { "Rumpo",                ADMIN_VCLASS_TRUCKS_VANS },   // 440
    { "RC Bandit",            ADMIN_VCLASS_SPORTS },        // 441
    { "Romero",               ADMIN_VCLASS_SEDANS },        // 442
    { "Packer",               ADMIN_VCLASS_TRUCKS_VANS },   // 443
    { "Monster",              ADMIN_VCLASS_SUVS_PICKUPS },  // 444
    { "Admiral",              ADMIN_VCLASS_SEDANS },        // 445
    { "Squalo",               ADMIN_VCLASS_BOATS_TRAINS },  // 446
    { "Seasparrow",           ADMIN_VCLASS_AIRCRAFT },      // 447
    { "Pizzaboy",             ADMIN_VCLASS_BIKES },         // 448
    { "Tram",                 ADMIN_VCLASS_BOATS_TRAINS },  // 449
    { "Article Trailer 2",    ADMIN_VCLASS_TRUCKS_VANS },   // 450
    { "Turismo",              ADMIN_VCLASS_SPORTS },        // 451
    { "Speeder",              ADMIN_VCLASS_BOATS_TRAINS },  // 452
    { "Reefer",               ADMIN_VCLASS_BOATS_TRAINS },  // 453
    { "Tropic",               ADMIN_VCLASS_BOATS_TRAINS },  // 454
    { "Flatbed",              ADMIN_VCLASS_TRUCKS_VANS },   // 455
    { "Yankee",               ADMIN_VCLASS_TRUCKS_VANS },   // 456
    { "Caddy",                ADMIN_VCLASS_SUVS_PICKUPS },  // 457
    { "Solair",               ADMIN_VCLASS_SEDANS },        // 458
    { "Berkley's RC Van",     ADMIN_VCLASS_TRUCKS_VANS },   // 459
    { "Skimmer",              ADMIN_VCLASS_AIRCRAFT },      // 460
    { "PCJ-600",              ADMIN_VCLASS_BIKES },         // 461
    { "Faggio",               ADMIN_VCLASS_BIKES },         // 462
    { "Freeway",              ADMIN_VCLASS_BIKES },         // 463
    { "RC Baron",             ADMIN_VCLASS_AIRCRAFT },      // 464
    { "RC Raider",            ADMIN_VCLASS_AIRCRAFT },      // 465
    { "Glendale",             ADMIN_VCLASS_SEDANS },        // 466
    { "Oceanic",              ADMIN_VCLASS_SEDANS },        // 467
    { "Sanchez",              ADMIN_VCLASS_BIKES },         // 468
    { "Sparrow",              ADMIN_VCLASS_AIRCRAFT },      // 469
    { "Patriot",              ADMIN_VCLASS_EMERGENCY_GOV }, // 470
    { "Quadbike",             ADMIN_VCLASS_BIKES },         // 471
    { "Coastguard",           ADMIN_VCLASS_BOATS_TRAINS },  // 472
    { "Dinghy",               ADMIN_VCLASS_BOATS_TRAINS },  // 473
    { "Hermes",               ADMIN_VCLASS_SEDANS },        // 474
    { "Sabre",                ADMIN_VCLASS_SPORTS },        // 475
    { "Rustler",              ADMIN_VCLASS_AIRCRAFT },      // 476
    { "ZR-350",               ADMIN_VCLASS_SPORTS },        // 477
    { "Walton",               ADMIN_VCLASS_SUVS_PICKUPS },  // 478
    { "Regina",               ADMIN_VCLASS_SEDANS },        // 479
    { "Comet",                ADMIN_VCLASS_SPORTS },        // 480
    { "BMX",                  ADMIN_VCLASS_BIKES },         // 481
    { "Burrito",              ADMIN_VCLASS_TRUCKS_VANS },   // 482
    { "Camper",               ADMIN_VCLASS_TRUCKS_VANS },   // 483
    { "Marquis",              ADMIN_VCLASS_BOATS_TRAINS },  // 484
    { "Baggage",              ADMIN_VCLASS_TRUCKS_VANS },   // 485
    { "Dozer",                ADMIN_VCLASS_TRUCKS_VANS },   // 486
    { "Maverick",             ADMIN_VCLASS_AIRCRAFT },      // 487
    { "SAN News Maverick",    ADMIN_VCLASS_AIRCRAFT },      // 488
    { "Rancher",              ADMIN_VCLASS_SUVS_PICKUPS },  // 489
    { "FBI Rancher",          ADMIN_VCLASS_EMERGENCY_GOV }, // 490
    { "Virgo",                ADMIN_VCLASS_SEDANS },        // 491
    { "Greenwood",            ADMIN_VCLASS_SEDANS },        // 492
    { "Jetmax",               ADMIN_VCLASS_BOATS_TRAINS },  // 493
    { "Hotring Racer",        ADMIN_VCLASS_SPORTS },        // 494
    { "Sandking",             ADMIN_VCLASS_SUVS_PICKUPS },  // 495
    { "Blista Compact",       ADMIN_VCLASS_SPORTS },        // 496
    { "Police Maverick",      ADMIN_VCLASS_AIRCRAFT },      // 497
    { "Boxville",             ADMIN_VCLASS_TRUCKS_VANS },   // 498
    { "Benson",               ADMIN_VCLASS_TRUCKS_VANS },   // 499
    { "Mesa",                 ADMIN_VCLASS_SUVS_PICKUPS },  // 500
    { "RC Goblin",            ADMIN_VCLASS_AIRCRAFT },      // 501
    { "Hotring Racer A",      ADMIN_VCLASS_SPORTS },        // 502
    { "Hotring Racer B",      ADMIN_VCLASS_SPORTS },        // 503
    { "Bloodring Banger",     ADMIN_VCLASS_SEDANS },        // 504
    { "Rancher Lure",         ADMIN_VCLASS_SUVS_PICKUPS },  // 505
    { "Super GT",             ADMIN_VCLASS_SPORTS },        // 506
    { "Elegant",              ADMIN_VCLASS_SEDANS },        // 507
    { "Journey",              ADMIN_VCLASS_TRUCKS_VANS },   // 508
    { "Bike",                 ADMIN_VCLASS_BIKES },         // 509
    { "Mountain Bike",        ADMIN_VCLASS_BIKES },         // 510
    { "Beagle",               ADMIN_VCLASS_AIRCRAFT },      // 511
    { "Cropduster",           ADMIN_VCLASS_AIRCRAFT },      // 512
    { "Stuntplane",           ADMIN_VCLASS_AIRCRAFT },      // 513
    { "Tanker",               ADMIN_VCLASS_TRUCKS_VANS },   // 514
    { "Roadtrain",            ADMIN_VCLASS_TRUCKS_VANS },   // 515
    { "Nebula",               ADMIN_VCLASS_SEDANS },        // 516
    { "Majestic",             ADMIN_VCLASS_SEDANS },        // 517
    { "Buccaneer",            ADMIN_VCLASS_SEDANS },        // 518
    { "Shamal",               ADMIN_VCLASS_AIRCRAFT },      // 519
    { "Hydra",                ADMIN_VCLASS_AIRCRAFT },      // 520
    { "FCR-900",              ADMIN_VCLASS_BIKES },         // 521
    { "NRG-500",              ADMIN_VCLASS_BIKES },         // 522
    { "HPV1000",              ADMIN_VCLASS_EMERGENCY_GOV }, // 523
    { "Cement Truck",         ADMIN_VCLASS_TRUCKS_VANS },   // 524
    { "Towtruck",             ADMIN_VCLASS_TRUCKS_VANS },   // 525
    { "Fortune",              ADMIN_VCLASS_SEDANS },        // 526
    { "Cadrona",              ADMIN_VCLASS_SEDANS },        // 527
    { "FBI Truck",            ADMIN_VCLASS_EMERGENCY_GOV }, // 528
    { "Willard",              ADMIN_VCLASS_SEDANS },        // 529
    { "Forklift",             ADMIN_VCLASS_TRUCKS_VANS },   // 530
    { "Tractor",              ADMIN_VCLASS_TRUCKS_VANS },   // 531
    { "Combine Harvester",    ADMIN_VCLASS_TRUCKS_VANS },   // 532
    { "Feltzer",              ADMIN_VCLASS_SPORTS },        // 533
    { "Remington",            ADMIN_VCLASS_SEDANS },        // 534
    { "Slamvan",              ADMIN_VCLASS_SUVS_PICKUPS },  // 535
    { "Blade",                ADMIN_VCLASS_SEDANS },        // 536
    { "Freight",              ADMIN_VCLASS_BOATS_TRAINS },  // 537
    { "Brown Streak",         ADMIN_VCLASS_BOATS_TRAINS },  // 538
    { "Vortex",               ADMIN_VCLASS_BOATS_TRAINS },  // 539
    { "Vincent",              ADMIN_VCLASS_SEDANS },        // 540
    { "Bullet",               ADMIN_VCLASS_SPORTS },        // 541
    { "Clover",               ADMIN_VCLASS_SEDANS },        // 542
    { "Sadler",               ADMIN_VCLASS_SUVS_PICKUPS },  // 543
    { "Firetruck LA",         ADMIN_VCLASS_EMERGENCY_GOV }, // 544
    { "Hustler",              ADMIN_VCLASS_SPORTS },        // 545
    { "Intruder",             ADMIN_VCLASS_SEDANS },        // 546
    { "Primo",                ADMIN_VCLASS_SEDANS },        // 547
    { "Cargobob",             ADMIN_VCLASS_AIRCRAFT },      // 548
    { "Tampa",                ADMIN_VCLASS_SEDANS },        // 549
    { "Sunrise",              ADMIN_VCLASS_SEDANS },        // 550
    { "Merit",                ADMIN_VCLASS_SEDANS },        // 551
    { "Utility Van",          ADMIN_VCLASS_TRUCKS_VANS },   // 552
    { "Nevada",               ADMIN_VCLASS_AIRCRAFT },      // 553
    { "Yosemite",             ADMIN_VCLASS_SUVS_PICKUPS },  // 554
    { "Windsor",              ADMIN_VCLASS_SPORTS },        // 555
    { "Monster A",            ADMIN_VCLASS_SUVS_PICKUPS },  // 556
    { "Monster B",            ADMIN_VCLASS_SUVS_PICKUPS },  // 557
    { "Uranus",               ADMIN_VCLASS_SPORTS },        // 558
    { "Jester",               ADMIN_VCLASS_SPORTS },        // 559
    { "Sultan",               ADMIN_VCLASS_SPORTS },        // 560
    { "Stratum",              ADMIN_VCLASS_SEDANS },        // 561
    { "Elegy",                ADMIN_VCLASS_SPORTS },        // 562
    { "Raindance",            ADMIN_VCLASS_AIRCRAFT },      // 563
    { "RC Tiger",             ADMIN_VCLASS_SUVS_PICKUPS },  // 564
    { "Flash",                ADMIN_VCLASS_SPORTS },        // 565
    { "Tahoma",               ADMIN_VCLASS_SEDANS },        // 566
    { "Savanna",              ADMIN_VCLASS_SEDANS },        // 567
    { "Bandito",              ADMIN_VCLASS_SUVS_PICKUPS },  // 568
    { "Freight Flat",         ADMIN_VCLASS_BOATS_TRAINS },  // 569
    { "Streak Carriage",      ADMIN_VCLASS_BOATS_TRAINS },  // 570
    { "Kart",                 ADMIN_VCLASS_SPORTS },        // 571
    { "Mower",                ADMIN_VCLASS_SUVS_PICKUPS },  // 572
    { "Dune",                 ADMIN_VCLASS_TRUCKS_VANS },   // 573
    { "Sweeper",              ADMIN_VCLASS_TRUCKS_VANS },   // 574
    { "Broadway",             ADMIN_VCLASS_SEDANS },        // 575
    { "Tornado",              ADMIN_VCLASS_SEDANS },        // 576
    { "AT-400",               ADMIN_VCLASS_AIRCRAFT },      // 577
    { "DFT-30",               ADMIN_VCLASS_TRUCKS_VANS },   // 578
    { "Huntley",              ADMIN_VCLASS_SUVS_PICKUPS },  // 579
    { "Stafford",             ADMIN_VCLASS_SEDANS },        // 580
    { "BF-400",               ADMIN_VCLASS_BIKES },         // 581
    { "Newsvan",              ADMIN_VCLASS_TRUCKS_VANS },   // 582
    { "Tug",                  ADMIN_VCLASS_TRUCKS_VANS },   // 583
    { "Petrol Trailer",       ADMIN_VCLASS_TRUCKS_VANS },   // 584
    { "Emperor",              ADMIN_VCLASS_SEDANS },        // 585
    { "Wayfarer",             ADMIN_VCLASS_BIKES },         // 586
    { "Euros",                ADMIN_VCLASS_SPORTS },        // 587
    { "Hotdog",               ADMIN_VCLASS_TRUCKS_VANS },   // 588
    { "Club",                 ADMIN_VCLASS_SPORTS },        // 589
    { "Freight Box",          ADMIN_VCLASS_BOATS_TRAINS },  // 590
    { "Article Trailer 3",    ADMIN_VCLASS_TRUCKS_VANS },   // 591
    { "Andromada",            ADMIN_VCLASS_AIRCRAFT },      // 592
    { "Dodo",                 ADMIN_VCLASS_AIRCRAFT },      // 593
    { "RC Cam",               ADMIN_VCLASS_SUVS_PICKUPS },  // 594
    { "Launch",               ADMIN_VCLASS_BOATS_TRAINS },  // 595
    { "Police Car (LSPD)",    ADMIN_VCLASS_EMERGENCY_GOV }, // 596
    { "Police Car (SFPD)",    ADMIN_VCLASS_EMERGENCY_GOV }, // 597
    { "Police Car (LVPD)",    ADMIN_VCLASS_EMERGENCY_GOV }, // 598
    { "Police Ranger",        ADMIN_VCLASS_EMERGENCY_GOV }, // 599
    { "Picador",              ADMIN_VCLASS_SUVS_PICKUPS },  // 600
    { "S.W.A.T.",             ADMIN_VCLASS_EMERGENCY_GOV }, // 601
    { "Alpha",                ADMIN_VCLASS_SPORTS },        // 602
    { "Phoenix",              ADMIN_VCLASS_SPORTS },        // 603
    { "Glendale Shit",        ADMIN_VCLASS_SEDANS },        // 604
    { "Sadler Shit",          ADMIN_VCLASS_SUVS_PICKUPS },  // 605
    { "Luggage Trailer A",    ADMIN_VCLASS_TRUCKS_VANS },   // 606
    { "Luggage Trailer B",    ADMIN_VCLASS_TRUCKS_VANS },   // 607
    { "Stair Trailer",        ADMIN_VCLASS_TRUCKS_VANS },   // 608
    { "Boxburg",              ADMIN_VCLASS_TRUCKS_VANS },   // 609
    { "Farm Plough",          ADMIN_VCLASS_TRUCKS_VANS },   // 610
    { "Utility Trailer",      ADMIN_VCLASS_TRUCKS_VANS }    // 611
};

// =============================================================================
//  3. ПАРСЕРЫ, УТИЛИТЫ И ПРОВЕРКА ПРАВ
// =============================================================================

static stock bool:Internal_NextToken(const src[], &pos, out[], len)
{
    out[0] = EOS;
    new i = pos;
    while (src[i] == ' ' || src[i] == '\t') i++;
    if (src[i] == EOS)
    {
        pos = i;
        return false;
    }

    new j = 0;
    while (src[i] != EOS && src[i] != ' ' && src[i] != '\t')
    {
        if (j < (len - 1))
        {
            out[j++] = src[i];
        }
        i++;
    }
    out[j] = EOS;
    pos = i;
    return true;
}

static stock Internal_GetRest(const src[], pos, out[], len)
{
    out[0] = EOS;
    new i = pos;
    while (src[i] == ' ' || src[i] == '\t') i++;
    if (src[i] == EOS)
    {
        return 0;
    }
    strmid(out, src, i, strlen(src), len);
    return 1;
}

static stock bool:Internal_CommandCooldown(playerid)
{
    new const now = GetTickCount();
    if (sAdminLastCommandTick[playerid] != 0 &&
        (now - sAdminLastCommandTick[playerid]) < ADMIN_COMMAND_COOLDOWN_MS)
    {
        return false;
    }
    sAdminLastCommandTick[playerid] = now;
    return true;
}

static stock bool:AdminPanel_Require(playerid, E_ADMIN_PERM:perm, const action[])
{
    if (Admin_HasPermission(playerid, perm))
    {
        return true;
    }
    SendClientMessage(playerid, COLOR_UI_ERROR, "Недостатньо прав для цієї дії.");
    Admin_LogDenied(playerid, action, "Відмова RBAC: недостатньо прав");
    return false;
}

static stock bool:AdminPanel_HasRange(playerid, first, last)
{
    for (new p = first; p <= last; p++)
    {
        if (Admin_HasPermission(playerid, E_ADMIN_PERM:p))
        {
            return true;
        }
    }
    return false;
}

static stock AdminPanel_ResetMenu(playerid)
{
    sAdminMenuCount[playerid] = 0;
    for (new i = 0; i < MAX_ADMIN_MENU_ROWS; i++)
    {
        sAdminMenuAction[playerid][i] = 0;
    }
}

static stock AdminPanel_AddAction(playerid, body[], size, action, const label[])
{
    if (sAdminMenuCount[playerid] >= MAX_ADMIN_MENU_ROWS)
    {
        return 0;
    }
    sAdminMenuAction[playerid][sAdminMenuCount[playerid]] = action;
    sAdminMenuCount[playerid]++;

    new line[192];
    format(line, sizeof(line), "%d. %s\n", sAdminMenuCount[playerid], label);
    strcat(body, line, size);
    return 1;
}

static stock bool:AdminPanel_ValidTarget(playerid, target)
{
    if (target < 0 || target >= MAX_PLAYERS || target == INVALID_PLAYER_ID)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Гравця не знайдено або він уже вийшов із гри.");
        return false;
    }
    if (!IsPlayerConnected(target) || !Character_IsLoaded(target))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Гравець ще не завантажив персонажа.");
        return false;
    }
    return true;
}

static stock AdminPanel_GetTargetName(target, output[], len = sizeof(output))
{
    output[0] = EOS;
    if (target < 0 || target >= MAX_PLAYERS) return 0;
    if (Character_IsLoaded(target))
    {
        return Character_GetRpName(target, output, len);
    }
    GetPlayerName(target, output, len);
    return 1;
}

static stock AdminPanel_SendAudit(playerid, target, const action[], item_def_id, amount, const details[])
{
    new target_account_id = (target >= 0 && target < MAX_PLAYERS) ? Account_GetId(target) : 0;
    new target_char_id = (target >= 0 && target < MAX_PLAYERS) ? Character_GetId(target) : 0;
    return Admin_Audit(playerid, target_account_id, target_char_id, action, item_def_id, amount, details);
}

// =============================================================================
//  4. ГЛАВНОЕ МЕНЮ И НАВИГАЦИЯ
// =============================================================================

// =============================================================================
//  3.1. ITEM & VEHICLE CATALOG AND NON-LINEAR PARAMETER INSPECTOR
// =============================================================================

static stock AdminPanel_ResetSpawnDraft(playerid)
{
    sAdminSpawnDraft[playerid][E_ASD_KIND] = ADMIN_SPAWN_KIND_NONE;
    sAdminSpawnDraft[playerid][E_ASD_TARGET_ID] = playerid;
    sAdminSpawnDraft[playerid][E_ASD_CATEGORY_FILTER] = 0;
    sAdminSpawnDraft[playerid][E_ASD_SEARCH_QUERY][0] = EOS;
    sAdminSpawnDraft[playerid][E_ASD_FROM_INSPECTOR] = false;
    sAdminSpawnDraft[playerid][E_ASD_EDIT_FIELD] = AIF_NONE;

    sAdminSpawnDraft[playerid][E_ASD_ITEM_DEF_ID] = 1;
    sAdminSpawnDraft[playerid][E_ASD_ITEM_AMOUNT] = 1;
    sAdminSpawnDraft[playerid][E_ASD_ITEM_DURABILITY] = 100.0;
    sAdminSpawnDraft[playerid][E_ASD_ITEM_AMMO] = 0;
    sAdminSpawnDraft[playerid][E_ASD_ITEM_META1] = 0;
    sAdminSpawnDraft[playerid][E_ASD_ITEM_META2] = 0;
    sAdminSpawnDraft[playerid][E_ASD_ITEM_META_STR][0] = EOS;
    sAdminSpawnDraft[playerid][E_ASD_ITEM_DELIVERY] = 0;

    sAdminSpawnDraft[playerid][E_ASD_VEH_MODEL_ID] = 411;
    sAdminSpawnDraft[playerid][E_ASD_VEH_COLOR1] = 0;
    sAdminSpawnDraft[playerid][E_ASD_VEH_COLOR2] = 0;
    sAdminSpawnDraft[playerid][E_ASD_VEH_FUEL_TYPE] = FUEL_REGULAR;
    sAdminSpawnDraft[playerid][E_ASD_VEH_FUEL_PERCENT] = 100;
    sAdminSpawnDraft[playerid][E_ASD_VEH_ENGINE_HP] = 1000.0;
    sAdminSpawnDraft[playerid][E_ASD_VEH_BODY_HP] = 1000.0;
    format(sAdminSpawnDraft[playerid][E_ASD_VEH_PLATE], VEHICLE_PLATE_LEN, "SA-ADMIN");
    sAdminSpawnDraft[playerid][E_ASD_VEH_PERSISTENCE] = 0;
    sAdminSpawnDraft[playerid][E_ASD_VEH_ORG_ID] = 1;

    sPlayerApanelPage[playerid] = 0;
    sPlayerAdminDialogRowCount[playerid] = 0;
    for (new i = 0; i < MAX_APANEL_ITEMS; i++)
    {
        sPlayerAdminDialogMap[playerid][i] = 0;
    }
    return 1;
}

static stock AdminPanel_ResetDialogMap(playerid)
{
    sPlayerAdminDialogRowCount[playerid] = 0;
    for (new i = 0; i < MAX_APANEL_ITEMS; i++)
    {
        sPlayerAdminDialogMap[playerid][i] = 0;
    }
}

static stock bool:AdminPanel_AddDialogMapRow(playerid, body[], body_size, map_value, const row_text[])
{
    if (sPlayerAdminDialogRowCount[playerid] >= MAX_APANEL_ITEMS)
    {
        return false;
    }
    sPlayerAdminDialogMap[playerid][sPlayerAdminDialogRowCount[playerid]] = map_value;
    sPlayerAdminDialogRowCount[playerid]++;
    strcat(body, row_text, body_size);
    return true;
}

static stock AdminPanel_GetItemCategoryTitle(E_ITEM_CATEGORY:cat, output[], len = sizeof(output))
{
    switch (cat)
    {
        case ITEM_CAT_NONE:              format(output, len, "Усі предмети (1..114)");
        case ITEM_CAT_MELEE:             format(output, len, "Холодна зброя та інструменти");
        case ITEM_CAT_FIREARM:           format(output, len, "Вогнепальна зброя та гвинтівки");
        case ITEM_CAT_HEAVY_THROWABLE:   format(output, len, "Важка та метальна зброя");
        case ITEM_CAT_GEAR_ELECTRONICS:  format(output, len, "Спорядження, набої, броня та моди");
        case ITEM_CAT_MEDICAL_FOOD:      format(output, len, "Медикаменти, їжа та напої");
        case ITEM_CAT_ILLEGAL:           format(output, len, "Наркотики та контрабанда");
        case ITEM_CAT_DOCUMENT_CURRENCY: format(output, len, "Документи, ключі та готівка");
        case ITEM_CAT_RAW:               format(output, len, "Сировина (Рівень 0)");
        case ITEM_CAT_INTERMEDIATE:      format(output, len, "Заводські компоненти (Рівень 1)");
        default:                         format(output, len, "Різне");
    }
    return 1;
}

static stock AdminPanel_GetVehicleClassTitle(E_ADMIN_VEH_CLASS:vclass, output[], len = sizeof(output))
{
    switch (vclass)
    {
        case ADMIN_VCLASS_ALL:           format(output, len, "Увесь транспорт (400..611)");
        case ADMIN_VCLASS_SPORTS:        format(output, len, "Спорткари та маслкари");
        case ADMIN_VCLASS_SEDANS:        format(output, len, "Седани, купе та лоурайдери");
        case ADMIN_VCLASS_SUVS_PICKUPS:  format(output, len, "Позашляховики та пікапи");
        case ADMIN_VCLASS_TRUCKS_VANS:   format(output, len, "Вантажівки, фургони та спецтехніка");
        case ADMIN_VCLASS_BIKES:         format(output, len, "Мотоцикли, квадроцикли та велосипеди");
        case ADMIN_VCLASS_EMERGENCY_GOV: format(output, len, "Екстрені, поліція та військові");
        case ADMIN_VCLASS_AIRCRAFT:      format(output, len, "Літаки та гелікоптери");
        case ADMIN_VCLASS_BOATS_TRAINS:  format(output, len, "Човни та залізниця");
        default:                         format(output, len, "Увесь транспорт");
    }
    return 1;
}

static stock AdminPanel_GetGtaVehicleName(model_id, output[], len = sizeof(output))
{
    if (model_id < ADMIN_VEHICLE_MODEL_MIN || model_id > ADMIN_VEHICLE_MODEL_MAX)
    {
        format(output, len, "Невідомий транспорт (%d)", model_id);
        return 0;
    }
    format(output, len, "%s", sGtaVehicleModels[model_id - ADMIN_VEHICLE_MODEL_MIN][E_GVM_NAME]);
    return 1;
}

static stock E_ADMIN_VEH_CLASS:AdminPanel_GetGtaVehicleClass(model_id)
{
    if (model_id < ADMIN_VEHICLE_MODEL_MIN || model_id > ADMIN_VEHICLE_MODEL_MAX)
    {
        return ADMIN_VCLASS_ALL;
    }
    return sGtaVehicleModels[model_id - ADMIN_VEHICLE_MODEL_MIN][E_GVM_CLASS];
}

static stock AdminPanel_GetDefaultItemAmmo(def_id)
{
    switch (def_id)
    {
        case 13, 14: return 30;                 // 9mm Pistol / Silenced 9mm
        case 15: return 21;                     // Desert Eagle
        case 16, 17, 18: return 24;             // Shotguns
        case 19, 20, 21: return 60;             // Micro Uzi / Tec-9 / MP5
        case 22, ITEM_ID_WEAPON_AK74: return 90;// AK-47 / AK-74
        case 23: return 90;                     // M4 Assault Rifle
        case 24, 25: return 20;                 // Hunting / Sniper Rifle
        case 30, 31: return 3;                  // RPG-7 / SAM Launcher
        case 32: return 100;                    // Flamethrower
        case 33: return 200;                    // Minigun
        case 34: return 200;                    // Pepper Spray
        case 35: return 300;                    // Fire Extinguisher
        case 36: return 36;                     // Camera
    }
    return 0;
}

static stock AdminPanel_InitItemDraftDefaults(playerid, def_id)
{
    if (!Item_IsValid(def_id))
    {
        return 0;
    }

    new target = sAdminSpawnDraft[playerid][E_ASD_TARGET_ID];
    if (target < 0 || target >= MAX_PLAYERS || !IsPlayerConnected(target) || !Character_IsLoaded(target))
    {
        target = playerid;
    }

    sAdminSpawnDraft[playerid][E_ASD_KIND] = ADMIN_SPAWN_KIND_ITEM;
    sAdminSpawnDraft[playerid][E_ASD_TARGET_ID] = target;
    sAdminSpawnDraft[playerid][E_ASD_ITEM_DEF_ID] = def_id;
    sAdminSpawnDraft[playerid][E_ASD_ITEM_AMOUNT] = 1;
    sAdminSpawnDraft[playerid][E_ASD_ITEM_DURABILITY] = 100.0;
    sAdminSpawnDraft[playerid][E_ASD_ITEM_AMMO] = AdminPanel_GetDefaultItemAmmo(def_id);
    sAdminSpawnDraft[playerid][E_ASD_ITEM_META1] = 0;
    sAdminSpawnDraft[playerid][E_ASD_ITEM_META2] = 0;
    sAdminSpawnDraft[playerid][E_ASD_ITEM_META_STR][0] = EOS;
    sAdminSpawnDraft[playerid][E_ASD_ITEM_DELIVERY] = 0;

    if (def_id == ITEM_ID_CLOTHING_OUTFIT)
    {
        new skinId = GetPlayerSkin(target);
        if (skinId < 1 || skinId > 311 || skinId == 74)
        {
            skinId = 299;
        }
        sAdminSpawnDraft[playerid][E_ASD_ITEM_META1] = skinId;
        sAdminSpawnDraft[playerid][E_ASD_ITEM_META2] = CLOTHING_STATE_BAG;
    }
    else if (def_id == ITEM_ID_CASH_BUNDLE)
    {
        sAdminSpawnDraft[playerid][E_ASD_ITEM_AMOUNT] = 1000;
        sAdminSpawnDraft[playerid][E_ASD_ITEM_META1] = CASH_FLAG_CLEAN;
        sAdminSpawnDraft[playerid][E_ASD_ITEM_META2] = CURRENCY_USD;
    }
    else if (def_id == ITEM_ID_PHYSICAL_KEYS)
    {
        new const nearVehSlot = Vehicle_AdminGetNearestSlot(target, 12.0);
        if (nearVehSlot >= 0 && Vehicle_GetDbId(nearVehSlot) > 0)
        {
            sAdminSpawnDraft[playerid][E_ASD_ITEM_META1] = Vehicle_GetDbId(nearVehSlot);
            new plate[VEHICLE_PLATE_LEN];
            Vehicle_GetSlotPlate(nearVehSlot, plate, sizeof(plate));
            format(sAdminSpawnDraft[playerid][E_ASD_ITEM_META_STR], STORAGE_ITEM_META_STR_LEN, "AUTO-%s", plate);
        }
    }
    else if (Item_GetCategory(def_id) == ITEM_CAT_FIREARM)
    {
        sAdminSpawnDraft[playerid][E_ASD_ITEM_META2] = Utils_GenerateWeaponSerial();
    }
    else if (Item_IsCaliberAmmo(def_id))
    {
        sAdminSpawnDraft[playerid][E_ASD_ITEM_AMOUNT] = (def_id == ITEM_ID_AMMO_PG7V_ROCKET || def_id == ITEM_ID_AMMO_FIM92_MISSILE) ? 3 : 60;
    }
    return 1;
}

static stock AdminPanel_InitVehicleDraftDefaults(playerid, model_id)
{
    if (model_id < ADMIN_VEHICLE_MODEL_MIN || model_id > ADMIN_VEHICLE_MODEL_MAX)
    {
        return 0;
    }

    new target = sAdminSpawnDraft[playerid][E_ASD_TARGET_ID];
    if (target < 0 || target >= MAX_PLAYERS || !IsPlayerConnected(target) || !Character_IsLoaded(target))
    {
        target = playerid;
    }

    new E_FUEL_TYPE:defFuel = FUEL_REGULAR;
    new maxFuelMl = VEHICLE_DEFAULT_MAX_FUEL_ML;
    Vehicle_GetDefaultFuelSpecs(model_id, defFuel, maxFuelMl);
    #pragma unused maxFuelMl

    sAdminSpawnDraft[playerid][E_ASD_KIND] = ADMIN_SPAWN_KIND_VEHICLE;
    sAdminSpawnDraft[playerid][E_ASD_TARGET_ID] = target;
    sAdminSpawnDraft[playerid][E_ASD_VEH_MODEL_ID] = model_id;
    sAdminSpawnDraft[playerid][E_ASD_VEH_COLOR1] = 0;
    sAdminSpawnDraft[playerid][E_ASD_VEH_COLOR2] = 0;
    sAdminSpawnDraft[playerid][E_ASD_VEH_FUEL_TYPE] = defFuel;
    sAdminSpawnDraft[playerid][E_ASD_VEH_FUEL_PERCENT] = 100;
    sAdminSpawnDraft[playerid][E_ASD_VEH_ENGINE_HP] = 1000.0;
    sAdminSpawnDraft[playerid][E_ASD_VEH_BODY_HP] = 1000.0;
    format(sAdminSpawnDraft[playerid][E_ASD_VEH_PLATE], VEHICLE_PLATE_LEN, "SA-ADMIN");

    new orgId = Character_GetOrgId(target);
    if (orgId <= 0)
    {
        orgId = 1;
    }
    sAdminSpawnDraft[playerid][E_ASD_VEH_ORG_ID] = orgId;
    return 1;
}

static stock bool:AdminPanel_DoesItemMatchFilter(playerid, def_id)
{
    if (!Item_IsValid(def_id))
    {
        return false;
    }

    new const catFilter = sAdminSpawnDraft[playerid][E_ASD_CATEGORY_FILTER];
    if (catFilter > 0 && _:Item_GetCategory(def_id) != catFilter)
    {
        return false;
    }

    if (sAdminSpawnDraft[playerid][E_ASD_SEARCH_QUERY][0] != EOS)
    {
        new name[ITEM_DISPLAY_NAME_LEN], code[ITEM_CODE_NAME_LEN], idStr[16];
        Item_GetName(def_id, name, sizeof(name));
        Item_GetCodeName(def_id, code, sizeof(code));
        format(idStr, sizeof(idStr), "%d", def_id);

        if (strfind(name, sAdminSpawnDraft[playerid][E_ASD_SEARCH_QUERY], true) == -1 &&
            strfind(code, sAdminSpawnDraft[playerid][E_ASD_SEARCH_QUERY], true) == -1 &&
            strfind(idStr, sAdminSpawnDraft[playerid][E_ASD_SEARCH_QUERY], true) == -1)
        {
            return false;
        }
    }
    return true;
}

static stock bool:AdminPanel_DoesVehicleMatchFilter(playerid, model_id)
{
    if (model_id < ADMIN_VEHICLE_MODEL_MIN || model_id > ADMIN_VEHICLE_MODEL_MAX)
    {
        return false;
    }

    new const classFilter = sAdminSpawnDraft[playerid][E_ASD_CATEGORY_FILTER];
    if (classFilter > 0 && _:AdminPanel_GetGtaVehicleClass(model_id) != classFilter)
    {
        return false;
    }

    if (sAdminSpawnDraft[playerid][E_ASD_SEARCH_QUERY][0] != EOS)
    {
        new name[32], idStr[16];
        AdminPanel_GetGtaVehicleName(model_id, name, sizeof(name));
        format(idStr, sizeof(idStr), "%d", model_id);

        if (strfind(name, sAdminSpawnDraft[playerid][E_ASD_SEARCH_QUERY], true) == -1 &&
            strfind(idStr, sAdminSpawnDraft[playerid][E_ASD_SEARCH_QUERY], true) == -1)
        {
            return false;
        }
    }
    return true;
}

static stock AdminPanel_ShowSpawnCategories(playerid, E_ADMIN_SPAWN_KIND:kind, target_playerid = INVALID_PLAYER_ID)
{
    if (kind == ADMIN_SPAWN_KIND_ITEM)
    {
        if (!AdminPanel_Require(playerid, ADMIN_PERM_INV_GIVE_ITEM, "ADMIN_INV_GIVE"))
        {
            return 0;
        }
    }
    else if (kind == ADMIN_SPAWN_KIND_VEHICLE)
    {
        if (!AdminPanel_Require(playerid, ADMIN_PERM_VEH_SPAWN, "ADMIN_VEH_SPAWN"))
        {
            return 0;
        }
    }
    else
    {
        return 0;
    }

    sAdminSpawnDraft[playerid][E_ASD_KIND] = kind;
    if (target_playerid != INVALID_PLAYER_ID &&
        target_playerid >= 0 &&
        target_playerid < MAX_PLAYERS &&
        IsPlayerConnected(target_playerid) &&
        Character_IsLoaded(target_playerid))
    {
        sAdminSpawnDraft[playerid][E_ASD_TARGET_ID] = target_playerid;
    }
    else if (sAdminSpawnDraft[playerid][E_ASD_TARGET_ID] < 0 ||
             sAdminSpawnDraft[playerid][E_ASD_TARGET_ID] >= MAX_PLAYERS ||
             !IsPlayerConnected(sAdminSpawnDraft[playerid][E_ASD_TARGET_ID]) ||
             !Character_IsLoaded(sAdminSpawnDraft[playerid][E_ASD_TARGET_ID]))
    {
        sAdminSpawnDraft[playerid][E_ASD_TARGET_ID] = playerid;
    }

    sAdminSpawnDraft[playerid][E_ASD_SEARCH_QUERY][0] = EOS;
    sAdminSpawnDraft[playerid][E_ASD_FROM_INSPECTOR] = false;
    sPlayerApanelPage[playerid] = 0;

    new const target = sAdminSpawnDraft[playerid][E_ASD_TARGET_ID];
    new targetName[MAX_PLAYER_NAME + 1];
    AdminPanel_GetTargetName(target, targetName, sizeof(targetName));

    AdminPanel_ResetDialogMap(playerid);
    new body[MAX_ADMIN_DIALOG_BUFFER];
    body[0] = EOS;
    strcat(body, "Категорія / Дія\tОпис і кількість\n", sizeof(body));

    AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), ADMIN_MAP_SEARCH_ROW,
        "[ Пошук за ID або назвою... ]\tШвидкий пошук у каталозі\n");

    new targetRow[160];
    format(targetRow, sizeof(targetRow), "[ Ціль: %s (ID %d)%s ]\tНатисніть, щоб обрати іншого гравця\n",
        targetName, target, (target == playerid) ? (" [Себе]") : (""));
    AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), ADMIN_MAP_CHANGE_TARGET, targetRow);

    if (kind == ADMIN_SPAWN_KIND_ITEM)
    {
        static const E_ITEM_CATEGORY:sCatOrder[10] =
        {
            ITEM_CAT_NONE,
            ITEM_CAT_FIREARM,
            ITEM_CAT_GEAR_ELECTRONICS,
            ITEM_CAT_MELEE,
            ITEM_CAT_HEAVY_THROWABLE,
            ITEM_CAT_MEDICAL_FOOD,
            ITEM_CAT_ILLEGAL,
            ITEM_CAT_DOCUMENT_CURRENCY,
            ITEM_CAT_RAW,
            ITEM_CAT_INTERMEDIATE
        };

        for (new c = 0; c < sizeof(sCatOrder); c++)
        {
            new const E_ITEM_CATEGORY:cat = sCatOrder[c];
            new count = 0;
            for (new defId = 1; defId <= TOTAL_SEED_ITEM_DEFS; defId++)
            {
                if (!Item_IsValid(defId)) continue;
                if (cat == ITEM_CAT_NONE || Item_GetCategory(defId) == cat)
                {
                    count++;
                }
            }

            new catTitle[64], rowLine[160];
            AdminPanel_GetItemCategoryTitle(cat, catTitle, sizeof(catTitle));
            format(rowLine, sizeof(rowLine), "%s\t%d шт.\n", catTitle, count);
            AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:cat, rowLine);
        }

        new title[128];
        format(title, sizeof(title), "Каталог предметів - Ціль: %s (ID %d)", targetName, target);
        ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_CATEGORIES, DIALOG_STYLE_TABLIST_HEADERS,
            title, body, "Обрати", "Назад");
    }
    else
    {
        for (new vc = _:ADMIN_VCLASS_ALL; vc <= _:ADMIN_VCLASS_BOATS_TRAINS; vc++)
        {
            new count = 0;
            for (new modelId = ADMIN_VEHICLE_MODEL_MIN; modelId <= ADMIN_VEHICLE_MODEL_MAX; modelId++)
            {
                if (vc == _:ADMIN_VCLASS_ALL || _:AdminPanel_GetGtaVehicleClass(modelId) == vc)
                {
                    count++;
                }
            }

            new classTitle[64], rowLine[160];
            AdminPanel_GetVehicleClassTitle(E_ADMIN_VEH_CLASS:vc, classTitle, sizeof(classTitle));
            format(rowLine, sizeof(rowLine), "%s\t%d мод.\n", classTitle, count);
            AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), vc, rowLine);
        }

        new title[128];
        format(title, sizeof(title), "Каталог транспорту - Ціль: %s (ID %d)", targetName, target);
        ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_CATEGORIES, DIALOG_STYLE_TABLIST_HEADERS,
            title, body, "Обрати", "Назад");
    }
    return 1;
}

static stock AdminPanel_ShowSpawnCatalogPage(playerid)
{
    new const E_ADMIN_SPAWN_KIND:kind = sAdminSpawnDraft[playerid][E_ASD_KIND];
    if (kind != ADMIN_SPAWN_KIND_ITEM && kind != ADMIN_SPAWN_KIND_VEHICLE)
    {
        return 0;
    }

    new matchedIds[256];
    new totalMatched = 0;

    if (kind == ADMIN_SPAWN_KIND_ITEM)
    {
        for (new defId = 1; defId <= TOTAL_SEED_ITEM_DEFS; defId++)
        {
            if (AdminPanel_DoesItemMatchFilter(playerid, defId))
            {
                matchedIds[totalMatched++] = defId;
            }
        }
    }
    else
    {
        for (new modelId = ADMIN_VEHICLE_MODEL_MIN; modelId <= ADMIN_VEHICLE_MODEL_MAX; modelId++)
        {
            if (AdminPanel_DoesVehicleMatchFilter(playerid, modelId))
            {
                matchedIds[totalMatched++] = modelId;
            }
        }
    }

    if (totalMatched == 0)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "Записів у каталозі не знайдено. Фільтр пошуку скинуто.");
        sAdminSpawnDraft[playerid][E_ASD_SEARCH_QUERY][0] = EOS;
        return AdminPanel_ShowSpawnCategories(playerid, kind, sAdminSpawnDraft[playerid][E_ASD_TARGET_ID]);
    }

    new totalPages = (totalMatched + ADMIN_SPAWN_PAGE_SIZE - 1) / ADMIN_SPAWN_PAGE_SIZE;
    if (totalPages < 1) totalPages = 1;

    if (sPlayerApanelPage[playerid] < 0) sPlayerApanelPage[playerid] = 0;
    if (sPlayerApanelPage[playerid] >= totalPages) sPlayerApanelPage[playerid] = totalPages - 1;

    new const page = sPlayerApanelPage[playerid];
    new const startIdx = page * ADMIN_SPAWN_PAGE_SIZE;
    new endIdx = startIdx + ADMIN_SPAWN_PAGE_SIZE;
    if (endIdx > totalMatched) endIdx = totalMatched;

    AdminPanel_ResetDialogMap(playerid);
    new body[MAX_ADMIN_DIALOG_BUFFER];
    body[0] = EOS;

    if (kind == ADMIN_SPAWN_KIND_ITEM)
    {
        strcat(body, "Назва предмета\tID та характеристики\n", sizeof(body));
    }
    else
    {
        strcat(body, "Модель транспорту\tID моделі та пальне\n", sizeof(body));
    }

    // Row 0: [ Search by ID or Name... ]
    if (sAdminSpawnDraft[playerid][E_ASD_SEARCH_QUERY][0] != EOS)
    {
        new searchRow[160];
        format(searchRow, sizeof(searchRow), "[ Пошук за ID або назвою... ]\tАктивний фільтр: \"%s\"\n",
            sAdminSpawnDraft[playerid][E_ASD_SEARCH_QUERY]);
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), ADMIN_MAP_SEARCH_ROW, searchRow);
    }
    else
    {
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), ADMIN_MAP_SEARCH_ROW,
            "[ Пошук за ID або назвою... ]\tФільтр або перехід за ID/назвою\n");
    }

    for (new idx = startIdx; idx < endIdx; idx++)
    {
        new const entityId = matchedIds[idx];
        new rowLine[192];

        if (kind == ADMIN_SPAWN_KIND_ITEM)
        {
            new itemName[ITEM_DISPLAY_NAME_LEN];
            Item_GetName(entityId, itemName, sizeof(itemName));
            new const weightG = Item_GetBaseWeight(entityId);
            new const volMl = Item_GetBaseVolume(entityId);
            format(rowLine, sizeof(rowLine), "%s\tID %d | %d.%02d кг | %d.%02d л\n",
                itemName, entityId,
                weightG / 1000, (weightG % 1000) / 10,
                volMl / 1000, (volMl % 1000) / 10);
        }
        else
        {
            new modelName[32], fuelLabel[24];
            AdminPanel_GetGtaVehicleName(entityId, modelName, sizeof(modelName));
            new E_FUEL_TYPE:defFuel = FUEL_REGULAR;
            new maxFuelMl = VEHICLE_DEFAULT_MAX_FUEL_ML;
            Vehicle_GetDefaultFuelSpecs(entityId, defFuel, maxFuelMl);
            switch (defFuel)
            {
                case FUEL_DIESEL:   format(fuelLabel, sizeof(fuelLabel), "Дизель (%dл)", maxFuelMl / 1000);
                case FUEL_JET_FUEL: format(fuelLabel, sizeof(fuelLabel), "Авіапальне (%dл)", maxFuelMl / 1000);
                default:            format(fuelLabel, sizeof(fuelLabel), "Бензин (%dл)", maxFuelMl / 1000);
            }
            format(rowLine, sizeof(rowLine), "%s\tМодель %d | %s\n",
                modelName, entityId, fuelLabel);
        }
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), entityId, rowLine);
    }

    if (page > 0)
    {
        new prevLine[128];
        format(prevLine, sizeof(prevLine), "[<<] Попередня сторінка\tСтор. %d із %d\n", page, totalPages);
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), ADMIN_MAP_PREV_PAGE, prevLine);
    }
    if ((page + 1) < totalPages)
    {
        new nextLine[128];
        format(nextLine, sizeof(nextLine), "[>>] Наступна сторінка\tСтор. %d із %d\n", page + 2, totalPages);
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), ADMIN_MAP_NEXT_PAGE, nextLine);
    }

    new title[144], catTitle[64];
    if (kind == ADMIN_SPAWN_KIND_ITEM)
    {
        AdminPanel_GetItemCategoryTitle(E_ITEM_CATEGORY:sAdminSpawnDraft[playerid][E_ASD_CATEGORY_FILTER], catTitle, sizeof(catTitle));
        format(title, sizeof(title), "Предмети: %s (Стор. %d/%d, всього %d)", catTitle, page + 1, totalPages, totalMatched);
    }
    else
    {
        AdminPanel_GetVehicleClassTitle(E_ADMIN_VEH_CLASS:sAdminSpawnDraft[playerid][E_ASD_CATEGORY_FILTER], catTitle, sizeof(catTitle));
        format(title, sizeof(title), "Транспорт: %s (Стор. %d/%d, всього %d)", catTitle, page + 1, totalPages, totalMatched);
    }

    ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_CATALOG, DIALOG_STYLE_TABLIST_HEADERS,
        title, body, "Інспектор", "Категорії");
    return 1;
}

static stock AdminPanel_ShowSpawnSearchPrompt(playerid, bool:fromInspector)
{
    sAdminSpawnDraft[playerid][E_ASD_FROM_INSPECTOR] = fromInspector;
    if (sAdminSpawnDraft[playerid][E_ASD_KIND] == ADMIN_SPAWN_KIND_ITEM)
    {
        ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_SEARCH, DIALOG_STYLE_INPUT,
            "Пошук у каталозі предметів",
            "Введіть точний ID предмета (1..114), щоб відкрити Інспектор,\nабо частину назви/коду для фільтрації каталогу:\n(Залиште порожнім, щоб показати всі предмети)",
            "Пошук", "Назад");
    }
    else
    {
        ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_SEARCH, DIALOG_STYLE_INPUT,
            "Пошук у каталозі транспорту",
            "Введіть точний ID моделі GTA SA (400..611), щоб відкрити Інспектор,\nабо частину назви моделі (напр., Infernus, Sultan, LSPD):\n(Залиште порожнім, щоб показати весь транспорт)",
            "Пошук", "Назад");
    }
    return 1;
}

static stock AdminPanel_ShowSpawnInspector(playerid)
{
    new const E_ADMIN_SPAWN_KIND:kind = sAdminSpawnDraft[playerid][E_ASD_KIND];
    if (kind != ADMIN_SPAWN_KIND_ITEM && kind != ADMIN_SPAWN_KIND_VEHICLE)
    {
        return 0;
    }

    new target = sAdminSpawnDraft[playerid][E_ASD_TARGET_ID];
    if (target < 0 || target >= MAX_PLAYERS || !IsPlayerConnected(target) || !Character_IsLoaded(target))
    {
        target = playerid;
        sAdminSpawnDraft[playerid][E_ASD_TARGET_ID] = playerid;
    }

    new targetName[MAX_PLAYER_NAME + 1];
    AdminPanel_GetTargetName(target, targetName, sizeof(targetName));

    AdminPanel_ResetDialogMap(playerid);
    new body[MAX_ADMIN_DIALOG_BUFFER];
    body[0] = EOS;
    strcat(body, "Параметр\tЗначення\n", sizeof(body));

    // Row 0: [>>] SPAWN NOW | Execute with current parameters
    AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:AIF_SPAWN_NOW,
        "[>>] ЗАСПАВНИТИ\tВиконати з поточними параметрами\n");

    new rowLine[224];
    format(rowLine, sizeof(rowLine), "Цільовий гравець\t%s (ID %d)%s\n",
        targetName, target, (target == playerid) ? (" [Себе]") : (""));
    AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:AIF_TARGET_PLAYER, rowLine);

    if (kind == ADMIN_SPAWN_KIND_ITEM)
    {
        new const defId = sAdminSpawnDraft[playerid][E_ASD_ITEM_DEF_ID];
        new itemName[ITEM_DISPLAY_NAME_LEN];
        Item_GetName(defId, itemName, sizeof(itemName));

        format(rowLine, sizeof(rowLine), "Предмет\t%s (ID %d)\n", itemName, defId);
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:AIF_ENTITY_SELECT, rowLine);

        format(rowLine, sizeof(rowLine), "Кількість\t%d шт. (Макс. стек: %d)\n",
            sAdminSpawnDraft[playerid][E_ASD_ITEM_AMOUNT], Item_GetMaxStack(defId));
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:AIF_ITEM_QUANTITY, rowLine);

        format(rowLine, sizeof(rowLine), "Стан / Міцність\t%.1f%%\n",
            sAdminSpawnDraft[playerid][E_ASD_ITEM_DURABILITY]);
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:AIF_ITEM_DURABILITY, rowLine);

        new const calDef = Item_GetCaliberDefIdForWeapon(defId);
        if (calDef > 0)
        {
            new calName[ITEM_DISPLAY_NAME_LEN];
            Item_GetName(calDef, calName, sizeof(calName));
            format(rowLine, sizeof(rowLine), "Набої / Заряди\t%d шт. (%s, ID %d)\n",
                sAdminSpawnDraft[playerid][E_ASD_ITEM_AMMO], calName, calDef);
        }
        else
        {
            format(rowLine, sizeof(rowLine), "Набої / Заряди\t%d\n",
                sAdminSpawnDraft[playerid][E_ASD_ITEM_AMMO]);
        }
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:AIF_ITEM_AMMO, rowLine);

        new const meta1 = sAdminSpawnDraft[playerid][E_ASD_ITEM_META1];
        if (defId == ITEM_ID_CLOTHING_OUTFIT)
        {
            format(rowLine, sizeof(rowLine), "Модулі / Метадані 1\tID скіна: %d\n", meta1);
        }
        else if (defId == ITEM_ID_CASH_BUNDLE)
        {
            format(rowLine, sizeof(rowLine), "Модулі / Метадані 1\t%s (%d)\n",
                (meta1 == CASH_FLAG_DIRTY) ? ("Брудні кошти [DIRTY_FLAG=1]") : ("Чисті кошти [0]"), meta1);
        }
        else if (defId == ITEM_ID_PHYSICAL_KEYS)
        {
            format(rowLine, sizeof(rowLine), "Модулі / Метадані 1\tDB ID авто/нерухомості: %d\n", meta1);
        }
        else if (Item_GetCategory(defId) == ITEM_CAT_FIREARM)
        {
            new modText[64];
            Weapons_FormatModFlagsShort(meta1, modText, sizeof(modText));
            format(rowLine, sizeof(rowLine), "Модулі / Метадані 1\tБітова маска %d (%s)\n", meta1, modText);
        }
        else
        {
            format(rowLine, sizeof(rowLine), "Модулі / Метадані 1\tmeta_int1 = %d\n", meta1);
        }
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:AIF_ITEM_META1, rowLine);

        new const meta2 = sAdminSpawnDraft[playerid][E_ASD_ITEM_META2];
        if (defId == ITEM_ID_CLOTHING_OUTFIT)
        {
            format(rowLine, sizeof(rowLine), "Додаткові метадані / Тег\t%s (meta_int2 = %d)\n",
                (meta2 == CLOTHING_STATE_EQUIPPED) ? ("Одягнуто [1]") : ("У сумці [0]"), meta2);
        }
        else if (defId == ITEM_ID_CASH_BUNDLE)
        {
            new currStr[16];
            switch (meta2)
            {
                case CURRENCY_EUR: format(currStr, sizeof(currStr), "EUR (2)");
                case CURRENCY_CNY: format(currStr, sizeof(currStr), "CNY (3)");
                default:           format(currStr, sizeof(currStr), "USD (1)");
            }
            format(rowLine, sizeof(rowLine), "Додаткові метадані / Тег\tВалюта: %s\n", currStr);
        }
        else if (sAdminSpawnDraft[playerid][E_ASD_ITEM_META_STR][0] != EOS)
        {
            format(rowLine, sizeof(rowLine), "Додаткові метадані / Тег\tmeta_int2 = %d | Тег: \"%s\"\n",
                meta2, sAdminSpawnDraft[playerid][E_ASD_ITEM_META_STR]);
        }
        else
        {
            format(rowLine, sizeof(rowLine), "Додаткові метадані / Тег\tmeta_int2 = %d | Тег: (немає)\n", meta2);
        }
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:AIF_ITEM_META2, rowLine);

        format(rowLine, sizeof(rowLine), "Спосіб видачі\t%s\n",
            (sAdminSpawnDraft[playerid][E_ASD_ITEM_DELIVERY] == 0)
                ? ("Інвентар Шар 1 (PLAYER_LAYER1)")
                : ("Скидання на землю (біля цілі)"));
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:AIF_ITEM_DELIVERY, rowLine);

        new title[144];
        format(title, sizeof(title), "Інспектор предмета - %s (ID %d)", itemName, defId);
        ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_INSPECTOR, DIALOG_STYLE_TABLIST_HEADERS,
            title, body, "Обрати", "Каталог");
    }
    else
    {
        new const modelId = sAdminSpawnDraft[playerid][E_ASD_VEH_MODEL_ID];
        new modelName[32];
        AdminPanel_GetGtaVehicleName(modelId, modelName, sizeof(modelName));

        format(rowLine, sizeof(rowLine), "Модель\t%s (ID моделі %d)\n", modelName, modelId);
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:AIF_ENTITY_SELECT, rowLine);

        format(rowLine, sizeof(rowLine), "Основний / Додатковий колір\t%d / %d\n",
            sAdminSpawnDraft[playerid][E_ASD_VEH_COLOR1],
            sAdminSpawnDraft[playerid][E_ASD_VEH_COLOR2]);
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:AIF_VEH_COLORS, rowLine);

        new fuelName[24];
        switch (sAdminSpawnDraft[playerid][E_ASD_VEH_FUEL_TYPE])
        {
            case FUEL_DIESEL:   format(fuelName, sizeof(fuelName), "Дизель");
            case FUEL_JET_FUEL: format(fuelName, sizeof(fuelName), "Авіапальне");
            default:            format(fuelName, sizeof(fuelName), "Бензин");
        }
        format(rowLine, sizeof(rowLine), "Тип пального\t%s (Натисніть для зміни)\n", fuelName);
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:AIF_VEH_FUEL_TYPE, rowLine);

        format(rowLine, sizeof(rowLine), "Рівень пального\t%d%%\n",
            sAdminSpawnDraft[playerid][E_ASD_VEH_FUEL_PERCENT]);
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:AIF_VEH_FUEL_LEVEL, rowLine);

        format(rowLine, sizeof(rowLine), "Стан двигуна та кузова\t%.1f / %.1f HP\n",
            sAdminSpawnDraft[playerid][E_ASD_VEH_ENGINE_HP],
            sAdminSpawnDraft[playerid][E_ASD_VEH_BODY_HP]);
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:AIF_VEH_HEALTH, rowLine);

        format(rowLine, sizeof(rowLine), "Номерний знак\t%s\n",
            sAdminSpawnDraft[playerid][E_ASD_VEH_PLATE]);
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:AIF_VEH_PLATE, rowLine);

        new persistText[96];
        switch (sAdminSpawnDraft[playerid][E_ASD_VEH_PERSISTENCE])
        {
            case 1: format(persistText, sizeof(persistText), "Особисте авто + фізичний ключ (ID 72)");
            case 2:
            {
                new orgName[ORG_NAME_LEN];
                if (!Organizations_GetName(sAdminSpawnDraft[playerid][E_ASD_VEH_ORG_ID], orgName, sizeof(orgName)))
                {
                    format(orgName, sizeof(orgName), "Орг. #%d", sAdminSpawnDraft[playerid][E_ASD_VEH_ORG_ID]);
                }
                format(persistText, sizeof(persistText), "Автопарк організації (%s, ID %d)",
                    orgName, sAdminSpawnDraft[playerid][E_ASD_VEH_ORG_ID]);
            }
            default: format(persistText, sizeof(persistText), "Тимчасове авто (лише в ОЗП)");
        }
        format(rowLine, sizeof(rowLine), "Збереження / Власність\t%s\n", persistText);
        AdminPanel_AddDialogMapRow(playerid, body, sizeof(body), _:AIF_VEH_PERSISTENCE, rowLine);

        new title[144];
        format(title, sizeof(title), "Інспектор транспорту - %s (%d)", modelName, modelId);
        ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_INSPECTOR, DIALOG_STYLE_TABLIST_HEADERS,
            title, body, "Обрати", "Каталог");
    }
    return 1;
}

static stock AdminPanel_ExecuteItemSpawnDraft(playerid)
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_INV_GIVE_ITEM, "ADMIN_INV_GIVE"))
    {
        return 0;
    }

    new const target = sAdminSpawnDraft[playerid][E_ASD_TARGET_ID];
    if (!AdminPanel_ValidTarget(playerid, target))
    {
        return 0;
    }

    new const defId = sAdminSpawnDraft[playerid][E_ASD_ITEM_DEF_ID];
    new const amount = sAdminSpawnDraft[playerid][E_ASD_ITEM_AMOUNT];
    new Float:durability = sAdminSpawnDraft[playerid][E_ASD_ITEM_DURABILITY];
    new const ammo = sAdminSpawnDraft[playerid][E_ASD_ITEM_AMMO];
    new const meta1 = sAdminSpawnDraft[playerid][E_ASD_ITEM_META1];
    new const meta2 = sAdminSpawnDraft[playerid][E_ASD_ITEM_META2];
    new const delivery = sAdminSpawnDraft[playerid][E_ASD_ITEM_DELIVERY];

    if (!Item_IsValid(defId) || amount <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Некоректний ID предмета або кількість.");
        return 0;
    }
    if (durability < 1.0 || durability > 100.0)
    {
        durability = 100.0;
    }

    new const calDef = Item_GetCaliberDefIdForWeapon(defId);
    new const storedWeaponAmmo = (calDef > 0) ? 0 : ammo;

    new itemName[ITEM_DISPLAY_NAME_LEN], targetName[MAX_PLAYER_NAME + 1];
    Item_GetName(defId, itemName, sizeof(itemName));
    AdminPanel_GetTargetName(target, targetName, sizeof(targetName));

    if (delivery == 1)
    {
        // Ground Drop (WORLD_DROP) at target position
        new Float:x, Float:y, Float:z, Float:a;
        GetPlayerPos(target, x, y, z);
        GetPlayerFacingAngle(target, a);
        x += (floatsin(-a, degrees) * 1.2);
        y += (floatcos(-a, degrees) * 1.2);

        new const dropSlot = Storage_CreateWorldDrop(
            x, y, z,
            GetPlayerInterior(target),
            GetPlayerVirtualWorld(target),
            defId);

        if (!Storage_IsValidSlot(dropSlot))
        {
            SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося створити контейнер WORLD_DROP.");
            return 0;
        }

        new outItemSlot = INVALID_STORAGE_ITEM_SLOT;
        new const E_STORAGE_RESULT:res = Storage_GiveItem(
            dropSlot,
            defId,
            amount,
            storedWeaponAmmo,
            durability,
            meta1,
            meta2,
            sAdminSpawnDraft[playerid][E_ASD_ITEM_META_STR],
            outItemSlot,
            playerid);

        if (res != STORAGE_RES_OK)
        {
            Storage_DestroyExpiredOrEmpty(dropSlot);
            SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося заповнити контейнер WORLD_DROP (перевищено ліміт місткості або вкладеності).");
            return 0;
        }

        if (calDef > 0 && ammo > 0)
        {
            new outAmmoSlot = INVALID_STORAGE_ITEM_SLOT;
            Storage_GiveItem(dropSlot, calDef, ammo, 0, 100.0, 0, 0, "", outAmmoSlot, playerid);
        }

        new msg[224];
        format(msg, sizeof(msg), "Заспавнено %s (ID %d) x%d на землю біля %s (ID %d).",
            itemName, defId, amount, targetName, target);
        SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

        new auditDetails[256];
        format(auditDetails, sizeof(auditDetails),
            "WORLD_DROP item %s (ID %d) x%d | dura=%.1f ammo=%d m1=%d m2=%d",
            itemName, defId, amount, durability, ammo, meta1, meta2);
        AdminPanel_SendAudit(playerid, target, "ADMIN_GIVE_ITEM", defId, amount, auditDetails);
        return 1;
    }

    // Delivery Mode 0: Inventory Layer 1 (PLAYER_LAYER1)
    new const layer1Slot = Character_GetLayer1Slot(target);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Сховище Шару 1 цільового гравця недоступне.");
        return 0;
    }

    new outSlot = INVALID_STORAGE_ITEM_SLOT;
    new const E_STORAGE_RESULT:result = Storage_GiveItem(
        layer1Slot,
        defId,
        amount,
        storedWeaponAmmo,
        durability,
        meta1,
        meta2,
        sAdminSpawnDraft[playerid][E_ASD_ITEM_META_STR],
        outSlot,
        playerid);

    if (result == STORAGE_RES_LOCKED)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Інвентар цілі зараз заблоковано активною транзакцією сховища.");
        return 0;
    }
    if (result != STORAGE_RES_OK)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося видати предмет у Шар 1: перевищено ліміт ваги, об'єму або вкладеності.");
        return 0;
    }

    if (calDef > 0 && ammo > 0)
    {
        new outAmmoSlot = INVALID_STORAGE_ITEM_SLOT;
        Storage_GiveItem(layer1Slot, calDef, ammo, 0, 100.0, 0, 0, "", outAmmoSlot, playerid);
    }

    if (defId == ITEM_ID_CLOTHING_OUTFIT && meta2 == CLOTHING_STATE_EQUIPPED && Storage_IsValidItemSlot(outSlot))
    {
        Character_WearOutfitItem(target, outSlot);
    }
    Character_SyncLayer1Weapons(target);

    new msg[224];
    format(msg, sizeof(msg), "Видано %s (ID %d) x%d гравцю %s (ID %d) [Шар 1].",
        itemName, defId, amount, targetName, target);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    if (target != playerid)
    {
        new notify[192];
        format(notify, sizeof(notify), "Адміністратор видав вам предмет %s x%d в інвентар.", itemName, amount);
        SendClientMessage(target, COLOR_UI_INFO, notify);
    }

    new auditDetails[256];
    format(auditDetails, sizeof(auditDetails),
        "Issued %s (ID %d) x%d | dura=%.1f ammo=%d m1=%d m2=%d",
        itemName, defId, amount, durability, ammo, meta1, meta2);
    AdminPanel_SendAudit(playerid, target, "ADMIN_GIVE_ITEM", defId, amount, auditDetails);
    return 1;
}

static stock AdminPanel_ExecuteVehicleSpawnDraft(playerid)
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_VEH_SPAWN, "ADMIN_VEH_SPAWN"))
    {
        return 0;
    }

    new const persistence = sAdminSpawnDraft[playerid][E_ASD_VEH_PERSISTENCE];
    if (persistence == 1 && !AdminPanel_Require(playerid, ADMIN_PERM_VEH_KEYS, "ADMIN_VEH_KEYS"))
    {
        return 0;
    }

    new const target = sAdminSpawnDraft[playerid][E_ASD_TARGET_ID];
    if (!AdminPanel_ValidTarget(playerid, target))
    {
        return 0;
    }

    new const modelId = sAdminSpawnDraft[playerid][E_ASD_VEH_MODEL_ID];
    if (modelId < ADMIN_VEHICLE_MODEL_MIN || modelId > ADMIN_VEHICLE_MODEL_MAX)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Некоректний ID моделі транспорту (допустимо 400..611).");
        return 0;
    }

    new bool:keyIssued = false;
    new const slot = Vehicle_AdminSpawnCustom(
        target,
        modelId,
        sAdminSpawnDraft[playerid][E_ASD_VEH_COLOR1],
        sAdminSpawnDraft[playerid][E_ASD_VEH_COLOR2],
        sAdminSpawnDraft[playerid][E_ASD_VEH_FUEL_TYPE],
        sAdminSpawnDraft[playerid][E_ASD_VEH_FUEL_PERCENT],
        sAdminSpawnDraft[playerid][E_ASD_VEH_ENGINE_HP],
        sAdminSpawnDraft[playerid][E_ASD_VEH_BODY_HP],
        sAdminSpawnDraft[playerid][E_ASD_VEH_PLATE],
        persistence,
        sAdminSpawnDraft[playerid][E_ASD_VEH_ORG_ID],
        keyIssued);

    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося заспавнити транспорт: пул транспорту сервера переповнений.");
        return 0;
    }

    new modelName[32], targetName[MAX_PLAYER_NAME + 1], modeLabel[48];
    AdminPanel_GetGtaVehicleName(modelId, modelName, sizeof(modelName));
    AdminPanel_GetTargetName(target, targetName, sizeof(targetName));

    switch (persistence)
    {
        case 1: format(modeLabel, sizeof(modeLabel), "Особистий + ключ ID 72");
        case 2: format(modeLabel, sizeof(modeLabel), "Автопарк організації #%d", sAdminSpawnDraft[playerid][E_ASD_VEH_ORG_ID]);
        default: format(modeLabel, sizeof(modeLabel), "Тимчасовий");
    }

    new msg[240];
    format(msg, sizeof(msg), "Заспавнено %s (Модель %d) [%s, Номер: %s] для %s (ID %d).",
        modelName, modelId, modeLabel, sAdminSpawnDraft[playerid][E_ASD_VEH_PLATE], targetName, target);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    if (target != playerid)
    {
        new notify[192];
        format(notify, sizeof(notify), "Адміністратор заспавнив біля вас %s (%s).", modelName, modeLabel);
        SendClientMessage(target, COLOR_UI_INFO, notify);
    }

    new auditDetails[256];
    format(auditDetails, sizeof(auditDetails),
        "Spawned %s (%d) | mode=%s plate=%s colors=%d/%d fuel=%d%% hp=%.0f/%.0f key=%d",
        modelName, modelId, modeLabel,
        sAdminSpawnDraft[playerid][E_ASD_VEH_PLATE],
        sAdminSpawnDraft[playerid][E_ASD_VEH_COLOR1],
        sAdminSpawnDraft[playerid][E_ASD_VEH_COLOR2],
        sAdminSpawnDraft[playerid][E_ASD_VEH_FUEL_PERCENT],
        sAdminSpawnDraft[playerid][E_ASD_VEH_ENGINE_HP],
        sAdminSpawnDraft[playerid][E_ASD_VEH_BODY_HP],
        keyIssued ? 1 : 0);
    AdminPanel_SendAudit(playerid, target, "ADMIN_VEH_SPAWN",
        (persistence == 1 && keyIssued) ? ITEM_ID_PHYSICAL_KEYS : 0,
        modelId,
        auditDetails);
    return 1;
}

static stock AdminPanel_OpenInspectorParamEditor(playerid, E_ADMIN_INSPECTOR_FIELD:field)
{
    sAdminSpawnDraft[playerid][E_ASD_EDIT_FIELD] = field;
    switch (field)
    {
        case AIF_NONE: {}
        case AIF_SPAWN_NOW:
        {
            if (sAdminSpawnDraft[playerid][E_ASD_KIND] == ADMIN_SPAWN_KIND_ITEM)
            {
                AdminPanel_ExecuteItemSpawnDraft(playerid);
            }
            else
            {
                AdminPanel_ExecuteVehicleSpawnDraft(playerid);
            }
            return AdminPanel_ShowSpawnInspector(playerid);
        }
        case AIF_TARGET_PLAYER:
        {
            return AdminPanel_ShowTargets(playerid, ATM_SPAWN_DRAFT_TARGET, "Інспектор: оберіть цільового гравця");
        }
        case AIF_ENTITY_SELECT:
        {
            return AdminPanel_ShowSpawnCatalogPage(playerid);
        }
        case AIF_ITEM_QUANTITY:
        {
            new const defId = sAdminSpawnDraft[playerid][E_ASD_ITEM_DEF_ID];
            new prompt[224];
            format(prompt, sizeof(prompt),
                "Введіть кількість предмета (1..%d):\nПоточна кількість: %d",
                Item_GetMaxStack(defId), sAdminSpawnDraft[playerid][E_ASD_ITEM_AMOUNT]);
            ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_PARAM_INPUT, DIALOG_STYLE_INPUT,
                "Інспектор: кількість предмета", prompt, "Застосувати", "Назад");
            return 1;
        }
        case AIF_ITEM_DURABILITY:
        {
            ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_PARAM_INPUT, DIALOG_STYLE_INPUT,
                "Інспектор: стан / міцність",
                "Введіть стан / міцність предмета у відсотках (1.0 - 100.0):",
                "Застосувати", "Назад");
            return 1;
        }
        case AIF_ITEM_AMMO:
        {
            new const defId = sAdminSpawnDraft[playerid][E_ASD_ITEM_DEF_ID];
            new const calDef = Item_GetCaliberDefIdForWeapon(defId);
            if (calDef > 0)
            {
                new calName[ITEM_DISPLAY_NAME_LEN], prompt[256];
                Item_GetName(calDef, calName, sizeof(calName));
                format(prompt, sizeof(prompt),
                    "Введіть кількість набоїв %s (ID %d) для видачі (0..2000):",
                    calName, calDef);
                ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_PARAM_INPUT, DIALOG_STYLE_INPUT,
                    "Інспектор: заряджені набої / калібр", prompt, "Застосувати", "Назад");
            }
            else
            {
                ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_PARAM_INPUT, DIALOG_STYLE_INPUT,
                    "Інспектор: набої / заряди",
                    "Введіть кількість набоїв або зарядів (0..2000):",
                    "Застосувати", "Назад");
            }
            return 1;
        }
        case AIF_ITEM_META1:
        {
            new const defId = sAdminSpawnDraft[playerid][E_ASD_ITEM_DEF_ID];
            if (defId == ITEM_ID_CLOTHING_OUTFIT)
            {
                ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_PARAM_INPUT, DIALOG_STYLE_INPUT,
                    "Інспектор: ID скіна одягу",
                    "Введіть ID скіна GTA SA (1..311, крім 74):",
                    "Застосувати", "Назад");
            }
            else if (defId == ITEM_ID_CASH_BUNDLE)
            {
                sAdminSpawnDraft[playerid][E_ASD_ITEM_META1] =
                    (sAdminSpawnDraft[playerid][E_ASD_ITEM_META1] == CASH_FLAG_DIRTY)
                        ? CASH_FLAG_CLEAN
                        : CASH_FLAG_DIRTY;
                return AdminPanel_ShowSpawnInspector(playerid);
            }
            else if (Item_GetCategory(defId) == ITEM_CAT_FIREARM)
            {
                ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_PARAM_INPUT, DIALOG_STYLE_INPUT,
                    "Інспектор: бітова маска модулів зброї (meta_int1)",
                    "Введіть бітову маску (0..63) або суму прапорців:\n1 = Глушник | 2 = Оптика 4x | 4 = Тактичний приклад\n8 = Вертикальне руків'я | 16 = Магазин 45 наб. | 32 = Тактичний ремінь\n(Приклад: 63 = усі модулі, 0 = заводська збірка)",
                    "Застосувати", "Назад");
            }
            else
            {
                ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_PARAM_INPUT, DIALOG_STYLE_INPUT,
                    "Інспектор: основні метадані (meta_int1)",
                    "Введіть ціле число для meta_int1 (напр., DB ID авто/нерухомості для ключів):",
                    "Застосувати", "Назад");
            }
            return 1;
        }
        case AIF_ITEM_META2:
        {
            new const defId = sAdminSpawnDraft[playerid][E_ASD_ITEM_DEF_ID];
            if (defId == ITEM_ID_CLOTHING_OUTFIT)
            {
                sAdminSpawnDraft[playerid][E_ASD_ITEM_META2] =
                    (sAdminSpawnDraft[playerid][E_ASD_ITEM_META2] == CLOTHING_STATE_EQUIPPED)
                        ? CLOTHING_STATE_BAG
                        : CLOTHING_STATE_EQUIPPED;
                return AdminPanel_ShowSpawnInspector(playerid);
            }
            if (defId == ITEM_ID_CASH_BUNDLE)
            {
                new nextCurr = sAdminSpawnDraft[playerid][E_ASD_ITEM_META2] + 1;
                if (nextCurr < CURRENCY_USD || nextCurr > CURRENCY_CNY)
                {
                    nextCurr = CURRENCY_USD;
                }
                sAdminSpawnDraft[playerid][E_ASD_ITEM_META2] = nextCurr;
                return AdminPanel_ShowSpawnInspector(playerid);
            }
            ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_PARAM_INPUT, DIALOG_STYLE_INPUT,
                "Інспектор: додаткові метадані (meta_int2 та meta_str)",
                "Введіть meta_int2 та необов'язковий текстовий тег через пробіл:\nПриклад: 777001 LSPD-ISSUE",
                "Застосувати", "Назад");
            return 1;
        }
        case AIF_ITEM_DELIVERY:
        {
            sAdminSpawnDraft[playerid][E_ASD_ITEM_DELIVERY] =
                (sAdminSpawnDraft[playerid][E_ASD_ITEM_DELIVERY] == 0) ? 1 : 0;
            return AdminPanel_ShowSpawnInspector(playerid);
        }
        case AIF_VEH_COLORS:
        {
            ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_PARAM_INPUT, DIALOG_STYLE_INPUT,
                "Інспектор: основний і додатковий кольори авто",
                "Введіть ID основного та додаткового кольорів GTA SA (0..255) через пробіл:\nПриклад: 0 0 (Чорний) або 3 1 (Червоний/Білий)",
                "Застосувати", "Назад");
            return 1;
        }
        case AIF_VEH_FUEL_TYPE:
        {
            switch (sAdminSpawnDraft[playerid][E_ASD_VEH_FUEL_TYPE])
            {
                case FUEL_REGULAR:  sAdminSpawnDraft[playerid][E_ASD_VEH_FUEL_TYPE] = FUEL_DIESEL;
                case FUEL_DIESEL:   sAdminSpawnDraft[playerid][E_ASD_VEH_FUEL_TYPE] = FUEL_JET_FUEL;
                default:            sAdminSpawnDraft[playerid][E_ASD_VEH_FUEL_TYPE] = FUEL_REGULAR;
            }
            return AdminPanel_ShowSpawnInspector(playerid);
        }
        case AIF_VEH_FUEL_LEVEL:
        {
            ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_PARAM_INPUT, DIALOG_STYLE_INPUT,
                "Інспектор: рівень пального",
                "Введіть рівень заповнення бака (0..100%):",
                "Застосувати", "Назад");
            return 1;
        }
        case AIF_VEH_HEALTH:
        {
            ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_PARAM_INPUT, DIALOG_STYLE_INPUT,
                "Інспектор: стан двигуна та кузова",
                "Введіть HP двигуна та HP кузова (250.0 - 1000.0) через пробіл:\nПриклад: 1000.0 1000.0",
                "Застосувати", "Назад");
            return 1;
        }
        case AIF_VEH_PLATE:
        {
            ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_PARAM_INPUT, DIALOG_STYLE_INPUT,
                "Інспектор: номерний знак транспорту",
                "Введіть текст номерного знака (1..11 символів, типово: SA-ADMIN):",
                "Застосувати", "Назад");
            return 1;
        }
        case AIF_VEH_PERSISTENCE:
        {
            new const nextMode = (sAdminSpawnDraft[playerid][E_ASD_VEH_PERSISTENCE] + 1) % 3;
            sAdminSpawnDraft[playerid][E_ASD_VEH_PERSISTENCE] = nextMode;
            if (nextMode == 2)
            {
                ShowPlayerDialog(playerid, DIALOG_ADMIN_SPAWN_PARAM_INPUT, DIALOG_STYLE_INPUT,
                    "Інспектор: ID автопарку організації",
                    "Введіть ID організації (1..21+) для прив'язки транспорту\n(Залиште порожнім, щоб використати поточну організацію цілі):",
                    "Застосувати", "Пропустити");
                return 1;
            }
            return AdminPanel_ShowSpawnInspector(playerid);
        }
    }
    return 1;
}

static stock AdminPanel_ShowMain(playerid)
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PANEL_ACCESS, "APANEL_OPEN"))
    {
        return 0;
    }

    AdminPanel_ResetMenu(playerid);
    new body[MAX_ADMIN_DIALOG_BUFFER];
    strcat(body, "#\tРозділ\tОпис\n", sizeof(body));

    if (AdminPanel_HasRange(playerid, _:ADMIN_PERM_PLAYER_TELEPORT, _:ADMIN_PERM_PLAYER_SET_WANTED) ||
        Admin_HasPermission(playerid, ADMIN_PERM_PROP_GIVE) ||
        Admin_HasPermission(playerid, ADMIN_PERM_PROP_REMOVE))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AM_MAIN_PLAYERS, "Гравці\tКерування гравцями онлайн");
    }
    if (AdminPanel_HasRange(playerid, _:ADMIN_PERM_ORG_SET_LEADER, _:ADMIN_PERM_ORG_MANAGE_RANKS))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AM_MAIN_ORGS, "Фракції\tОрганізації та ранги");
    }
    if (AdminPanel_HasRange(playerid, _:ADMIN_PERM_ECON_GIVE_CASH, _:ADMIN_PERM_ECON_ISSUE_DEBT) ||
        Admin_HasPermission(playerid, ADMIN_PERM_ENT_CREATE) ||
        Admin_HasPermission(playerid, ADMIN_PERM_ENT_EDIT))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AM_MAIN_ECONOMY, "Економіка\tКонструктор підприємств, готівка, банк і борги");
    }
    if (AdminPanel_HasRange(playerid, _:ADMIN_PERM_INV_VIEW, _:ADMIN_PERM_INV_CLEAR))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AM_MAIN_INVENTORY, "Інвентар\tПредмети та сховища");
    }
    if (AdminPanel_HasRange(playerid, _:ADMIN_PERM_VEH_SPAWN, _:ADMIN_PERM_VEH_TELEPORT))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AM_MAIN_VEHICLES, "Транспорт\tСпавн, ключі та ремонт");
    }
    if (AdminPanel_HasRange(playerid, _:ADMIN_PERM_WORLD_TELEPORT, _:ADMIN_PERM_SERVER_RESTART))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AM_MAIN_WORLD, "Світ і сервер\tПогода, час, оголошення та база даних");
    }
    if (AdminPanel_HasRange(playerid, _:ADMIN_PERM_MANAGE_ADMINS, _:ADMIN_PERM_MANAGE_ROLES))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AM_MAIN_ROLES, "Адмін-ролі\tRBAC-ранги та адміністратори");
    }
    if (Admin_HasPermission(playerid, ADMIN_PERM_VIEW_AUDIT))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AM_MAIN_AUDIT, "Аудит\tОстанні дії адміністрації");
    }
    if (Admin_HasPermission(playerid, ADMIN_PERM_VIEW_ANTICHEAT))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AM_MAIN_ANTICHEAT, "Античит\tСтатистика порушень");
    }
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_SPECTATE))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AM_MAIN_SPECTATE, "Стеження\tHUD-панель /sp");
    }
    if (Admin_HasPermission(playerid, ADMIN_PERM_PANEL_ACCESS) || Admin_IsRoot(playerid))
    {
        new repRow[128];
        format(repRow, sizeof(repRow), "Скарги гравців (%d)\tВхідні тікети /report та /ans", AdminReports_GetActiveCount());
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AM_MAIN_REPORTS, repRow);
    }

    if (sAdminMenuCount[playerid] == 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Для вашої ролі немає доступних розділів адмін-панелі.");
        return 0;
    }

    new title[128];
    new roleName[64];
    Admin_GetRoleName(playerid, roleName, sizeof(roleName));
    format(title, sizeof(title), "Адмін-панель - %s (рівень %d)", roleName, Admin_GetRoleLevel(playerid));
    ShowPlayerDialog(playerid, DIALOG_ADMIN_MAIN, DIALOG_STYLE_TABLIST_HEADERS, title, body, "Обрати", "Закрити");
    return 1;
}

static stock AdminPanel_ShowTargets(playerid, E_ADMIN_TARGET_MODE:mode, const title[])
{
    sAdminTargetMode[playerid] = mode;
    sAdminTargetCount[playerid] = 0;

    new body[MAX_ADMIN_DIALOG_BUFFER];
    strcat(body, "#\tГравець\tID\tРівень\n", sizeof(body));

    foreach (new target : Player)
    {
        if (sAdminTargetCount[playerid] >= MAX_ADMIN_TARGET_ROWS)
        {
            break;
        }
        if (!IsPlayerConnected(target) || !Character_IsLoaded(target))
        {
            continue;
        }
        new name[MAX_PLAYER_NAME + 1];
        AdminPanel_GetTargetName(target, name, sizeof(name));
        sAdminTargets[playerid][sAdminTargetCount[playerid]] = target;
        sAdminTargetCount[playerid]++;

        new line[160];
        format(line, sizeof(line), "%d\t%s\t%d\t%d\n",
            sAdminTargetCount[playerid], name, target, Character_GetLevel(target));
        strcat(body, line, sizeof(body));
    }

    if (sAdminTargetCount[playerid] == 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "На сервері немає гравців із завантаженим персонажем.");
        return 0;
    }

    ShowPlayerDialog(playerid, DIALOG_ADMIN_TARGETS, DIALOG_STYLE_TABLIST_HEADERS, title, body, "Обрати", "Назад");
    return 1;
}

static stock AdminPanel_ShowPlayerActions(playerid)
{
    new const target = sAdminTarget[playerid];
    if (!AdminPanel_ValidTarget(playerid, target))
    {
        return 0;
    }

    AdminPanel_ResetMenu(playerid);
    new body[MAX_ADMIN_DIALOG_BUFFER];
    strcat(body, "#\tДія\n", sizeof(body));

    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_TELEPORT))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_TELEPORT, "Телепорт до гравця (/goto)");
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_GET_HERE))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_GET_HERE, "Телепорт гравця до себе (/gethere)");
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_SPECTATE))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_SPECTATE, "Стеження за гравцем (/sp)");
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_FREEZE))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_FREEZE, "Заморозити / розморозити");
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_SLAP))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_SLAP, "Ляпас (slap)");
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_SET_STATS))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_SET_HP, "Встановити HP");
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_SET_ARMOUR, "Встановити броню");
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_SET_HUNGER, "Встановити голод");
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_SET_THIRST, "Встановити спрагу");
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_SET_STAMINA, "Встановити витривалість");
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_SET_STRESS, "Встановити стрес");
    }
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_SET_SKIN))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_SET_SKIN, "Змінити скін");
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_KICK))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_KICK, "Кік із причиною");
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_QUIET_KICK, "Тихий кік");
    }
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_BAN))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_BAN_TEMP, "Тимчасовий бан");
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_BAN_PERM, "Перманентний бан");
    }
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_MUTE))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_MUTE, "Мут");
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_WARN))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_WARN, "Попередження (warn)");
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_JAIL))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_JAIL, "Адмін-в'язниця (деморган)");
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_SET_WANTED))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_SET_WANTED, "Встановити рівень розшуку");
    if (Admin_HasPermission(playerid, ADMIN_PERM_CHAR_SET_LEVEL))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_SET_LEVEL, "Встановити рівень персонажа");
    if (Admin_HasPermission(playerid, ADMIN_PERM_CHAR_SET_EXP))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_SET_EXP, "Встановити досвід (EXP)");
    if (Admin_HasPermission(playerid, ADMIN_PERM_CHAR_SET_SKILLS))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_SKILLS, "Редактор навичок (/skills)");
    if (Admin_HasPermission(playerid, ADMIN_PERM_CHAR_SET_LICENSES))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_LICENSES, "Видати/вилучити ліцензію на зброю");
    if (Admin_HasPermission(playerid, ADMIN_PERM_ECON_GIVE_CASH))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_CASH, "Видати/вилучити готівку");
    if (Admin_HasPermission(playerid, ADMIN_PERM_ECON_SET_BANK))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_BANK, "Встановити банківський баланс");
    if (Admin_HasPermission(playerid, ADMIN_PERM_ECON_ISSUE_DEBT))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_DEBT, "Встановити банківський борг");
    if (Admin_HasPermission(playerid, ADMIN_PERM_INV_VIEW))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_INVENTORY, "Відкрити інвентар гравця");
    if (Admin_HasPermission(playerid, ADMIN_PERM_INV_CLEAR))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_CLEAR_INV, "Очистити інвентар");
    if (Admin_HasPermission(playerid, ADMIN_PERM_INV_GIVE_ITEM))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_GIVE_ITEM, "Видати предмет");
    if (Admin_HasPermission(playerid, ADMIN_PERM_VEH_SPAWN))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_VEH_SPAWN, "Заспавнити транспорт для гравця");
    if (Admin_HasPermission(playerid, ADMIN_PERM_VEH_KEYS))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_VEH_KEYS, "Видати ключі від найближчого авто");
    if (Admin_HasPermission(playerid, ADMIN_PERM_ORG_SET_LEADER) || Admin_HasPermission(playerid, ADMIN_PERM_ORG_SET_MEMBER))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_ORG, "Призначити в організацію");
    if (Admin_HasPermission(playerid, ADMIN_PERM_PROP_GIVE))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AP_PROPERTY, "Видати нерухомість");

    if (sAdminMenuCount[playerid] == 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Для вашої ролі немає доступних дій із цим гравцем.");
        return 0;
    }

    new name[MAX_PLAYER_NAME + 1], title[128];
    AdminPanel_GetTargetName(target, name, sizeof(name));
    format(title, sizeof(title), "Гравець %s (ID %d)", name, target);
    ShowPlayerDialog(playerid, DIALOG_ADMIN_PLAYER_ACTIONS, DIALOG_STYLE_TABLIST_HEADERS, title, body, "Обрати", "Назад");
    return 1;
}

static stock AdminPanel_ShowEconomyActions(playerid)
{
    new target = sAdminTarget[playerid];
    if (target < 0 || target >= MAX_PLAYERS || !IsPlayerConnected(target) || !Character_IsLoaded(target))
    {
        target = playerid;
        sAdminTarget[playerid] = playerid;
    }

    new targetName[MAX_PLAYER_NAME + 1];
    AdminPanel_GetTargetName(target, targetName, sizeof(targetName));

    AdminPanel_ResetMenu(playerid);
    new body[2048];
    strcat(body, "#\tДія\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_ENT_CREATE))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AE_ENT_CONSTRUCTOR, "{FFC800}Конструктор підприємств і робіт (/createent)");
    if (Admin_HasPermission(playerid, ADMIN_PERM_ENT_EDIT))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AE_ENT_BROWSER, "{81D4FA}Редагувати підприємства та робочі точки (/editent)");
    if (Admin_HasPermission(playerid, ADMIN_PERM_ECON_GIVE_CASH))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AE_CASH, "Видати/вилучити готівку (цільовий гравець)");
    if (Admin_HasPermission(playerid, ADMIN_PERM_ECON_SET_BANK))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AE_BANK, "Встановити банківський баланс (цільовий гравець)");
    if (Admin_HasPermission(playerid, ADMIN_PERM_ECON_ISSUE_DEBT) || Admin_HasPermission(playerid, ADMIN_PERM_ECON_CLEAR_DEBT))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AE_DEBT, "Встановити банківський борг (цільовий гравець)");
    if (Admin_HasPermission(playerid, ADMIN_PERM_ECON_CLEAR_DEBT))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AE_CLEAR_DEBT, "Погасити банківський борг (цільовий гравець)");
    AdminPanel_AddAction(playerid, body, sizeof(body), _:AE_SELECT_TARGET, "Обрати цільового гравця...");

    new title[144];
    format(title, sizeof(title), "Економіка та підприємства - Ціль: %s (ID %d)", targetName, target);
    ShowPlayerDialog(playerid, DIALOG_ADMIN_ECONOMY, DIALOG_STYLE_TABLIST_HEADERS,
        title, body, "Обрати", "Назад");
    return 1;
}

static stock AdminPanel_ShowInventoryActions(playerid)
{
    new target = sAdminTarget[playerid];
    if (target < 0 || target >= MAX_PLAYERS || !IsPlayerConnected(target) || !Character_IsLoaded(target))
    {
        target = playerid;
        sAdminTarget[playerid] = playerid;
    }

    new targetName[MAX_PLAYER_NAME + 1];
    AdminPanel_GetTargetName(target, targetName, sizeof(targetName));

    AdminPanel_ResetMenu(playerid);
    new body[1024];
    strcat(body, "#\tДія\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_INV_GIVE_ITEM))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AI_GIVE, "Каталог предметів та інспектор параметрів (1..114)");
    if (Admin_HasPermission(playerid, ADMIN_PERM_INV_VIEW))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AI_VIEW, "Переглянути інвентар і шари цілі");
    if (Admin_HasPermission(playerid, ADMIN_PERM_INV_CLEAR))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AI_CLEAR, "Очистити інвентар цілі");
    AdminPanel_AddAction(playerid, body, sizeof(body), _:AI_ACTION_NONE, "Обрати цільового гравця...");

    new title[128];
    format(title, sizeof(title), "Інвентар і предмети - Ціль: %s (ID %d)", targetName, target);
    ShowPlayerDialog(playerid, DIALOG_ADMIN_INVENTORY, DIALOG_STYLE_TABLIST_HEADERS,
        title, body, "Обрати", "Назад");
    return 1;
}

static stock AdminPanel_ShowVehicles(playerid)
{
    AdminPanel_ResetMenu(playerid);
    new body[2048];
    strcat(body, "#\tДія\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_VEH_SPAWN))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AV_SPAWN_SELF, "Заспавнити транспорт для себе");
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AV_SPAWN_TARGET, "Заспавнити транспорт для гравця");
    }
    if (Admin_HasPermission(playerid, ADMIN_PERM_VEH_KEYS))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AV_KEYS_TARGET, "Видати ключі гравцю");
    if (Admin_HasPermission(playerid, ADMIN_PERM_VEH_REPAIR))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AV_REPAIR, "Відремонтувати найближчий транспорт");
    if (Admin_HasPermission(playerid, ADMIN_PERM_VEH_REFUEL))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AV_REFUEL, "Заправити найближчий транспорт");
    if (Admin_HasPermission(playerid, ADMIN_PERM_VEH_REPAIR))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AV_FLIP, "Перевернути найближчий транспорт");
    if (Admin_HasPermission(playerid, ADMIN_PERM_VEH_DELETE))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AV_DESPAWN, "Видалити найближчий транспорт");
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AV_RESPAWN, "Повернути транспорт на спавн");
    }
    if (Admin_HasPermission(playerid, ADMIN_PERM_VEH_TELEPORT))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AV_TELEPORT, "Телепортувати транспорт до себе");

    ShowPlayerDialog(playerid, DIALOG_ADMIN_VEHICLES, DIALOG_STYLE_TABLIST_HEADERS,
        "Керування транспортом", body, "Обрати", "Назад");
    return 1;
}

static stock AdminPanel_ShowWorld(playerid)
{
    AdminPanel_ResetMenu(playerid);
    new body[2048];
    strcat(body, "#\tДія\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_WORLD_TELEPORT))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AW_TELEPORT, "Телепорт за координатами");
    if (Admin_HasPermission(playerid, ADMIN_PERM_WORLD_WEATHER))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AW_WEATHER, "Змінити погоду");
    if (Admin_HasPermission(playerid, ADMIN_PERM_WORLD_TIME))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AW_TIME, "Змінити час доби");
    if (Admin_HasPermission(playerid, ADMIN_PERM_WORLD_ANNOUNCE))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AW_ANNOUNCE, "Глобальне оголошення (/ao)");
    if (Admin_HasPermission(playerid, ADMIN_PERM_SERVER_SAVE))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AW_SAVE, "Аварійне збереження бази даних");
    if (Admin_HasPermission(playerid, ADMIN_PERM_VIEW_AUDIT))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AW_AUDIT, "Журнал аудиту");
    if (Admin_HasPermission(playerid, ADMIN_PERM_VIEW_ANTICHEAT))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AW_ANTICHEAT, "Статистика античиту");
    if (Admin_HasPermission(playerid, ADMIN_PERM_SERVER_RESTART))
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AW_RESTART, "Перезапустити сервер");

    ShowPlayerDialog(playerid, DIALOG_ADMIN_WORLD, DIALOG_STYLE_TABLIST_HEADERS,
        "Світ і сервер", body, "Обрати", "Назад");
    return 1;
}

static stock AdminPanel_ShowRoles(playerid)
{
    if (!Admin_HasPermission(playerid, ADMIN_PERM_MANAGE_ROLES) &&
        !Admin_HasPermission(playerid, ADMIN_PERM_MANAGE_ADMINS))
    {
        AdminPanel_Require(playerid, ADMIN_PERM_MANAGE_ROLES, "ADMIN_ROLES_OPEN");
        return 0;
    }

    new body[MAX_ADMIN_DIALOG_BUFFER];
    strcat(body, "#\tРоль\tРівень\tТип\n", sizeof(body));
    new rows = 0;
    for (new i = 0; i < Admin_GetRoleCount() && rows < MAX_ADMIN_ROLES; i++)
    {
        new roleDb = Admin_GetRoleDbIdByIndex(i);
        if (roleDb <= 0) continue;

        new name[MAX_ADMIN_ROLE_NAME];
        Admin_GetRoleNameByDbId(roleDb, name, sizeof(name));
        sAdminRoleList[playerid][rows] = roleDb;
        rows++;

        new line[160], type[32];
        if (roleDb == Admin_GetRootRoleDbId()) format(type, sizeof(type), "Root");
        else format(type, sizeof(type), "Користувацька");
        format(line, sizeof(line), "%d\t%s\t%d\t%s\n", rows, name, Admin_GetRoleLevelByDbId(roleDb), type);
        strcat(body, line, sizeof(body));
    }

    sAdminRoleList[playerid][rows] = 0;
    if (Admin_HasPermission(playerid, ADMIN_PERM_MANAGE_ROLES))
    {
        new line[128];
        format(line, sizeof(line), "%d. Створити нову адмін-роль\n", rows + 1);
        strcat(body, line, sizeof(body));
    }

    ShowPlayerDialog(playerid, DIALOG_ADMIN_ROLES, DIALOG_STYLE_TABLIST_HEADERS,
        "Адмін-ролі та персонал", body, "Обрати", "Назад");
    return 1;
}

static stock AdminPanel_ShowRoleActions(playerid)
{
    new const roleDb = sAdminPendingRole[playerid];
    if (roleDb <= 0) return 0;

    new name[MAX_ADMIN_ROLE_NAME];
    Admin_GetRoleNameByDbId(roleDb, name, sizeof(name));

    AdminPanel_ResetMenu(playerid);
    new body[2048];
    strcat(body, "#\tДія\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_MANAGE_ROLES))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AR_PERMISSIONS, "Матриця прав ролі");
        if (roleDb != Admin_GetRootRoleDbId())
        {
            AdminPanel_AddAction(playerid, body, sizeof(body), _:AR_DELETE, "Видалити користувацьку роль");
        }
    }
    if (Admin_HasPermission(playerid, ADMIN_PERM_MANAGE_ADMINS))
    {
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AR_ASSIGN_ONLINE, "Призначити роль гравцю онлайн");
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AR_ASSIGN_OFFLINE, "Призначити роль офлайн-акаунту");
        AdminPanel_AddAction(playerid, body, sizeof(body), _:AR_REMOVE, "Зняти адмін-роль із гравця");
    }

    new title[160];
    format(title, sizeof(title), "Роль: %s", name);
    ShowPlayerDialog(playerid, DIALOG_ADMIN_ROLE_ACTIONS, DIALOG_STYLE_TABLIST_HEADERS,
        title, body, "Обрати", "Назад");
    return 1;
}

static stock AdminPanel_ShowRolePermissions(playerid)
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_MANAGE_ROLES, "ADMIN_ROLE_PERMS"))
    {
        return 0;
    }
    new const roleDb = sAdminPendingRole[playerid];
    if (roleDb <= 0) return 0;
    if (roleDb == Admin_GetRootRoleDbId())
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "Роль Root має всі права і не потребує налаштування.");
        return 0;
    }

    new body[MAX_ADMIN_DIALOG_BUFFER];
    strcat(body, "#\tПраво\tКатегорія\tСтатус\n", sizeof(body));
    new rows = 0;
    for (new p = _:ADMIN_PERM_PANEL_ACCESS; p < _:ADMIN_PERM_COUNT; p++)
    {
        new permName[ADMIN_PERMISSION_NAME_LEN], category[ADMIN_PERMISSION_CATEGORY_LEN];
        Admin_GetPermissionNameRu(E_ADMIN_PERM:p, permName, sizeof(permName));
        Admin_GetPermissionCategoryRu(E_ADMIN_PERM:p, category, sizeof(category));
        sAdminPermList[playerid][rows] = p;
        rows++;

        new line[192];
        format(line, sizeof(line), "%d\t%s\t%s\t%s\n",
            rows, permName, category,
            Admin_GetRolePermission(roleDb, E_ADMIN_PERM:p) ? ("Дозволено") : ("Заборонено"));
        strcat(body, line, sizeof(body));
    }

    new title[160], roleName[MAX_ADMIN_ROLE_NAME];
    Admin_GetRoleNameByDbId(roleDb, roleName, sizeof(roleName));
    format(title, sizeof(title), "Права ролі: %s", roleName);
    ShowPlayerDialog(playerid, DIALOG_ADMIN_ROLE_PERMS, DIALOG_STYLE_TABLIST_HEADERS,
        title, body, "Перемкнути", "Назад");
    return 1;
}

static stock AdminPanel_ShowOrgs(playerid)
{
    new body[4096];
    strcat(body, "#\tОрганізація\tТег\tРанги\n", sizeof(body));
    new rows = 0;
    for (new orgId = 1; orgId <= 21 && rows < 32; orgId++)
    {
        new name[ORG_NAME_LEN], tag[ORG_TAG_LEN];
        if (!Organizations_GetName(orgId, name, sizeof(name))) continue;
        Organizations_GetTag(orgId, tag, sizeof(tag));
        sAdminOrgList[playerid][rows] = orgId;
        rows++;
        new line[192];
        format(line, sizeof(line), "%d\t%s\t%s\t%d\n", rows, name, tag, Organizations_GetRankCount(orgId));
        strcat(body, line, sizeof(body));
    }
    ShowPlayerDialog(playerid, DIALOG_ADMIN_ORGS, DIALOG_STYLE_TABLIST_HEADERS,
        "Державні фракції", body, "Обрати", "Назад");
    return 1;
}

static stock AdminPanel_ShowOrgRanks(playerid)
{
    new const orgId = sAdminPendingOrg[playerid];
    if (orgId <= 0) return 0;

    new body[4096], name[ORG_NAME_LEN];
    Organizations_GetName(orgId, name, sizeof(name));
    strcat(body, "#\tПосада\tІєрархія\tЗарплата\n", sizeof(body));

    new rows = 0, rankCount = Organizations_GetRankCount(orgId);
    for (new r = 0; r < rankCount && rows < MAX_ORG_RANKS; r++)
    {
        new title[ORG_RANK_TITLE_LEN];
        Organizations_GetRankTitle(orgId, r, title, sizeof(title));
        sAdminRankList[playerid][rows] = r;
        rows++;
        new line[192];
        format(line, sizeof(line), "%d\t%s\t%d\t%d\n",
            rows, title, Organizations_GetRankOrder(orgId, r), Organizations_GetRankSalary(orgId, r));
        strcat(body, line, sizeof(body));
    }

    if (rows == 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "В організації не налаштовано ранги.");
        return 0;
    }

    new title[160];
    format(title, sizeof(title), "Організація: %s", name);
    ShowPlayerDialog(playerid, DIALOG_ADMIN_ORG_RANKS, DIALOG_STYLE_TABLIST_HEADERS,
        title, body, "Призначити", "Назад");
    return 1;
}

static stock AdminPanel_ShowProperties(playerid)
{
    new body[MAX_ADMIN_DIALOG_BUFFER];
    strcat(body, "#\tID\tТип\tВласник\n", sizeof(body));
    new rows = 0;
    for (new slot = 0; slot < MAX_PROPERTIES && rows < MAX_ADMIN_PROPERTY_ROWS; slot++)
    {
        new const dbId = Properties_GetDbId(slot);
        if (dbId <= 0) continue;

        new typeName[PROPERTY_TYPE_NAME_LEN];
        Properties_GetTypeNameRu(dbId, typeName, sizeof(typeName));
        sAdminPropertyList[playerid][rows] = dbId;
        rows++;

        new line[160];
        format(line, sizeof(line), "%d\t%d\t%s\t%d\n", rows, dbId, typeName, Properties_GetOwnerCharId(dbId));
        strcat(body, line, sizeof(body));
    }

    if (rows == 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "У світі немає доступної нерухомості.");
        return 0;
    }

    ShowPlayerDialog(playerid, DIALOG_ADMIN_PROPERTIES, DIALOG_STYLE_TABLIST_HEADERS,
        "Нерухомість: видача гравцю", body, "Видати", "Назад");
    return 1;
}

static stock AdminPanel_ShowSkills(playerid)
{
    new const target = sAdminTarget[playerid];
    if (!AdminPanel_ValidTarget(playerid, target)) return 0;

    new body[MAX_ADMIN_DIALOG_BUFFER];
    strcat(body, "#\tНавичка\tКатегорія\tЗначення\n", sizeof(body));
    for (new s = 0; s < TOTAL_SKILL_TYPES; s++)
    {
        new skillName[SKILL_DISPLAY_NAME_LEN], category[SKILL_CATEGORY_NAME_LEN];
        Skills_GetNameRu(E_SKILL_TYPE:s, skillName, sizeof(skillName));
        Skills_GetCategoryRu(E_SKILL_TYPE:s, category, sizeof(category));
        new line[192];
        format(line, sizeof(line), "%d\t%s\t%s\t%d\n",
            s + 1, skillName, category, Skills_Get(target, E_SKILL_TYPE:s));
        strcat(body, line, sizeof(body));
    }

    new name[MAX_PLAYER_NAME + 1], title[160];
    AdminPanel_GetTargetName(target, name, sizeof(name));
    format(title, sizeof(title), "Навички: %s", name);
    ShowPlayerDialog(playerid, DIALOG_ADMIN_SKILLS, DIALOG_STYLE_TABLIST_HEADERS,
        title, body, "Змінити", "Назад");
    return 1;
}

static stock AdminPanel_ShowInput(playerid, E_ADMIN_INPUT_ACTION:action, const caption[], const hint[])
{
    sAdminPendingAction[playerid] = _:action;
    sAdminPendingTarget[playerid] = sAdminTarget[playerid];
    ShowPlayerDialog(playerid, DIALOG_ADMIN_INPUT, DIALOG_STYLE_INPUT, caption, hint, "Застосувати", "Скасувати");
    return 1;
}

static stock AdminPanel_ShowItemInput(playerid)
{
    new target = sAdminTarget[playerid];
    if (target < 0 || target >= MAX_PLAYERS || !IsPlayerConnected(target) || !Character_IsLoaded(target))
    {
        target = playerid;
    }
    return AdminPanel_ShowSpawnCategories(playerid, ADMIN_SPAWN_KIND_ITEM, target);
}

static stock AdminPanel_ShowConfirm(playerid, E_ADMIN_CONFIRM_ACTION:action, const caption[], const body[])
{
    sAdminConfirmAction[playerid] = action;
    ShowPlayerDialog(playerid, DIALOG_ADMIN_CONFIRM, DIALOG_STYLE_MSGBOX, caption, body, "Підтвердити", "Скасувати");
    return 1;
}

// =============================================================================
//  5. ИСПОЛНЕНИЕ ДЕЙСТВИЙ
// =============================================================================

static stock Internal_ClearInventory(target)
{
    new slots[2];
    slots[0] = Character_GetLayer1Slot(target);
    slots[1] = Character_GetLayer2Slot(target);
    for (new s = 0; s < 2; s++)
    {
        if (!Storage_IsValidSlot(slots[s])) continue;
        new item = Storage_GetFirstItemSlot(slots[s]);
        while (item != INVALID_STORAGE_ITEM_SLOT)
        {
            new const next = Storage_GetNextItemSlot(item);
            new const amount = Storage_GetItemAmount(item);
            if (amount > 0)
            {
                Storage_RemoveItem(slots[s], item, amount);
            }
            item = next;
        }
    }
    Character_SyncLayer1Weapons(target);
    return 1;
}

static stock bool:Internal_ParseAccountId(const input[], &accountId)
{
    accountId = strval(input);
    return (accountId > 0);
}

static stock AdminPanel_ApplyVehicleNearest(playerid, E_ADMIN_VEH_ACTION:action)
{
    new slot = Vehicle_AdminGetNearestSlot(playerid, 12.0);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Поблизу в радіусі 12 метрів немає транспорту.");
        return 0;
    }

    switch (action)
    {
        case AV_REPAIR:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_VEH_REPAIR, "ADMIN_VEH_REPAIR")) return 0;
            Vehicle_AdminRepair(slot);
            SendClientMessage(playerid, COLOR_UI_SUCCESS, "Транспорт повністю відремонтовано.");
            AdminPanel_SendAudit(playerid, playerid, "ADMIN_VEH_REPAIR", 0, Vehicle_GetDbId(slot), "Ремонт транспорту");
        }
        case AV_REFUEL:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_VEH_REFUEL, "ADMIN_VEH_REFUEL")) return 0;
            Vehicle_AdminRefuel(slot);
            SendClientMessage(playerid, COLOR_UI_SUCCESS, "Транспорт заправлено до повного бака.");
            AdminPanel_SendAudit(playerid, playerid, "ADMIN_VEH_REFUEL", 0, Vehicle_GetDbId(slot), "Заправка транспорту");
        }
        case AV_FLIP:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_VEH_REPAIR, "ADMIN_VEH_FLIP")) return 0;
            Vehicle_AdminFlip(slot);
            SendClientMessage(playerid, COLOR_UI_SUCCESS, "Транспорт перевернуто.");
            AdminPanel_SendAudit(playerid, playerid, "ADMIN_VEH_FLIP", 0, Vehicle_GetDbId(slot), "Перевертання транспорту");
        }
        case AV_DESPAWN:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_VEH_DELETE, "ADMIN_VEH_DESPAWN")) return 0;
            new const dbId = Vehicle_GetDbId(slot);
            Vehicle_AdminDespawn(slot);
            SendClientMessage(playerid, COLOR_UI_SUCCESS, "Транспорт видалено зі світу. Повернути: /vehrespawn.");
            AdminPanel_SendAudit(playerid, playerid, "ADMIN_VEH_DESPAWN", 0, dbId, "Видалення транспорту зі світу");
        }
        case AV_RESPAWN:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_VEH_DELETE, "ADMIN_VEH_RESPAWN")) return 0;
            Vehicle_AdminRespawn(slot);
            SendClientMessage(playerid, COLOR_UI_SUCCESS, "Транспорт повернуто на точку спавну.");
            AdminPanel_SendAudit(playerid, playerid, "ADMIN_VEH_RESPAWN", 0, Vehicle_GetDbId(slot), "Респавн транспорту");
        }
        case AV_TELEPORT:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_VEH_TELEPORT, "ADMIN_VEH_TELEPORT")) return 0;
            new Float:x, Float:y, Float:z, Float:a;
            GetPlayerPos(playerid, x, y, z);
            GetPlayerFacingAngle(playerid, a);
            x += (floatsin(-a, degrees) * 3.0);
            y += (floatcos(-a, degrees) * 3.0);
            new const runtime = Vehicle_GetRuntimeId(slot);
            if (runtime != INVALID_VEHICLE_ID)
            {
                SetVehiclePos(runtime, x, y, z);
                SetVehicleZAngle(runtime, a);
            }
            SendClientMessage(playerid, COLOR_UI_SUCCESS, "Транспорт телепортовано до вас.");
            AdminPanel_SendAudit(playerid, playerid, "ADMIN_VEH_TELEPORT", 0, Vehicle_GetDbId(slot), "Телепорт транспорту");
        }
    }
    return 1;
}

// =============================================================================
//  6. СЛЕЖКА /sp И HUD
// =============================================================================

static stock AdminPanel_CreateSpectateHud(playerid)
{
    sAdminHudBox[playerid] = CreatePlayerTextDraw(playerid, 10.0, 118.0, " ");
    PlayerTextDrawLetterSize(playerid, sAdminHudBox[playerid], 0.0, 0.0);
    PlayerTextDrawTextSize(playerid, sAdminHudBox[playerid], 290.0, 110.0);
    PlayerTextDrawAlignment(playerid, sAdminHudBox[playerid], TEXT_DRAW_ALIGN_LEFT);
    PlayerTextDrawColour(playerid, sAdminHudBox[playerid], 0);
    PlayerTextDrawSetShadow(playerid, sAdminHudBox[playerid], 0);
    PlayerTextDrawSetOutline(playerid, sAdminHudBox[playerid], 0);
    PlayerTextDrawBackgroundColour(playerid, sAdminHudBox[playerid], 0x00000000);
    PlayerTextDrawFont(playerid, sAdminHudBox[playerid], TEXT_DRAW_FONT_1);
    PlayerTextDrawSetProportional(playerid, sAdminHudBox[playerid], true);
    PlayerTextDrawUseBox(playerid, sAdminHudBox[playerid], true);
    PlayerTextDrawBoxColour(playerid, sAdminHudBox[playerid], 0x000000AA);

    sAdminHudInfo[playerid] = CreatePlayerTextDraw(playerid, 16.0, 122.0, " ");
    PlayerTextDrawLetterSize(playerid, sAdminHudInfo[playerid], 0.23, 0.9);
    PlayerTextDrawTextSize(playerid, sAdminHudInfo[playerid], 280.0, 0.0);
    PlayerTextDrawAlignment(playerid, sAdminHudInfo[playerid], TEXT_DRAW_ALIGN_LEFT);
    PlayerTextDrawColour(playerid, sAdminHudInfo[playerid], 0xFFFFFFFF);
    PlayerTextDrawSetShadow(playerid, sAdminHudInfo[playerid], 0);
    PlayerTextDrawSetOutline(playerid, sAdminHudInfo[playerid], 1);
    PlayerTextDrawBackgroundColour(playerid, sAdminHudInfo[playerid], 0x00000000);
    PlayerTextDrawFont(playerid, sAdminHudInfo[playerid], TEXT_DRAW_FONT_1);
    PlayerTextDrawSetProportional(playerid, sAdminHudInfo[playerid], true);
    PlayerTextDrawUseBox(playerid, sAdminHudInfo[playerid], false);

    sAdminHudFreeze[playerid] = CreatePlayerTextDraw(playerid, 16.0, 196.0, "Заморозити");
    PlayerTextDrawLetterSize(playerid, sAdminHudFreeze[playerid], 0.2, 0.8);
    PlayerTextDrawTextSize(playerid, sAdminHudFreeze[playerid], 96.0, 18.0);
    PlayerTextDrawAlignment(playerid, sAdminHudFreeze[playerid], TEXT_DRAW_ALIGN_LEFT);
    PlayerTextDrawColour(playerid, sAdminHudFreeze[playerid], 0xFFFFFFFF);
    PlayerTextDrawSetShadow(playerid, sAdminHudFreeze[playerid], 0);
    PlayerTextDrawSetOutline(playerid, sAdminHudFreeze[playerid], 1);
    PlayerTextDrawBackgroundColour(playerid, sAdminHudFreeze[playerid], 0x00000000);
    PlayerTextDrawFont(playerid, sAdminHudFreeze[playerid], TEXT_DRAW_FONT_1);
    PlayerTextDrawSetProportional(playerid, sAdminHudFreeze[playerid], true);
    PlayerTextDrawUseBox(playerid, sAdminHudFreeze[playerid], true);
    PlayerTextDrawBoxColour(playerid, sAdminHudFreeze[playerid], 0x1E88E5AA);
    PlayerTextDrawSetSelectable(playerid, sAdminHudFreeze[playerid], true);

    sAdminHudSlap[playerid] = CreatePlayerTextDraw(playerid, 118.0, 196.0, "Ляпас");
    PlayerTextDrawLetterSize(playerid, sAdminHudSlap[playerid], 0.2, 0.8);
    PlayerTextDrawTextSize(playerid, sAdminHudSlap[playerid], 70.0, 18.0);
    PlayerTextDrawAlignment(playerid, sAdminHudSlap[playerid], TEXT_DRAW_ALIGN_LEFT);
    PlayerTextDrawColour(playerid, sAdminHudSlap[playerid], 0xFFFFFFFF);
    PlayerTextDrawSetShadow(playerid, sAdminHudSlap[playerid], 0);
    PlayerTextDrawSetOutline(playerid, sAdminHudSlap[playerid], 1);
    PlayerTextDrawBackgroundColour(playerid, sAdminHudSlap[playerid], 0x00000000);
    PlayerTextDrawFont(playerid, sAdminHudSlap[playerid], TEXT_DRAW_FONT_1);
    PlayerTextDrawSetProportional(playerid, sAdminHudSlap[playerid], true);
    PlayerTextDrawUseBox(playerid, sAdminHudSlap[playerid], true);
    PlayerTextDrawBoxColour(playerid, sAdminHudSlap[playerid], 0xFB8C00AA);
    PlayerTextDrawSetSelectable(playerid, sAdminHudSlap[playerid], true);

    sAdminHudKick[playerid] = CreatePlayerTextDraw(playerid, 194.0, 196.0, "Кік");
    PlayerTextDrawLetterSize(playerid, sAdminHudKick[playerid], 0.2, 0.8);
    PlayerTextDrawTextSize(playerid, sAdminHudKick[playerid], 56.0, 18.0);
    PlayerTextDrawAlignment(playerid, sAdminHudKick[playerid], TEXT_DRAW_ALIGN_LEFT);
    PlayerTextDrawColour(playerid, sAdminHudKick[playerid], 0xFFFFFFFF);
    PlayerTextDrawSetShadow(playerid, sAdminHudKick[playerid], 0);
    PlayerTextDrawSetOutline(playerid, sAdminHudKick[playerid], 1);
    PlayerTextDrawBackgroundColour(playerid, sAdminHudKick[playerid], 0x00000000);
    PlayerTextDrawFont(playerid, sAdminHudKick[playerid], TEXT_DRAW_FONT_1);
    PlayerTextDrawSetProportional(playerid, sAdminHudKick[playerid], true);
    PlayerTextDrawUseBox(playerid, sAdminHudKick[playerid], true);
    PlayerTextDrawBoxColour(playerid, sAdminHudKick[playerid], 0xE53935AA);
    PlayerTextDrawSetSelectable(playerid, sAdminHudKick[playerid], true);

    sAdminHudClose[playerid] = CreatePlayerTextDraw(playerid, 256.0, 196.0, "Вихід");
    PlayerTextDrawLetterSize(playerid, sAdminHudClose[playerid], 0.2, 0.8);
    PlayerTextDrawTextSize(playerid, sAdminHudClose[playerid], 44.0, 18.0);
    PlayerTextDrawAlignment(playerid, sAdminHudClose[playerid], TEXT_DRAW_ALIGN_LEFT);
    PlayerTextDrawColour(playerid, sAdminHudClose[playerid], 0xFFFFFFFF);
    PlayerTextDrawSetShadow(playerid, sAdminHudClose[playerid], 0);
    PlayerTextDrawSetOutline(playerid, sAdminHudClose[playerid], 1);
    PlayerTextDrawBackgroundColour(playerid, sAdminHudClose[playerid], 0x00000000);
    PlayerTextDrawFont(playerid, sAdminHudClose[playerid], TEXT_DRAW_FONT_1);
    PlayerTextDrawSetProportional(playerid, sAdminHudClose[playerid], true);
    PlayerTextDrawUseBox(playerid, sAdminHudClose[playerid], true);
    PlayerTextDrawBoxColour(playerid, sAdminHudClose[playerid], 0x555555AA);
    PlayerTextDrawSetSelectable(playerid, sAdminHudClose[playerid], true);
    return 1;
}

static stock AdminPanel_DestroySpectateHud(playerid)
{
    if (sAdminHudBox[playerid] != INVALID_PLAYER_TEXT_DRAW) PlayerTextDrawDestroy(playerid, sAdminHudBox[playerid]);
    if (sAdminHudInfo[playerid] != INVALID_PLAYER_TEXT_DRAW) PlayerTextDrawDestroy(playerid, sAdminHudInfo[playerid]);
    if (sAdminHudFreeze[playerid] != INVALID_PLAYER_TEXT_DRAW) PlayerTextDrawDestroy(playerid, sAdminHudFreeze[playerid]);
    if (sAdminHudSlap[playerid] != INVALID_PLAYER_TEXT_DRAW) PlayerTextDrawDestroy(playerid, sAdminHudSlap[playerid]);
    if (sAdminHudKick[playerid] != INVALID_PLAYER_TEXT_DRAW) PlayerTextDrawDestroy(playerid, sAdminHudKick[playerid]);
    if (sAdminHudClose[playerid] != INVALID_PLAYER_TEXT_DRAW) PlayerTextDrawDestroy(playerid, sAdminHudClose[playerid]);
    sAdminHudBox[playerid] = INVALID_PLAYER_TEXT_DRAW;
    sAdminHudInfo[playerid] = INVALID_PLAYER_TEXT_DRAW;
    sAdminHudFreeze[playerid] = INVALID_PLAYER_TEXT_DRAW;
    sAdminHudSlap[playerid] = INVALID_PLAYER_TEXT_DRAW;
    sAdminHudKick[playerid] = INVALID_PLAYER_TEXT_DRAW;
    sAdminHudClose[playerid] = INVALID_PLAYER_TEXT_DRAW;
    return 1;
}

static stock AdminPanel_UpdateSpectateHud(playerid)
{
    if (!sAdminSpectating[playerid]) return 0;
    new const target = sAdminSpectateTarget[playerid];
    if (!IsPlayerConnected(target) || !Character_IsLoaded(target))
    {
        AdminPanel_StopSpectate(playerid, true);
        return 0;
    }

    new name[MAX_PLAYER_NAME + 1];
    AdminPanel_GetTargetName(target, name, sizeof(name));

    new Float:hp, Float:armour, Float:x, Float:y, Float:z;
    GetPlayerHealth(target, hp);
    GetPlayerArmour(target, armour);
    GetPlayerPos(target, x, y, z);

    new vehicleId = GetPlayerVehicleID(target);
    new info[512];
    format(info, sizeof(info),
        "Стеження: %s (ID %d)~n~HP: %.0f | Броня: %.0f | Пінг: %d мс~n~Транспорт: %d | X: %.1f Y: %.1f Z: %.1f~n~Інтер'єр: %d | Вірт. світ: %d",
        name, target, hp, armour, GetPlayerPing(target), vehicleId, x, y, z,
        GetPlayerInterior(target), GetPlayerVirtualWorld(target));
    PlayerTextDrawSetString(playerid, sAdminHudInfo[playerid], info);
    return 1;
}

static stock AdminPanel_StartSpectate(playerid, target)
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SPECTATE, "ADMIN_SPECTATE"))
    {
        return 0;
    }
    if (!AdminPanel_ValidTarget(playerid, target))
    {
        return 0;
    }
    if (target == playerid)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Ви не можете стежити за собою.");
        return 0;
    }

    GetPlayerPos(playerid, sAdminSavedX[playerid], sAdminSavedY[playerid], sAdminSavedZ[playerid]);
    sAdminSavedInterior[playerid] = GetPlayerInterior(playerid);
    sAdminSavedVW[playerid] = GetPlayerVirtualWorld(playerid);

    sAdminSpectating[playerid] = true;
    sAdminSpectateTarget[playerid] = target;
    TogglePlayerSpectating(playerid, true);
    PlayerSpectatePlayer(playerid, target, SPECTATE_MODE_NORMAL);

    PlayerTextDrawShow(playerid, sAdminHudBox[playerid]);
    PlayerTextDrawShow(playerid, sAdminHudInfo[playerid]);
    PlayerTextDrawShow(playerid, sAdminHudFreeze[playerid]);
    PlayerTextDrawShow(playerid, sAdminHudSlap[playerid]);
    PlayerTextDrawShow(playerid, sAdminHudKick[playerid]);
    PlayerTextDrawShow(playerid, sAdminHudClose[playerid]);
    SelectTextDraw(playerid, 0xFFC800FF);
    AdminPanel_UpdateSpectateHud(playerid);

    new name[MAX_PLAYER_NAME + 1], msg[160];
    AdminPanel_GetTargetName(target, name, sizeof(name));
    format(msg, sizeof(msg), "Стеження розпочато: %s (ID %d). Для виходу натисніть кнопку \"Вихід\".", name, target);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    AdminPanel_SendAudit(playerid, target, "ADMIN_SPECTATE_START", 0, 0, "Початок стеження");
    return 1;
}

static stock AdminPanel_StopSpectate(playerid, bool:notify)
{
    if (!sAdminSpectating[playerid])
    {
        return 0;
    }

    PlayerTextDrawHide(playerid, sAdminHudBox[playerid]);
    PlayerTextDrawHide(playerid, sAdminHudInfo[playerid]);
    PlayerTextDrawHide(playerid, sAdminHudFreeze[playerid]);
    PlayerTextDrawHide(playerid, sAdminHudSlap[playerid]);
    PlayerTextDrawHide(playerid, sAdminHudKick[playerid]);
    PlayerTextDrawHide(playerid, sAdminHudClose[playerid]);
    CancelSelectTextDraw(playerid);

    new const target = sAdminSpectateTarget[playerid];
    sAdminSpectating[playerid] = false;
    sAdminSpectateTarget[playerid] = INVALID_PLAYER_ID;

    if (IsPlayerConnected(playerid))
    {
        TogglePlayerSpectating(playerid, false);
        SetPlayerInterior(playerid, sAdminSavedInterior[playerid]);
        SetPlayerVirtualWorld(playerid, sAdminSavedVW[playerid]);
        Utils_SetPlayerPos(playerid, sAdminSavedX[playerid], sAdminSavedY[playerid], sAdminSavedZ[playerid]);
        SetCameraBehindPlayer(playerid);
    }

    if (notify)
    {
        SendClientMessage(playerid, COLOR_UI_INFO, "Стеження завершено.");
    }
    AdminPanel_SendAudit(playerid, target, "ADMIN_SPECTATE_STOP", 0, 0, "Завершення стеження");
    return 1;
}

// =============================================================================
//  7. АУДИТ И АНТИЧИТ
// =============================================================================

static stock AdminPanel_ShowAudit(playerid)
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_VIEW_AUDIT, "ADMIN_AUDIT_VIEW"))
    {
        return 0;
    }
    if (!DB_IsConnected())
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "База даних недоступна, журнал аудиту тимчасово не працює.");
        return 0;
    }

    Engine_RequestAsync(
        playerid,
        Config_GetPlayerSessionToken(playerid),
        "GET",
        "/admin/audit?limit=25",
        "{}",
        "OnAdminAuditLoaded",
        "dd",
        playerid,
        Config_GetPlayerSessionToken(playerid));
    return 1;
}

forward OnAdminAuditLoaded(playerid, sessionToken);
public OnAdminAuditLoaded(playerid, sessionToken)
{
    if (!Config_ValidatePlayerToken(playerid, sessionToken))
    {
        return 0;
    }

    new const rows = Bridge_RespArraySize("rows");
    if (!Bridge_RespOk() || rows <= 0)
    {
        ShowPlayerDialog(playerid, DIALOG_ADMIN_AUDIT, DIALOG_STYLE_MSGBOX,
            "Журнал аудиту", "Записів немає.", "Закрити", "");
        return 1;
    }

    new body[MAX_ADMIN_DIALOG_BUFFER];
    body[0] = EOS;
    for (new row = 0; row < rows; row++)
    {
        new action[48], details[AUDIT_DETAILS_MAX_LEN + 1], created[32];
        new const adminId = Bridge_RespArrayGetInt("rows", row, "admin_id", 0);
        new const targetId = Bridge_RespArrayGetInt("rows", row, "target_id", 0);
        Bridge_RespArrayGetString("rows", row, "action_type", action, sizeof(action));
        Bridge_RespArrayGetString("rows", row, "details", details, sizeof(details));
        Bridge_RespArrayGetString("rows", row, "created_at", created, sizeof(created));

        new line[256];
        format(line, sizeof(line), "[%s] %s | адмін: %d | ціль: %d | %s\n",
            created, action, adminId, targetId, details);
        strcat(body, line, sizeof(body));
        if (strlen(body) > (MAX_ADMIN_DIALOG_BUFFER - 300))
        {
            break;
        }
    }

    ShowPlayerDialog(playerid, DIALOG_ADMIN_AUDIT, DIALOG_STYLE_MSGBOX,
        "Журнал аудиту (останні 25)", body, "Закрити", "");
    return 1;
}

static stock AdminPanel_ShowAnticheat(playerid)
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_VIEW_ANTICHEAT, "ADMIN_ANTICHEAT_VIEW"))
    {
        return 0;
    }

    new body[1024];
    format(body, sizeof(body),
        "Перевірено пакетів: %d\nЗафіксовано порушень: %d\nКіків античиту: %d\nБанів античиту: %d\nІнтеграційні тести: %s",
        AC_GetPacketsChecked(), AC_GetTotalViolations(), AC_GetTotalKicks(), AC_GetTotalBans(),
        AC_AreIntegrationTestsPassed() ? ("пройдено") : ("провалено"));
    ShowPlayerDialog(playerid, DIALOG_ADMIN_ANTICHEAT, DIALOG_STYLE_MSGBOX,
        "Античит: статистика", body, "Закрити", "");
    return 1;
}

// =============================================================================
//  8. СПРАВКА /ahelp
// =============================================================================

static stock AdminPanel_ShowHelp(playerid)
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_HELP_ACCESS, "AHELP_OPEN"))
    {
        return 0;
    }

    new body[MAX_ADMIN_DIALOG_BUFFER];
    body[0] = EOS;
    strcat(body, "Команди адміністратора:\n\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PANEL_ACCESS)) strcat(body, "/apanel - головне меню адмін-панелі\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_TELEPORT)) strcat(body, "/goto [id] - телепорт до гравця\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_GET_HERE)) strcat(body, "/gethere [id] - телепортувати гравця до себе\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_SPECTATE)) strcat(body, "/sp [id] - стеження з HUD-панеллю\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_FREEZE)) strcat(body, "/freeze [id] | /unfreeze [id] - заморожування\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_SLAP)) strcat(body, "/slap [id] - ляпас (slap)\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_SET_STATS)) strcat(body, "/setstat [id] [hp|armour|hunger|thirst|stamina|stress] [значення]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_SET_SKIN)) strcat(body, "/setskin [id] [скін]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_KICK)) strcat(body, "/kick [id] [причина] | /quietkick [id]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_BAN)) strcat(body, "/ban [id] [хв] [причина] (0 = назавжди) | /banoff nick|ip|hwid [значення] [хв] [причина]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_UNBAN)) strcat(body, "/unban [account_id|нік]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_MUTE)) strcat(body, "/mute [id] [хв] [причина]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_WARN)) strcat(body, "/warn [id] [причина]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_JAIL)) strcat(body, "/jail [id] [хв] [причина] | /release [id]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_SET_STATS)) strcat(body, "/setaddiction [id] [0-100]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_CHAR_SET_STATUS)) strcat(body, "/setck [id] [0|1] | /setcitizen [id] [0|1] | /setssn [id] [SSN]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_MUTE)) strcat(body, "/unmute [id]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_SET_WANTED)) strcat(body, "/setwanted [id] [0-100]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_CHAR_SET_LEVEL)) strcat(body, "/setlevel [id] [рівень]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_CHAR_SET_EXP)) strcat(body, "/setexp [id] [секунди]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_CHAR_SET_SKILLS)) strcat(body, "/skills [id] - редактор навичок\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_CHAR_SET_LICENSES)) strcat(body, "/setlicenses [id] - видати/вилучити ліцензію\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_ECON_GIVE_CASH)) strcat(body, "/setcash [id] [сума] - видати/вилучити готівку\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_ECON_SET_BANK)) strcat(body, "/setbank [id] [сума]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_ECON_ISSUE_DEBT) || Admin_HasPermission(playerid, ADMIN_PERM_ECON_CLEAR_DEBT)) strcat(body, "/setdebt [id] [сума]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_ORG_SET_LEADER) || Admin_HasPermission(playerid, ADMIN_PERM_ORG_SET_MEMBER)) strcat(body, "/setleader [id] [org_id] | /setfrac [id] [org_id] [ранг]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_INV_VIEW)) strcat(body, "/setinv [id] - інвентар гравця\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_INV_GIVE_ITEM)) strcat(body, "/giveitem [id] [item_id] [кільк] [міцн] [набої] [meta1] [meta2]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_INV_CLEAR)) strcat(body, "/clearinv [id]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PROP_GIVE)) strcat(body, "/propgive [id] [property_id] - видати нерухомість\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PROP_REMOVE)) strcat(body, "/propclear [property_id] - вилучити нерухомість\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PROP_CREATE)) strcat(body, "/createprop - конструктор нерухомості та інтер'єрів\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PROP_EDIT)) strcat(body, "/editprop [property_id?] | /delprop [property_id?] | /setpropgarage [property_id?]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PROP_GIVE)) strcat(body, "/bizgive [id] [enterprise_id] - видати підприємство\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PROP_REMOVE)) strcat(body, "/bizclear [enterprise_id] - вилучити підприємство\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_PROP_GIVE)) strcat(body, "/bizlist - список підприємств\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_VEH_SPAWN)) strcat(body, "/veh [модель] [id?]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_VEH_KEYS)) strcat(body, "/vehkeys [id?]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_VEH_REPAIR)) strcat(body, "/vfix | /vflip\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_VEH_REFUEL)) strcat(body, "/vfuel\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_VEH_DELETE)) strcat(body, "/vehdespawn | /vehrespawn\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_VEH_TELEPORT)) strcat(body, "/vehtp\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_ENT_CREATE)) strcat(body, "/createent - конструктор підприємств і робочих зон\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_ENT_EDIT)) strcat(body, "/editent [id] | /delent [id] | /addworkpoint | /delworkpoint\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_WORLD_TELEPORT)) strcat(body, "/atp [x] [y] [z]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_WORLD_WEATHER)) strcat(body, "/weather [id]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_WORLD_TIME)) strcat(body, "/time [0-23]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_WORLD_ANNOUNCE)) strcat(body, "/ao [текст]\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_SERVER_SAVE)) strcat(body, "/asave - аварійне збереження бази даних\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_VIEW_AUDIT)) strcat(body, "/alog - журнал аудиту\n", sizeof(body));
    if (Admin_HasPermission(playerid, ADMIN_PERM_MANAGE_ADMINS)) strcat(body, "/arole [account_id] [role_id] (0 = зняти роль)\n", sizeof(body));
    strcat(body, "/ahelp - ця довідка\n", sizeof(body));

    ShowPlayerDialog(playerid, DIALOG_ADMIN_HELP, DIALOG_STYLE_MSGBOX,
        "Довідка адміністратора", body, "Закрити", "");
    return 1;
}

// =============================================================================
//  9. ОБРАБОТЧИКИ ДИАЛОГОВ
// =============================================================================

static stock AdminPanel_HandlePlayerAction(playerid, E_ADMIN_PLAYER_ACTION:action)
{
    new const target = sAdminTarget[playerid];
    if (!AdminPanel_ValidTarget(playerid, target)) return 0;

    new msg[192];
    switch (action)
    {
        case AP_ACTION_NONE: return 0;
        case AP_TELEPORT:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_TELEPORT, "ADMIN_GOTO")) return 0;
            new Float:x, Float:y, Float:z;
            GetPlayerPos(target, x, y, z);
            SetPlayerInterior(playerid, GetPlayerInterior(target));
            SetPlayerVirtualWorld(playerid, GetPlayerVirtualWorld(target));
            Utils_SetPlayerPos(playerid, x + 1.0, y + 1.0, z);
            SetCameraBehindPlayer(playerid);
            AC_MarkServerTeleport(playerid, 3000);
            SendClientMessage(playerid, COLOR_UI_SUCCESS, "Ви телепортувалися до гравця.");
            AdminPanel_SendAudit(playerid, target, "ADMIN_GOTO", 0, 0, "Телепорт адміністратора до гравця");
        }
        case AP_GET_HERE:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_GET_HERE, "ADMIN_GETHERE")) return 0;
            new Float:x, Float:y, Float:z;
            GetPlayerPos(playerid, x, y, z);
            SetPlayerInterior(target, GetPlayerInterior(playerid));
            SetPlayerVirtualWorld(target, GetPlayerVirtualWorld(playerid));
            Utils_SetPlayerPos(target, x + 1.0, y + 1.0, z);
            AC_MarkServerTeleport(target, 3000);
            SendClientMessage(target, COLOR_UI_INFO, "Адміністратор телепортував вас до себе.");
            SendClientMessage(playerid, COLOR_UI_SUCCESS, "Гравця телепортовано до вас.");
            AdminPanel_SendAudit(playerid, target, "ADMIN_GETHERE", 0, 0, "Телепорт гравця до адміністратора");
        }
        case AP_SPECTATE:
        {
            return AdminPanel_StartSpectate(playerid, target);
        }
        case AP_FREEZE:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_FREEZE, "ADMIN_FREEZE")) return 0;
            sAdminFrozen[target] = !sAdminFrozen[target];
            TogglePlayerControllable(target, !sAdminFrozen[target]);
            format(msg, sizeof(msg), "Гравця %s.", sAdminFrozen[target] ? ("заморожено") : ("розморожено"));
            SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
            SendClientMessage(target, COLOR_UI_WARNING, sAdminFrozen[target] ? "Адміністратор заморозив вас." : "Адміністратор розморозив вас.");
            AdminPanel_SendAudit(playerid, target, "ADMIN_FREEZE", 0, sAdminFrozen[target] ? 1 : 0, "Зміна заморожування гравця");
        }
        case AP_SLAP:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SLAP, "ADMIN_SLAP")) return 0;
            new Float:hp;
            GetPlayerHealth(target, hp);
            SetPlayerHealth(target, (hp > 5.0) ? (hp - 5.0) : 1.0);
            SetPlayerVelocity(target, 0.0, 0.0, 6.0);
            SendClientMessage(target, COLOR_UI_WARNING, "Адміністратор дав вам ляпаса.");
            SendClientMessage(playerid, COLOR_UI_SUCCESS, "Ляпас виконано.");
            AdminPanel_SendAudit(playerid, target, "ADMIN_SLAP", 0, 5, "Ляпас гравцю");
        }
        case AP_SET_HP: return AdminPanel_ShowInput(playerid, AI_INPUT_HP, "HP гравця", "Введіть нове значення HP (0-100):");
        case AP_SET_ARMOUR: return AdminPanel_ShowInput(playerid, AI_INPUT_ARMOUR, "Броня гравця", "Введіть нове значення броні (0-100):");
        case AP_SET_HUNGER: return AdminPanel_ShowInput(playerid, AI_INPUT_HUNGER, "Голод гравця", "Введіть значення голоду (0-100):");
        case AP_SET_THIRST: return AdminPanel_ShowInput(playerid, AI_INPUT_THIRST, "Спрага гравця", "Введіть значення спраги (0-100):");
        case AP_SET_STAMINA: return AdminPanel_ShowInput(playerid, AI_INPUT_STAMINA, "Витривалість гравця", "Введіть значення витривалості (0-100):");
        case AP_SET_STRESS: return AdminPanel_ShowInput(playerid, AI_INPUT_STRESS, "Стрес гравця", "Введіть значення стресу (0-100):");
        case AP_SET_SKIN: return AdminPanel_ShowInput(playerid, AI_INPUT_SKIN, "Скін гравця", "Введіть ID скіна (1-311, крім 74):");
        case AP_KICK:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_KICK, "ADMIN_KICK")) return 0;
            AdminPanel_SendAudit(playerid, target, "ADMIN_KICK", 0, 0, "Кік гравця");
            SendClientMessage(target, COLOR_UI_ERROR, "Вас кікнув адміністратор.");
            defer Admin_DelayedKick(target, Config_GetPlayerSessionToken(target));
            SendClientMessage(playerid, COLOR_UI_SUCCESS, "Гравця кікнуто.");
        }
        case AP_QUIET_KICK:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_KICK, "ADMIN_QUIETKICK")) return 0;
            AdminPanel_SendAudit(playerid, target, "ADMIN_QUIETKICK", 0, 0, "Тихий кік гравця");
            defer Admin_DelayedKick(target, Config_GetPlayerSessionToken(target));
            SendClientMessage(playerid, COLOR_UI_SUCCESS, "Гравця кікнуто без публічного сповіщення.");
        }
        case AP_BAN_TEMP: return AdminPanel_ShowInput(playerid, AI_INPUT_BAN_TEMP, "Тимчасовий бан", "Введіть: хвилини причина\nПриклад: 60 Образа адміністрації");
        case AP_BAN_PERM: return AdminPanel_ShowInput(playerid, AI_INPUT_BAN_PERM, "Перманентний бан", "Введіть причину перманентного бану:");
        case AP_MUTE: return AdminPanel_ShowInput(playerid, AI_INPUT_MUTE, "Мут гравця", "Введіть тривалість муту в хвилинах і причину:\nПриклад: 30 Флуд у загальному чаті");
        case AP_WARN: return AdminPanel_ShowInput(playerid, AI_INPUT_WARN, "Попередження", "Введіть причину попередження:");
        case AP_JAIL: return AdminPanel_ShowInput(playerid, AI_INPUT_JAIL, "Адмін-в'язниця", "Введіть термін у хвилинах і причину:\nПриклад: 15 Порушення правил");
        case AP_SET_WANTED: return AdminPanel_ShowInput(playerid, AI_INPUT_WANTED, "Рівень розшуку", "Введіть рівень розшуку (0-100):");
        case AP_SET_LEVEL: return AdminPanel_ShowInput(playerid, AI_INPUT_LEVEL, "Рівень персонажа", "Введіть новий рівень (1-1000):");
        case AP_SET_EXP: return AdminPanel_ShowInput(playerid, AI_INPUT_EXP, "Досвід персонажа", "Введіть кількість секунд досвіду:");
        case AP_SKILLS:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_CHAR_SET_SKILLS, "ADMIN_SKILLS")) return 0;
            return AdminPanel_ShowSkills(playerid);
        }
        case AP_LICENSES:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_CHAR_SET_LICENSES, "ADMIN_LICENSES")) return 0;
            new const bool:banned = Character_IsWeaponLicenseBanned(target);
            Character_SetWeaponLicenseBanned(target, !banned);
            format(msg, sizeof(msg), "Ліцензію на зброю %s.", banned ? ("поновлено") : ("вилучено"));
            SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
            SendClientMessage(target, COLOR_UI_WARNING, banned ? "Вашу ліцензію на зброю поновлено." : "Адміністратор вилучив вашу ліцензію на зброю.");
            AdminPanel_SendAudit(playerid, target, "ADMIN_LICENSE", 0, banned ? 1 : 0, msg);
        }
        case AP_CASH: return AdminPanel_ShowInput(playerid, AI_INPUT_CASH, "Готівка", "Введіть суму: додатне число - видати, від'ємне - вилучити:");
        case AP_BANK: return AdminPanel_ShowInput(playerid, AI_INPUT_BANK, "Банківський баланс", "Введіть новий банківський баланс (USD):");
        case AP_DEBT: return AdminPanel_ShowInput(playerid, AI_INPUT_DEBT, "Банківський борг", "Введіть новий банківський борг (USD):");
        case AP_INVENTORY:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_INV_VIEW, "ADMIN_INV_VIEW")) return 0;
            Dialogs_OpenSearchTarget(playerid, target, true, true);
            AdminPanel_SendAudit(playerid, target, "ADMIN_INV_VIEW", 0, 0, "Відкриття інвентарю гравця");
        }
        case AP_CLEAR_INV:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_INV_CLEAR, "ADMIN_INV_CLEAR")) return 0;
            sAdminPendingTarget[playerid] = target;
            AdminPanel_ShowConfirm(playerid, AC_CLEAR_INVENTORY, "Очищення інвентарю", "Видалити всі предмети з обох шарів інвентарю гравця?");
        }
        case AP_GIVE_ITEM:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_INV_GIVE_ITEM, "ADMIN_INV_GIVE")) return 0;
            return AdminPanel_ShowItemInput(playerid);
        }
        case AP_VEH_SPAWN:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_VEH_SPAWN, "ADMIN_VEH_SPAWN")) return 0;
            return AdminPanel_ShowSpawnCategories(playerid, ADMIN_SPAWN_KIND_VEHICLE, target);
        }
        case AP_VEH_KEYS:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_VEH_KEYS, "ADMIN_VEH_KEYS")) return 0;
            new slot = Vehicle_AdminGetNearestSlot(target, 12.0);
            if (slot < 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Поруч із гравцем немає транспорту.");
                return 0;
            }
            if (!Vehicle_AdminIssueKey(target, slot))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося видати ключі: інвентар гравця переповнений.");
                return 0;
            }
            SendClientMessage(playerid, COLOR_UI_SUCCESS, "Ключі від транспорту видано гравцю.");
            SendClientMessage(target, COLOR_UI_INFO, "Адміністратор видав вам ключі від транспорту.");
            AdminPanel_SendAudit(playerid, target, "ADMIN_VEH_KEYS", 0, Vehicle_GetDbId(slot), "Видача ключів від транспорту");
        }
        case AP_ORG:
        {
            if (!Admin_HasPermission(playerid, ADMIN_PERM_ORG_SET_LEADER) &&
                !Admin_HasPermission(playerid, ADMIN_PERM_ORG_SET_MEMBER))
            {
                AdminPanel_Require(playerid, ADMIN_PERM_ORG_SET_MEMBER, "ADMIN_ORG_SET");
                return 0;
            }
            sAdminPendingTarget[playerid] = target;
            AdminPanel_ShowOrgs(playerid);
        }
        case AP_PROPERTY:
        {
            if (!AdminPanel_Require(playerid, ADMIN_PERM_PROP_GIVE, "ADMIN_PROP_GIVE")) return 0;
            sAdminPendingTarget[playerid] = target;
            AdminPanel_ShowProperties(playerid);
        }
    }
    return 1;
}

hook OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    if (dialogid < DIALOG_ADMIN_MAIN || dialogid > DIALOG_ADMIN_SPAWN_PARAM_INPUT)
    {
        return 1;
    }

    switch (dialogid)
    {
        case DIALOG_ADMIN_MAIN:
        {
            if (!response || listitem < 0 || listitem >= sAdminMenuCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            switch (E_ADMIN_MAIN_ACTION:sAdminMenuAction[playerid][listitem])
            {
                case AM_MAIN_NONE: {}
                case AM_MAIN_PLAYERS: AdminPanel_ShowTargets(playerid, ATM_PLAYER_ACTIONS, "Оберіть гравця");
                case AM_MAIN_ORGS: AdminPanel_ShowTargets(playerid, ATM_ORG_TARGET, "Оберіть гравця для призначення");
                case AM_MAIN_ECONOMY:
                {
                    sAdminTarget[playerid] = playerid;
                    AdminPanel_ShowEconomyActions(playerid);
                }
                case AM_MAIN_INVENTORY:
                {
                    sAdminTarget[playerid] = playerid;
                    AdminPanel_ShowInventoryActions(playerid);
                }
                case AM_MAIN_VEHICLES: AdminPanel_ShowVehicles(playerid);
                case AM_MAIN_WORLD: AdminPanel_ShowWorld(playerid);
                case AM_MAIN_ROLES: AdminPanel_ShowRoles(playerid);
                case AM_MAIN_AUDIT: AdminPanel_ShowAudit(playerid);
                case AM_MAIN_ANTICHEAT: AdminPanel_ShowAnticheat(playerid);
                case AM_MAIN_SPECTATE: AdminPanel_ShowTargets(playerid, ATM_SPECTATE, "Стеження: оберіть гравця");
                case AM_MAIN_REPORTS: AdminReports_OpenQueueDialog(playerid);
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_TARGETS:
        {
            if (!response)
            {
                if (sAdminTargetMode[playerid] == ATM_SPAWN_DRAFT_TARGET)
                {
                    if (sAdminSpawnDraft[playerid][E_ASD_EDIT_FIELD] == AIF_TARGET_PLAYER)
                    {
                        sAdminSpawnDraft[playerid][E_ASD_EDIT_FIELD] = AIF_NONE;
                        AdminPanel_ShowSpawnInspector(playerid);
                    }
                    else
                    {
                        AdminPanel_ShowSpawnCategories(playerid, sAdminSpawnDraft[playerid][E_ASD_KIND], sAdminSpawnDraft[playerid][E_ASD_TARGET_ID]);
                    }
                    return Y_HOOKS_BREAK_RETURN_1;
                }
                AdminPanel_ShowMain(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sAdminTargetCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const target = sAdminTargets[playerid][listitem];
            if (!AdminPanel_ValidTarget(playerid, target))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            sAdminTarget[playerid] = target;

            switch (sAdminTargetMode[playerid])
            {
                case ATM_PLAYER_ACTIONS: AdminPanel_ShowPlayerActions(playerid);
                case ATM_ECONOMY: AdminPanel_ShowEconomyActions(playerid);
                case ATM_INVENTORY: AdminPanel_ShowInventoryActions(playerid);
                case ATM_ORG_TARGET:
                {
                    sAdminPendingTarget[playerid] = target;
                    AdminPanel_ShowOrgs(playerid);
                }
                case ATM_VEH_SPAWN:
                {
                    sAdminPendingTarget[playerid] = target;
                    AdminPanel_ShowSpawnCategories(playerid, ADMIN_SPAWN_KIND_VEHICLE, target);
                }
                case ATM_SPAWN_DRAFT_TARGET:
                {
                    sAdminSpawnDraft[playerid][E_ASD_TARGET_ID] = target;
                    if (sAdminSpawnDraft[playerid][E_ASD_EDIT_FIELD] == AIF_TARGET_PLAYER)
                    {
                        sAdminSpawnDraft[playerid][E_ASD_EDIT_FIELD] = AIF_NONE;
                        AdminPanel_ShowSpawnInspector(playerid);
                    }
                    else
                    {
                        AdminPanel_ShowSpawnCategories(playerid, sAdminSpawnDraft[playerid][E_ASD_KIND], target);
                    }
                }
                case ATM_VEH_KEYS:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_VEH_KEYS, "ADMIN_VEH_KEYS")) return Y_HOOKS_BREAK_RETURN_1;
                    new slot = Vehicle_AdminGetNearestSlot(target, 12.0);
                    if (slot < 0)
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Поруч із гравцем немає транспорту.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    Vehicle_AdminIssueKey(target, slot);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Ключі видано гравцю.");
                    AdminPanel_SendAudit(playerid, target, "ADMIN_VEH_KEYS", 0, Vehicle_GetDbId(slot), "Видача ключів від транспорту");
                }
                case ATM_SPECTATE: AdminPanel_StartSpectate(playerid, target);
                case ATM_ROLE_ASSIGN:
                {
                    new const roleDb = sAdminPendingRole[playerid];
                    if (Admin_AssignRole(playerid, Account_GetId(target), roleDb))
                    {
                        SendClientMessage(playerid, COLOR_UI_SUCCESS, "Адмін-роль призначено гравцю.");
                    }
                    else
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося призначити роль.");
                    }
                }
                case ATM_ROLE_REMOVE:
                {
                    if (Admin_RemoveRole(playerid, Account_GetId(target)))
                    {
                        SendClientMessage(playerid, COLOR_UI_SUCCESS, "Адмін-роль знято з гравця.");
                    }
                }
                case ATM_PROPERTY:
                {
                    AdminPanel_ShowProperties(playerid);
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_PLAYER_ACTIONS:
        {
            if (!response)
            {
                AdminPanel_ShowTargets(playerid, ATM_PLAYER_ACTIONS, "Оберіть гравця");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sAdminMenuCount[playerid]) return Y_HOOKS_BREAK_RETURN_1;
            AdminPanel_HandlePlayerAction(playerid, E_ADMIN_PLAYER_ACTION:sAdminMenuAction[playerid][listitem]);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_ECONOMY:
        {
            if (!response)
            {
                AdminPanel_ShowMain(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sAdminMenuCount[playerid]) return Y_HOOKS_BREAK_RETURN_1;
            switch (E_ADMIN_ECON_ACTION:sAdminMenuAction[playerid][listitem])
            {
                case AE_ACTION_NONE: {}
                case AE_ENT_CONSTRUCTOR:
                {
                    Economy_OpenAdminCreateConstructor(playerid);
                }
                case AE_ENT_BROWSER:
                {
                    Economy_OpenAdminEditBrowser(playerid);
                }
                case AE_SELECT_TARGET:
                {
                    AdminPanel_ShowTargets(playerid, ATM_ECONOMY, "Економіка: оберіть цільового гравця");
                }
                case AE_CASH: AdminPanel_ShowInput(playerid, AI_INPUT_CASH, "Готівка", "Введіть суму: додатне число - видати, від'ємне - вилучити:");
                case AE_BANK: AdminPanel_ShowInput(playerid, AI_INPUT_BANK, "Банківський баланс", "Введіть новий банківський баланс (USD):");
                case AE_DEBT: AdminPanel_ShowInput(playerid, AI_INPUT_DEBT, "Банківський борг", "Введіть новий банківський борг (USD):");
                case AE_CLEAR_DEBT:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_ECON_CLEAR_DEBT, "ADMIN_ECON_CLEAR_DEBT")) return Y_HOOKS_BREAK_RETURN_1;
                    new const target = sAdminTarget[playerid];
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    Character_SetBankDebtUsd(target, 0);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Банківський борг погашено.");
                    AdminPanel_SendAudit(playerid, target, "ADMIN_ECON_CLEAR_DEBT", 0, 0, "Погашення банківського боргу");
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_INVENTORY:
        {
            if (!response)
            {
                AdminPanel_ShowMain(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sAdminMenuCount[playerid]) return Y_HOOKS_BREAK_RETURN_1;
            switch (E_ADMIN_INV_ACTION:sAdminMenuAction[playerid][listitem])
            {
                case AI_ACTION_NONE:
                {
                    AdminPanel_ShowTargets(playerid, ATM_INVENTORY, "Інвентар: оберіть цільового гравця");
                }
                case AI_VIEW:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_INV_VIEW, "ADMIN_INV_VIEW")) return Y_HOOKS_BREAK_RETURN_1;
                    Dialogs_OpenSearchTarget(playerid, sAdminTarget[playerid], true, true);
                    AdminPanel_SendAudit(playerid, sAdminTarget[playerid], "ADMIN_INV_VIEW", 0, 0, "Відкриття інвентарю гравця");
                }
                case AI_GIVE:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_INV_GIVE_ITEM, "ADMIN_INV_GIVE")) return Y_HOOKS_BREAK_RETURN_1;
                    AdminPanel_ShowItemInput(playerid);
                }
                case AI_CLEAR:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_INV_CLEAR, "ADMIN_INV_CLEAR")) return Y_HOOKS_BREAK_RETURN_1;
                    sAdminPendingTarget[playerid] = sAdminTarget[playerid];
                    AdminPanel_ShowConfirm(playerid, AC_CLEAR_INVENTORY, "Очищення інвентарю", "Видалити всі предмети з обох шарів інвентарю гравця?");
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_VEHICLES:
        {
            if (!response) { AdminPanel_ShowMain(playerid); return Y_HOOKS_BREAK_RETURN_1; }
            if (listitem < 0 || listitem >= sAdminMenuCount[playerid]) return Y_HOOKS_BREAK_RETURN_1;
            switch (E_ADMIN_VEH_ACTION:sAdminMenuAction[playerid][listitem])
            {
                case AV_ACTION_NONE: {}
                case AV_SPAWN_SELF:
                {
                    sAdminTarget[playerid] = playerid;
                    AdminPanel_ShowSpawnCategories(playerid, ADMIN_SPAWN_KIND_VEHICLE, playerid);
                }
                case AV_SPAWN_TARGET: AdminPanel_ShowTargets(playerid, ATM_VEH_SPAWN, "Для кого заспавнити транспорт?");
                case AV_KEYS_TARGET: AdminPanel_ShowTargets(playerid, ATM_VEH_KEYS, "Кому видати ключі?");
                case AV_REPAIR, AV_REFUEL, AV_FLIP, AV_DESPAWN, AV_RESPAWN, AV_TELEPORT:
                    AdminPanel_ApplyVehicleNearest(playerid, E_ADMIN_VEH_ACTION:sAdminMenuAction[playerid][listitem]);
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_WORLD:
        {
            if (!response) { AdminPanel_ShowMain(playerid); return Y_HOOKS_BREAK_RETURN_1; }
            if (listitem < 0 || listitem >= sAdminMenuCount[playerid]) return Y_HOOKS_BREAK_RETURN_1;
            switch (E_ADMIN_WORLD_ACTION:sAdminMenuAction[playerid][listitem])
            {
                case AW_ACTION_NONE: {}
                case AW_TELEPORT: AdminPanel_ShowInput(playerid, AI_INPUT_TP, "Телепорт за координатами", "Введіть координати: X Y Z\nПриклад: 1481.0 -1771.0 18.8");
                case AW_WEATHER: AdminPanel_ShowInput(playerid, AI_INPUT_WEATHER, "Погода", "Введіть ID погоди (0-20):");
                case AW_TIME: AdminPanel_ShowInput(playerid, AI_INPUT_TIME, "Час доби", "Введіть годину (0-23):");
                case AW_ANNOUNCE: AdminPanel_ShowInput(playerid, AI_INPUT_ANNOUNCE, "Глобальне оголошення", "Введіть текст оголошення:");
                case AW_SAVE:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_SERVER_SAVE, "ADMIN_SERVER_SAVE")) return Y_HOOKS_BREAK_RETURN_1;
                    DB_FlushAllDirtySync();
                    Audit_FlushBufferSync();
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Аварійне збереження бази даних виконано.");
                    AdminPanel_SendAudit(playerid, playerid, "ADMIN_SERVER_SAVE", 0, 0, "Аварійне збереження бази даних");
                }
                case AW_AUDIT: AdminPanel_ShowAudit(playerid);
                case AW_ANTICHEAT: AdminPanel_ShowAnticheat(playerid);
                case AW_RESTART:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_SERVER_RESTART, "ADMIN_SERVER_RESTART")) return Y_HOOKS_BREAK_RETURN_1;
                    AdminPanel_ShowConfirm(playerid, AC_RESTART_SERVER, "Перезапуск сервера", "Ви впевнені, що хочете перезапустити сервер? Усіх гравців буде відключено.");
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_ORGS:
        {
            if (!response) { AdminPanel_ShowTargets(playerid, ATM_ORG_TARGET, "Оберіть гравця для призначення"); return Y_HOOKS_BREAK_RETURN_1; }
            if (listitem < 0 || listitem >= 32) return Y_HOOKS_BREAK_RETURN_1;
            new const orgId = sAdminOrgList[playerid][listitem];
            if (orgId <= 0) return Y_HOOKS_BREAK_RETURN_1;
            sAdminPendingOrg[playerid] = orgId;
            AdminPanel_ShowOrgRanks(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_ORG_RANKS:
        {
            if (!response) { AdminPanel_ShowOrgs(playerid); return Y_HOOKS_BREAK_RETURN_1; }
            if (listitem < 0 || listitem >= MAX_ORG_RANKS) return Y_HOOKS_BREAK_RETURN_1;
            new const target = sAdminPendingTarget[playerid];
            if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;

            new const orgId = sAdminPendingOrg[playerid];
            new const rankIndex = sAdminRankList[playerid][listitem];
            new const rankDb = Organizations_GetRankDbId(orgId, rankIndex);
            new const rankOrder = Organizations_GetRankOrder(orgId, rankIndex);
            new highestOrder = 0;
            for (new r = 0; r < Organizations_GetRankCount(orgId); r++)
            {
                if (Organizations_GetRankOrder(orgId, r) > highestOrder) highestOrder = Organizations_GetRankOrder(orgId, r);
            }
            if (rankOrder >= highestOrder)
            {
                if (!AdminPanel_Require(playerid, ADMIN_PERM_ORG_SET_LEADER, "ADMIN_ORG_LEADER")) return Y_HOOKS_BREAK_RETURN_1;
            }
            else
            {
                if (!AdminPanel_Require(playerid, ADMIN_PERM_ORG_SET_MEMBER, "ADMIN_ORG_MEMBER")) return Y_HOOKS_BREAK_RETURN_1;
            }
            if (rankDb <= 0 || !Organizations_GrantMembership(target, orgId, rankDb))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося призначити гравця в організацію.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new orgName[ORG_NAME_LEN], rankTitle[ORG_RANK_TITLE_LEN], msg[256];
            Organizations_GetName(orgId, orgName, sizeof(orgName));
            Organizations_GetRankTitle(orgId, rankIndex, rankTitle, sizeof(rankTitle));
            format(msg, sizeof(msg), "Гравця призначено: %s - %s.", orgName, rankTitle);
            SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
            SendClientMessage(target, COLOR_UI_INFO, "Адміністратор призначив вас на посаду в організації.");
            AdminPanel_SendAudit(playerid, target, "ADMIN_ORG_SET", 0, orgId, msg);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_PROPERTIES:
        {
            if (!response) { AdminPanel_ShowPlayerActions(playerid); return Y_HOOKS_BREAK_RETURN_1; }
            if (listitem < 0 || listitem >= MAX_ADMIN_PROPERTY_ROWS) return Y_HOOKS_BREAK_RETURN_1;
            new const dbId = sAdminPropertyList[playerid][listitem];
            new const target = sAdminPendingTarget[playerid];
            if (dbId <= 0 || !AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
            if (!AdminPanel_Require(playerid, ADMIN_PERM_PROP_GIVE, "ADMIN_PROP_GIVE")) return Y_HOOKS_BREAK_RETURN_1;
            if (Properties_AdminAssign(dbId, Character_GetId(target)))
            {
                SendClientMessage(playerid, COLOR_UI_SUCCESS, "Нерухомість видано гравцю.");
                SendClientMessage(target, COLOR_UI_INFO, "Адміністратор видав вам нерухомість.");
                AdminPanel_SendAudit(playerid, target, "ADMIN_PROP_GIVE", 0, dbId, "Видача нерухомості");
            }
            else
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося видати нерухомість.");
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_SKILLS:
        {
            if (!response) { AdminPanel_ShowPlayerActions(playerid); return Y_HOOKS_BREAK_RETURN_1; }
            if (listitem < 0 || listitem >= TOTAL_SKILL_TYPES) return Y_HOOKS_BREAK_RETURN_1;
            if (!AdminPanel_Require(playerid, ADMIN_PERM_CHAR_SET_SKILLS, "ADMIN_SKILLS")) return Y_HOOKS_BREAK_RETURN_1;
            sAdminPendingSkill[playerid] = listitem;
            sAdminPendingAction[playerid] = _:AI_INPUT_SKILL_VALUE;
            sAdminPendingTarget[playerid] = sAdminTarget[playerid];
            new skillName[SKILL_DISPLAY_NAME_LEN];
            Skills_GetNameRu(E_SKILL_TYPE:listitem, skillName, sizeof(skillName));
            new title[128];
            format(title, sizeof(title), "Навичка: %s", skillName);
            ShowPlayerDialog(playerid, DIALOG_ADMIN_INPUT, DIALOG_STYLE_INPUT, title,
                "Введіть нове значення навички (0-1000):", "Застосувати", "Скасувати");
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_ROLES:
        {
            if (!response) { AdminPanel_ShowMain(playerid); return Y_HOOKS_BREAK_RETURN_1; }
            if (listitem < 0 || listitem > MAX_ADMIN_ROLES) return Y_HOOKS_BREAK_RETURN_1;
            new const roleDb = sAdminRoleList[playerid][listitem];
            if (roleDb <= 0)
            {
                if (!AdminPanel_Require(playerid, ADMIN_PERM_MANAGE_ROLES, "ADMIN_ROLE_CREATE")) return Y_HOOKS_BREAK_RETURN_1;
                ShowPlayerDialog(playerid, DIALOG_ADMIN_ROLE_INPUT, DIALOG_STYLE_INPUT,
                    "Створення адмін-ролі", "Введіть назву ролі та рівень через вертикальну риску:\nПриклад: Модератор|10",
                    "Створити", "Скасувати");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            sAdminPendingRole[playerid] = roleDb;
            AdminPanel_ShowRoleActions(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_ROLE_ACTIONS:
        {
            if (!response) { AdminPanel_ShowRoles(playerid); return Y_HOOKS_BREAK_RETURN_1; }
            if (listitem < 0 || listitem >= sAdminMenuCount[playerid]) return Y_HOOKS_BREAK_RETURN_1;
            switch (E_ADMIN_ROLE_ACTION:sAdminMenuAction[playerid][listitem])
            {
                case AR_ACTION_NONE: {}
                case AR_PERMISSIONS: AdminPanel_ShowRolePermissions(playerid);
                case AR_DELETE:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_MANAGE_ROLES, "ADMIN_ROLE_DELETE")) return Y_HOOKS_BREAK_RETURN_1;
                    AdminPanel_ShowConfirm(playerid, AC_DELETE_ROLE, "Видалення ролі", "Видалити обрану користувацьку роль? Усі її адміністратори втратять права.");
                }
                case AR_ASSIGN_ONLINE:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_MANAGE_ADMINS, "ADMIN_ROLE_ASSIGN")) return Y_HOOKS_BREAK_RETURN_1;
                    AdminPanel_ShowTargets(playerid, ATM_ROLE_ASSIGN, "Кому призначити роль?");
                }
                case AR_ASSIGN_OFFLINE:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_MANAGE_ADMINS, "ADMIN_ROLE_ASSIGN")) return Y_HOOKS_BREAK_RETURN_1;
                    ShowPlayerDialog(playerid, DIALOG_ADMIN_ROLE_OFFLINE, DIALOG_STYLE_INPUT,
                        "Призначення ролі офлайн-акаунту", "Введіть account_id:", "Призначити", "Скасувати");
                }
                case AR_REMOVE:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_MANAGE_ADMINS, "ADMIN_ROLE_REMOVE")) return Y_HOOKS_BREAK_RETURN_1;
                    AdminPanel_ShowTargets(playerid, ATM_ROLE_REMOVE, "З кого зняти адмін-роль?");
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_ROLE_PERMS:
        {
            if (!response) { AdminPanel_ShowRoleActions(playerid); return Y_HOOKS_BREAK_RETURN_1; }
            if (listitem < 0 || listitem >= MAX_ADMIN_PERMISSIONS) return Y_HOOKS_BREAK_RETURN_1;
            new const perm = sAdminPermList[playerid][listitem];
            if (perm <= _:ADMIN_PERM_NONE || perm >= _:ADMIN_PERM_COUNT) return Y_HOOKS_BREAK_RETURN_1;
            new const roleDb = sAdminPendingRole[playerid];
            new const bool:newValue = !Admin_GetRolePermission(roleDb, E_ADMIN_PERM:perm);
            if (Admin_SetRolePermission(playerid, roleDb, E_ADMIN_PERM:perm, newValue))
            {
                AdminPanel_ShowRolePermissions(playerid);
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_ROLE_INPUT:
        {
            if (!response) { AdminPanel_ShowRoles(playerid); return Y_HOOKS_BREAK_RETURN_1; }
            new name[MAX_ADMIN_ROLE_NAME], levelStr[16];
            new const sep = strfind(inputtext, "|", true);
            if (sep <= 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Формат: Назва|Рівень. Приклад: Модератор|10");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            strmid(name, inputtext, 0, sep, sizeof(name));
            strmid(levelStr, inputtext, sep + 1, strlen(inputtext), sizeof(levelStr));
            new const level = strval(levelStr);
            if (Admin_CreateRole(playerid, name, level) > 0)
            {
                SendClientMessage(playerid, COLOR_UI_SUCCESS, "Адмін-роль створено.");
                AdminPanel_ShowRoles(playerid);
            }
            else
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося створити роль: перевірте назву, рівень (1-99) та унікальність.");
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_ROLE_OFFLINE:
        {
            if (!response) { AdminPanel_ShowRoles(playerid); return Y_HOOKS_BREAK_RETURN_1; }
            new accountId = 0;
            if (!Internal_ParseAccountId(inputtext, accountId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Некоректний account_id.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (Admin_AssignRole(playerid, accountId, sAdminPendingRole[playerid]))
            {
                SendClientMessage(playerid, COLOR_UI_SUCCESS, "Роль призначено офлайн-акаунту.");
            }
            else
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося призначити роль.");
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_CONFIRM:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            switch (sAdminConfirmAction[playerid])
            {
                case AC_ACTION_NONE: {}
                case AC_CLEAR_INVENTORY:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_INV_CLEAR, "ADMIN_INV_CLEAR")) return Y_HOOKS_BREAK_RETURN_1;
                    new const target = sAdminPendingTarget[playerid];
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    Internal_ClearInventory(target);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Інвентар гравця очищено.");
                    AdminPanel_SendAudit(playerid, target, "ADMIN_INV_CLEAR", 0, 0, "Повне очищення інвентарю");
                }
                case AC_DELETE_ROLE:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_MANAGE_ROLES, "ADMIN_ROLE_DELETE")) return Y_HOOKS_BREAK_RETURN_1;
                    if (Admin_DeleteRole(playerid, sAdminPendingRole[playerid]))
                    {
                        SendClientMessage(playerid, COLOR_UI_SUCCESS, "Адмін-роль видалено.");
                    }
                    else
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Цю роль не можна видалити.");
                    }
                    AdminPanel_ShowRoles(playerid);
                }
                case AC_CLEAR_PROPERTY:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_PROP_REMOVE, "ADMIN_PROP_REMOVE")) return Y_HOOKS_BREAK_RETURN_1;
                    if (Properties_AdminClear(sAdminPendingProperty[playerid]))
                    {
                        SendClientMessage(playerid, COLOR_UI_SUCCESS, "Нерухомість конфісковано у державну власність.");
                        AdminPanel_SendAudit(playerid, playerid, "ADMIN_PROP_REMOVE", 0, sAdminPendingProperty[playerid], "Вилучення нерухомості");
                    }
                }
                case AC_RESTART_SERVER:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_SERVER_RESTART, "ADMIN_SERVER_RESTART")) return Y_HOOKS_BREAK_RETURN_1;
                    AdminPanel_SendAudit(playerid, playerid, "ADMIN_SERVER_RESTART", 0, 0, "Перезапуск сервера адміністратором");
                    SendClientMessageToAll(COLOR_UI_WARNING, "Сервер перезапускається за командою адміністрації.");
                    defer Admin_DelayedRestart();
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_INPUT:
        {
            if (!response) return Y_HOOKS_BREAK_RETURN_1;
            new const target = sAdminPendingTarget[playerid];
            new const E_ADMIN_INPUT_ACTION:action = E_ADMIN_INPUT_ACTION:sAdminPendingAction[playerid];
            new msg[256];

            switch (action)
            {
                case AI_INPUT_NONE: {}
                case AI_INPUT_HP:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SET_STATS, "ADMIN_SET_STATS")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    Character_SetHP(target, floatstr(inputtext));
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "HP гравця оновлено.");
                    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_HP", 0, floatround(floatstr(inputtext)), "Зміна HP");
                }
                case AI_INPUT_ARMOUR:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SET_STATS, "ADMIN_SET_STATS")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    Character_SetArmour(target, floatstr(inputtext));
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Броню гравця оновлено.");
                    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_ARMOUR", 0, floatround(floatstr(inputtext)), "Зміна броні");
                }
                case AI_INPUT_HUNGER:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SET_STATS, "ADMIN_SET_STATS")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    Character_SetHunger(target, floatstr(inputtext));
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Голод гравця оновлено.");
                    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_HUNGER", 0, floatround(floatstr(inputtext)), "Зміна голоду");
                }
                case AI_INPUT_THIRST:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SET_STATS, "ADMIN_SET_STATS")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    Character_SetThirst(target, floatstr(inputtext));
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Спрагу гравця оновлено.");
                    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_THIRST", 0, floatround(floatstr(inputtext)), "Зміна спраги");
                }
                case AI_INPUT_STAMINA:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SET_STATS, "ADMIN_SET_STATS")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    Character_SetStamina(target, floatstr(inputtext));
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Витривалість гравця оновлено.");
                    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_STAMINA", 0, floatround(floatstr(inputtext)), "Зміна витривалості");
                }
                case AI_INPUT_STRESS:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SET_STATS, "ADMIN_SET_STATS")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    Character_SetStress(target, floatstr(inputtext));
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Стрес гравця оновлено.");
                    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_STRESS", 0, floatround(floatstr(inputtext)), "Зміна стресу");
                }
                case AI_INPUT_SKIN:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SET_SKIN, "ADMIN_SET_SKIN")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    new const skin = strval(inputtext);
                    if (skin < 1 || skin > 311 || skin == 74)
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Некоректний ID скіна.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    Character_AdminSetSkin(target, skin);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Скін гравця змінено.");
                    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_SKIN", 0, skin, "Змінити скін");
                }
                case AI_INPUT_BAN_TEMP:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_BAN, "ADMIN_BAN")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    new pos = 0, tok[32], reason[128];
                    Internal_NextToken(inputtext, pos, tok, sizeof(tok));
                    new const minutes = strval(tok);
                    Internal_GetRest(inputtext, pos, reason, sizeof(reason));
                    Admin_BanAccount(playerid, Account_GetId(target), minutes, reason);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Тимчасовий бан видано.");
                }
                case AI_INPUT_BAN_PERM:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_BAN, "ADMIN_BAN")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    Admin_BanAccount(playerid, Account_GetId(target), 0, inputtext);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Перманентний бан видано.");
                }
                case AI_INPUT_MUTE:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_MUTE, "ADMIN_MUTE")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    new pos = 0, tok[32], reason[128];
                    Internal_NextToken(inputtext, pos, tok, sizeof(tok));
                    new const minutes = strval(tok);
                    Internal_GetRest(inputtext, pos, reason, sizeof(reason));
                    Admin_Punish(playerid, target, PUNISHMENT_MUTE, reason, minutes * 60);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Мут видано.");
                }
                case AI_INPUT_WARN:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_WARN, "ADMIN_WARN")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    Admin_Punish(playerid, target, PUNISHMENT_WARN, inputtext, 0);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Попередження видано.");
                }
                case AI_INPUT_JAIL:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_JAIL, "ADMIN_JAIL")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    new pos = 0, tok[32], reason[128];
                    Internal_NextToken(inputtext, pos, tok, sizeof(tok));
                    new const minutes = strval(tok);
                    Internal_GetRest(inputtext, pos, reason, sizeof(reason));
                    Admin_Punish(playerid, target, PUNISHMENT_DEMORGAN, reason, minutes * 60);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Гравця відправлено до адмін-в'язниці.");
                }
                case AI_INPUT_WANTED:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SET_WANTED, "ADMIN_WANTED")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    new const level = strval(inputtext);
                    if (level < 0 || level > 100) { SendClientMessage(playerid, COLOR_UI_ERROR, "Діапазон: 0-100."); return Y_HOOKS_BREAK_RETURN_1; }
                    Justice_SetWantedLevel(target, level, "Адміністративна зміна рівня розшуку", Character_GetId(playerid));
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Рівень розшуку оновлено.");
                }
                case AI_INPUT_LEVEL:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_CHAR_SET_LEVEL, "ADMIN_LEVEL")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    new const level = strval(inputtext);
                    Character_SetLevel(target, level);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Рівень персонажа оновлено.");
                    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_LEVEL", 0, level, "Зміна рівня");
                }
                case AI_INPUT_EXP:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_CHAR_SET_EXP, "ADMIN_EXP")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    new const exp = strval(inputtext);
                    Character_SetExpSeconds(target, exp);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Досвід персонажа оновлено.");
                    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_EXP", 0, exp, "Зміна досвіду");
                }
                case AI_INPUT_CASH:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_ECON_GIVE_CASH, "ADMIN_CASH")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    new const amount = strval(inputtext);
                    new bool:ok = false;
                    if (amount >= 0) ok = Character_AddPhysicalCashUsd(target, amount);
                    else ok = Character_RemovePhysicalCashUsd(target, -amount);
                    if (ok)
                    {
                        format(msg, sizeof(msg), "Готівку %s: %d USD.", (amount >= 0) ? ("видано") : ("вилучено"), (amount >= 0) ? amount : -amount);
                        SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
                        AdminPanel_SendAudit(playerid, target, "ADMIN_CASH", 0, amount, msg);
                    }
                    else SendClientMessage(playerid, COLOR_UI_ERROR, "Операція не вдалася: перевірте місце в інвентарі або суму.");
                }
                case AI_INPUT_BANK:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_ECON_SET_BANK, "ADMIN_BANK")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    if (!Character_HasBankAccount(target)) { SendClientMessage(playerid, COLOR_UI_ERROR, "У гравця немає банківського рахунку."); return Y_HOOKS_BREAK_RETURN_1; }
                    new const amount = strval(inputtext);
                    if (amount < 0) { SendClientMessage(playerid, COLOR_UI_ERROR, "Сума не може бути від'ємною."); return Y_HOOKS_BREAK_RETURN_1; }
                    Character_SetBankBalanceUsd(target, amount);
                    if (DB_IsConnected())
                    {
                        new payload[128];
                        format(payload, sizeof(payload),
                            "{\"owner_char_id\":%d,\"balance_usd\":%d}",
                            Character_GetId(target),
                            amount);
                        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/banking/accounts/save", payload);
                    }
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Банківський баланс оновлено.");
                    AdminPanel_SendAudit(playerid, target, "ADMIN_BANK", 0, amount, "Зміна банківського балансу");
                }
                case AI_INPUT_DEBT:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_ECON_ISSUE_DEBT, "ADMIN_DEBT")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    new const amount = strval(inputtext);
                    if (amount < 0) { SendClientMessage(playerid, COLOR_UI_ERROR, "Сума не може бути від'ємною."); return Y_HOOKS_BREAK_RETURN_1; }
                    Character_SetBankDebtUsd(target, amount);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Банківський борг оновлено.");
                    AdminPanel_SendAudit(playerid, target, "ADMIN_DEBT", 0, amount, "Зміна банківського боргу");
                }
                case AI_INPUT_VEH_MODEL:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_VEH_SPAWN, "ADMIN_VEH_SPAWN")) return Y_HOOKS_BREAK_RETURN_1;
                    new const target2 = (sAdminPendingTarget[playerid] > 0) ? sAdminPendingTarget[playerid] : playerid;
                    if (!AdminPanel_ValidTarget(playerid, target2)) return Y_HOOKS_BREAK_RETURN_1;
                    new const model = strval(inputtext);
                    if (model < 400 || model > 611) { SendClientMessage(playerid, COLOR_UI_ERROR, "ID моделі має бути в діапазоні 400-611."); return Y_HOOKS_BREAK_RETURN_1; }
                    new slot = Vehicle_CreateForPlayer(target2, model, 0, false);
                    if (slot < 0) { SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося заспавнити транспорт."); return Y_HOOKS_BREAK_RETURN_1; }
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Транспорт заспавнено, ключі видано гравцю.");
                    AdminPanel_SendAudit(playerid, target2, "ADMIN_VEH_SPAWN", 0, model, "Спавн транспорту");
                }
                case AI_INPUT_WEATHER:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_WORLD_WEATHER, "ADMIN_WEATHER")) return Y_HOOKS_BREAK_RETURN_1;
                    new const weather = strval(inputtext);
                    if (weather < 0 || weather > 20) { SendClientMessage(playerid, COLOR_UI_ERROR, "ID погоди: 0-20."); return Y_HOOKS_BREAK_RETURN_1; }
                    SetWeather(weather);
                    format(msg, sizeof(msg), "Погоду змінено: %d.", weather);
                    SendClientMessageToAll(COLOR_UI_INFO, msg);
                    AdminPanel_SendAudit(playerid, playerid, "ADMIN_WEATHER", 0, weather, msg);
                }
                case AI_INPUT_TIME:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_WORLD_TIME, "ADMIN_TIME")) return Y_HOOKS_BREAK_RETURN_1;
                    new const hour = strval(inputtext);
                    if (hour < 0 || hour > 23) { SendClientMessage(playerid, COLOR_UI_ERROR, "Година: 0-23."); return Y_HOOKS_BREAK_RETURN_1; }
                    SetWorldTime(hour);
                    format(msg, sizeof(msg), "Час доби змінено: %02d:00.", hour);
                    SendClientMessageToAll(COLOR_UI_INFO, msg);
                    AdminPanel_SendAudit(playerid, playerid, "ADMIN_TIME", 0, hour, msg);
                }
                case AI_INPUT_ANNOUNCE:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_WORLD_ANNOUNCE, "ADMIN_ANNOUNCE")) return Y_HOOKS_BREAK_RETURN_1;
                    format(msg, sizeof(msg), "[Оголошення адміністрації] %s", inputtext);
                    SendClientMessageToAll(COLOR_SERVER_GOLD, msg);
                    AdminPanel_SendAudit(playerid, playerid, "ADMIN_ANNOUNCE", 0, 0, inputtext);
                }
                case AI_INPUT_TP:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_WORLD_TELEPORT, "ADMIN_WORLD_TP")) return Y_HOOKS_BREAK_RETURN_1;
                    new Float:x, Float:y, Float:z;
                    if (!Utils_ParseCoords(inputtext, x, y, z)) { SendClientMessage(playerid, COLOR_UI_ERROR, "Формат: X Y Z. Приклад: 1481.0 -1771.0 18.8"); return Y_HOOKS_BREAK_RETURN_1; }
                    Utils_SetPlayerPos(playerid, x, y, z);
                    AC_MarkServerTeleport(playerid, 3000);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Телепорт виконано.");
                    AdminPanel_SendAudit(playerid, playerid, "ADMIN_WORLD_TP", 0, 0, inputtext);
                }
                case AI_INPUT_ROLE_OFFLINE:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_MANAGE_ADMINS, "ADMIN_ROLE_ASSIGN")) return Y_HOOKS_BREAK_RETURN_1;
                    new accountId = 0;
                    if (!Internal_ParseAccountId(inputtext, accountId)) { SendClientMessage(playerid, COLOR_UI_ERROR, "Некоректний account_id."); return Y_HOOKS_BREAK_RETURN_1; }
                    if (Admin_AssignRole(playerid, accountId, sAdminPendingRole[playerid])) SendClientMessage(playerid, COLOR_UI_SUCCESS, "Роль призначено.");
                    else SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося призначити роль.");
                }
                case AI_INPUT_SKILL_VALUE:
                {
                    if (!AdminPanel_Require(playerid, ADMIN_PERM_CHAR_SET_SKILLS, "ADMIN_SKILLS")) return Y_HOOKS_BREAK_RETURN_1;
                    if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;
                    new const value = strval(inputtext);
                    if (value < 0 || value > 1000) { SendClientMessage(playerid, COLOR_UI_ERROR, "Навичка: 0-1000."); return Y_HOOKS_BREAK_RETURN_1; }
                    new const skill = sAdminPendingSkill[playerid];
                    Skills_Set(target, E_SKILL_TYPE:skill, value, true);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Навичку оновлено.");
                    AdminPanel_SendAudit(playerid, target, "ADMIN_SKILLS", 0, value, "Зміна навички");
                    AdminPanel_ShowSkills(playerid);
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_ITEM_INPUT:
        {
            if (!response) return Y_HOOKS_BREAK_RETURN_1;
            if (!AdminPanel_Require(playerid, ADMIN_PERM_INV_GIVE_ITEM, "ADMIN_INV_GIVE")) return Y_HOOKS_BREAK_RETURN_1;
            new const target = sAdminPendingTarget[playerid];
            if (!AdminPanel_ValidTarget(playerid, target)) return Y_HOOKS_BREAK_RETURN_1;

            new pos = 0, tok[64];
            new itemId, amount, ammo, meta1, meta2;
            new Float:durability;
            new metaStr[STORAGE_ITEM_META_STR_LEN];

            Internal_NextToken(inputtext, pos, tok, sizeof(tok)); itemId = strval(tok);
            Internal_NextToken(inputtext, pos, tok, sizeof(tok)); amount = strval(tok);
            Internal_NextToken(inputtext, pos, tok, sizeof(tok)); durability = floatstr(tok);
            Internal_NextToken(inputtext, pos, tok, sizeof(tok)); ammo = strval(tok);
            Internal_NextToken(inputtext, pos, tok, sizeof(tok)); meta1 = strval(tok);
            Internal_NextToken(inputtext, pos, tok, sizeof(tok)); meta2 = strval(tok);
            Internal_GetRest(inputtext, pos, metaStr, sizeof(metaStr));

            if (!Item_IsValid(itemId) || amount <= 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Некоректний item_def_id або кількість.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (durability <= 0.0 || durability > 100.0) durability = 100.0;

            new outSlot = INVALID_STORAGE_ITEM_SLOT;
            new const E_STORAGE_RESULT:result = Storage_GiveItem(
                Character_GetLayer1Slot(target), itemId, amount, ammo, durability, meta1, meta2, metaStr, outSlot, playerid);
            if (result != STORAGE_RES_OK)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося видати предмет: інвентар повний або перевищено ліміти.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new itemName[64];
            Item_GetName(itemId, itemName, sizeof(itemName));
            new details[192];
            format(details, sizeof(details), "Видача предмета %s x%d", itemName, amount);
            SendClientMessage(playerid, COLOR_UI_SUCCESS, details);
            AdminPanel_SendAudit(playerid, target, "ADMIN_GIVE_ITEM", itemId, amount, details);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_AUDIT, DIALOG_ADMIN_ANTICHEAT, DIALOG_ADMIN_HELP:
        {
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_SPAWN_CATEGORIES:
        {
            if (!response)
            {
                if (sAdminSpawnDraft[playerid][E_ASD_KIND] == ADMIN_SPAWN_KIND_ITEM)
                {
                    AdminPanel_ShowInventoryActions(playerid);
                }
                else
                {
                    AdminPanel_ShowVehicles(playerid);
                }
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sPlayerAdminDialogRowCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const mapped = sPlayerAdminDialogMap[playerid][listitem];
            if (mapped == ADMIN_MAP_SEARCH_ROW)
            {
                AdminPanel_ShowSpawnSearchPrompt(playerid, false);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (mapped == ADMIN_MAP_CHANGE_TARGET)
            {
                sAdminSpawnDraft[playerid][E_ASD_EDIT_FIELD] = AIF_NONE;
                AdminPanel_ShowTargets(playerid, ATM_SPAWN_DRAFT_TARGET, "Оберіть цільового гравця");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            sAdminSpawnDraft[playerid][E_ASD_CATEGORY_FILTER] = mapped;
            sAdminSpawnDraft[playerid][E_ASD_SEARCH_QUERY][0] = EOS;
            sPlayerApanelPage[playerid] = 0;
            AdminPanel_ShowSpawnCatalogPage(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_SPAWN_CATALOG:
        {
            if (!response)
            {
                AdminPanel_ShowSpawnCategories(playerid,
                    sAdminSpawnDraft[playerid][E_ASD_KIND],
                    sAdminSpawnDraft[playerid][E_ASD_TARGET_ID]);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sPlayerAdminDialogRowCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const mapped = sPlayerAdminDialogMap[playerid][listitem];
            if (mapped == ADMIN_MAP_SEARCH_ROW)
            {
                AdminPanel_ShowSpawnSearchPrompt(playerid, false);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (mapped == ADMIN_MAP_PREV_PAGE)
            {
                if (sPlayerApanelPage[playerid] > 0)
                {
                    sPlayerApanelPage[playerid]--;
                }
                AdminPanel_ShowSpawnCatalogPage(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (mapped == ADMIN_MAP_NEXT_PAGE)
            {
                sPlayerApanelPage[playerid]++;
                AdminPanel_ShowSpawnCatalogPage(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (sAdminSpawnDraft[playerid][E_ASD_KIND] == ADMIN_SPAWN_KIND_ITEM)
            {
                if (!Item_IsValid(mapped))
                {
                    return Y_HOOKS_BREAK_RETURN_1;
                }
                AdminPanel_InitItemDraftDefaults(playerid, mapped);
                AdminPanel_ShowSpawnInspector(playerid);
            }
            else
            {
                if (mapped < ADMIN_VEHICLE_MODEL_MIN || mapped > ADMIN_VEHICLE_MODEL_MAX)
                {
                    return Y_HOOKS_BREAK_RETURN_1;
                }
                AdminPanel_InitVehicleDraftDefaults(playerid, mapped);
                AdminPanel_ShowSpawnInspector(playerid);
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_SPAWN_SEARCH:
        {
            if (!response)
            {
                if (sAdminSpawnDraft[playerid][E_ASD_FROM_INSPECTOR])
                {
                    AdminPanel_ShowSpawnInspector(playerid);
                }
                else
                {
                    AdminPanel_ShowSpawnCatalogPage(playerid);
                }
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new query[48];
            Internal_GetRest(inputtext, 0, query, sizeof(query));
            if (query[0] == EOS)
            {
                sAdminSpawnDraft[playerid][E_ASD_SEARCH_QUERY][0] = EOS;
                sPlayerApanelPage[playerid] = 0;
                AdminPanel_ShowSpawnCatalogPage(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new bool:isNumeric = true;
            for (new i = 0; query[i] != EOS; i++)
            {
                if (query[i] < '0' || query[i] > '9')
                {
                    isNumeric = false;
                    break;
                }
            }

            if (isNumeric)
            {
                new const exactId = strval(query);
                if (sAdminSpawnDraft[playerid][E_ASD_KIND] == ADMIN_SPAWN_KIND_ITEM && Item_IsValid(exactId))
                {
                    AdminPanel_InitItemDraftDefaults(playerid, exactId);
                    AdminPanel_ShowSpawnInspector(playerid);
                    return Y_HOOKS_BREAK_RETURN_1;
                }
                if (sAdminSpawnDraft[playerid][E_ASD_KIND] == ADMIN_SPAWN_KIND_VEHICLE &&
                    exactId >= ADMIN_VEHICLE_MODEL_MIN && exactId <= ADMIN_VEHICLE_MODEL_MAX)
                {
                    AdminPanel_InitVehicleDraftDefaults(playerid, exactId);
                    AdminPanel_ShowSpawnInspector(playerid);
                    return Y_HOOKS_BREAK_RETURN_1;
                }
            }

            sAdminSpawnDraft[playerid][E_ASD_CATEGORY_FILTER] = 0;
            format(sAdminSpawnDraft[playerid][E_ASD_SEARCH_QUERY], 48, "%s", query);
            sPlayerApanelPage[playerid] = 0;
            AdminPanel_ShowSpawnCatalogPage(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_SPAWN_INSPECTOR:
        {
            if (!response)
            {
                AdminPanel_ShowSpawnCatalogPage(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sPlayerAdminDialogRowCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const E_ADMIN_INSPECTOR_FIELD:field = E_ADMIN_INSPECTOR_FIELD:sPlayerAdminDialogMap[playerid][listitem];
            AdminPanel_OpenInspectorParamEditor(playerid, field);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_SPAWN_PARAM_INPUT:
        {
            if (!response)
            {
                AdminPanel_ShowSpawnInspector(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const E_ADMIN_INSPECTOR_FIELD:field = sAdminSpawnDraft[playerid][E_ASD_EDIT_FIELD];
            sAdminSpawnDraft[playerid][E_ASD_EDIT_FIELD] = AIF_NONE;

            switch (field)
            {
                case AIF_NONE, AIF_SPAWN_NOW, AIF_TARGET_PLAYER, AIF_ENTITY_SELECT, AIF_ITEM_DELIVERY, AIF_VEH_FUEL_TYPE: {}
                case AIF_ITEM_QUANTITY:
                {
                    new const defId = sAdminSpawnDraft[playerid][E_ASD_ITEM_DEF_ID];
                    new const maxStack = Item_GetMaxStack(defId);
                    new const qty = strval(inputtext);
                    if (qty <= 0 || qty > maxStack)
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Некоректна кількість: перевірте межі стеку предмета.");
                    }
                    else
                    {
                        sAdminSpawnDraft[playerid][E_ASD_ITEM_AMOUNT] = qty;
                    }
                }
                case AIF_ITEM_DURABILITY:
                {
                    new const Float:dura = floatstr(inputtext);
                    if (dura < 1.0 || dura > 100.0)
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Міцність має бути від 1.0 до 100.0.");
                    }
                    else
                    {
                        sAdminSpawnDraft[playerid][E_ASD_ITEM_DURABILITY] = dura;
                    }
                }
                case AIF_ITEM_AMMO:
                {
                    new const ammo = strval(inputtext);
                    if (ammo < 0 || ammo > 2000)
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Кількість набоїв / зарядів має бути від 0 до 2000.");
                    }
                    else
                    {
                        sAdminSpawnDraft[playerid][E_ASD_ITEM_AMMO] = ammo;
                    }
                }
                case AIF_ITEM_META1:
                {
                    new const defId = sAdminSpawnDraft[playerid][E_ASD_ITEM_DEF_ID];
                    new const val = strval(inputtext);
                    if (defId == ITEM_ID_CLOTHING_OUTFIT)
                    {
                        if (val < 1 || val > 311 || val == 74)
                        {
                            SendClientMessage(playerid, COLOR_UI_ERROR, "Некоректний ID скіна GTA SA (допустимо: 1..311, крім 74).");
                        }
                        else
                        {
                            sAdminSpawnDraft[playerid][E_ASD_ITEM_META1] = val;
                        }
                    }
                    else if (Item_GetCategory(defId) == ITEM_CAT_FIREARM)
                    {
                        if (val < 0 || val > 63)
                        {
                            SendClientMessage(playerid, COLOR_UI_ERROR, "Бітова маска модулів має бути від 0 до 63.");
                        }
                        else
                        {
                            sAdminSpawnDraft[playerid][E_ASD_ITEM_META1] = val;
                        }
                    }
                    else
                    {
                        sAdminSpawnDraft[playerid][E_ASD_ITEM_META1] = val;
                    }
                }
                case AIF_ITEM_META2:
                {
                    new pos = 0, tok[32], rest[STORAGE_ITEM_META_STR_LEN];
                    if (Internal_NextToken(inputtext, pos, tok, sizeof(tok)))
                    {
                        sAdminSpawnDraft[playerid][E_ASD_ITEM_META2] = strval(tok);
                        Internal_GetRest(inputtext, pos, rest, sizeof(rest));
                        format(sAdminSpawnDraft[playerid][E_ASD_ITEM_META_STR], STORAGE_ITEM_META_STR_LEN, "%s", rest);
                    }
                }
                case AIF_VEH_COLORS:
                {
                    new pos = 0, tok1[16], tok2[16];
                    if (Internal_NextToken(inputtext, pos, tok1, sizeof(tok1)))
                    {
                        new const c1 = strval(tok1);
                        new c2 = c1;
                        if (Internal_NextToken(inputtext, pos, tok2, sizeof(tok2)))
                        {
                            c2 = strval(tok2);
                        }
                        if (c1 < 0 || c1 > 255 || c2 < 0 || c2 > 255)
                        {
                            SendClientMessage(playerid, COLOR_UI_ERROR, "ID кольорів транспорту мають бути від 0 до 255.");
                        }
                        else
                        {
                            sAdminSpawnDraft[playerid][E_ASD_VEH_COLOR1] = c1;
                            sAdminSpawnDraft[playerid][E_ASD_VEH_COLOR2] = c2;
                        }
                    }
                }
                case AIF_VEH_FUEL_LEVEL:
                {
                    new const pct = strval(inputtext);
                    if (pct < 0 || pct > 100)
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Рівень пального має бути від 0 до 100%.");
                    }
                    else
                    {
                        sAdminSpawnDraft[playerid][E_ASD_VEH_FUEL_PERCENT] = pct;
                    }
                }
                case AIF_VEH_HEALTH:
                {
                    new pos = 0, tok1[24], tok2[24];
                    if (Internal_NextToken(inputtext, pos, tok1, sizeof(tok1)))
                    {
                        new const Float:ehp = floatstr(tok1);
                        new Float:bhp = ehp;
                        if (Internal_NextToken(inputtext, pos, tok2, sizeof(tok2)))
                        {
                            bhp = floatstr(tok2);
                        }
                        if (ehp < 250.0 || ehp > 1000.0 || bhp < 250.0 || bhp > 1000.0)
                        {
                            SendClientMessage(playerid, COLOR_UI_ERROR, "HP двигуна та кузова мають бути від 250.0 до 1000.0.");
                        }
                        else
                        {
                            sAdminSpawnDraft[playerid][E_ASD_VEH_ENGINE_HP] = ehp;
                            sAdminSpawnDraft[playerid][E_ASD_VEH_BODY_HP] = bhp;
                        }
                    }
                }
                case AIF_VEH_PLATE:
                {
                    new plateStr[VEHICLE_PLATE_LEN];
                    Internal_GetRest(inputtext, 0, plateStr, sizeof(plateStr));
                    if (plateStr[0] == EOS)
                    {
                        format(sAdminSpawnDraft[playerid][E_ASD_VEH_PLATE], VEHICLE_PLATE_LEN, "SA-ADMIN");
                    }
                    else
                    {
                        format(sAdminSpawnDraft[playerid][E_ASD_VEH_PLATE], VEHICLE_PLATE_LEN, "%s", plateStr);
                    }
                }
                case AIF_VEH_PERSISTENCE:
                {
                    new const orgId = strval(inputtext);
                    if (orgId > 0 && Organizations_IsValid(orgId))
                    {
                        sAdminSpawnDraft[playerid][E_ASD_VEH_ORG_ID] = orgId;
                    }
                }
            }

            AdminPanel_ShowSpawnInspector(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }
    }
    return 1;
}
// =============================================================================
//  10. HUD-ТАЙМЕР, КЛИКИ И ХУКИ
// =============================================================================

task AdminSpectateUpdate[1000]()
{
    foreach (new playerid : Player)
    {
        if (sAdminSpectating[playerid])
        {
            AdminPanel_UpdateSpectateHud(playerid);
        }
    }
}

hook OnPlayerClickPlayerTextDraw(playerid, PlayerText:playertextid)
{
    if (!sAdminSpectating[playerid])
    {
        return 1;
    }
    new const target = sAdminSpectateTarget[playerid];
    if (!AdminPanel_ValidTarget(playerid, target))
    {
        AdminPanel_StopSpectate(playerid, true);
        return 1;
    }

    if (playertextid == sAdminHudFreeze[playerid])
    {
        if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_FREEZE, "ADMIN_FREEZE")) return 1;
        sAdminFrozen[target] = !sAdminFrozen[target];
        TogglePlayerControllable(target, !sAdminFrozen[target]);
        AdminPanel_SendAudit(playerid, target, "ADMIN_FREEZE", 0, sAdminFrozen[target] ? 1 : 0, "Кнопка HUD: Заморозити");
        return 1;
    }
    if (playertextid == sAdminHudSlap[playerid])
    {
        if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SLAP, "ADMIN_SLAP")) return 1;
        new Float:hp;
        GetPlayerHealth(target, hp);
        SetPlayerHealth(target, (hp > 5.0) ? (hp - 5.0) : 1.0);
        SetPlayerVelocity(target, 0.0, 0.0, 6.0);
        AdminPanel_SendAudit(playerid, target, "ADMIN_SLAP", 0, 5, "Кнопка HUD: Ляпас");
        return 1;
    }
    if (playertextid == sAdminHudKick[playerid])
    {
        if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_KICK, "ADMIN_KICK")) return 1;
        AdminPanel_SendAudit(playerid, target, "ADMIN_KICK", 0, 0, "Кнопка HUD: Кік");
        AdminPanel_StopSpectate(playerid, false);
        defer Admin_DelayedKick(target, Config_GetPlayerSessionToken(target));
        SendClientMessage(playerid, COLOR_UI_SUCCESS, "Гравця кікнуто.");
        return 1;
    }
    if (playertextid == sAdminHudClose[playerid])
    {
        AdminPanel_StopSpectate(playerid, true);
        return 1;
    }
    return 1;
}

hook OnPlayerConnect(playerid)
{
    sAdminMenuCount[playerid] = 0;
    sAdminTarget[playerid] = INVALID_PLAYER_ID;
    sAdminTargetMode[playerid] = ATM_NONE;
    sAdminPendingAction[playerid] = 0;
    sAdminPendingTarget[playerid] = INVALID_PLAYER_ID;
    sAdminPendingRole[playerid] = 0;
    sAdminPendingOrg[playerid] = 0;
    sAdminPendingProperty[playerid] = 0;
    sAdminPendingSkill[playerid] = 0;
    sAdminConfirmAction[playerid] = AC_ACTION_NONE;
    sAdminSpectating[playerid] = false;
    sAdminSpectateTarget[playerid] = INVALID_PLAYER_ID;
    sAdminFrozen[playerid] = false;
    sAdminLastCommandTick[playerid] = 0;
    AdminPanel_ResetSpawnDraft(playerid);
    AdminPanel_CreateSpectateHud(playerid);
    return 1;
}

hook OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason
    if (sAdminSpectating[playerid])
    {
        AdminPanel_StopSpectate(playerid, false);
    }
    AdminPanel_DestroySpectateHud(playerid);
    sAdminTarget[playerid] = INVALID_PLAYER_ID;
    sAdminSpectateTarget[playerid] = INVALID_PLAYER_ID;
    sAdminFrozen[playerid] = false;
    AdminPanel_ResetSpawnDraft(playerid);
    foreach (new adminId : Player)
    {
        if (sAdminSpawnDraft[adminId][E_ASD_TARGET_ID] == playerid)
        {
            sAdminSpawnDraft[adminId][E_ASD_TARGET_ID] = adminId;
        }
    }
    return 1;
}

hook OnPlayerSpawn(playerid)
{
    sAdminFrozen[playerid] = false;
    TogglePlayerControllable(playerid, true);
    if (sAdminSpectating[playerid])
    {
        AdminPanel_StopSpectate(playerid, false);
    }
    return 1;
}

// =============================================================================
//  11. КОМАНДЫ АДМИНИСТРАЦИИ (Pawn.CMD)
// =============================================================================

stock bool:AdminPanel_TryOpenSkillsEditor(playerid, const params[])
{
    if (!Admin_HasPermission(playerid, ADMIN_PERM_CHAR_SET_SKILLS))
    {
        return false;
    }
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok)))
    {
        return false;
    }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target))
    {
        return false;
    }
    sAdminTarget[playerid] = target;
    AdminPanel_ShowSkills(playerid);
    return true;
}

CMD:apanel(playerid, params[])
{
    #pragma unused params
    if (!Internal_CommandCooldown(playerid)) return 1;
    AdminPanel_ShowMain(playerid);
    return 1;
}

CMD:ahelp(playerid, params[])
{
    #pragma unused params
    if (!Internal_CommandCooldown(playerid)) return 1;
    AdminPanel_ShowHelp(playerid);
    return 1;
}
alias:ahelp("ah");

CMD:goto(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_TELEPORT, "ADMIN_GOTO")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /goto [id]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;

    new Float:x, Float:y, Float:z;
    GetPlayerPos(target, x, y, z);
    SetPlayerInterior(playerid, GetPlayerInterior(target));
    SetPlayerVirtualWorld(playerid, GetPlayerVirtualWorld(target));
    Utils_SetPlayerPos(playerid, x + 1.0, y + 1.0, z);
    SetCameraBehindPlayer(playerid);
    AC_MarkServerTeleport(playerid, 3000);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Телепорт до гравця виконано.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_GOTO", 0, 0, "Телепорт до гравця");
    return 1;
}

alias:goto("tp");

CMD:gethere(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_GET_HERE, "ADMIN_GETHERE")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /gethere [id]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;

    new Float:x, Float:y, Float:z;
    GetPlayerPos(playerid, x, y, z);
    SetPlayerInterior(target, GetPlayerInterior(playerid));
    SetPlayerVirtualWorld(target, GetPlayerVirtualWorld(playerid));
    Utils_SetPlayerPos(target, x + 1.0, y + 1.0, z);
    AC_MarkServerTeleport(target, 3000);
    SendClientMessage(target, COLOR_UI_INFO, "Адміністратор телепортував вас до себе.");
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Гравця телепортовано до вас.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_GETHERE", 0, 0, "Телепорт гравця до адміністратора");
    return 1;
}

CMD:sp(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SPECTATE, "ADMIN_SPECTATE")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /sp [id]"); return 1; }
    AdminPanel_StartSpectate(playerid, strval(tok));
    return 1;
}

alias:sp("re", "recon");

CMD:freeze(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_FREEZE, "ADMIN_FREEZE")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /freeze [id]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    sAdminFrozen[target] = true;
    TogglePlayerControllable(target, false);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Гравця заморожено.");
    SendClientMessage(target, COLOR_UI_WARNING, "Адміністратор заморозив вас.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_FREEZE", 0, 1, "Заморожування гравця");
    return 1;
}

CMD:unfreeze(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_FREEZE, "ADMIN_FREEZE")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /unfreeze [id]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    sAdminFrozen[target] = false;
    TogglePlayerControllable(target, true);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Гравця розморожено.");
    SendClientMessage(target, COLOR_UI_INFO, "Адміністратор розморозив вас.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_UNFREEZE", 0, 0, "Розморожування гравця");
    return 1;
}

CMD:slap(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SLAP, "ADMIN_SLAP")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /slap [id]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    new Float:hp;
    GetPlayerHealth(target, hp);
    SetPlayerHealth(target, (hp > 5.0) ? (hp - 5.0) : 1.0);
    SetPlayerVelocity(target, 0.0, 0.0, 6.0);
    SendClientMessage(target, COLOR_UI_WARNING, "Адміністратор дав вам ляпаса.");
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Ляпас виконано.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_SLAP", 0, 5, "Ляпас гравцю");
    return 1;
}

CMD:setstat(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SET_STATS, "ADMIN_SET_STATS")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[32];
    new target, Float:value;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /setstat [id] [hp|armour|hunger|thirst|stamina|stress] [значення]"); return 1; }
    target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    new stat[24];
    if (!Internal_NextToken(params, pos, stat, sizeof(stat))) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    value = floatstr(tok);

    if (!strcmp(stat, "hp", true)) Character_SetHP(target, value);
    else if (!strcmp(stat, "armour", true)) Character_SetArmour(target, value);
    else if (!strcmp(stat, "hunger", true)) Character_SetHunger(target, value);
    else if (!strcmp(stat, "thirst", true)) Character_SetThirst(target, value);
    else if (!strcmp(stat, "stamina", true)) Character_SetStamina(target, value);
    else if (!strcmp(stat, "stress", true)) Character_SetStress(target, value);
    else { SendClientMessage(playerid, COLOR_UI_ERROR, "Невідомий параметр. Доступні: hp, armour, hunger, thirst, stamina, stress."); return 1; }

    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Показник гравця оновлено.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_STATS", 0, floatround(value), stat);
    return 1;
}

CMD:setskin(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SET_SKIN, "ADMIN_SET_SKIN")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /setskin [id] [скін]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const skin = strval(tok);
    if (skin < 1 || skin > 311 || skin == 74) { SendClientMessage(playerid, COLOR_UI_ERROR, "Некоректний ID скіна."); return 1; }
    Character_AdminSetSkin(target, skin);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Скін гравця змінено.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_SKIN", 0, skin, "Змінити скін");
    return 1;
}

CMD:kick(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_KICK, "ADMIN_KICK")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24], reason[128];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /kick [id] [причина]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    Internal_GetRest(params, pos, reason, sizeof(reason));
    if (reason[0] == EOS) format(reason, sizeof(reason), "Порушення правил сервера");
    new msg[192];
    format(msg, sizeof(msg), "Вас кікнув адміністратор. Причина: %s", reason);
    SendClientMessage(target, COLOR_UI_ERROR, msg);
    AdminPanel_SendAudit(playerid, target, "ADMIN_KICK", 0, 0, reason);
    defer Admin_DelayedKick(target, Config_GetPlayerSessionToken(target));
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Гравця кікнуто.");
    return 1;
}

CMD:quietkick(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_KICK, "ADMIN_QUIETKICK")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /quietkick [id]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    AdminPanel_SendAudit(playerid, target, "ADMIN_QUIETKICK", 0, 0, "Тихий кік");
    defer Admin_DelayedKick(target, Config_GetPlayerSessionToken(target));
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Гравця кікнуто без сповіщення.");
    return 1;
}

CMD:ban(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_BAN, "ADMIN_BAN")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[32], reason[128];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /ban [id] [хв] [причина] (0 = назавжди)"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const minutes = strval(tok);
    Internal_GetRest(params, pos, reason, sizeof(reason));
    if (reason[0] == EOS) format(reason, sizeof(reason), "Порушення правил сервера");
    Admin_BanAccount(playerid, Account_GetId(target), minutes, reason);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, (minutes > 0) ? "Тимчасовий бан видано." : "Перманентний бан видано.");
    return 1;
}

CMD:banoff(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_BAN, "ADMIN_BAN_OFFLINE")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, field[16], value[64], tok[32], reason[128];
    if (!Internal_NextToken(params, pos, field, sizeof(field))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /banoff nick|ip|hwid [значення] [хв] [причина]"); return 1; }
    if (!Internal_NextToken(params, pos, value, sizeof(value))) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const minutes = strval(tok);
    Internal_GetRest(params, pos, reason, sizeof(reason));
    if (reason[0] == EOS) format(reason, sizeof(reason), "Порушення правил сервера");
    if (!Admin_BanOffline(playerid, field, value, minutes, reason)) { SendClientMessage(playerid, COLOR_UI_ERROR, "Некоректне поле. Доступні: nick, ip, hwid."); return 1; }
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Офлайн-бан застосовано.");
    return 1;
}

CMD:unban(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_UNBAN, "ADMIN_UNBAN")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[64];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /unban [account_id|нік]"); return 1; }
    new const accountId = strval(tok);
    if (accountId > 0) Admin_UnbanAccount(playerid, accountId);
    else if (!Admin_UnbanByUsername(playerid, tok)) { SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося розбанити акаунт."); return 1; }
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Акаунт розбанено.");
    return 1;
}

CMD:mute(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_MUTE, "ADMIN_MUTE")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[32], reason[128];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /mute [id] [хв] [причина]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const minutes = strval(tok);
    Internal_GetRest(params, pos, reason, sizeof(reason));
    if (reason[0] == EOS) format(reason, sizeof(reason), "Порушення правил чату");
    Admin_Punish(playerid, target, PUNISHMENT_MUTE, reason, minutes * 60);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Мут видано.");
    return 1;
}

CMD:warn(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_WARN, "ADMIN_WARN")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24], reason[128];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /warn [id] [причина]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    Internal_GetRest(params, pos, reason, sizeof(reason));
    if (reason[0] == EOS) format(reason, sizeof(reason), "Порушення правил сервера");
    Admin_Punish(playerid, target, PUNISHMENT_WARN, reason, 0);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Попередження видано.");
    return 1;
}

CMD:jail(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_JAIL, "ADMIN_JAIL")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[32], reason[128];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /jail [id] [хв] [причина]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const minutes = strval(tok);
    Internal_GetRest(params, pos, reason, sizeof(reason));
    if (reason[0] == EOS) format(reason, sizeof(reason), "Порушення правил сервера");
    Admin_Punish(playerid, target, PUNISHMENT_DEMORGAN, reason, minutes * 60);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Гравця відправлено до адмін-в'язниці.");
    return 1;
}

CMD:setwanted(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SET_WANTED, "ADMIN_WANTED")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /setwanted [id] [0-100]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const level = strval(tok);
    if (level < 0 || level > 100) { SendClientMessage(playerid, COLOR_UI_ERROR, "Діапазон: 0-100."); return 1; }
    Justice_SetWantedLevel(target, level, "Адміністративна зміна рівня розшуку", Character_GetId(playerid));
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Рівень розшуку оновлено.");
    return 1;
}

CMD:setlevel(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_CHAR_SET_LEVEL, "ADMIN_LEVEL")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /setlevel [id] [рівень]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const level = strval(tok);
    Character_SetLevel(target, level);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Рівень персонажа оновлено.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_LEVEL", 0, level, "Зміна рівня");
    return 1;
}

CMD:setexp(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_CHAR_SET_EXP, "ADMIN_EXP")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /setexp [id] [секунди]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const exp = strval(tok);
    Character_SetExpSeconds(target, exp);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Досвід персонажа оновлено.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_EXP", 0, exp, "Зміна досвіду");
    return 1;
}

CMD:setlicenses(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_CHAR_SET_LICENSES, "ADMIN_LICENSES")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /setlicenses [id]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    new const bool:banned = Character_IsWeaponLicenseBanned(target);
    Character_SetWeaponLicenseBanned(target, !banned);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, banned ? "Ліцензію поновлено." : "Ліцензію вилучено.");
    SendClientMessage(target, COLOR_UI_INFO, banned ? "Вашу ліцензію на зброю поновлено." : "Адміністратор вилучив вашу ліцензію на зброю.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_LICENSE", 0, banned ? 1 : 0, "Зміна ліцензії на зброю");
    return 1;
}

CMD:setcash(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_ECON_GIVE_CASH, "ADMIN_CASH")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /setcash [id] [сума]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const amount = strval(tok);
    new bool:ok;
    if (amount >= 0) ok = Character_AddPhysicalCashUsd(target, amount);
    else ok = Character_RemovePhysicalCashUsd(target, -amount);
    if (!ok) { SendClientMessage(playerid, COLOR_UI_ERROR, "Операцію не виконано."); return 1; }
    SendClientMessage(playerid, COLOR_UI_SUCCESS, (amount >= 0) ? "Готівку видано." : "Готівку вилучено.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_CASH", 0, amount, "Зміна готівки");
    return 1;
}

CMD:setbank(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_ECON_SET_BANK, "ADMIN_BANK")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /setbank [id] [сума]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Character_HasBankAccount(target)) { SendClientMessage(playerid, COLOR_UI_ERROR, "У гравця немає банківського рахунку."); return 1; }
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const amount = strval(tok);
    if (amount < 0) { SendClientMessage(playerid, COLOR_UI_ERROR, "Сума не може бути від'ємною."); return 1; }
    Character_SetBankBalanceUsd(target, amount);
    if (DB_IsConnected())
    {
        new payload[128];
        format(payload, sizeof(payload),
            "{\"owner_char_id\":%d,\"balance_usd\":%d}",
            Character_GetId(target),
            amount);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/banking/accounts/save", payload);
    }
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Банківський баланс оновлено.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_BANK", 0, amount, "Зміна банківського балансу");
    return 1;
}

CMD:setdebt(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_ECON_ISSUE_DEBT, "ADMIN_DEBT")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /setdebt [id] [сума]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const amount = strval(tok);
    if (amount < 0) { SendClientMessage(playerid, COLOR_UI_ERROR, "Сума не може бути від'ємною."); return 1; }
    Character_SetBankDebtUsd(target, amount);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Банківський борг оновлено.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_DEBT", 0, amount, "Зміна банківського боргу");
    return 1;
}

CMD:setleader(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_ORG_SET_LEADER, "ADMIN_ORG_LEADER")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /setleader [id] [org_id]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const orgId = strval(tok);
    if (!Organizations_IsValid(orgId)) { SendClientMessage(playerid, COLOR_UI_ERROR, "Організацію не знайдено."); return 1; }

    new bestRank = 0, bestOrder = -1;
    for (new r = 0; r < Organizations_GetRankCount(orgId); r++)
    {
        if (Organizations_GetRankOrder(orgId, r) > bestOrder)
        {
            bestOrder = Organizations_GetRankOrder(orgId, r);
            bestRank = r;
        }
    }
    new const rankDb = Organizations_GetRankDbId(orgId, bestRank);
    if (!Organizations_GrantMembership(target, orgId, rankDb)) { SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося призначити лідера."); return 1; }
    new orgName[ORG_NAME_LEN], rankTitle[ORG_RANK_TITLE_LEN], msg[256];
    Organizations_GetName(orgId, orgName, sizeof(orgName));
    Organizations_GetRankTitle(orgId, bestRank, rankTitle, sizeof(rankTitle));
    format(msg, sizeof(msg), "Гравця призначено лідером: %s (%s).", orgName, rankTitle);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    SendClientMessage(target, COLOR_UI_INFO, "Адміністратор призначив вас лідером організації.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_ORG_LEADER", 0, orgId, msg);
    return 1;
}

CMD:setfrac(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_ORG_SET_MEMBER, "ADMIN_ORG_MEMBER")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /setfrac [id] [org_id] [ранг]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const orgId = strval(tok);
    if (!Organizations_IsValid(orgId)) { SendClientMessage(playerid, COLOR_UI_ERROR, "Організацію не знайдено."); return 1; }
    new rankIndex = 0;
    if (Internal_NextToken(params, pos, tok, sizeof(tok))) rankIndex = strval(tok);
    if (rankIndex < 0 || rankIndex >= Organizations_GetRankCount(orgId)) { SendClientMessage(playerid, COLOR_UI_ERROR, "Некоректний індекс рангу."); return 1; }
    new const rankDb = Organizations_GetRankDbId(orgId, rankIndex);
    if (!Organizations_GrantMembership(target, orgId, rankDb)) { SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося призначити гравця."); return 1; }
    new orgName[ORG_NAME_LEN], rankTitle[ORG_RANK_TITLE_LEN], msg[256];
    Organizations_GetName(orgId, orgName, sizeof(orgName));
    Organizations_GetRankTitle(orgId, rankIndex, rankTitle, sizeof(rankTitle));
    format(msg, sizeof(msg), "Гравця призначено: %s - %s.", orgName, rankTitle);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    SendClientMessage(target, COLOR_UI_INFO, "Адміністратор призначив вас на посаду в організації.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_ORG_SET", 0, orgId, msg);
    return 1;
}

CMD:setinv(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_INV_VIEW, "ADMIN_INV_VIEW")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /setinv [id]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    Dialogs_OpenSearchTarget(playerid, target, true, true);
    AdminPanel_SendAudit(playerid, target, "ADMIN_INV_VIEW", 0, 0, "Відкриття інвентарю гравця");
    return 1;
}

CMD:giveitem(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_INV_GIVE_ITEM, "ADMIN_INV_GIVE")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[48];
    new target, itemId, amount, ammo, meta1, meta2;
    new Float:durability;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok)))
    {
        AdminPanel_ShowSpawnCategories(playerid, ADMIN_SPAWN_KIND_ITEM, playerid);
        return 1;
    }
    target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok)))
    {
        AdminPanel_ShowSpawnCategories(playerid, ADMIN_SPAWN_KIND_ITEM, target);
        return 1;
    }
    itemId = strval(tok);
    amount = 1;
    durability = 100.0;
    ammo = 0;
    meta1 = 0;
    meta2 = 0;
    if (Internal_NextToken(params, pos, tok, sizeof(tok))) amount = strval(tok);
    if (Internal_NextToken(params, pos, tok, sizeof(tok))) durability = floatstr(tok);
    if (Internal_NextToken(params, pos, tok, sizeof(tok))) ammo = strval(tok);
    if (Internal_NextToken(params, pos, tok, sizeof(tok))) meta1 = strval(tok);
    if (Internal_NextToken(params, pos, tok, sizeof(tok))) meta2 = strval(tok);

    if (!Item_IsValid(itemId) || amount <= 0) { SendClientMessage(playerid, COLOR_UI_ERROR, "Некоректний item_def_id або кількість."); return 1; }
    if (durability <= 0.0 || durability > 100.0) durability = 100.0;

    new outSlot = INVALID_STORAGE_ITEM_SLOT;
    new const E_STORAGE_RESULT:result = Storage_GiveItem(
        Character_GetLayer1Slot(target), itemId, amount, ammo, durability, meta1, meta2, "", outSlot, playerid);
    if (result != STORAGE_RES_OK) { SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося видати предмет."); return 1; }

    Character_SyncLayer1Weapons(target);
    new itemName[64], details[192];
    Item_GetName(itemId, itemName, sizeof(itemName));
    format(details, sizeof(details), "Видано предмет %s (ID %d) x%d", itemName, itemId, amount);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, details);
    AdminPanel_SendAudit(playerid, target, "ADMIN_GIVE_ITEM", itemId, amount, details);
    return 1;
}

CMD:clearinv(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_INV_CLEAR, "ADMIN_INV_CLEAR")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /clearinv [id]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    Internal_ClearInventory(target);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Інвентар гравця очищено.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_INV_CLEAR", 0, 0, "Повне очищення інвентарю");
    return 1;
}

CMD:veh(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_VEH_SPAWN, "ADMIN_VEH_SPAWN")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok)))
    {
        AdminPanel_ShowSpawnCategories(playerid, ADMIN_SPAWN_KIND_VEHICLE, playerid);
        return 1;
    }
    new const model = strval(tok);
    if (model < 400 || model > 611) { SendClientMessage(playerid, COLOR_UI_ERROR, "ID моделі має бути в діапазоні 400-611."); return 1; }
    new target = playerid;
    if (Internal_NextToken(params, pos, tok, sizeof(tok)))
    {
        target = strval(tok);
        if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    }
    new slot = Vehicle_CreateForPlayer(target, model, 0, false);
    if (slot < 0) { SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося заспавнити транспорт."); return 1; }
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Транспорт заспавнено, ключі видано.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_VEH_SPAWN", 0, model, "Спавн транспорту");
    return 1;
}

CMD:vehkeys(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_VEH_KEYS, "ADMIN_VEH_KEYS")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    new target = playerid;
    if (Internal_NextToken(params, pos, tok, sizeof(tok)))
    {
        target = strval(tok);
        if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    }
    new slot = Vehicle_AdminGetNearestSlot(target, 12.0);
    if (slot < 0) { SendClientMessage(playerid, COLOR_UI_ERROR, "Поруч із гравцем немає транспорту."); return 1; }
    if (!Vehicle_AdminIssueKey(target, slot)) { SendClientMessage(playerid, COLOR_UI_ERROR, "Інвентар гравця переповнений."); return 1; }
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Ключі від транспорту видано.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_VEH_KEYS", 0, Vehicle_GetDbId(slot), "Видача ключів");
    return 1;
}

CMD:vfuel(playerid, params[])
{
    #pragma unused params
    if (!Internal_CommandCooldown(playerid)) return 1;
    AdminPanel_ApplyVehicleNearest(playerid, AV_REFUEL);
    return 1;
}

CMD:vfix(playerid, params[])
{
    #pragma unused params
    if (!Internal_CommandCooldown(playerid)) return 1;
    AdminPanel_ApplyVehicleNearest(playerid, AV_REPAIR);
    return 1;
}

CMD:vflip(playerid, params[])
{
    #pragma unused params
    if (!Internal_CommandCooldown(playerid)) return 1;
    AdminPanel_ApplyVehicleNearest(playerid, AV_FLIP);
    return 1;
}

CMD:vehdespawn(playerid, params[])
{
    #pragma unused params
    if (!Internal_CommandCooldown(playerid)) return 1;
    AdminPanel_ApplyVehicleNearest(playerid, AV_DESPAWN);
    return 1;
}

CMD:vehrespawn(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_VEH_DELETE, "ADMIN_VEH_RESPAWN")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    new slot = -1;
    if (Internal_NextToken(params, pos, tok, sizeof(tok)))
    {
        new const dbId = strval(tok);
        if (dbId > 0) slot = Vehicle_FindSlotByDbId(dbId);
    }
    if (slot < 0) slot = Vehicle_AdminGetNearestSlot(playerid, 12.0);
    if (slot < 0) { SendClientMessage(playerid, COLOR_UI_ERROR, "Транспорт не знайдено. Вкажіть /vehrespawn [db_id]."); return 1; }
    Vehicle_AdminRespawn(slot);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Транспорт повернуто на точку спавну.");
    AdminPanel_SendAudit(playerid, playerid, "ADMIN_VEH_RESPAWN", 0, Vehicle_GetDbId(slot), "Респавн транспорту");
    return 1;
}

CMD:vehtp(playerid, params[])
{
    #pragma unused params
    if (!Internal_CommandCooldown(playerid)) return 1;
    AdminPanel_ApplyVehicleNearest(playerid, AV_TELEPORT);
    return 1;
}

CMD:weather(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_WORLD_WEATHER, "ADMIN_WEATHER")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[16];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /weather [0-20]"); return 1; }
    new const weather = strval(tok);
    if (weather < 0 || weather > 20) { SendClientMessage(playerid, COLOR_UI_ERROR, "ID погоди: 0-20."); return 1; }
    SetWeather(weather);
    new msg[128];
    format(msg, sizeof(msg), "Адміністратор змінив погоду: %d.", weather);
    SendClientMessageToAll(COLOR_UI_INFO, msg);
    AdminPanel_SendAudit(playerid, playerid, "ADMIN_WEATHER", 0, weather, msg);
    return 1;
}

CMD:time(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_WORLD_TIME, "ADMIN_TIME")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[16];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /time [0-23]"); return 1; }
    new const hour = strval(tok);
    if (hour < 0 || hour > 23) { SendClientMessage(playerid, COLOR_UI_ERROR, "Година: 0-23."); return 1; }
    SetWorldTime(hour);
    new msg[128];
    format(msg, sizeof(msg), "Адміністратор змінив час доби: %02d:00.", hour);
    SendClientMessageToAll(COLOR_UI_INFO, msg);
    AdminPanel_SendAudit(playerid, playerid, "ADMIN_TIME", 0, hour, msg);
    return 1;
}

CMD:ao(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_WORLD_ANNOUNCE, "ADMIN_ANNOUNCE")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    if (params[0] == EOS) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /ao [текст]"); return 1; }
    new msg[256];
    format(msg, sizeof(msg), "[Оголошення адміністрації] %s", params);
    SendClientMessageToAll(COLOR_SERVER_GOLD, msg);
    AdminPanel_SendAudit(playerid, playerid, "ADMIN_ANNOUNCE", 0, 0, params);
    return 1;
}

CMD:atp(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_WORLD_TELEPORT, "ADMIN_WORLD_TP")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new Float:x, Float:y, Float:z;
    if (!Utils_ParseCoords(params, x, y, z)) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /atp [x] [y] [z]"); return 1; }
    Utils_SetPlayerPos(playerid, x, y, z);
    AC_MarkServerTeleport(playerid, 3000);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Телепорт за координатами виконано.");
    AdminPanel_SendAudit(playerid, playerid, "ADMIN_WORLD_TP", 0, 0, params);
    return 1;
}

CMD:alog(playerid, params[])
{
    #pragma unused params
    if (!Internal_CommandCooldown(playerid)) return 1;
    AdminPanel_ShowAudit(playerid);
    return 1;
}

CMD:asave(playerid, params[])
{
    #pragma unused params
    if (!AdminPanel_Require(playerid, ADMIN_PERM_SERVER_SAVE, "ADMIN_SERVER_SAVE")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    DB_FlushAllDirtySync();
    Audit_FlushBufferSync();
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Аварійне збереження бази даних виконано.");
    AdminPanel_SendAudit(playerid, playerid, "ADMIN_SERVER_SAVE", 0, 0, "Аварійне збереження бази даних");
    return 1;
}

CMD:propgive(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PROP_GIVE, "ADMIN_PROP_GIVE")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /propgive [id] [property_id]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const propertyDbId = strval(tok);
    if (!Properties_IsValid(propertyDbId)) { SendClientMessage(playerid, COLOR_UI_ERROR, "Нерухомість не знайдено."); return 1; }
    if (!Properties_AdminAssign(propertyDbId, Character_GetId(target))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося видати нерухомість."); return 1; }
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Нерухомість видано гравцю.");
    SendClientMessage(target, COLOR_UI_INFO, "Адміністратор видав вам нерухомість.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_PROP_GIVE", 0, propertyDbId, "Видача нерухомості");
    return 1;
}

CMD:propclear(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PROP_REMOVE, "ADMIN_PROP_REMOVE")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /propclear [property_id]"); return 1; }
    new const propertyDbId = strval(tok);
    if (!Properties_IsValid(propertyDbId)) { SendClientMessage(playerid, COLOR_UI_ERROR, "Нерухомість не знайдено."); return 1; }
    if (!Properties_AdminClear(propertyDbId)) { SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося вилучити нерухомість."); return 1; }
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Нерухомість конфісковано у державну власність.");
    AdminPanel_SendAudit(playerid, playerid, "ADMIN_PROP_REMOVE", 0, propertyDbId, "Вилучення нерухомості");
    return 1;
}

CMD:bizgive(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PROP_GIVE, "ADMIN_BIZ_GIVE")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /bizgive [id] [enterprise_id]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const enterpriseDbId = strval(tok);
    if (!Enterprise_AdminAssignByDbId(enterpriseDbId, Character_GetId(target))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Підприємство не знайдено."); return 1; }
    new bizName[64], details[160];
    Enterprise_GetNameByDbId(enterpriseDbId, bizName, sizeof(bizName));
    format(details, sizeof(details), "Видача підприємства \"%s\" (id %d)", bizName, enterpriseDbId);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Підприємство видано гравцю.");
    SendClientMessage(target, COLOR_UI_INFO, "Адміністратор видав вам підприємство.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_BIZ_GIVE", 0, enterpriseDbId, details);
    return 1;
}

CMD:bizclear(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PROP_REMOVE, "ADMIN_BIZ_CLEAR")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /bizclear [enterprise_id]"); return 1; }
    new const enterpriseDbId = strval(tok);
    if (!Enterprise_AdminClearByDbId(enterpriseDbId)) { SendClientMessage(playerid, COLOR_UI_ERROR, "Підприємство не знайдено."); return 1; }
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Підприємство повернуто до безхазяйного фонду.");
    AdminPanel_SendAudit(playerid, playerid, "ADMIN_BIZ_CLEAR", 0, enterpriseDbId, "Вилучення підприємства");
    return 1;
}

CMD:bizlist(playerid, params[])
{
    #pragma unused params
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PROP_GIVE, "ADMIN_BIZ_LIST")) return 1;
    new count = Enterprise_GetCount();
    new msg[144];
    format(msg, sizeof(msg), "Підприємства (всього %d):", count);
    SendClientMessage(playerid, COLOR_UI_INFO, msg);
    for (new i = 0; i < count && i < 20; i++)
    {
        new const dbId = Enterprise_GetDbIdByIndex(i);
        if (dbId <= 0) continue;
        new name[64];
        Enterprise_GetNameByDbId(dbId, name, sizeof(name));
        format(msg, sizeof(msg), "ID %d - %s", dbId, name);
        SendClientMessage(playerid, COLOR_UI_INFO, msg);
    }
    return 1;
}

CMD:setcitizen(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_CHAR_SET_STATUS, "ADMIN_SET_CITIZEN")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /setcitizen [id] [0=іммігрант|1=громадянин]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const value = strval(tok);
    if (value != 0 && value != 1) { SendClientMessage(playerid, COLOR_UI_ERROR, "Значення: 0 або 1."); return 1; }
    Character_SetCitizenship(target, (value == 1) ? CITIZENSHIP_CITIZEN : CITIZENSHIP_IMMIGRANT);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, value ? "Персонаж отримав громадянство США." : "Персонажа переведено у статус іммігранта.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_CITIZEN", 0, value, "Зміна громадянства");
    return 1;
}

CMD:setssn(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_CHAR_SET_STATUS, "ADMIN_SET_SSN")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24], ssn[16];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /setssn [id] [XXX-XX-XXXX]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, ssn, sizeof(ssn))) return 1;
    if (strlen(ssn) != 11) { SendClientMessage(playerid, COLOR_UI_ERROR, "SSN має бути у форматі XXX-XX-XXXX."); return 1; }
    Character_SetSSN(target, ssn);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "SSN персонажа оновлено.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_SSN", 0, 0, "Зміна SSN");
    return 1;
}

CMD:unmute(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_MUTE, "ADMIN_UNMUTE")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /unmute [id]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    Admin_Unmute(playerid, target);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Мут знято.");
    return 1;
}

CMD:setaddiction(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_SET_STATS, "ADMIN_SET_ADDICTION")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /setaddiction [id] [0-100]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const value = strval(tok);
    if (value < 0 || value > 100) { SendClientMessage(playerid, COLOR_UI_ERROR, "Діапазон: 0-100."); return 1; }
    Character_SetAddiction(target, float(value));
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Рівень залежності оновлено.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_ADDICTION", 0, value, "Зміна рівня залежності");
    return 1;
}

CMD:release(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_PLAYER_JAIL, "ADMIN_RELEASE")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /release [id]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Justice_ReleasePlayer(target)) { SendClientMessage(playerid, COLOR_UI_ERROR, "Гравець не перебуває під вартою."); return 1; }
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Гравця звільнено з-під варти.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_RELEASE", 0, 0, "Дострокове звільнення");
    return 1;
}

CMD:setck(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_CHAR_SET_STATUS, "ADMIN_SET_CK")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[24];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /setck [id] [0|1]"); return 1; }
    new const target = strval(tok);
    if (!AdminPanel_ValidTarget(playerid, target)) return 1;
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const value = strval(tok);
    if (value != 0 && value != 1) { SendClientMessage(playerid, COLOR_UI_ERROR, "Значення CK: 0 або 1."); return 1; }
    Character_SetCkDead(target, value == 1);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, value ? "Перманентну смерть (CK) застосовано." : "CK знято.");
    AdminPanel_SendAudit(playerid, target, "ADMIN_SET_CK", 0, value, "Зміна прапорця CK");
    return 1;
}

CMD:arole(playerid, params[])
{
    if (!AdminPanel_Require(playerid, ADMIN_PERM_MANAGE_ADMINS, "ADMIN_ROLE_ASSIGN")) return 1;
    if (!Internal_CommandCooldown(playerid)) return 1;
    new pos = 0, tok[32];
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) { SendClientMessage(playerid, COLOR_UI_ERROR, "Використання: /arole [account_id] [role_id] (0 = зняти роль)"); return 1; }
    new const accountId = strval(tok);
    if (!Internal_NextToken(params, pos, tok, sizeof(tok))) return 1;
    new const roleDb = strval(tok);
    if (accountId <= 0) { SendClientMessage(playerid, COLOR_UI_ERROR, "Некоректний account_id."); return 1; }
    if (Admin_AssignRole(playerid, accountId, roleDb)) SendClientMessage(playerid, COLOR_UI_SUCCESS, "Адмін-роль оновлено.");
    else SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося змінити роль: перевірте права та рівень ролі.");
    return 1;
}

