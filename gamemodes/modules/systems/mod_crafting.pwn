/*
 * =============================================================================
 *  SAN ANDREAS RP ó ƒÓ·˚˜‡ Ò˚¸ˇ, ÂÂÒÚ ÔÂ‰ÔËˇÚËÈ Ë ÒËÒÚÂÏ‡ Í‡ÙÚ‡
 *  ‘‡ÈÎ:      gamemodes/modules/systems/mod_crafting.pwn
 *  œÛÌÍÚ:     ROADMAP [6.1] ó ƒÓ·˚˜‡ Ò˚¸ˇ Ë ÒËÒÚÂÏ‡ Í‡ÙÚ‡ (systems/mod_crafting.pwn)
 *   Ó‰ËÓ‚Í‡: Windows-1251 (CP1251) ·ÂÁ BOM
 * =============================================================================
 */

#if defined _mod_crafting_included
    #endinput
#endif
#define _mod_crafting_included

#include <YSI_Coding\y_hooks>

// =============================================================================
//  1.  ŒÕ—“¿Õ“€, “¿…Ã≈–€ » »ƒ≈Õ“»‘» ¿“Œ–€ ƒ»¿ÀŒ√Œ¬
// =============================================================================

#define MAX_CRAFT_RECIPES                       (256)
#define MAX_CRAFT_RECIPE_INPUTS                 (6)
#define MAX_VISIBLE_CRAFT_RECIPES               (128)
#define CRAFT_DIALOG_BUFFER_LEN                 (16384)
#define ENTERPRISE_WORK_RADIUS                  (45.0)
#define ENTERPRISE_DELIVERY_RADIUS              (3.5)
#define ENTERPRISE_LABEL_DRAW_DISTANCE          (45.0)
#define ENTERPRISE_LABEL_STREAM_DISTANCE        (150.0)
#define CRAFT_COMMAND_COOLDOWN_MS               (450)
#define CRAFT_MINING_COOLDOWN_MS                (4000)
#define CRAFT_JOB_MAX_INPUTS                    (MAX_CRAFT_RECIPE_INPUTS)

#define DIALOG_CRAFT_RECIPES                    (1300)

#define INVALID_ENTERPRISE_ID                   (-1)
#define INVALID_CRAFT_RECIPE_SLOT               (-1)
#define INVALID_WORK_POINT_SLOT                 (-1)

#if !defined MAX_ENTERPRISE_WORK_POINTS
    #define MAX_ENTERPRISE_WORK_POINTS          (2048)
#endif

#define WORK_NODE_INTERACT_RADIUS               (4.0)
#define WORK_CARRY_ATTACH_INDEX                 (9)
#define WORK_CARRY_WARN_COOLDOWN_MS             (1500)
#define TOTAL_BUILTIN_WORK_POINTS               (9)

#define ENT_VISUAL_PRESET_ORE                   (1)
#define ENT_VISUAL_PRESET_TIMBER                (2)
#define ENT_VISUAL_PRESET_HAY                   (3)
#define ENT_VISUAL_PRESET_OIL                   (4)
#define ENT_VISUAL_PRESET_CRATE                 (5)

#define TOTAL_FALLBACK_RECIPES                  (93)
#define TOTAL_FALLBACK_RECIPE_INPUTS            (222)
#define TOTAL_BUILTIN_ENTERPRISES               (16)

// =============================================================================
//  2. “»œ€ œ–≈ƒœ–»ﬂ“»…, ¬≈–—“¿ Œ¬ » —“–” “”–€ ƒ¿ÕÕ€’
// =============================================================================

enum E_ENTERPRISE_TYPE
{
    ENTERPRISE_NONE = 0,
    ENTERPRISE_MINE_ORE,
    ENTERPRISE_OIL_RIG,
    ENTERPRISE_SAWMILL,
    ENTERPRISE_FARM,
    ENTERPRISE_REFINERY,
    ENTERPRISE_METALLURGY,
    ENTERPRISE_FACTORY,
    ENTERPRISE_RETAIL_SHOP,
    ENTERPRISE_GAS_STATION,
    ENTERPRISE_CHOP_SHOP,
    ENTERPRISE_WORKBENCH_CHEM
};

enum E_ENTERPRISE_OWNERSHIP
{
    ENTERPRISE_OWN_STATE = 0,
    ENTERPRISE_OWN_PRIVATE,
    ENTERPRISE_OWN_UNOWNED,
    ENTERPRISE_OWN_ORG_OWNED
};

enum E_ENTERPRISE_WORK_MODE
{
    ENT_WORK_NONE = 0,
    ENT_WORK_INVENTORY,
    ENT_WORK_CARRY_PROP
};

enum E_CRAFT_STATION
{
    CRAFT_STATION_NONE = 0,
    CRAFT_STATION_HAND,
    CRAFT_STATION_WORKBENCH_WEAPON,
    CRAFT_STATION_WORKBENCH_CHEM,
    CRAFT_STATION_FACTORY_REFINERY,
    CRAFT_STATION_FACTORY_METALLURGY,
    CRAFT_STATION_FACTORY_ASSEMBLY
};

enum E_ENTERPRISE_DATA
{
    bool:E_ENT_VALID,
    E_ENT_DB_ID,
    E_ENT_NAME[64],
    E_ENTERPRISE_TYPE:E_ENT_TYPE,
    E_ENTERPRISE_OWNERSHIP:E_ENT_OWNERSHIP,
    E_ENT_OWNER_CHAR_ID,
    E_ENT_OWNER_ORG_ID,
    E_ENT_WAREHOUSE_DB_ID,
    E_ENT_WAREHOUSE_SLOT,
    E_ENT_RESERVE_USD,
    E_ENT_WAGE_PER_KG_USD,
    Float:E_ENT_POS_X,
    Float:E_ENT_POS_Y,
    Float:E_ENT_POS_Z,
    E_ENT_AUCTION_PRICE_USD,
    E_ENTERPRISE_WORK_MODE:E_ENT_WORK_MODE,
    E_ENT_VISUAL_PRESET,
    bool:E_ENT_REQUIRE_TOOL,
    E_ENT_WORK_DURATION_SEC,
    E_ENT_YIELD_ITEM_DEF_ID,
    E_ENT_YIELD_MIN_G,
    E_ENT_YIELD_MAX_G,
    bool:E_ENT_IS_REGISTERED,
    E_ENT_PROPERTY_ID,
    E_ENT_MAX_WORK_NODES,
    E_ENT_INTERIOR,
    E_ENT_VW,
    E_ENT_PICKUP_MODEL
};

enum E_ENT_WORK_POINT
{
    bool:E_EWP_VALID,
    E_EWP_DB_ID,
    E_EWP_ENTERPRISE_DB_ID,
    E_EWP_NODE_INDEX,
    Float:E_EWP_POS_X,
    Float:E_EWP_POS_Y,
    Float:E_EWP_POS_Z,
    E_EWP_INTERIOR,
    E_EWP_VW,
    E_EWP_COOLDOWN_SEC,
    E_EWP_AVAILABLE_AT_UNIX,
    E_EWP_OBJECT_MODEL,
    E_EWP_OUTPUT_ITEM_ID,
    STREAMER_TAG_PICKUP:E_EWP_PICKUP,
    STREAMER_TAG_3D_TEXT_LABEL:E_EWP_LABEL
};

enum E_PLAYER_WORK_STATE
{
    bool:E_PWS_IS_HARVESTING,
    bool:E_PWS_IS_CARRYING,
    E_PWS_TOKEN,
    E_PWS_ENT_SLOT,
    E_PWS_ENT_DB_ID,
    E_PWS_WP_SLOT,
    E_PWS_ITEM_DEF_ID,
    E_PWS_YIELD_AMOUNT,
    E_PWS_VISUAL_PRESET,
    Float:E_PWS_START_X,
    Float:E_PWS_START_Y,
    Float:E_PWS_START_Z,
    E_PWS_BREAKDOWN[128]
};

enum E_CRAFT_RECIPE
{
    bool:E_RECIPE_VALID,
    E_RECIPE_DB_ID,
    E_RECIPE_OUTPUT_ITEM_ID,
    E_RECIPE_OUTPUT_AMOUNT,
    E_CRAFT_STATION:E_RECIPE_STATION,
    E_SKILL_TYPE:E_RECIPE_SKILL,
    E_RECIPE_MIN_SKILL_LEVEL,
    E_RECIPE_TIME_SEC,
    E_RECIPE_INPUT_COUNT,
    E_RECIPE_INPUT_ITEM_ID[MAX_CRAFT_RECIPE_INPUTS],
    E_RECIPE_INPUT_AMOUNT[MAX_CRAFT_RECIPE_INPUTS]
};

enum E_CRAFT_JOB
{
    bool:E_JOB_ACTIVE,
    E_JOB_TOKEN,
    E_JOB_RECIPE_SLOT,
    E_JOB_OUTPUT_AMOUNT,
    E_JOB_INPUT_COUNT,
    E_JOB_INPUT_ITEM_ID[CRAFT_JOB_MAX_INPUTS],
    E_JOB_INPUT_AMOUNT[CRAFT_JOB_MAX_INPUTS],
    Float:E_JOB_POS_X,
    Float:E_JOB_POS_Y,
    Float:E_JOB_POS_Z,
    E_JOB_INTERIOR,
    E_JOB_VW
};

enum E_FALLBACK_RECIPE
{
    E_FR_DB_ID,
    E_FR_OUTPUT_ITEM_ID,
    E_FR_OUTPUT_AMOUNT,
    E_CRAFT_STATION:E_FR_STATION,
    E_SKILL_TYPE:E_FR_SKILL,
    E_FR_MIN_SKILL,
    E_FR_TIME_SEC
};

// =============================================================================
//  3. »Õ ¿œ—”À»–Œ¬¿ÕÕ€≈ œ”À€ ƒ¿ÕÕ€’ (static stock)
// =============================================================================

static stock sEnterprises[MAX_ENTERPRISES][E_ENTERPRISE_DATA];
new Iterator:EnterpriseIter<MAX_ENTERPRISES>;
static stock STREAMER_TAG_3D_TEXT_LABEL:sEnterpriseLabel[MAX_ENTERPRISES];
static stock STREAMER_TAG_PICKUP:sEnterprisePickup[MAX_ENTERPRISES];
static stock sNextEnterpriseDbId = 17;
static stock bool:sEnterpriseExtendedSchema = false;
static stock bool:sEnterprisePhase15Schema = false;

static stock sEnterpriseWorkPoints[MAX_ENTERPRISE_WORK_POINTS][E_ENT_WORK_POINT];
new Iterator:WorkPointIter<MAX_ENTERPRISE_WORK_POINTS>;
static stock sNextWorkPointDbId = 1;
static stock bool:sWorkPointsTableExists = false;
static stock bool:sWorkPointsPhase15Schema = false;

static stock sPlayerWorkState[MAX_PLAYERS][E_PLAYER_WORK_STATE];
static stock sLastCarrySprintWarnTick[MAX_PLAYERS];

static stock sRecipes[MAX_CRAFT_RECIPES][E_CRAFT_RECIPE];
static stock Iterator:RecipeIter<MAX_CRAFT_RECIPES>;

static stock sCraftJob[MAX_PLAYERS][E_CRAFT_JOB];
static stock sCraftDialogRecipeMap[MAX_PLAYERS][MAX_VISIBLE_CRAFT_RECIPES];
static stock sCraftDialogRecipeCount[MAX_PLAYERS];
static stock sLastCraftCommandTick[MAX_PLAYERS];
static stock sLastMiningTick[MAX_PLAYERS];
static stock sCraftDialogBuffer[CRAFT_DIALOG_BUFFER_LEN];

// ›ÚËÎÓÌÌ˚Â Ú‡·ÎËˆ˚ ‰Îˇ ‡‚ÚÓÌÓÏÌÓ„Ó ÂÊËÏ‡ (ÍÓ„‰‡ MySQL ÌÂ‰ÓÒÚÛÔÂÌ)
static stock const sBuiltinEnterprises[TOTAL_BUILTIN_ENTERPRISES][E_ENTERPRISE_DATA] =
{
    { true, 1,  "Hunter Quarry Iron Mine",        ENTERPRISE_MINE_ORE,    ENTERPRISE_OWN_STATE,   0, 1,  22, INVALID_STORAGE_SLOT, 1500000, 14, 595.4,   872.6,   -42.5, 0,      ENT_WORK_CARRY_PROP, ENT_VISUAL_PRESET_ORE,    true,  5, 77, 10, 20, true, 0, 6, 0, 0, 1274 },
    { true, 2,  "Octane Springs Oil Field",       ENTERPRISE_OIL_RIG,     ENTERPRISE_OWN_STATE,   0, 1,  23, INVALID_STORAGE_SLOT, 1500000, 16, 261.2,   1411.8,  10.6,  0,      ENT_WORK_INVENTORY,  ENT_VISUAL_PRESET_OIL,    true,  6, 76, 10, 20, true, 0, 6, 0, 0, 1274 },
    { true, 3,  "Angel Pine Logging Complex",     ENTERPRISE_SAWMILL,     ENTERPRISE_OWN_STATE,   0, 1,  24, INVALID_STORAGE_SLOT, 1000000, 12, -533.8,  -179.4,  78.4,  0,      ENT_WORK_CARRY_PROP, ENT_VISUAL_PRESET_TIMBER, true,  5, 78, 10, 20, true, 0, 6, 0, 0, 1274 },
    { true, 4,  "Flint County Grain Farm",        ENTERPRISE_FARM,        ENTERPRISE_OWN_STATE,   0, 1,  25, INVALID_STORAGE_SLOT, 1000000, 10, -382.1,  -1426.3, 25.7,  0,      ENT_WORK_CARRY_PROP, ENT_VISUAL_PRESET_HAY,    false, 4, 80, 10, 20, true, 0, 6, 0, 0, 1274 },
    { true, 5,  "Green Palms Oil Refinery",       ENTERPRISE_REFINERY,    ENTERPRISE_OWN_STATE,   0, 1,  26, INVALID_STORAGE_SLOT, 2500000, 8,  248.4,   1396.2,  10.6,  0,      ENT_WORK_NONE,       ENT_VISUAL_PRESET_CRATE,  false, 5, 0,  10, 20, true, 0, 6, 0, 0, 1274 },
    { true, 6,  "Ocean Docks Steel Mill",         ENTERPRISE_METALLURGY,  ENTERPRISE_OWN_STATE,   0, 1,  27, INVALID_STORAGE_SLOT, 2500000, 10, 2180.5,  -2253.8, 13.5,  0,      ENT_WORK_NONE,       ENT_VISUAL_PRESET_CRATE,  false, 5, 0,  10, 20, true, 0, 6, 0, 0, 1274 },
    { true, 7,  "Easter Basin Assembly Plant",    ENTERPRISE_FACTORY,     ENTERPRISE_OWN_UNOWNED, 0, 0,  28, INVALID_STORAGE_SLOT, 1200000, 12, -1042.6, -664.2,  32.0,  850000, ENT_WORK_NONE,       ENT_VISUAL_PRESET_CRATE,  false, 5, 0,  10, 20, true, 0, 6, 0, 0, 1274 },
    { true, 8,  "Idlewood 24/7 Supermarket",      ENTERPRISE_RETAIL_SHOP, ENTERPRISE_OWN_UNOWNED, 0, 0,  29, INVALID_STORAGE_SLOT, 400000,  5,  1352.3,  -1759.2, 13.5,  250000, ENT_WORK_NONE,       ENT_VISUAL_PRESET_CRATE,  false, 5, 0,  10, 20, true, 0, 6, 0, 0, 1274 },
    { true, 9,  "Juniper Hill 24/7 Supermarket",  ENTERPRISE_RETAIL_SHOP, ENTERPRISE_OWN_UNOWNED, 0, 0,  30, INVALID_STORAGE_SLOT, 400000,  5,  -2442.6, 754.8,   35.2,  250000, ENT_WORK_NONE,       ENT_VISUAL_PRESET_CRATE,  false, 5, 0,  10, 20, true, 0, 6, 0, 0, 1274 },
    { true, 10, "Las Venturas Creek Trading House", ENTERPRISE_RETAIL_SHOP, ENTERPRISE_OWN_UNOWNED, 0, 0, 31, INVALID_STORAGE_SLOT, 400000,  5,  2194.2,  1991.0,  12.3,  275000, ENT_WORK_NONE,       ENT_VISUAL_PRESET_CRATE,  false, 5, 0,  10, 20, true, 0, 6, 0, 0, 1274 },
    { true, 11, "Idlewood Gas Station",           ENTERPRISE_GAS_STATION, ENTERPRISE_OWN_UNOWNED, 0, 0,  32, INVALID_STORAGE_SLOT, 600000,  5,  1940.1,  -1772.9, 13.4,  350000, ENT_WORK_NONE,       ENT_VISUAL_PRESET_OIL,    false, 5, 0,  10, 20, true, 0, 6, 0, 0, 1274 },
    { true, 12, "Easter Basin Gas Station",       ENTERPRISE_GAS_STATION, ENTERPRISE_OWN_UNOWNED, 0, 0,  33, INVALID_STORAGE_SLOT, 600000,  5,  -1676.3, 413.2,   7.2,   350000, ENT_WORK_NONE,       ENT_VISUAL_PRESET_OIL,    false, 5, 0,  10, 20, true, 0, 6, 0, 0, 1274 },
    { true, 13, "Emerald Isle Gas Station",       ENTERPRISE_GAS_STATION, ENTERPRISE_OWN_UNOWNED, 0, 0,  34, INVALID_STORAGE_SLOT, 600000,  5,  2115.2,  920.1,   10.8,  375000, ENT_WORK_NONE,       ENT_VISUAL_PRESET_OIL,    false, 5, 0,  10, 20, true, 0, 6, 0, 0, 1274 },
    { true, 14, "East Los Santos Chop Shop",      ENTERPRISE_CHOP_SHOP,   ENTERPRISE_OWN_PRIVATE, 0, 19, 35, INVALID_STORAGE_SLOT, 300000,  8,  2403.5,  -1406.2, 24.0,  0,      ENT_WORK_NONE,       ENT_VISUAL_PRESET_CRATE,  false, 5, 0,  10, 20, false, 0, 6, 0, 0, 1274 },
    { true, 15, "Doherty Underground Garage",     ENTERPRISE_CHOP_SHOP,   ENTERPRISE_OWN_PRIVATE, 0, 20, 36, INVALID_STORAGE_SLOT, 350000,  8,  -2051.8, 178.4,   28.8,  0,      ENT_WORK_NONE,       ENT_VISUAL_PRESET_CRATE,  false, 5, 0,  10, 20, false, 0, 6, 0, 0, 1274 },
    { true, 16, "Redsands West Chop Shop",        ENTERPRISE_CHOP_SHOP,   ENTERPRISE_OWN_PRIVATE, 0, 21, 37, INVALID_STORAGE_SLOT, 400000,  8,  1658.4,  2196.1,  10.8,  0,      ENT_WORK_NONE,       ENT_VISUAL_PRESET_CRATE,  false, 5, 0,  10, 20, false, 0, 6, 0, 0, 1274 }
};

static stock const sBuiltinWorkPoints[TOTAL_BUILTIN_WORK_POINTS][E_ENT_WORK_POINT] =
{
    { true, 1, 1, 1, 608.50,  868.20,  -42.96, 0, 0, 30, 0, 0, 0, STREAMER_TAG_PICKUP:INVALID_STREAMER_ID, STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID },
    { true, 2, 1, 2, 616.80,  879.40,  -42.96, 0, 0, 30, 0, 0, 0, STREAMER_TAG_PICKUP:INVALID_STREAMER_ID, STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID },
    { true, 3, 1, 3, 584.10,  859.30,  -42.50, 0, 0, 30, 0, 0, 0, STREAMER_TAG_PICKUP:INVALID_STREAMER_ID, STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID },
    { true, 4, 2, 1, 272.40,  1419.60, 10.58,  0, 0, 60, 0, 0, 0, STREAMER_TAG_PICKUP:INVALID_STREAMER_ID, STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID },
    { true, 5, 2, 2, 252.80,  1424.10, 10.58,  0, 0, 60, 0, 0, 0, STREAMER_TAG_PICKUP:INVALID_STREAMER_ID, STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID },
    { true, 6, 3, 1, -522.40, -187.10, 78.40,  0, 0, 30, 0, 0, 0, STREAMER_TAG_PICKUP:INVALID_STREAMER_ID, STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID },
    { true, 7, 3, 2, -544.90, -191.60, 78.40,  0, 0, 30, 0, 0, 0, STREAMER_TAG_PICKUP:INVALID_STREAMER_ID, STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID },
    { true, 8, 4, 1, -371.50, -1434.80, 25.72, 0, 0, 30, 0, 0, 0, STREAMER_TAG_PICKUP:INVALID_STREAMER_ID, STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID },
    { true, 9, 4, 2, -393.20, -1438.10, 25.72, 0, 0, 30, 0, 0, 0, STREAMER_TAG_PICKUP:INVALID_STREAMER_ID, STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID }
};

static stock const sFallbackRecipeMeta[TOTAL_FALLBACK_RECIPES][E_FALLBACK_RECIPE] =
{
    { 1, 82, 1, CRAFT_STATION_FACTORY_METALLURGY, SKILL_METALLURGY, 0, 10 },
    { 2, 83, 2, CRAFT_STATION_FACTORY_METALLURGY, SKILL_METALLURGY, 100, 8 },
    { 3, 84, 2, CRAFT_STATION_FACTORY_METALLURGY, SKILL_METALLURGY, 150, 8 },
    { 4, 85, 5, CRAFT_STATION_FACTORY_METALLURGY, SKILL_METALLURGY, 0, 6 },
    { 5, 86, 1, CRAFT_STATION_FACTORY_REFINERY, SKILL_CHEMISTRY, 50, 10 },
    { 6, 87, 2, CRAFT_STATION_WORKBENCH_CHEM, SKILL_CHEMISTRY, 200, 12 },
    { 7, 88, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_MINING_LOGGING, 0, 6 },
    { 8, 89, 2, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_SURVIVALISM, 0, 8 },
    { 9, 90, 5, CRAFT_STATION_FACTORY_REFINERY, SKILL_CHEMISTRY, 0, 15 },
    { 10, 82, 6, CRAFT_STATION_FACTORY_METALLURGY, SKILL_METALLURGY, 300, 45 },
    { 11, 1, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 50, 8 },
    { 12, 2, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_MECHANICS, 50, 10 },
    { 13, 3, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_MECHANICS, 100, 10 },
    { 14, 4, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 50, 8 },
    { 15, 5, 1, CRAFT_STATION_HAND, SKILL_SURVIVALISM, 0, 8 },
    { 16, 6, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_MECHANICS, 0, 10 },
    { 17, 7, 1, CRAFT_STATION_HAND, SKILL_SURVIVALISM, 0, 6 },
    { 18, 8, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 400, 20 },
    { 19, 9, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_MECHANICS, 350, 25 },
    { 20, 10, 1, CRAFT_STATION_HAND, SKILL_SURVIVALISM, 0, 6 },
    { 21, 13, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 150, 15 },
    { 22, 14, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 250, 18 },
    { 23, 15, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 350, 20 },
    { 24, 16, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 300, 22 },
    { 25, 17, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 200, 12 },
    { 26, 18, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 550, 28 },
    { 27, 19, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 300, 18 },
    { 28, 20, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 280, 18 },
    { 29, 21, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 450, 24 },
    { 30, 22, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 600, 30 },
    { 31, 23, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 650, 32 },
    { 32, 24, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 400, 22 },
    { 33, 25, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 750, 40 },
    { 34, 26, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_DEMOLITIONS, 400, 15 },
    { 35, 27, 1, CRAFT_STATION_WORKBENCH_CHEM, SKILL_CHEMISTRY, 250, 12 },
    { 36, 28, 1, CRAFT_STATION_HAND, SKILL_SURVIVALISM, 100, 8 },
    { 37, 29, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_DEMOLITIONS, 650, 25 },
    { 38, 30, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_DEMOLITIONS, 800, 45 },
    { 39, 31, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_DEMOLITIONS, 900, 60 },
    { 40, 32, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_MECHANICS, 700, 40 },
    { 41, 33, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_GUNSMITHING, 950, 90 },
    { 42, 34, 1, CRAFT_STATION_WORKBENCH_CHEM, SKILL_CHEMISTRY, 100, 8 },
    { 43, 35, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_MECHANICS, 150, 12 },
    { 44, 37, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_MECHANICS, 500, 20 },
    { 45, 39, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_SURVIVALISM, 300, 18 },
    { 46, 40, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 350, 20 },
    { 47, 41, 1, CRAFT_STATION_HAND, SKILL_SURVIVALISM, 100, 12 },
    { 48, 42, 1, CRAFT_STATION_HAND, SKILL_SURVIVALISM, 50, 10 },
    { 49, 43, 1, CRAFT_STATION_HAND, SKILL_SURVIVALISM, 0, 5 },
    { 50, 44, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_MECHANICS, 200, 12 },
    { 51, 45, 2, CRAFT_STATION_HAND, SKILL_LOCKPICKING, 100, 8 },
    { 52, 46, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_MECHANICS, 250, 15 },
    { 53, 47, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 300, 15 },
    { 54, 48, 1, CRAFT_STATION_FACTORY_REFINERY, SKILL_MECHANICS, 0, 10 },
    { 55, 49, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_MECHANICS, 200, 14 },
    { 56, 53, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_MECHANICS, 300, 15 },
    { 57, 54, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_MINING_LOGGING, 0, 10 },
    { 58, 55, 1, CRAFT_STATION_WORKBENCH_CHEM, SKILL_FORENSICS, 250, 18 },
    { 59, 56, 1, CRAFT_STATION_WORKBENCH_CHEM, SKILL_FIRST_AID, 150, 10 },
    { 60, 57, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_SURGERY, 400, 18 },
    { 61, 58, 2, CRAFT_STATION_HAND, SKILL_FIRST_AID, 0, 5 },
    { 62, 59, 1, CRAFT_STATION_HAND, SKILL_FIRST_AID, 50, 6 },
    { 63, 60, 2, CRAFT_STATION_WORKBENCH_CHEM, SKILL_CHEMISTRY, 350, 14 },
    { 64, 61, 2, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_SURVIVALISM, 0, 5 },
    { 65, 62, 2, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_SURVIVALISM, 100, 8 },
    { 66, 63, 2, CRAFT_STATION_HAND, SKILL_SURVIVALISM, 0, 5 },
    { 67, 64, 1, CRAFT_STATION_WORKBENCH_CHEM, SKILL_CHEMISTRY, 100, 10 },
    { 68, 66, 3, CRAFT_STATION_WORKBENCH_CHEM, SKILL_CHEMISTRY, 500, 25 },
    { 69, 67, 1, CRAFT_STATION_WORKBENCH_CHEM, SKILL_CHEMISTRY, 200, 15 },
    { 70, 92, 60, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 100, 10 },
    { 71, 93, 35, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 250, 12 },
    { 72, 94, 24, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 200, 12 },
    { 73, 95, 60, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 450, 15 },
    { 74, 96, 60, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 500, 16 },
    { 75, 97, 60, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 500, 16 },
    { 76, 98, 30, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 600, 18 },
    { 77, 99, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_DEMOLITIONS, 700, 25 },
    { 78, 100, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_DEMOLITIONS, 850, 35 },
    { 79, 101, 50, CRAFT_STATION_WORKBENCH_CHEM, SKILL_CHEMISTRY, 300, 15 },
    { 80, 102, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 580, 28 },
    { 81, 103, 2, CRAFT_STATION_WORKBENCH_CHEM, SKILL_CHEMISTRY, 100, 8 },
    { 82, 104, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 400, 18 },
    { 83, 105, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_GUNSMITHING, 500, 22 },
    { 84, 106, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 250, 14 },
    { 85, 107, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 200, 12 },
    { 86, 108, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 350, 15 },
    { 87, 109, 1, CRAFT_STATION_HAND, SKILL_SURVIVALISM, 150, 10 },
    { 88, 114, 1, CRAFT_STATION_FACTORY_METALLURGY, SKILL_METALLURGY, 400, 16 },
    { 89, 110, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 250, 16 },
    { 90, 111, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 450, 22 },
    { 91, 112, 1, CRAFT_STATION_FACTORY_ASSEMBLY, SKILL_GUNSMITHING, 700, 32 },
    { 92, 113, 1, CRAFT_STATION_WORKBENCH_WEAPON, SKILL_GUNSMITHING, 400, 18 },
    { 93, 75,  2, CRAFT_STATION_FACTORY_METALLURGY, SKILL_METALLURGY, 50, 10 }
};

static stock const sFallbackRecipeInputs[TOTAL_FALLBACK_RECIPE_INPUTS][3] =
{
    { 1, 77, 2 },
    { 1, 76, 1 },
    { 2, 77, 1 },
    { 3, 77, 1 },
    { 4, 77, 1 },
    { 5, 76, 2 },
    { 6, 81, 1 },
    { 6, 76, 1 },
    { 7, 78, 1 },
    { 8, 80, 1 },
    { 8, 79, 1 },
    { 9, 76, 6 },
    { 10, 77, 10 },
    { 10, 76, 2 },
    { 11, 82, 1 },
    { 12, 82, 1 },
    { 12, 86, 1 },
    { 13, 86, 1 },
    { 13, 82, 1 },
    { 14, 82, 1 },
    { 14, 86, 1 },
    { 15, 88, 2 },
    { 16, 82, 2 },
    { 16, 88, 1 },
    { 17, 88, 1 },
    { 18, 82, 2 },
    { 18, 89, 1 },
    { 19, 82, 3 },
    { 19, 86, 2 },
    { 19, 84, 2 },
    { 20, 88, 1 },
    { 20, 85, 1 },
    { 21, 82, 1 },
    { 21, 83, 1 },
    { 21, 84, 1 },
    { 21, 87, 1 },
    { 22, 13, 1 },
    { 22, 82, 1 },
    { 22, 86, 1 },
    { 23, 82, 2 },
    { 23, 83, 2 },
    { 23, 87, 2 },
    { 24, 82, 3 },
    { 24, 88, 1 },
    { 24, 83, 1 },
    { 24, 87, 2 },
    { 25, 16, 1 },
    { 25, 85, 1 },
    { 26, 82, 4 },
    { 26, 86, 1 },
    { 26, 83, 2 },
    { 26, 87, 3 },
    { 27, 82, 2 },
    { 27, 83, 2 },
    { 27, 84, 1 },
    { 27, 87, 2 },
    { 28, 82, 2 },
    { 28, 83, 1 },
    { 28, 86, 1 },
    { 28, 87, 2 },
    { 29, 82, 3 },
    { 29, 86, 1 },
    { 29, 84, 2 },
    { 29, 87, 2 },
    { 30, 82, 4 },
    { 30, 88, 1 },
    { 30, 83, 2 },
    { 30, 87, 3 },
    { 31, 82, 3 },
    { 31, 86, 2 },
    { 31, 83, 2 },
    { 31, 84, 2 },
    { 31, 87, 3 },
    { 32, 82, 3 },
    { 32, 88, 2 },
    { 32, 83, 1 },
    { 32, 87, 2 },
    { 33, 82, 6 },
    { 33, 83, 2 },
    { 33, 84, 2 },
    { 33, 87, 3 },
    { 34, 82, 1 },
    { 34, 87, 2 },
    { 34, 83, 1 },
    { 35, 82, 1 },
    { 35, 81, 1 },
    { 36, 64, 1 },
    { 36, 90, 1 },
    { 36, 89, 1 },
    { 37, 86, 2 },
    { 37, 87, 4 },
    { 37, 81, 2 },
    { 38, 82, 6 },
    { 38, 87, 5 },
    { 38, 83, 2 },
    { 39, 82, 8 },
    { 39, 87, 6 },
    { 39, 86, 3 },
    { 40, 82, 6 },
    { 40, 90, 5 },
    { 40, 84, 2 },
    { 41, 82, 15 },
    { 41, 84, 8 },
    { 41, 83, 6 },
    { 41, 87, 8 },
    { 42, 82, 1 },
    { 42, 81, 1 },
    { 43, 82, 3 },
    { 43, 81, 2 },
    { 43, 79, 2 },
    { 44, 86, 2 },
    { 44, 84, 1 },
    { 45, 89, 6 },
    { 45, 86, 2 },
    { 45, 85, 2 },
    { 46, 89, 4 },
    { 46, 82, 4 },
    { 47, 89, 3 },
    { 47, 86, 1 },
    { 48, 89, 3 },
    { 48, 85, 1 },
    { 49, 89, 1 },
    { 50, 82, 1 },
    { 50, 83, 1 },
    { 50, 85, 1 },
    { 51, 83, 1 },
    { 51, 85, 2 },
    { 52, 82, 3 },
    { 52, 86, 1 },
    { 53, 82, 2 },
    { 53, 83, 2 },
    { 53, 84, 2 },
    { 54, 82, 3 },
    { 54, 90, 20 },
    { 55, 82, 3 },
    { 55, 86, 1 },
    { 56, 86, 1 },
    { 56, 85, 2 },
    { 57, 82, 2 },
    { 57, 88, 1 },
    { 58, 86, 2 },
    { 58, 81, 2 },
    { 59, 89, 2 },
    { 59, 81, 1 },
    { 59, 79, 1 },
    { 60, 82, 2 },
    { 60, 89, 2 },
    { 60, 81, 1 },
    { 61, 89, 1 },
    { 62, 89, 1 },
    { 62, 86, 1 },
    { 63, 86, 1 },
    { 63, 81, 2 },
    { 64, 79, 2 },
    { 64, 86, 1 },
    { 65, 80, 2 },
    { 65, 79, 1 },
    { 65, 86, 1 },
    { 66, 80, 1 },
    { 66, 79, 1 },
    { 67, 80, 2 },
    { 67, 79, 2 },
    { 68, 81, 3 },
    { 68, 79, 1 },
    { 69, 80, 1 },
    { 69, 81, 1 },
    { 70, 82, 1 }, { 70, 87, 1 },
    { 71, 82, 1 }, { 71, 87, 2 },
    { 72, 82, 1 }, { 72, 86, 1 }, { 72, 87, 1 },
    { 73, 82, 1 }, { 73, 87, 2 },
    { 74, 82, 2 }, { 74, 87, 2 },
    { 75, 82, 1 }, { 75, 87, 2 },
    { 76, 82, 2 }, { 76, 87, 2 },
    { 77, 82, 2 }, { 77, 87, 3 }, { 77, 81, 1 },
    { 78, 82, 3 }, { 78, 87, 4 }, { 78, 86, 1 },
    { 79, 90, 2 }, { 79, 81, 1 },
    { 80, 82, 3 }, { 80, 86, 1 }, { 80, 83, 2 }, { 80, 87, 2 },
    { 81, 76, 1 }, { 81, 81, 1 },
    { 82, 82, 1 }, { 82, 83, 1 },
    { 83, 82, 1 }, { 83, 86, 1 }, { 83, 84, 1 },
    { 84, 86, 1 }, { 84, 83, 1 },
    { 85, 86, 1 }, { 85, 85, 1 },
    { 86, 82, 1 }, { 86, 83, 1 },
    { 87, 89, 2 }, { 87, 85, 1 },
    { 88, 77, 2 }, { 88, 81, 1 },
    { 89, 89, 3 }, { 89, 86, 1 },
    { 90, 89, 4 }, { 90, 82, 2 }, { 90, 114, 1 },
    { 91, 89, 4 }, { 91, 82, 3 }, { 91, 114, 3 },
    { 92, 89, 2 }, { 92, 82, 1 }, { 92, 86, 1 },
    { 93, 77, 2 }
};

// =============================================================================
//  4. ¬Õ”“–≈ÕÕ»≈ ‘”Õ ÷»» –≈≈—“–¿ œ–≈ƒœ–»ﬂ“»… (static stock)
// =============================================================================

static stock Internal_ResetEnterprise(enterprise_id)
{
    sEnterprises[enterprise_id][E_ENT_VALID] = false;
    sEnterprises[enterprise_id][E_ENT_DB_ID] = 0;
    sEnterprises[enterprise_id][E_ENT_NAME][0] = '\0';
    sEnterprises[enterprise_id][E_ENT_TYPE] = ENTERPRISE_NONE;
    sEnterprises[enterprise_id][E_ENT_OWNERSHIP] = ENTERPRISE_OWN_UNOWNED;
    sEnterprises[enterprise_id][E_ENT_OWNER_CHAR_ID] = 0;
    sEnterprises[enterprise_id][E_ENT_OWNER_ORG_ID] = 0;
    sEnterprises[enterprise_id][E_ENT_WAREHOUSE_DB_ID] = 0;
    sEnterprises[enterprise_id][E_ENT_WAREHOUSE_SLOT] = INVALID_STORAGE_SLOT;
    sEnterprises[enterprise_id][E_ENT_RESERVE_USD] = 0;
    sEnterprises[enterprise_id][E_ENT_WAGE_PER_KG_USD] = 0;
    sEnterprises[enterprise_id][E_ENT_POS_X] = 0.0;
    sEnterprises[enterprise_id][E_ENT_POS_Y] = 0.0;
    sEnterprises[enterprise_id][E_ENT_POS_Z] = 0.0;
    sEnterprises[enterprise_id][E_ENT_AUCTION_PRICE_USD] = 0;
    sEnterprises[enterprise_id][E_ENT_WORK_MODE] = ENT_WORK_NONE;
    sEnterprises[enterprise_id][E_ENT_VISUAL_PRESET] = ENT_VISUAL_PRESET_ORE;
    sEnterprises[enterprise_id][E_ENT_REQUIRE_TOOL] = false;
    sEnterprises[enterprise_id][E_ENT_WORK_DURATION_SEC] = 5;
    sEnterprises[enterprise_id][E_ENT_YIELD_ITEM_DEF_ID] = 0;
    sEnterprises[enterprise_id][E_ENT_YIELD_MIN_G] = 10;
    sEnterprises[enterprise_id][E_ENT_YIELD_MAX_G] = 20;
    sEnterprises[enterprise_id][E_ENT_IS_REGISTERED] = true;
    sEnterprises[enterprise_id][E_ENT_PROPERTY_ID] = 0;
    sEnterprises[enterprise_id][E_ENT_MAX_WORK_NODES] = DEFAULT_PLAYER_ENT_MAX_NODES;
    sEnterprises[enterprise_id][E_ENT_INTERIOR] = 0;
    sEnterprises[enterprise_id][E_ENT_VW] = 0;
    sEnterprises[enterprise_id][E_ENT_PICKUP_MODEL] = 1274;
}

static stock Internal_ResetWorkPoint(wp_slot)
{
    if (sEnterpriseWorkPoints[wp_slot][E_EWP_PICKUP] != STREAMER_TAG_PICKUP:INVALID_STREAMER_ID)
    {
        DestroyDynamicPickup(sEnterpriseWorkPoints[wp_slot][E_EWP_PICKUP]);
        sEnterpriseWorkPoints[wp_slot][E_EWP_PICKUP] = STREAMER_TAG_PICKUP:INVALID_STREAMER_ID;
    }
    if (sEnterpriseWorkPoints[wp_slot][E_EWP_LABEL] != STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID)
    {
        DestroyDynamic3DTextLabel(sEnterpriseWorkPoints[wp_slot][E_EWP_LABEL]);
        sEnterpriseWorkPoints[wp_slot][E_EWP_LABEL] = STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID;
    }
    sEnterpriseWorkPoints[wp_slot][E_EWP_VALID] = false;
    sEnterpriseWorkPoints[wp_slot][E_EWP_DB_ID] = 0;
    sEnterpriseWorkPoints[wp_slot][E_EWP_ENTERPRISE_DB_ID] = 0;
    sEnterpriseWorkPoints[wp_slot][E_EWP_NODE_INDEX] = 0;
    sEnterpriseWorkPoints[wp_slot][E_EWP_POS_X] = 0.0;
    sEnterpriseWorkPoints[wp_slot][E_EWP_POS_Y] = 0.0;
    sEnterpriseWorkPoints[wp_slot][E_EWP_POS_Z] = 0.0;
    sEnterpriseWorkPoints[wp_slot][E_EWP_INTERIOR] = 0;
    sEnterpriseWorkPoints[wp_slot][E_EWP_VW] = 0;
    sEnterpriseWorkPoints[wp_slot][E_EWP_COOLDOWN_SEC] = 30;
    sEnterpriseWorkPoints[wp_slot][E_EWP_AVAILABLE_AT_UNIX] = 0;
    sEnterpriseWorkPoints[wp_slot][E_EWP_OBJECT_MODEL] = 0;
    sEnterpriseWorkPoints[wp_slot][E_EWP_OUTPUT_ITEM_ID] = 0;
}

static stock Internal_ParseEnterpriseType(const typeStr[])
{
    if (!strcmp(typeStr, "MINE_ORE", true))    return _:ENTERPRISE_MINE_ORE;
    if (!strcmp(typeStr, "OIL_RIG", true))     return _:ENTERPRISE_OIL_RIG;
    if (!strcmp(typeStr, "SAWMILL", true))     return _:ENTERPRISE_SAWMILL;
    if (!strcmp(typeStr, "FARM", true))        return _:ENTERPRISE_FARM;
    if (!strcmp(typeStr, "REFINERY", true))    return _:ENTERPRISE_REFINERY;
    if (!strcmp(typeStr, "METALLURGY", true))  return _:ENTERPRISE_METALLURGY;
    if (!strcmp(typeStr, "FACTORY", true))     return _:ENTERPRISE_FACTORY;
    if (!strcmp(typeStr, "RETAIL_SHOP", true)) return _:ENTERPRISE_RETAIL_SHOP;
    if (!strcmp(typeStr, "GAS_STATION", true)) return _:ENTERPRISE_GAS_STATION;
    if (!strcmp(typeStr, "CHOP_SHOP", true))      return _:ENTERPRISE_CHOP_SHOP;
    if (!strcmp(typeStr, "WORKBENCH_CHEM", true)) return _:ENTERPRISE_WORKBENCH_CHEM;
    return _:ENTERPRISE_NONE;
}

static stock Internal_EnterpriseTypeToString(E_ENTERPRISE_TYPE:type, output[], len = sizeof(output))
{
    switch (type)
    {
        case ENTERPRISE_MINE_ORE:    format(output, len, "MINE_ORE");
        case ENTERPRISE_OIL_RIG:     format(output, len, "OIL_RIG");
        case ENTERPRISE_SAWMILL:     format(output, len, "SAWMILL");
        case ENTERPRISE_FARM:        format(output, len, "FARM");
        case ENTERPRISE_REFINERY:    format(output, len, "REFINERY");
        case ENTERPRISE_METALLURGY:  format(output, len, "METALLURGY");
        case ENTERPRISE_FACTORY:     format(output, len, "FACTORY");
        case ENTERPRISE_RETAIL_SHOP: format(output, len, "RETAIL_SHOP");
        case ENTERPRISE_GAS_STATION: format(output, len, "GAS_STATION");
        case ENTERPRISE_CHOP_SHOP:      format(output, len, "CHOP_SHOP");
        case ENTERPRISE_WORKBENCH_CHEM: format(output, len, "WORKBENCH_CHEM");
        default:                        format(output, len, "MINE_ORE");
    }
    return 1;
}

static stock Internal_ParseOwnership(const ownerStr[])
{
    if (!strcmp(ownerStr, "STATE", true))     return _:ENTERPRISE_OWN_STATE;
    if (!strcmp(ownerStr, "PRIVATE", true))   return _:ENTERPRISE_OWN_PRIVATE;
    if (!strcmp(ownerStr, "ORG_OWNED", true)) return _:ENTERPRISE_OWN_ORG_OWNED;
    return _:ENTERPRISE_OWN_UNOWNED;
}

static stock Internal_OwnershipToString(E_ENTERPRISE_OWNERSHIP:ownership, output[], len = sizeof(output))
{
    switch (ownership)
    {
        case ENTERPRISE_OWN_STATE:     format(output, len, "STATE");
        case ENTERPRISE_OWN_PRIVATE:   format(output, len, "PRIVATE");
        case ENTERPRISE_OWN_ORG_OWNED: format(output, len, "ORG_OWNED");
        default:                       format(output, len, "UNOWNED");
    }
    return 1;
}

static stock E_ENTERPRISE_WORK_MODE:Internal_ParseWorkMode(const modeStr[])
{
    if (!strcmp(modeStr, "INVENTORY", true))  return ENT_WORK_INVENTORY;
    if (!strcmp(modeStr, "CARRY_PROP", true)) return ENT_WORK_CARRY_PROP;
    return ENT_WORK_NONE;
}

static stock Internal_WorkModeToString(E_ENTERPRISE_WORK_MODE:mode, output[], len = sizeof(output))
{
    switch (mode)
    {
        case ENT_WORK_INVENTORY:  format(output, len, "INVENTORY");
        case ENT_WORK_CARRY_PROP: format(output, len, "CARRY_PROP");
        default:                  format(output, len, "NONE");
    }
    return 1;
}

static stock E_CRAFT_STATION:Internal_ParseStationType(const stationStr[])
{
    if (!strcmp(stationStr, "HAND", true))               return CRAFT_STATION_HAND;
    if (!strcmp(stationStr, "WORKBENCH_WEAPON", true))   return CRAFT_STATION_WORKBENCH_WEAPON;
    if (!strcmp(stationStr, "WORKBENCH_CHEM", true))     return CRAFT_STATION_WORKBENCH_CHEM;
    if (!strcmp(stationStr, "FACTORY_REFINERY", true))   return CRAFT_STATION_FACTORY_REFINERY;
    if (!strcmp(stationStr, "FACTORY_METALLURGY", true)) return CRAFT_STATION_FACTORY_METALLURGY;
    if (!strcmp(stationStr, "FACTORY_ASSEMBLY", true))   return CRAFT_STATION_FACTORY_ASSEMBLY;
    return CRAFT_STATION_NONE;
}

static stock Internal_GetEnterpriseTypeTitleRu(E_ENTERPRISE_TYPE:type, output[], len = sizeof(output))
{
    switch (type)
    {
        case ENTERPRISE_MINE_ORE:    format(output, len, "Ore Quarry");
        case ENTERPRISE_OIL_RIG:     format(output, len, "Oil Field");
        case ENTERPRISE_SAWMILL:     format(output, len, "Sawmill");
        case ENTERPRISE_FARM:        format(output, len, "Agricultural Farm");
        case ENTERPRISE_REFINERY:    format(output, len, "Oil Refinery");
        case ENTERPRISE_METALLURGY:  format(output, len, "Steel Mill");
        case ENTERPRISE_FACTORY:     format(output, len, "Assembly Plant");
        case ENTERPRISE_RETAIL_SHOP: format(output, len, "Retail Shop");
        case ENTERPRISE_GAS_STATION: format(output, len, "Gas Station");
        case ENTERPRISE_CHOP_SHOP:      format(output, len, "Chop Shop");
        case ENTERPRISE_WORKBENCH_CHEM: format(output, len, "Chemical Lab");
        default:                        format(output, len, "Enterprise");
    }
    return 1;
}

static stock Internal_GetOwnershipTitleRu(E_ENTERPRISE_OWNERSHIP:ownership, output[], len = sizeof(output))
{
    switch (ownership)
    {
        case ENTERPRISE_OWN_STATE:     format(output, len, "State");
        case ENTERPRISE_OWN_PRIVATE:   format(output, len, "Private");
        case ENTERPRISE_OWN_ORG_OWNED: format(output, len, "Organization");
        default:                       format(output, len, "Unowned");
    }
    return 1;
}

static stock Internal_GetStationTitleRu(E_CRAFT_STATION:station, output[], len = sizeof(output))
{
    switch (station)
    {
        case CRAFT_STATION_HAND:                format(output, len, "Handmade");
        case CRAFT_STATION_WORKBENCH_WEAPON:    format(output, len, "Weapon workbench");
        case CRAFT_STATION_WORKBENCH_CHEM:      format(output, len, "Chemical workbench");
        case CRAFT_STATION_FACTORY_REFINERY:    format(output, len, "Oil refining");
        case CRAFT_STATION_FACTORY_METALLURGY:  format(output, len, "Metallurgical shop");
        case CRAFT_STATION_FACTORY_ASSEMBLY:    format(output, len, "Assembly shop");
        default:                                format(output, len, "Workbench");
    }
    return 1;
}

static stock bool:Internal_IsPrimaryEnterpriseType(E_ENTERPRISE_TYPE:type)
{
    switch (type)
    {
        case ENTERPRISE_MINE_ORE, ENTERPRISE_OIL_RIG, ENTERPRISE_SAWMILL, ENTERPRISE_FARM:
        {
            return true;
        }
    }
    return false;
}

static stock Internal_GetPrimaryResourceItem(E_ENTERPRISE_TYPE:type)
{
    switch (type)
    {
        case ENTERPRISE_MINE_ORE: return 77; // Iron Ore
        case ENTERPRISE_OIL_RIG:  return 76; // Crude Oil
        case ENTERPRISE_SAWMILL:  return 78; // Raw Log
        case ENTERPRISE_FARM:           return 80; // Grain and Flour
        case ENTERPRISE_WORKBENCH_CHEM: return 81; // Chemical Precursors
    }
    return 0;
}

static stock Internal_GetDefaultVisualPreset(E_ENTERPRISE_TYPE:type)
{
    switch (type)
    {
        case ENTERPRISE_MINE_ORE:               return ENT_VISUAL_PRESET_ORE;
        case ENTERPRISE_SAWMILL:                return ENT_VISUAL_PRESET_TIMBER;
        case ENTERPRISE_FARM:                   return ENT_VISUAL_PRESET_HAY;
        case ENTERPRISE_OIL_RIG,
             ENTERPRISE_REFINERY,
             ENTERPRISE_GAS_STATION:            return ENT_VISUAL_PRESET_OIL;
        default:                                return ENT_VISUAL_PRESET_CRATE;
    }
    return ENT_VISUAL_PRESET_ORE;
}

static stock Internal_GetVisualPresetPickupModel(preset)
{
    switch (preset)
    {
        case ENT_VISUAL_PRESET_ORE:    return 1279; // Ore / Package pickup
        case ENT_VISUAL_PRESET_TIMBER: return 1463; // Timber / Wood logs
        case ENT_VISUAL_PRESET_HAY:    return 1454; // Hay bale / Crop
        case ENT_VISUAL_PRESET_OIL:    return 1650; // Petrol Canister / Oil
        case ENT_VISUAL_PRESET_CRATE:  return 1271; // Industrial Crate
    }
    return 1279;
}

static stock Internal_GetVisualPresetCarryModel(preset)
{
    switch (preset)
    {
        case ENT_VISUAL_PRESET_ORE:    return 2936; // Rock / Ore block
        case ENT_VISUAL_PRESET_TIMBER: return 1463; // Wood log bundle
        case ENT_VISUAL_PRESET_HAY:    return 2901; // Crop / Grain sack
        case ENT_VISUAL_PRESET_OIL:    return 1650; // Oil canister
        case ENT_VISUAL_PRESET_CRATE:  return 2969; // Industrial crate
    }
    return 2969;
}

static stock Internal_GetRequiredToolItem(E_ENTERPRISE_TYPE:type)
{
    switch (type)
    {
        case ENTERPRISE_MINE_ORE: return 54; // Mining Pickaxe
        case ENTERPRISE_OIL_RIG:  return 48; // 20L Fuel Canister
        case ENTERPRISE_SAWMILL:  return 9;  // Chainsaw
        case ENTERPRISE_FARM:     return 6;  // Shovel
    }
    return 0;
}

static stock Internal_GetRequiredToolForPreset(preset, E_ENTERPRISE_TYPE:type)
{
    switch (preset)
    {
        case ENT_VISUAL_PRESET_ORE:    return 54; // Mining Pickaxe (ID 54)
        case ENT_VISUAL_PRESET_TIMBER: return 9;  // Chainsaw (ID 9)
        case ENT_VISUAL_PRESET_HAY:    return 6;  // Shovel (ID 6)
        case ENT_VISUAL_PRESET_OIL:    return 48; // 20L Fuel Canister (ID 48)
        case ENT_VISUAL_PRESET_CRATE:  return 46; // Mechanic's Wrench Kit (ID 46)
    }
    return Internal_GetRequiredToolItem(type);
}

static stock Internal_GetExtractionSkillRequirement(E_ENTERPRISE_TYPE:type)
{
    switch (type)
    {
        case ENTERPRISE_MINE_ORE: return 0;
        case ENTERPRISE_OIL_RIG:  return 0;
        case ENTERPRISE_SAWMILL:  return 0;
    }
    return 0;
}

static stock bool:Internal_IsStationAllowedForEnterprise(E_ENTERPRISE_TYPE:type, E_CRAFT_STATION:station)
{
    switch (type)
    {
        case ENTERPRISE_MINE_ORE, ENTERPRISE_OIL_RIG, ENTERPRISE_SAWMILL, ENTERPRISE_FARM:
        {
            return false;
        }
        case ENTERPRISE_REFINERY:
        {
            return (station == CRAFT_STATION_FACTORY_REFINERY);
        }
        case ENTERPRISE_METALLURGY:
        {
            return (station == CRAFT_STATION_FACTORY_METALLURGY);
        }
        case ENTERPRISE_FACTORY:
        {
            return (station == CRAFT_STATION_FACTORY_ASSEMBLY);
        }
        case ENTERPRISE_CHOP_SHOP:
        {
            return (station == CRAFT_STATION_WORKBENCH_WEAPON ||
                    station == CRAFT_STATION_WORKBENCH_CHEM);
        }
        case ENTERPRISE_WORKBENCH_CHEM:
        {
            return (station == CRAFT_STATION_WORKBENCH_CHEM ||
                    station == CRAFT_STATION_HAND);
        }
    }
    return false;
}

static stock bool:Internal_ResolvePlayerCraftContext(
    playerid,
    &enterprise_id,
    &E_ENTERPRISE_TYPE:enterprise_type,
    &E_CRAFT_STATION:personal_station)
{
    enterprise_id = Enterprise_FindNearest(playerid, ENTERPRISE_WORK_RADIUS);
    enterprise_type = ENTERPRISE_NONE;
    personal_station = CRAFT_STATION_HAND;

    if (enterprise_id != INVALID_ENTERPRISE_ID)
    {
        enterprise_type = sEnterprises[enterprise_id][E_ENT_TYPE];
        return true;
    }

    if (Properties_GetInsideDbId(playerid) > 0)
    {
        personal_station = CRAFT_STATION_WORKBENCH_WEAPON;
    }
    return true;
}

static stock bool:Internal_IsRecipeAllowedInContext(
    E_ENTERPRISE_TYPE:enterprise_type,
    E_CRAFT_STATION:personal_station,
    E_CRAFT_STATION:recipe_station)
{
    if (enterprise_type != ENTERPRISE_NONE)
    {
        return Internal_IsStationAllowedForEnterprise(enterprise_type, recipe_station);
    }
    if (personal_station == CRAFT_STATION_WORKBENCH_WEAPON)
    {
        return (recipe_station == CRAFT_STATION_HAND ||
                recipe_station == CRAFT_STATION_WORKBENCH_WEAPON ||
                recipe_station == CRAFT_STATION_WORKBENCH_CHEM);
    }
    return (recipe_station == CRAFT_STATION_HAND);
}

static stock Internal_RefreshWorkPointVisuals(wp_slot)
{
    if (wp_slot < 0 || wp_slot >= MAX_ENTERPRISE_WORK_POINTS ||
        !sEnterpriseWorkPoints[wp_slot][E_EWP_VALID])
    {
        return 0;
    }

    if (sEnterpriseWorkPoints[wp_slot][E_EWP_PICKUP] != STREAMER_TAG_PICKUP:INVALID_STREAMER_ID)
    {
        DestroyDynamicPickup(sEnterpriseWorkPoints[wp_slot][E_EWP_PICKUP]);
        sEnterpriseWorkPoints[wp_slot][E_EWP_PICKUP] = STREAMER_TAG_PICKUP:INVALID_STREAMER_ID;
    }
    if (sEnterpriseWorkPoints[wp_slot][E_EWP_LABEL] != STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID)
    {
        DestroyDynamic3DTextLabel(sEnterpriseWorkPoints[wp_slot][E_EWP_LABEL]);
        sEnterpriseWorkPoints[wp_slot][E_EWP_LABEL] = STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID;
    }

    new entSlot = INVALID_ENTERPRISE_ID;
    new const targetEntDbId = sEnterpriseWorkPoints[wp_slot][E_EWP_ENTERPRISE_DB_ID];
    if (targetEntDbId > 0)
    {
        foreach (new eId : EnterpriseIter)
        {
            if (sEnterprises[eId][E_ENT_VALID] && sEnterprises[eId][E_ENT_DB_ID] == targetEntDbId)
            {
                entSlot = eId;
                break;
            }
        }
    }
    new preset = ENT_VISUAL_PRESET_ORE;
    new entName[64];
    new itemName[64];
    new yieldMin = 10, yieldMax = 20;

    if (entSlot != INVALID_ENTERPRISE_ID)
    {
        preset = sEnterprises[entSlot][E_ENT_VISUAL_PRESET];
        format(entName, sizeof(entName), "%s", sEnterprises[entSlot][E_ENT_NAME]);
        new itemDefId = sEnterpriseWorkPoints[wp_slot][E_EWP_OUTPUT_ITEM_ID];
        if (itemDefId <= 0)
        {
            itemDefId = sEnterprises[entSlot][E_ENT_YIELD_ITEM_DEF_ID];
        }
        if (itemDefId <= 0)
        {
            itemDefId = Internal_GetPrimaryResourceItem(sEnterprises[entSlot][E_ENT_TYPE]);
        }
        if (itemDefId > 0 && Item_IsValid(itemDefId))
        {
            Item_GetName(itemDefId, itemName, sizeof(itemName));
        }
        else
        {
            format(itemName, sizeof(itemName), "Raw Material");
        }
        yieldMin = sEnterprises[entSlot][E_ENT_YIELD_MIN_G];
        yieldMax = sEnterprises[entSlot][E_ENT_YIELD_MAX_G];
    }
    else
    {
        format(entName, sizeof(entName), "Enterprise #%d", sEnterpriseWorkPoints[wp_slot][E_EWP_ENTERPRISE_DB_ID]);
        format(itemName, sizeof(itemName), "Raw Material");
    }

    new pickupModel = sEnterpriseWorkPoints[wp_slot][E_EWP_OBJECT_MODEL];
    if (pickupModel <= 0)
    {
        pickupModel = Internal_GetVisualPresetPickupModel(preset);
    }
    sEnterpriseWorkPoints[wp_slot][E_EWP_PICKUP] = CreateDynamicPickup(
        pickupModel,
        1,
        sEnterpriseWorkPoints[wp_slot][E_EWP_POS_X],
        sEnterpriseWorkPoints[wp_slot][E_EWP_POS_Y],
        sEnterpriseWorkPoints[wp_slot][E_EWP_POS_Z],
        sEnterpriseWorkPoints[wp_slot][E_EWP_VW],
        sEnterpriseWorkPoints[wp_slot][E_EWP_INTERIOR],
        -1,
        80.0
    );

    new labelText[256];
    new const nowUnix = gettime();
    new const availAt = sEnterpriseWorkPoints[wp_slot][E_EWP_AVAILABLE_AT_UNIX];
    if (availAt > nowUnix)
    {
        format(labelText, sizeof(labelText),
            "{FFC800}%s {FFFFFF}| Node #%d\nOutput: %s (%d..%d units) | Cooldown: %ds\n{FF6666}Depleted (%ds)",
            entName,
            sEnterpriseWorkPoints[wp_slot][E_EWP_NODE_INDEX],
            itemName,
            yieldMin,
            yieldMax,
            sEnterpriseWorkPoints[wp_slot][E_EWP_COOLDOWN_SEC],
            availAt - nowUnix);
    }
    else
    {
        format(labelText, sizeof(labelText),
            "{FFC800}%s {FFFFFF}| Node #%d\nOutput: %s (%d..%d units) | Cooldown: %ds\n{66CC66}Ready: Press [Y] (/act) or /mine",
            entName,
            sEnterpriseWorkPoints[wp_slot][E_EWP_NODE_INDEX],
            itemName,
            yieldMin,
            yieldMax,
            sEnterpriseWorkPoints[wp_slot][E_EWP_COOLDOWN_SEC]);
    }

    sEnterpriseWorkPoints[wp_slot][E_EWP_LABEL] = CreateDynamic3DTextLabel(
        labelText,
        COLOR_UI_INFO,
        sEnterpriseWorkPoints[wp_slot][E_EWP_POS_X],
        sEnterpriseWorkPoints[wp_slot][E_EWP_POS_Y],
        sEnterpriseWorkPoints[wp_slot][E_EWP_POS_Z] + 0.85,
        25.0,
        INVALID_PLAYER_ID,
        INVALID_VEHICLE_ID,
        0,
        sEnterpriseWorkPoints[wp_slot][E_EWP_VW],
        sEnterpriseWorkPoints[wp_slot][E_EWP_INTERIOR],
        -1,
        80.0
    );
    return 1;
}

static stock Internal_UpdateWorkPointLabelText(wp_slot)
{
    if (wp_slot < 0 || wp_slot >= MAX_ENTERPRISE_WORK_POINTS ||
        !sEnterpriseWorkPoints[wp_slot][E_EWP_VALID] ||
        sEnterpriseWorkPoints[wp_slot][E_EWP_LABEL] == STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID)
    {
        return 0;
    }

    new entSlot = INVALID_ENTERPRISE_ID;
    new const targetEntDbId = sEnterpriseWorkPoints[wp_slot][E_EWP_ENTERPRISE_DB_ID];
    if (targetEntDbId > 0)
    {
        foreach (new eId : EnterpriseIter)
        {
            if (sEnterprises[eId][E_ENT_VALID] && sEnterprises[eId][E_ENT_DB_ID] == targetEntDbId)
            {
                entSlot = eId;
                break;
            }
        }
    }

    new entName[64], itemName[64];
    new yieldMin = 10, yieldMax = 20;
    if (entSlot != INVALID_ENTERPRISE_ID)
    {
        format(entName, sizeof(entName), "%s", sEnterprises[entSlot][E_ENT_NAME]);
        new itemDefId = sEnterpriseWorkPoints[wp_slot][E_EWP_OUTPUT_ITEM_ID];
        if (itemDefId <= 0)
        {
            itemDefId = sEnterprises[entSlot][E_ENT_YIELD_ITEM_DEF_ID];
        }
        if (itemDefId <= 0)
        {
            itemDefId = Internal_GetPrimaryResourceItem(sEnterprises[entSlot][E_ENT_TYPE]);
        }
        if (itemDefId > 0 && Item_IsValid(itemDefId))
        {
            Item_GetName(itemDefId, itemName, sizeof(itemName));
        }
        else
        {
            format(itemName, sizeof(itemName), "Raw Material");
        }
        yieldMin = sEnterprises[entSlot][E_ENT_YIELD_MIN_G];
        yieldMax = sEnterprises[entSlot][E_ENT_YIELD_MAX_G];
    }
    else
    {
        format(entName, sizeof(entName), "Enterprise #%d", targetEntDbId);
        format(itemName, sizeof(itemName), "Raw Material");
    }

    new labelText[256];
    new const nowUnix = gettime();
    new const availAt = sEnterpriseWorkPoints[wp_slot][E_EWP_AVAILABLE_AT_UNIX];
    if (availAt > nowUnix)
    {
        format(labelText, sizeof(labelText),
            "{FFC800}%s {FFFFFF}| Node #%d\nOutput: %s (%d..%d units) | Cooldown: %ds\n{FF6666}Depleted (%ds)",
            entName,
            sEnterpriseWorkPoints[wp_slot][E_EWP_NODE_INDEX],
            itemName,
            yieldMin,
            yieldMax,
            sEnterpriseWorkPoints[wp_slot][E_EWP_COOLDOWN_SEC],
            availAt - nowUnix);
    }
    else
    {
        format(labelText, sizeof(labelText),
            "{FFC800}%s {FFFFFF}| Node #%d\nOutput: %s (%d..%d units) | Cooldown: %ds\n{66CC66}Ready: Press [Y] (/act) or /mine",
            entName,
            sEnterpriseWorkPoints[wp_slot][E_EWP_NODE_INDEX],
            itemName,
            yieldMin,
            yieldMax,
            sEnterpriseWorkPoints[wp_slot][E_EWP_COOLDOWN_SEC]);
    }

    UpdateDynamic3DTextLabelText(sEnterpriseWorkPoints[wp_slot][E_EWP_LABEL], COLOR_UI_INFO, labelText);
    return 1;
}

static stock Internal_RefreshEnterpriseWorkPointVisuals(ent_db_id)
{
    if (ent_db_id <= 0)
    {
        return 0;
    }
    foreach (new wpSlot : WorkPointIter)
    {
        if (sEnterpriseWorkPoints[wpSlot][E_EWP_VALID] &&
            sEnterpriseWorkPoints[wpSlot][E_EWP_ENTERPRISE_DB_ID] == ent_db_id)
        {
            Internal_RefreshWorkPointVisuals(wpSlot);
        }
    }
    return 1;
}

static stock Internal_RefreshEnterpriseLabel(enterprise_id)
{
    if (enterprise_id < 0 || enterprise_id >= MAX_ENTERPRISES ||
        !sEnterprises[enterprise_id][E_ENT_VALID])
    {
        return 0;
    }

    if (sEnterpriseLabel[enterprise_id] != STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID)
    {
        DestroyDynamic3DTextLabel(sEnterpriseLabel[enterprise_id]);
        sEnterpriseLabel[enterprise_id] = STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID;
    }
    if (sEnterprisePickup[enterprise_id] != STREAMER_TAG_PICKUP:INVALID_STREAMER_ID)
    {
        DestroyDynamicPickup(sEnterprisePickup[enterprise_id]);
        sEnterprisePickup[enterprise_id] = STREAMER_TAG_PICKUP:INVALID_STREAMER_ID;
    }

    new labelText[384];
    new typeTitle[32];
    new ownerTitle[32];

    Internal_GetEnterpriseTypeTitleRu(sEnterprises[enterprise_id][E_ENT_TYPE], typeTitle, sizeof(typeTitle));
    Internal_GetOwnershipTitleRu(sEnterprises[enterprise_id][E_ENT_OWNERSHIP], ownerTitle, sizeof(ownerTitle));

    new const bool:isReg = sEnterprises[enterprise_id][E_ENT_IS_REGISTERED];
    new const bool:hasWork = (Internal_IsPrimaryEnterpriseType(sEnterprises[enterprise_id][E_ENT_TYPE]) ||
                              sEnterprises[enterprise_id][E_ENT_WORK_MODE] != ENT_WORK_NONE);

    format(labelText, sizeof(labelText),
        hasWork
            ? ("{FFC800}%s {FFFFFF}(#%d)\n%s | %s | %s\nWage: $%d/kg | Reserve: $%d\nCommands: /mine /deliver /worktool /market /biz /editbiz")
            : ("{FFC800}%s {FFFFFF}(#%d)\n%s | %s | %s\nWage: $%d/kg | Reserve: $%d\nCommands: /craft /market /biz /editbiz"),
        sEnterprises[enterprise_id][E_ENT_NAME],
        sEnterprises[enterprise_id][E_ENT_DB_ID],
        typeTitle,
        ownerTitle,
        isReg ? ("{66CC66}State-Registered{88CCFF}") : ("{FF6666}Clandestine / Unregistered{88CCFF}"),
        sEnterprises[enterprise_id][E_ENT_WAGE_PER_KG_USD],
        sEnterprises[enterprise_id][E_ENT_RESERVE_USD]);

    if (sEnterprises[enterprise_id][E_ENT_OWNERSHIP] == ENTERPRISE_OWN_UNOWNED &&
        sEnterprises[enterprise_id][E_ENT_AUCTION_PRICE_USD] > 0)
    {
        new auctionLine[64];
        format(auctionLine, sizeof(auctionLine), "\n{66CC66}Auction: /auction ($%d)",
            sEnterprises[enterprise_id][E_ENT_AUCTION_PRICE_USD]);
        strcat(labelText, auctionLine, sizeof(labelText));
    }

    new const pModel = (sEnterprises[enterprise_id][E_ENT_PICKUP_MODEL] > 0)
        ? sEnterprises[enterprise_id][E_ENT_PICKUP_MODEL]
        : 1274;
    new const entVw = sEnterprises[enterprise_id][E_ENT_VW];
    new const entInt = sEnterprises[enterprise_id][E_ENT_INTERIOR];

    sEnterprisePickup[enterprise_id] = CreateDynamicPickup(
        pModel,
        1,
        sEnterprises[enterprise_id][E_ENT_POS_X],
        sEnterprises[enterprise_id][E_ENT_POS_Y],
        sEnterprises[enterprise_id][E_ENT_POS_Z],
        entVw,
        entInt,
        -1,
        100.0
    );

    sEnterpriseLabel[enterprise_id] = CreateDynamic3DTextLabel(
        labelText,
        COLOR_UI_INFO,
        sEnterprises[enterprise_id][E_ENT_POS_X],
        sEnterprises[enterprise_id][E_ENT_POS_Y],
        sEnterprises[enterprise_id][E_ENT_POS_Z] + 1.5,
        ENTERPRISE_LABEL_DRAW_DISTANCE,
        INVALID_PLAYER_ID,
        INVALID_VEHICLE_ID,
        0,
        entVw, entInt, -1,
        ENTERPRISE_LABEL_STREAM_DISTANCE
    );
    return 1;
}

static stock Internal_CreateEnterpriseLabels()
{
    foreach (new enterpriseId : EnterpriseIter)
    {
        if (sEnterprises[enterpriseId][E_ENT_VALID])
        {
            Internal_RefreshEnterpriseLabel(enterpriseId);
        }
    }
    foreach (new wpSlot : WorkPointIter)
    {
        if (sEnterpriseWorkPoints[wpSlot][E_EWP_VALID])
        {
            Internal_RefreshWorkPointVisuals(wpSlot);
        }
    }
}

static stock Internal_LoadBuiltinEnterprises()
{
    for (new i = 0; i < TOTAL_BUILTIN_ENTERPRISES; i++)
    {
        new const slotId = Iter_Free(EnterpriseIter);
        if (slotId == INVALID_ITERATOR_SLOT)
        {
            break;
        }
        Iter_Add(EnterpriseIter, slotId);
        sEnterprises[slotId] = sBuiltinEnterprises[i];
        sEnterprises[slotId][E_ENT_WAREHOUSE_SLOT] = INVALID_STORAGE_SLOT;
        if (sEnterprises[slotId][E_ENT_DB_ID] >= sNextEnterpriseDbId)
        {
            sNextEnterpriseDbId = sEnterprises[slotId][E_ENT_DB_ID] + 1;
        }
    }
}

static stock Internal_LoadBuiltinWorkPoints()
{
    for (new i = 0; i < TOTAL_BUILTIN_WORK_POINTS; i++)
    {
        new const wpSlot = Iter_Free(WorkPointIter);
        if (wpSlot == INVALID_ITERATOR_SLOT)
        {
            break;
        }
        Iter_Add(WorkPointIter, wpSlot);
        sEnterpriseWorkPoints[wpSlot] = sBuiltinWorkPoints[i];
        if (sEnterpriseWorkPoints[wpSlot][E_EWP_DB_ID] >= sNextWorkPointDbId)
        {
            sNextWorkPointDbId = sEnterpriseWorkPoints[wpSlot][E_EWP_DB_ID] + 1;
        }
    }
}

static stock Internal_LoadEnterprisesSync()
{
    Iter_Init(EnterpriseIter);
    for (new i = 0; i < MAX_ENTERPRISES; i++)
    {
        Internal_ResetEnterprise(i);
        sEnterpriseLabel[i] = STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID;
        sEnterprisePickup[i] = STREAMER_TAG_PICKUP:INVALID_STREAMER_ID;
    }

    if (!DB_IsConnected())
    {
        Internal_LoadBuiltinEnterprises();
        printf("%s [Systems/Crafting] MySQL is unavailable: the built-in enterprise registry is loaded (%d entries).",
            SERVER_LOG_PREFIX, TOTAL_BUILTIN_ENTERPRISES);
        return TOTAL_BUILTIN_ENTERPRISES;
    }

    sEnterpriseExtendedSchema = false;
    sEnterprisePhase15Schema = false;
    new const Cache:colCache = mysql_query(gMySQL,
        "SELECT COUNT(*) AS `cnt` FROM `information_schema`.`COLUMNS` WHERE `TABLE_SCHEMA` = DATABASE() AND `TABLE_NAME` = 'enterprises' AND `COLUMN_NAME` = 'work_mode';",
        true);
    if (cache_is_valid(colCache))
    {
        new colCnt = 0;
        cache_get_value_name_int(0, "cnt", colCnt);
        sEnterpriseExtendedSchema = (colCnt > 0);
        cache_delete(colCache);
    }

    new const Cache:p15Cache = mysql_query(gMySQL,
        "SELECT COUNT(*) AS `cnt` FROM `information_schema`.`COLUMNS` WHERE `TABLE_SCHEMA` = DATABASE() AND `TABLE_NAME` = 'enterprises' AND `COLUMN_NAME` = 'is_registered';",
        true);
    if (cache_is_valid(p15Cache))
    {
        new p15Cnt = 0;
        cache_get_value_name_int(0, "cnt", p15Cnt);
        sEnterprisePhase15Schema = (p15Cnt > 0);
        cache_delete(p15Cache);
    }

    new Cache:cache;
    if (sEnterprisePhase15Schema)
    {
        cache = mysql_query(gMySQL,
            "SELECT `id`, `name`, `enterprise_type`, `ownership`, IFNULL(`owner_char_id`, 0) AS `owner_char`, IFNULL(`owner_org_id`, 0) AS `owner_org`, `warehouse_storage_id`, `reserve_usd`, `wage_per_kg_usd`, `pos_x`, `pos_y`, `pos_z`, IFNULL(`auction_price_usd`, 0) AS `auction_price`, IFNULL(`work_mode`, 'NONE') AS `work_mode`, IFNULL(`visual_preset`, 1) AS `visual_preset`, IFNULL(`require_tool`, 0) AS `require_tool`, IFNULL(`work_duration_sec`, 5) AS `work_duration_sec`, IFNULL(`yield_item_def_id`, 0) AS `yield_item_def_id`, IFNULL(`yield_min_g`, 10) AS `yield_min_g`, IFNULL(`yield_max_g`, 20) AS `yield_max_g`, IFNULL(`is_registered`, 1) AS `is_registered`, IFNULL(`property_id`, 0) AS `property_id`, IFNULL(`max_work_nodes`, 6) AS `max_work_nodes`, IFNULL(`interior`, 0) AS `interior`, IFNULL(`virtual_world`, 0) AS `virtual_world`, IFNULL(`pickup_model`, 1274) AS `pickup_model` FROM `enterprises` ORDER BY `id` ASC;",
            true);
    }
    else if (sEnterpriseExtendedSchema)
    {
        cache = mysql_query(gMySQL,
            "SELECT `id`, `name`, `enterprise_type`, `ownership`, IFNULL(`owner_char_id`, 0) AS `owner_char`, IFNULL(`owner_org_id`, 0) AS `owner_org`, `warehouse_storage_id`, `reserve_usd`, `wage_per_kg_usd`, `pos_x`, `pos_y`, `pos_z`, IFNULL(`auction_price_usd`, 0) AS `auction_price`, IFNULL(`work_mode`, 'NONE') AS `work_mode`, IFNULL(`visual_preset`, 1) AS `visual_preset`, IFNULL(`require_tool`, 0) AS `require_tool`, IFNULL(`work_duration_sec`, 5) AS `work_duration_sec`, IFNULL(`yield_item_def_id`, 0) AS `yield_item_def_id`, IFNULL(`yield_min_g`, 10) AS `yield_min_g`, IFNULL(`yield_max_g`, 20) AS `yield_max_g` FROM `enterprises` ORDER BY `id` ASC;",
            true);
    }
    else
    {
        cache = mysql_query(gMySQL,
            "SELECT `id`, `name`, `enterprise_type`, `ownership`, IFNULL(`owner_char_id`, 0) AS `owner_char`, IFNULL(`owner_org_id`, 0) AS `owner_org`, `warehouse_storage_id`, `reserve_usd`, `wage_per_kg_usd`, `pos_x`, `pos_y`, `pos_z`, IFNULL(`auction_price_usd`, 0) AS `auction_price` FROM `enterprises` ORDER BY `id` ASC;",
            true);
    }

    if (!cache_is_valid(cache))
    {
        Internal_LoadBuiltinEnterprises();
        printf("%s [Systems/Crafting] [WARN] Failed to read enterprises: embedded registry loaded.",
            SERVER_LOG_PREFIX);
        return TOTAL_BUILTIN_ENTERPRISES;
    }

    new rowCount = 0;
    cache_get_row_count(rowCount);
    new loadedCount = 0;

    for (new row = 0; row < rowCount; row++)
    {
        new const slotId = Iter_Free(EnterpriseIter);
        if (slotId == INVALID_ITERATOR_SLOT)
        {
            break;
        }

        new name[64], typeStr[24], ownershipStr[16];
        cache_get_value_name(row, "name", name, sizeof(name));
        cache_get_value_name(row, "enterprise_type", typeStr, sizeof(typeStr));
        cache_get_value_name(row, "ownership", ownershipStr, sizeof(ownershipStr));

        Internal_ResetEnterprise(slotId);
        Iter_Add(EnterpriseIter, slotId);

        sEnterprises[slotId][E_ENT_VALID] = true;
        cache_get_value_name_int(row, "id", sEnterprises[slotId][E_ENT_DB_ID]);
        if (sEnterprises[slotId][E_ENT_DB_ID] >= sNextEnterpriseDbId)
        {
            sNextEnterpriseDbId = sEnterprises[slotId][E_ENT_DB_ID] + 1;
        }
        format(sEnterprises[slotId][E_ENT_NAME], 64, "%s", name);
        sEnterprises[slotId][E_ENT_TYPE] = E_ENTERPRISE_TYPE:Internal_ParseEnterpriseType(typeStr);
        sEnterprises[slotId][E_ENT_OWNERSHIP] = E_ENTERPRISE_OWNERSHIP:Internal_ParseOwnership(ownershipStr);
        cache_get_value_name_int(row, "owner_char", sEnterprises[slotId][E_ENT_OWNER_CHAR_ID]);
        cache_get_value_name_int(row, "owner_org", sEnterprises[slotId][E_ENT_OWNER_ORG_ID]);
        cache_get_value_name_int(row, "warehouse_storage_id", sEnterprises[slotId][E_ENT_WAREHOUSE_DB_ID]);
        cache_get_value_name_int(row, "reserve_usd", sEnterprises[slotId][E_ENT_RESERVE_USD]);
        cache_get_value_name_int(row, "wage_per_kg_usd", sEnterprises[slotId][E_ENT_WAGE_PER_KG_USD]);
        cache_get_value_name_float(row, "pos_x", sEnterprises[slotId][E_ENT_POS_X]);
        cache_get_value_name_float(row, "pos_y", sEnterprises[slotId][E_ENT_POS_Y]);
        cache_get_value_name_float(row, "pos_z", sEnterprises[slotId][E_ENT_POS_Z]);
        cache_get_value_name_int(row, "auction_price", sEnterprises[slotId][E_ENT_AUCTION_PRICE_USD]);

        if (sEnterpriseExtendedSchema)
        {
            new workModeStr[16], reqToolInt = 0;
            cache_get_value_name(row, "work_mode", workModeStr, sizeof(workModeStr));
            sEnterprises[slotId][E_ENT_WORK_MODE] = Internal_ParseWorkMode(workModeStr);
            cache_get_value_name_int(row, "visual_preset", sEnterprises[slotId][E_ENT_VISUAL_PRESET]);
            cache_get_value_name_int(row, "require_tool", reqToolInt);
            sEnterprises[slotId][E_ENT_REQUIRE_TOOL] = (reqToolInt != 0);
            cache_get_value_name_int(row, "work_duration_sec", sEnterprises[slotId][E_ENT_WORK_DURATION_SEC]);
            cache_get_value_name_int(row, "yield_item_def_id", sEnterprises[slotId][E_ENT_YIELD_ITEM_DEF_ID]);
            cache_get_value_name_int(row, "yield_min_g", sEnterprises[slotId][E_ENT_YIELD_MIN_G]);
            cache_get_value_name_int(row, "yield_max_g", sEnterprises[slotId][E_ENT_YIELD_MAX_G]);
        }
        else
        {
            new const E_ENTERPRISE_TYPE:eType = sEnterprises[slotId][E_ENT_TYPE];
            sEnterprises[slotId][E_ENT_WORK_MODE] = Internal_IsPrimaryEnterpriseType(eType) ? ENT_WORK_INVENTORY : ENT_WORK_NONE;
            sEnterprises[slotId][E_ENT_VISUAL_PRESET] = Internal_GetDefaultVisualPreset(eType);
            sEnterprises[slotId][E_ENT_REQUIRE_TOOL] = (Internal_GetRequiredToolItem(eType) > 0);
            sEnterprises[slotId][E_ENT_WORK_DURATION_SEC] = 5;
            sEnterprises[slotId][E_ENT_YIELD_ITEM_DEF_ID] = Internal_GetPrimaryResourceItem(eType);
            sEnterprises[slotId][E_ENT_YIELD_MIN_G] = 10;
            sEnterprises[slotId][E_ENT_YIELD_MAX_G] = 20;
        }

        if (sEnterprisePhase15Schema)
        {
            new isRegInt = 1;
            cache_get_value_name_int(row, "is_registered", isRegInt);
            sEnterprises[slotId][E_ENT_IS_REGISTERED] = (isRegInt != 0);
            cache_get_value_name_int(row, "property_id", sEnterprises[slotId][E_ENT_PROPERTY_ID]);
            cache_get_value_name_int(row, "max_work_nodes", sEnterprises[slotId][E_ENT_MAX_WORK_NODES]);
            cache_get_value_name_int(row, "interior", sEnterprises[slotId][E_ENT_INTERIOR]);
            cache_get_value_name_int(row, "virtual_world", sEnterprises[slotId][E_ENT_VW]);
            cache_get_value_name_int(row, "pickup_model", sEnterprises[slotId][E_ENT_PICKUP_MODEL]);
            if (sEnterprises[slotId][E_ENT_MAX_WORK_NODES] <= 0)
            {
                sEnterprises[slotId][E_ENT_MAX_WORK_NODES] = DEFAULT_PLAYER_ENT_MAX_NODES;
            }
            if (sEnterprises[slotId][E_ENT_PICKUP_MODEL] <= 0)
            {
                sEnterprises[slotId][E_ENT_PICKUP_MODEL] = 1274;
            }
        }
        else
        {
            sEnterprises[slotId][E_ENT_IS_REGISTERED] = (sEnterprises[slotId][E_ENT_TYPE] != ENTERPRISE_CHOP_SHOP);
            sEnterprises[slotId][E_ENT_PROPERTY_ID] = 0;
            sEnterprises[slotId][E_ENT_MAX_WORK_NODES] = DEFAULT_PLAYER_ENT_MAX_NODES;
            sEnterprises[slotId][E_ENT_INTERIOR] = 0;
            sEnterprises[slotId][E_ENT_VW] = 0;
            sEnterprises[slotId][E_ENT_PICKUP_MODEL] = 1274;
        }

        if (sEnterprises[slotId][E_ENT_YIELD_ITEM_DEF_ID] <= 0 &&
            Internal_IsPrimaryEnterpriseType(sEnterprises[slotId][E_ENT_TYPE]))
        {
            sEnterprises[slotId][E_ENT_YIELD_ITEM_DEF_ID] = Internal_GetPrimaryResourceItem(sEnterprises[slotId][E_ENT_TYPE]);
        }

        loadedCount++;
    }
    cache_delete(cache);

    foreach (new enterpriseId : EnterpriseIter)
    {
        new const warehouseSlot = Storage_FindByDbId(sEnterprises[enterpriseId][E_ENT_WAREHOUSE_DB_ID]);
        if (warehouseSlot != INVALID_STORAGE_SLOT)
        {
            sEnterprises[enterpriseId][E_ENT_WAREHOUSE_SLOT] = warehouseSlot;
        }
    }

    printf("%s [Systems/Crafting] Business registry loaded from MySQL (records: %d).",
        SERVER_LOG_PREFIX, loadedCount);
    return loadedCount;
}

static stock Internal_LoadWorkPointsSync()
{
    Iter_Init(WorkPointIter);
    for (new i = 0; i < MAX_ENTERPRISE_WORK_POINTS; i++)
    {
        sEnterpriseWorkPoints[i][E_EWP_PICKUP] = STREAMER_TAG_PICKUP:INVALID_STREAMER_ID;
        sEnterpriseWorkPoints[i][E_EWP_LABEL] = STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID;
        Internal_ResetWorkPoint(i);
    }

    if (!DB_IsConnected())
    {
        Internal_LoadBuiltinWorkPoints();
        return TOTAL_BUILTIN_WORK_POINTS;
    }

    sWorkPointsTableExists = false;
    new const Cache:tblCache = mysql_query(gMySQL,
        "SELECT COUNT(*) AS `cnt` FROM `information_schema`.`TABLES` WHERE `TABLE_SCHEMA` = DATABASE() AND `TABLE_NAME` = 'enterprise_work_points';",
        true);
    if (cache_is_valid(tblCache))
    {
        new tblCnt = 0;
        cache_get_value_name_int(0, "cnt", tblCnt);
        sWorkPointsTableExists = (tblCnt > 0);
        cache_delete(tblCache);
    }

    if (!sWorkPointsTableExists)
    {
        Internal_LoadBuiltinWorkPoints();
        return TOTAL_BUILTIN_WORK_POINTS;
    }

    sWorkPointsPhase15Schema = false;
    new const Cache:wpColCache = mysql_query(gMySQL,
        "SELECT COUNT(*) AS `cnt` FROM `information_schema`.`COLUMNS` WHERE `TABLE_SCHEMA` = DATABASE() AND `TABLE_NAME` = 'enterprise_work_points' AND `COLUMN_NAME` = 'object_model';",
        true);
    if (cache_is_valid(wpColCache))
    {
        new wpColCnt = 0;
        cache_get_value_name_int(0, "cnt", wpColCnt);
        sWorkPointsPhase15Schema = (wpColCnt > 0);
        cache_delete(wpColCache);
    }

    new Cache:wpCache;
    if (sWorkPointsPhase15Schema)
    {
        wpCache = mysql_query(gMySQL,
            "SELECT `id`, `enterprise_id`, `node_index`, `pos_x`, `pos_y`, `pos_z`, `interior`, `virtual_world`, `cooldown_sec`, IFNULL(`object_model`, 0) AS `object_model`, IFNULL(`output_item_id`, 0) AS `output_item_id` FROM `enterprise_work_points` ORDER BY `enterprise_id` ASC, `node_index` ASC;",
            true);
    }
    else
    {
        wpCache = mysql_query(gMySQL,
            "SELECT `id`, `enterprise_id`, `node_index`, `pos_x`, `pos_y`, `pos_z`, `interior`, `virtual_world`, `cooldown_sec` FROM `enterprise_work_points` ORDER BY `enterprise_id` ASC, `node_index` ASC;",
            true);
    }
    if (!cache_is_valid(wpCache))
    {
        Internal_LoadBuiltinWorkPoints();
        return TOTAL_BUILTIN_WORK_POINTS;
    }

    new rows = 0;
    cache_get_row_count(rows);
    new loaded = 0;
    for (new r = 0; r < rows; r++)
    {
        new const wpSlot = Iter_Free(WorkPointIter);
        if (wpSlot == INVALID_ITERATOR_SLOT)
        {
            break;
        }
        Iter_Add(WorkPointIter, wpSlot);
        Internal_ResetWorkPoint(wpSlot);

        sEnterpriseWorkPoints[wpSlot][E_EWP_VALID] = true;
        cache_get_value_name_int(r, "id", sEnterpriseWorkPoints[wpSlot][E_EWP_DB_ID]);
        if (sEnterpriseWorkPoints[wpSlot][E_EWP_DB_ID] >= sNextWorkPointDbId)
        {
            sNextWorkPointDbId = sEnterpriseWorkPoints[wpSlot][E_EWP_DB_ID] + 1;
        }
        cache_get_value_name_int(r, "enterprise_id", sEnterpriseWorkPoints[wpSlot][E_EWP_ENTERPRISE_DB_ID]);
        cache_get_value_name_int(r, "node_index", sEnterpriseWorkPoints[wpSlot][E_EWP_NODE_INDEX]);
        cache_get_value_name_float(r, "pos_x", sEnterpriseWorkPoints[wpSlot][E_EWP_POS_X]);
        cache_get_value_name_float(r, "pos_y", sEnterpriseWorkPoints[wpSlot][E_EWP_POS_Y]);
        cache_get_value_name_float(r, "pos_z", sEnterpriseWorkPoints[wpSlot][E_EWP_POS_Z]);
        cache_get_value_name_int(r, "interior", sEnterpriseWorkPoints[wpSlot][E_EWP_INTERIOR]);
        cache_get_value_name_int(r, "virtual_world", sEnterpriseWorkPoints[wpSlot][E_EWP_VW]);
        cache_get_value_name_int(r, "cooldown_sec", sEnterpriseWorkPoints[wpSlot][E_EWP_COOLDOWN_SEC]);
        if (sWorkPointsPhase15Schema)
        {
            cache_get_value_name_int(r, "object_model", sEnterpriseWorkPoints[wpSlot][E_EWP_OBJECT_MODEL]);
            cache_get_value_name_int(r, "output_item_id", sEnterpriseWorkPoints[wpSlot][E_EWP_OUTPUT_ITEM_ID]);
        }
        loaded++;
    }
    cache_delete(wpCache);

    printf("%s [Systems/Crafting] Enterprise work checkpoints loaded from MySQL (nodes: %d).",
        SERVER_LOG_PREFIX, loaded);
    return loaded;
}

static stock Internal_ResetRecipe(recipe_slot)
{
    sRecipes[recipe_slot][E_RECIPE_VALID] = false;
    sRecipes[recipe_slot][E_RECIPE_DB_ID] = 0;
    sRecipes[recipe_slot][E_RECIPE_OUTPUT_ITEM_ID] = 0;
    sRecipes[recipe_slot][E_RECIPE_OUTPUT_AMOUNT] = 0;
    sRecipes[recipe_slot][E_RECIPE_STATION] = CRAFT_STATION_NONE;
    sRecipes[recipe_slot][E_RECIPE_SKILL] = MAX_SKILL_TYPES;
    sRecipes[recipe_slot][E_RECIPE_MIN_SKILL_LEVEL] = 0;
    sRecipes[recipe_slot][E_RECIPE_TIME_SEC] = 1;
    sRecipes[recipe_slot][E_RECIPE_INPUT_COUNT] = 0;
    for (new i = 0; i < MAX_CRAFT_RECIPE_INPUTS; i++)
    {
        sRecipes[recipe_slot][E_RECIPE_INPUT_ITEM_ID][i] = 0;
        sRecipes[recipe_slot][E_RECIPE_INPUT_AMOUNT][i] = 0;
    }
}

static stock Internal_AddRecipeInput(recipe_slot, item_def_id, amount)
{
    new const inputCount = sRecipes[recipe_slot][E_RECIPE_INPUT_COUNT];
    if (inputCount < 0 || inputCount >= MAX_CRAFT_RECIPE_INPUTS)
    {
        return 0;
    }
    sRecipes[recipe_slot][E_RECIPE_INPUT_ITEM_ID][inputCount] = item_def_id;
    sRecipes[recipe_slot][E_RECIPE_INPUT_AMOUNT][inputCount] = amount;
    sRecipes[recipe_slot][E_RECIPE_INPUT_COUNT] = inputCount + 1;
    return 1;
}

static stock Internal_AddRecipe(
    dbId,
    outputItemId,
    outputAmount,
    E_CRAFT_STATION:station,
    E_SKILL_TYPE:skill,
    minSkill,
    craftTimeSec)
{
    new const recipeSlot = Iter_Free(RecipeIter);
    if (recipeSlot == INVALID_ITERATOR_SLOT)
    {
        return INVALID_CRAFT_RECIPE_SLOT;
    }

    Iter_Add(RecipeIter, recipeSlot);
    Internal_ResetRecipe(recipeSlot);

    sRecipes[recipeSlot][E_RECIPE_VALID] = true;
    sRecipes[recipeSlot][E_RECIPE_DB_ID] = dbId;
    sRecipes[recipeSlot][E_RECIPE_OUTPUT_ITEM_ID] = outputItemId;
    sRecipes[recipeSlot][E_RECIPE_OUTPUT_AMOUNT] = outputAmount;
    sRecipes[recipeSlot][E_RECIPE_STATION] = station;
    sRecipes[recipeSlot][E_RECIPE_SKILL] = skill;
    sRecipes[recipeSlot][E_RECIPE_MIN_SKILL_LEVEL] = minSkill;
    sRecipes[recipeSlot][E_RECIPE_TIME_SEC] = (craftTimeSec > 0) ? craftTimeSec : 1;
    return recipeSlot;
}

static stock Internal_SeedFallbackRecipes()
{
    for (new i = 0; i < MAX_CRAFT_RECIPES; i++)
    {
        Internal_ResetRecipe(i);
    }
    Iter_Init(RecipeIter);

    for (new idx = 0; idx < TOTAL_FALLBACK_RECIPES; idx++)
    {
        new const recipeSlot = Internal_AddRecipe(
            sFallbackRecipeMeta[idx][E_FR_DB_ID],
            sFallbackRecipeMeta[idx][E_FR_OUTPUT_ITEM_ID],
            sFallbackRecipeMeta[idx][E_FR_OUTPUT_AMOUNT],
            sFallbackRecipeMeta[idx][E_FR_STATION],
            sFallbackRecipeMeta[idx][E_FR_SKILL],
            sFallbackRecipeMeta[idx][E_FR_MIN_SKILL],
            sFallbackRecipeMeta[idx][E_FR_TIME_SEC]);

        if (recipeSlot == INVALID_CRAFT_RECIPE_SLOT)
        {
            break;
        }
    }

    for (new i = 0; i < TOTAL_FALLBACK_RECIPE_INPUTS; i++)
    {
        new const recipeDbId = sFallbackRecipeInputs[i][0];
        foreach (new recipeSlot : RecipeIter)
        {
            if (sRecipes[recipeSlot][E_RECIPE_DB_ID] == recipeDbId)
            {
                Internal_AddRecipeInput(recipeSlot, sFallbackRecipeInputs[i][1], sFallbackRecipeInputs[i][2]);
                break;
            }
        }
    }
    return 1;
}

static stock Internal_LoadRecipesSync()
{
    for (new i = 0; i < MAX_CRAFT_RECIPES; i++)
    {
        Internal_ResetRecipe(i);
    }
    Iter_Init(RecipeIter);

    if (!DB_IsConnected())
    {
        Internal_SeedFallbackRecipes();
        printf("%s [Systems/Crafting] MySQL is unavailable: the built-in set of recipes has been loaded (%d pcs.).",
            SERVER_LOG_PREFIX, TOTAL_FALLBACK_RECIPES);
        return TOTAL_FALLBACK_RECIPES;
    }

    // –‡ÁÂ¯ÂÌÌ˚È ÒËÌıÓÌÌ˚È Á‡ÔÓÒ ÒÚÓ„Ó ‚ÌÛÚË OnGameModeInit
    new const Cache:recipeCache = mysql_query(gMySQL,
        "SELECT `id`, `output_item_id`, `output_amount`, `station_type`, IFNULL(`required_skill`, '') AS `required_skill`, `min_skill_level`, `craft_time_sec` FROM `craft_recipes` ORDER BY `id` ASC;",
        true);

    if (!cache_is_valid(recipeCache))
    {
        Internal_SeedFallbackRecipes();
        printf("%s [Systems/Crafting] [WARN] Failed to read craft_recipes: built-in set loaded.",
            SERVER_LOG_PREFIX);
        return TOTAL_FALLBACK_RECIPES;
    }

    new recipeRows = 0;
    cache_get_row_count(recipeRows);
    new loadedRecipes = 0;

    for (new row = 0; row < recipeRows; row++)
    {
        new dbId, outputItemId, outputAmount, minSkill, craftTime;
        new stationStr[24], skillStr[32];

        cache_get_value_name_int(row, "id", dbId);
        cache_get_value_name_int(row, "output_item_id", outputItemId);
        cache_get_value_name_int(row, "output_amount", outputAmount);
        cache_get_value_name(row, "station_type", stationStr, sizeof(stationStr));
        cache_get_value_name(row, "required_skill", skillStr, sizeof(skillStr));
        cache_get_value_name_int(row, "min_skill_level", minSkill);
        cache_get_value_name_int(row, "craft_time_sec", craftTime);

        new const recipeSlot = Internal_AddRecipe(
            dbId,
            outputItemId,
            outputAmount,
            Internal_ParseStationType(stationStr),
            Skills_FindByColumnName(skillStr),
            minSkill,
            craftTime);

        if (recipeSlot != INVALID_CRAFT_RECIPE_SLOT)
        {
            loadedRecipes++;
        }
    }
    cache_delete(recipeCache);

    // «‡„ÛÁÍ‡ ‚ıÓ‰Ì˚ı ËÌ„Â‰ËÂÌÚÓ‚
    new const Cache:inputCache = mysql_query(gMySQL,
        "SELECT `recipe_id`, `input_item_id`, `input_amount` FROM `craft_recipe_inputs` ORDER BY `recipe_id` ASC;",
        true);

    if (cache_is_valid(inputCache))
    {
        new inputRows = 0;
        cache_get_row_count(inputRows);

        for (new row = 0; row < inputRows; row++)
        {
            new recipeDbId, inputItemId, inputAmount;
            cache_get_value_name_int(row, "recipe_id", recipeDbId);
            cache_get_value_name_int(row, "input_item_id", inputItemId);
            cache_get_value_name_int(row, "input_amount", inputAmount);

            foreach (new recipeSlot : RecipeIter)
            {
                if (sRecipes[recipeSlot][E_RECIPE_DB_ID] == recipeDbId)
                {
                    Internal_AddRecipeInput(recipeSlot, inputItemId, inputAmount);
                    break;
                }
            }
        }
        cache_delete(inputCache);
    }

    new bool:hasProcessedMetalRecipe = false;
    foreach (new rSlot : RecipeIter)
    {
        if (sRecipes[rSlot][E_RECIPE_VALID] && sRecipes[rSlot][E_RECIPE_OUTPUT_ITEM_ID] == 75)
        {
            hasProcessedMetalRecipe = true;
            break;
        }
    }
    if (!hasProcessedMetalRecipe)
    {
        new const pmSlot = Internal_AddRecipe(93, 75, 2, CRAFT_STATION_FACTORY_METALLURGY, SKILL_METALLURGY, 50, 10);
        if (pmSlot != INVALID_CRAFT_RECIPE_SLOT)
        {
            Internal_AddRecipeInput(pmSlot, 77, 2);
            loadedRecipes++;
        }
    }

    printf("%s [Systems/Crafting] Crafting recipes loaded from MySQL (recipes: %d).",
        SERVER_LOG_PREFIX, loadedRecipes);
    return loadedRecipes;
}

// =============================================================================
//  5. œ”¡À»◊Õ€… API –≈≈—“–¿ œ–≈ƒœ–»ﬂ“»… (Enterprise_*)
// =============================================================================

stock bool:Enterprise_IsValid(enterprise_id)
{
    return (enterprise_id >= 0 && enterprise_id < MAX_ENTERPRISES &&
            sEnterprises[enterprise_id][E_ENT_VALID]);
}

stock Enterprise_GetDbId(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    return sEnterprises[enterprise_id][E_ENT_DB_ID];
}

stock Enterprise_FindByDbId(db_enterprise_id)
{
    if (db_enterprise_id <= 0)
    {
        return INVALID_ENTERPRISE_ID;
    }
    foreach (new enterpriseId : EnterpriseIter)
    {
        if (sEnterprises[enterpriseId][E_ENT_VALID] &&
            sEnterprises[enterpriseId][E_ENT_DB_ID] == db_enterprise_id)
        {
            return enterpriseId;
        }
    }
    return INVALID_ENTERPRISE_ID;
}

stock Enterprise_GetName(enterprise_id, output[], len = sizeof(output))
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        output[0] = '\0';
        return 0;
    }
    format(output, len, "%s", sEnterprises[enterprise_id][E_ENT_NAME]);
    return 1;
}

stock E_ENTERPRISE_TYPE:Enterprise_GetType(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return ENTERPRISE_NONE;
    }
    return sEnterprises[enterprise_id][E_ENT_TYPE];
}

stock E_ENTERPRISE_OWNERSHIP:Enterprise_GetOwnership(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return ENTERPRISE_OWN_UNOWNED;
    }
    return sEnterprises[enterprise_id][E_ENT_OWNERSHIP];
}

stock Enterprise_GetOwnerCharId(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    return sEnterprises[enterprise_id][E_ENT_OWNER_CHAR_ID];
}

stock Enterprise_GetWarehouseDbId(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    return sEnterprises[enterprise_id][E_ENT_WAREHOUSE_DB_ID];
}

stock Enterprise_GetWarehouseSlot(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return INVALID_STORAGE_SLOT;
    }

    new slotId = sEnterprises[enterprise_id][E_ENT_WAREHOUSE_SLOT];
    if (Storage_IsValidSlot(slotId))
    {
        return slotId;
    }

    slotId = Storage_FindByDbId(sEnterprises[enterprise_id][E_ENT_WAREHOUSE_DB_ID]);
    if (slotId == INVALID_STORAGE_SLOT && DB_IsConnected())
    {
        slotId = Storage_Load(
            sEnterprises[enterprise_id][E_ENT_WAREHOUSE_DB_ID],
            STORAGE_ENTERPRISE_WAREHOUSE,
            Enterprise_GetDbId(enterprise_id),
            100000000,
            100000000);
    }

    sEnterprises[enterprise_id][E_ENT_WAREHOUSE_SLOT] = slotId;
    return slotId;
}

stock Enterprise_GetReserve(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    return sEnterprises[enterprise_id][E_ENT_RESERVE_USD];
}

// ¿‰ÏËÌËÒÚ‡ÚË‚Ì‡ˇ ‚˚‰‡˜‡ ÔÂ‰ÔËˇÚËˇ Ë„ÓÍÛ (‘‡Á‡ 10). œÓ‚ÂÍ‡ RBAC ó ‚ mod_admin.
stock bool:Enterprise_AdminAssignByDbId(db_enterprise_id, owner_char_id)
{
    new const slot = Enterprise_FindByDbId(db_enterprise_id);
    if (slot == INVALID_ENTERPRISE_ID || owner_char_id <= 0)
    {
        return false;
    }

    sEnterprises[slot][E_ENT_OWNERSHIP] = ENTERPRISE_OWN_PRIVATE;
    sEnterprises[slot][E_ENT_OWNER_CHAR_ID] = owner_char_id;
    sEnterprises[slot][E_ENT_OWNER_ORG_ID] = 0;
    sEnterprises[slot][E_ENT_AUCTION_PRICE_USD] = 0;

    if (DB_IsConnected())
    {
        new query[256];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprises` SET `ownership` = 'PRIVATE', `owner_char_id` = %d, `owner_org_id` = NULL, `auction_price_usd` = NULL WHERE `id` = %d;",
            owner_char_id, db_enterprise_id);
        mysql_tquery(gMySQL, query);
    }
    return true;
}

stock bool:Enterprise_AdminClearByDbId(db_enterprise_id)
{
    new const slot = Enterprise_FindByDbId(db_enterprise_id);
    if (slot == INVALID_ENTERPRISE_ID)
    {
        return false;
    }

    sEnterprises[slot][E_ENT_OWNERSHIP] = ENTERPRISE_OWN_UNOWNED;
    sEnterprises[slot][E_ENT_OWNER_CHAR_ID] = 0;
    sEnterprises[slot][E_ENT_OWNER_ORG_ID] = 0;
    sEnterprises[slot][E_ENT_AUCTION_PRICE_USD] = 0;

    if (DB_IsConnected())
    {
        new query[256];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprises` SET `ownership` = 'UNOWNED', `owner_char_id` = NULL, `owner_org_id` = NULL, `auction_price_usd` = NULL WHERE `id` = %d;",
            db_enterprise_id);
        mysql_tquery(gMySQL, query);
    }
    return true;
}

stock Enterprise_GetNameByDbId(db_enterprise_id, output[], len = sizeof(output))
{
    output[0] = EOS;
    new const slot = Enterprise_FindByDbId(db_enterprise_id);
    if (slot == INVALID_ENTERPRISE_ID)
    {
        return 0;
    }
    return Enterprise_GetName(slot, output, len);
}

stock Enterprise_GetCount()
{
    new count = 0;
    foreach (new slot : EnterpriseIter)
    {
        if (sEnterprises[slot][E_ENT_VALID]) count++;
    }
    return count;
}

stock Enterprise_GetDbIdByIndex(index)
{
    new current = 0;
    foreach (new slot : EnterpriseIter)
    {
        if (!sEnterprises[slot][E_ENT_VALID]) continue;
        if (current == index) return sEnterprises[slot][E_ENT_DB_ID];
        current++;
    }
    return 0;
}

stock Enterprise_AddReserve(enterprise_id, amount)
{
    if (!Enterprise_IsValid(enterprise_id) || amount <= 0)
    {
        return 0;
    }

    sEnterprises[enterprise_id][E_ENT_RESERVE_USD] += amount;
    Internal_RefreshEnterpriseLabel(enterprise_id);

    if (DB_IsConnected())
    {
        new query[192];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprises` SET `reserve_usd` = `reserve_usd` + %d WHERE `id` = %d;",
            amount,
            sEnterprises[enterprise_id][E_ENT_DB_ID]);
        mysql_tquery(gMySQL, query);
    }
    return 1;
}

stock bool:Enterprise_TakeReserve(enterprise_id, amount)
{
    if (!Enterprise_IsValid(enterprise_id) || amount <= 0)
    {
        return false;
    }
    if (sEnterprises[enterprise_id][E_ENT_RESERVE_USD] < amount)
    {
        return false;
    }

    sEnterprises[enterprise_id][E_ENT_RESERVE_USD] -= amount;
    Internal_RefreshEnterpriseLabel(enterprise_id);

    if (DB_IsConnected())
    {
        new query[224];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprises` SET `reserve_usd` = `reserve_usd` - %d WHERE `id` = %d AND `reserve_usd` >= %d;",
            amount,
            sEnterprises[enterprise_id][E_ENT_DB_ID],
            amount);
        mysql_tquery(gMySQL, query);
    }
    return true;
}

stock Enterprise_GetWagePerKg(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    return sEnterprises[enterprise_id][E_ENT_WAGE_PER_KG_USD];
}

stock Enterprise_SetWagePerKg(enterprise_id, wageUsd)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    if (wageUsd < 1)
    {
        wageUsd = 1;
    }
    if (wageUsd > 1000)
    {
        wageUsd = 1000;
    }

    sEnterprises[enterprise_id][E_ENT_WAGE_PER_KG_USD] = wageUsd;
    Internal_RefreshEnterpriseLabel(enterprise_id);

    if (DB_IsConnected())
    {
        new query[160];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprises` SET `wage_per_kg_usd` = %d WHERE `id` = %d;",
            wageUsd,
            sEnterprises[enterprise_id][E_ENT_DB_ID]);
        mysql_tquery(gMySQL, query);
    }
    return 1;
}

stock Enterprise_GetAuctionPrice(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    return sEnterprises[enterprise_id][E_ENT_AUCTION_PRICE_USD];
}

stock Enterprise_GetPos(enterprise_id, &Float:x, &Float:y, &Float:z)
{
    x = 0.0;
    y = 0.0;
    z = 0.0;
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    x = sEnterprises[enterprise_id][E_ENT_POS_X];
    y = sEnterprises[enterprise_id][E_ENT_POS_Y];
    z = sEnterprises[enterprise_id][E_ENT_POS_Z];
    return 1;
}

stock bool:Enterprise_IsOwnedByPlayer(playerid, enterprise_id)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !Character_IsLoaded(playerid))
    {
        return false;
    }
    if (!Enterprise_IsValid(enterprise_id))
    {
        return false;
    }

    // Admin override via RBAC (ADMIN_PERM_ENT_EDIT or Root)
    if (CallLocalFunction("Admin_HasEntManageOverride", "d", playerid) != 0)
    {
        return true;
    }

    new const E_ENTERPRISE_OWNERSHIP:ownType = Enterprise_GetOwnership(enterprise_id);
    if (ownType == ENTERPRISE_OWN_PRIVATE)
    {
        new const ownerCharId = Enterprise_GetOwnerCharId(enterprise_id);
        if (ownerCharId > 0 && ownerCharId == Character_GetId(playerid))
        {
            return true;
        }
    }

    new const ownerOrgId = sEnterprises[enterprise_id][E_ENT_OWNER_ORG_ID];
    if ((ownType == ENTERPRISE_OWN_ORG_OWNED || ownType == ENTERPRISE_OWN_STATE || ownType == ENTERPRISE_OWN_PRIVATE) &&
        ownerOrgId > 0 && ownerOrgId == Character_GetOrgId(playerid))
    {
        if (CallLocalFunction("Organizations_CanManageEnterprise", "dd", playerid, ownerOrgId) != 0)
        {
            return true;
        }
    }
    return false;
}

stock Enterprise_SetPrivateOwner(enterprise_id, owner_char_id)
{
    if (!Enterprise_IsValid(enterprise_id) || owner_char_id <= 0)
    {
        return 0;
    }

    sEnterprises[enterprise_id][E_ENT_OWNERSHIP] = ENTERPRISE_OWN_PRIVATE;
    sEnterprises[enterprise_id][E_ENT_OWNER_CHAR_ID] = owner_char_id;
    sEnterprises[enterprise_id][E_ENT_OWNER_ORG_ID] = 0;
    sEnterprises[enterprise_id][E_ENT_AUCTION_PRICE_USD] = 0;
    Internal_RefreshEnterpriseLabel(enterprise_id);

    if (DB_IsConnected())
    {
        new query[192];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprises` SET `ownership` = 'PRIVATE', `owner_char_id` = %d, `owner_org_id` = NULL, `auction_price_usd` = NULL WHERE `id` = %d;",
            owner_char_id,
            sEnterprises[enterprise_id][E_ENT_DB_ID]);
        mysql_tquery(gMySQL, query);
    }
    return 1;
}

stock bool:Enterprise_TransferToChar(enterprise_id, new_owner_char_id)
{
    if (!Enterprise_IsValid(enterprise_id) || new_owner_char_id <= 0)
    {
        return false;
    }

    sEnterprises[enterprise_id][E_ENT_OWNERSHIP] = ENTERPRISE_OWN_PRIVATE;
    sEnterprises[enterprise_id][E_ENT_OWNER_CHAR_ID] = new_owner_char_id;
    sEnterprises[enterprise_id][E_ENT_OWNER_ORG_ID] = 0;
    sEnterprises[enterprise_id][E_ENT_AUCTION_PRICE_USD] = 0;
    Internal_RefreshEnterpriseLabel(enterprise_id);

    if (DB_IsConnected())
    {
        new query[224];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprises` SET `ownership` = 'PRIVATE', `owner_char_id` = %d, `owner_org_id` = NULL, `auction_price_usd` = NULL WHERE `id` = %d;",
            new_owner_char_id,
            sEnterprises[enterprise_id][E_ENT_DB_ID]);
        mysql_tquery(gMySQL, query);
    }
    return true;
}

stock bool:Enterprise_ReleaseToAuction(enterprise_id, auction_price_usd = 250000)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return false;
    }
    if (auction_price_usd < 50000)
    {
        auction_price_usd = 250000;
    }

    sEnterprises[enterprise_id][E_ENT_OWNERSHIP] = ENTERPRISE_OWN_UNOWNED;
    sEnterprises[enterprise_id][E_ENT_OWNER_CHAR_ID] = 0;
    sEnterprises[enterprise_id][E_ENT_OWNER_ORG_ID] = 0;
    sEnterprises[enterprise_id][E_ENT_AUCTION_PRICE_USD] = auction_price_usd;
    Internal_RefreshEnterpriseLabel(enterprise_id);

    if (DB_IsConnected())
    {
        new query[224];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprises` SET `ownership` = 'UNOWNED', `owner_char_id` = NULL, `owner_org_id` = NULL, `auction_price_usd` = %d WHERE `id` = %d;",
            auction_price_usd,
            sEnterprises[enterprise_id][E_ENT_DB_ID]);
        mysql_tquery(gMySQL, query);
    }
    return true;
}

stock Enterprise_FindNearest(playerid, Float:radius)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !IsPlayerConnected(playerid))
    {
        return INVALID_ENTERPRISE_ID;
    }

    new const pInt = GetPlayerInterior(playerid);
    new const pVw = GetPlayerVirtualWorld(playerid);
    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);

    new bestEnterprise = INVALID_ENTERPRISE_ID;
    new Float:bestDistance = radius + 0.001;

    foreach (new enterpriseId : EnterpriseIter)
    {
        if (!sEnterprises[enterpriseId][E_ENT_VALID])
        {
            continue;
        }
        if (sEnterprises[enterpriseId][E_ENT_INTERIOR] != pInt ||
            sEnterprises[enterpriseId][E_ENT_VW] != pVw)
        {
            continue;
        }

        new const Float:dx = px - sEnterprises[enterpriseId][E_ENT_POS_X];
        new const Float:dy = py - sEnterprises[enterpriseId][E_ENT_POS_Y];
        new const Float:dz = pz - sEnterprises[enterpriseId][E_ENT_POS_Z];
        new const Float:distance = floatsqroot((dx * dx) + (dy * dy));

        if (distance <= bestDistance && (dz > -60.0 && dz < 60.0))
        {
            bestDistance = distance;
            bestEnterprise = enterpriseId;
        }
    }
    return bestEnterprise;
}

stock bool:Enterprise_IsPlayerNearWarehouse(playerid, enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return false;
    }
    if (GetPlayerInterior(playerid) != sEnterprises[enterprise_id][E_ENT_INTERIOR] ||
        GetPlayerVirtualWorld(playerid) != sEnterprises[enterprise_id][E_ENT_VW])
    {
        return false;
    }
    return Utils_IsPlayerNearPoint(
        playerid,
        ENTERPRISE_DELIVERY_RADIUS,
        sEnterprises[enterprise_id][E_ENT_POS_X],
        sEnterprises[enterprise_id][E_ENT_POS_Y],
        sEnterprises[enterprise_id][E_ENT_POS_Z]);
}

stock Enterprise_GetTypeTitleRu(E_ENTERPRISE_TYPE:type, output[], len = sizeof(output))
{
    return Internal_GetEnterpriseTypeTitleRu(type, output, len);
}

stock Enterprise_GetOwnershipTitleRu(E_ENTERPRISE_OWNERSHIP:ownership, output[], len = sizeof(output))
{
    return Internal_GetOwnershipTitleRu(ownership, output, len);
}

stock Enterprise_GetOwnerOrgId(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    return sEnterprises[enterprise_id][E_ENT_OWNER_ORG_ID];
}

stock E_ENTERPRISE_WORK_MODE:Enterprise_GetWorkMode(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return ENT_WORK_NONE;
    }
    return sEnterprises[enterprise_id][E_ENT_WORK_MODE];
}

stock Enterprise_GetVisualPreset(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return ENT_VISUAL_PRESET_ORE;
    }
    return sEnterprises[enterprise_id][E_ENT_VISUAL_PRESET];
}

stock bool:Enterprise_GetRequireTool(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return false;
    }
    return sEnterprises[enterprise_id][E_ENT_REQUIRE_TOOL];
}

stock Enterprise_GetWorkDurationSec(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 5;
    }
    return sEnterprises[enterprise_id][E_ENT_WORK_DURATION_SEC];
}

stock Enterprise_GetYieldItemDefId(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    return sEnterprises[enterprise_id][E_ENT_YIELD_ITEM_DEF_ID];
}

stock Enterprise_GetResolvedYieldItem(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    new itemDefId = sEnterprises[enterprise_id][E_ENT_YIELD_ITEM_DEF_ID];
    if (itemDefId <= 0)
    {
        itemDefId = Internal_GetPrimaryResourceItem(sEnterprises[enterprise_id][E_ENT_TYPE]);
    }
    return itemDefId;
}

stock Enterprise_GetYieldRange(enterprise_id, &minYield, &maxYield)
{
    minYield = 10;
    maxYield = 20;
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    minYield = sEnterprises[enterprise_id][E_ENT_YIELD_MIN_G];
    maxYield = sEnterprises[enterprise_id][E_ENT_YIELD_MAX_G];
    return 1;
}

stock Enterprise_GetWorkModeTitle(E_ENTERPRISE_WORK_MODE:mode, output[], len = sizeof(output))
{
    switch (mode)
    {
        case ENT_WORK_INVENTORY:  format(output, len, "INVENTORY (Harvest into Layer 1)");
        case ENT_WORK_CARRY_PROP: format(output, len, "CARRY_PROP (3D Carry to Warehouse)");
        default:                  format(output, len, "NONE (No Manual Extraction)");
    }
    return 1;
}

stock Enterprise_GetVisualPresetTitle(preset, output[], len = sizeof(output))
{
    switch (preset)
    {
        case ENT_VISUAL_PRESET_ORE:    format(output, len, "1: Ore / Rock (Pickaxe Anim)");
        case ENT_VISUAL_PRESET_TIMBER: format(output, len, "2: Timber / Log (Logging Anim)");
        case ENT_VISUAL_PRESET_HAY:    format(output, len, "3: Hay / Crop (Harvest Anim)");
        case ENT_VISUAL_PRESET_OIL:    format(output, len, "4: Oil Barrel / Canister (Pump Anim)");
        case ENT_VISUAL_PRESET_CRATE:  format(output, len, "5: Industrial Crate / Parts");
        default:                       format(output, len, "1: Ore / Rock");
    }
    return 1;
}

stock Enterprise_GetDefaultStorageLimits(E_ENTERPRISE_TYPE:type, &weight_g, &volume_ml)
{
    switch (type)
    {
        case ENTERPRISE_MINE_ORE, ENTERPRISE_OIL_RIG, ENTERPRISE_SAWMILL, ENTERPRISE_FARM,
             ENTERPRISE_REFINERY, ENTERPRISE_METALLURGY, ENTERPRISE_FACTORY:
        {
            weight_g = 500000000;
            volume_ml = 500000000;
        }
        case ENTERPRISE_RETAIL_SHOP, ENTERPRISE_GAS_STATION, ENTERPRISE_CHOP_SHOP:
        {
            weight_g = 100000000;
            volume_ml = 100000000;
        }
        default:
        {
            weight_g = 100000000;
            volume_ml = 100000000;
        }
    }
    return 1;
}

stock WorkPoint_CountForEnterprise(ent_db_id)
{
    if (ent_db_id <= 0)
    {
        return 0;
    }
    new count = 0;
    foreach (new wpSlot : WorkPointIter)
    {
        if (sEnterpriseWorkPoints[wpSlot][E_EWP_VALID] &&
            sEnterpriseWorkPoints[wpSlot][E_EWP_ENTERPRISE_DB_ID] == ent_db_id)
        {
            count++;
        }
    }
    return count;
}

stock WorkPoint_FindNearest(playerid, Float:radius = WORK_NODE_INTERACT_RADIUS)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !IsPlayerConnected(playerid))
    {
        return INVALID_WORK_POINT_SLOT;
    }

    new const pInt = GetPlayerInterior(playerid);
    new const pVw = GetPlayerVirtualWorld(playerid);
    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);

    new bestSlot = INVALID_WORK_POINT_SLOT;
    new Float:bestDist = radius + 0.001;

    foreach (new wpSlot : WorkPointIter)
    {
        if (!sEnterpriseWorkPoints[wpSlot][E_EWP_VALID])
        {
            continue;
        }
        if (sEnterpriseWorkPoints[wpSlot][E_EWP_INTERIOR] != pInt ||
            sEnterpriseWorkPoints[wpSlot][E_EWP_VW] != pVw)
        {
            continue;
        }
        new const Float:dx = px - sEnterpriseWorkPoints[wpSlot][E_EWP_POS_X];
        new const Float:dy = py - sEnterpriseWorkPoints[wpSlot][E_EWP_POS_Y];
        new const Float:dz = pz - sEnterpriseWorkPoints[wpSlot][E_EWP_POS_Z];
        new const Float:dist = floatsqroot((dx * dx) + (dy * dy) + (dz * dz));
        if (dist <= bestDist)
        {
            bestDist = dist;
            bestSlot = wpSlot;
        }
    }
    return bestSlot;
}

stock bool:WorkPoint_GetInfo(wp_slot, &db_id, &ent_db_id, &node_index, &cooldown_sec)
{
    db_id = 0;
    ent_db_id = 0;
    node_index = 0;
    cooldown_sec = 0;
    if (wp_slot < 0 || wp_slot >= MAX_ENTERPRISE_WORK_POINTS ||
        !sEnterpriseWorkPoints[wp_slot][E_EWP_VALID])
    {
        return false;
    }
    db_id = sEnterpriseWorkPoints[wp_slot][E_EWP_DB_ID];
    ent_db_id = sEnterpriseWorkPoints[wp_slot][E_EWP_ENTERPRISE_DB_ID];
    node_index = sEnterpriseWorkPoints[wp_slot][E_EWP_NODE_INDEX];
    cooldown_sec = sEnterpriseWorkPoints[wp_slot][E_EWP_COOLDOWN_SEC];
    return true;
}

stock bool:WorkPoint_GetPos(wp_slot, &Float:x, &Float:y, &Float:z, &interior, &vw)
{
    x = 0.0;
    y = 0.0;
    z = 0.0;
    interior = 0;
    vw = 0;
    if (wp_slot < 0 || wp_slot >= MAX_ENTERPRISE_WORK_POINTS ||
        !sEnterpriseWorkPoints[wp_slot][E_EWP_VALID])
    {
        return false;
    }
    x = sEnterpriseWorkPoints[wp_slot][E_EWP_POS_X];
    y = sEnterpriseWorkPoints[wp_slot][E_EWP_POS_Y];
    z = sEnterpriseWorkPoints[wp_slot][E_EWP_POS_Z];
    interior = sEnterpriseWorkPoints[wp_slot][E_EWP_INTERIOR];
    vw = sEnterpriseWorkPoints[wp_slot][E_EWP_VW];
    return true;
}

stock WorkPoint_GetSlotByEnterpriseAndOrder(ent_db_id, order_idx)
{
    if (ent_db_id <= 0 || order_idx < 0)
    {
        return INVALID_WORK_POINT_SLOT;
    }
    new seen = 0;
    foreach (new wpSlot : WorkPointIter)
    {
        if (sEnterpriseWorkPoints[wpSlot][E_EWP_VALID] &&
            sEnterpriseWorkPoints[wpSlot][E_EWP_ENTERPRISE_DB_ID] == ent_db_id)
        {
            if (seen == order_idx)
            {
                return wpSlot;
            }
            seen++;
        }
    }
    return INVALID_WORK_POINT_SLOT;
}

stock WorkPoint_GetEnterpriseCooldown(ent_db_id)
{
    if (ent_db_id > 0)
    {
        foreach (new wpSlot : WorkPointIter)
        {
            if (sEnterpriseWorkPoints[wpSlot][E_EWP_VALID] &&
                sEnterpriseWorkPoints[wpSlot][E_EWP_ENTERPRISE_DB_ID] == ent_db_id)
            {
                new const cd = sEnterpriseWorkPoints[wpSlot][E_EWP_COOLDOWN_SEC];
                return (cd >= 5 && cd <= 600) ? cd : 30;
            }
        }
        new const entSlot = Enterprise_FindByDbId(ent_db_id);
        if (Enterprise_IsValid(entSlot) && Enterprise_GetType(entSlot) == ENTERPRISE_OIL_RIG)
        {
            return 60;
        }
    }
    return 30;
}

stock WorkPoint_SetCooldownForEnterprise(ent_db_id, cooldown_sec)
{
    if (ent_db_id <= 0)
    {
        return 0;
    }
    if (cooldown_sec < 5) cooldown_sec = 5;
    if (cooldown_sec > 600) cooldown_sec = 600;

    new updated = 0;
    foreach (new wpSlot : WorkPointIter)
    {
        if (sEnterpriseWorkPoints[wpSlot][E_EWP_VALID] &&
            sEnterpriseWorkPoints[wpSlot][E_EWP_ENTERPRISE_DB_ID] == ent_db_id)
        {
            sEnterpriseWorkPoints[wpSlot][E_EWP_COOLDOWN_SEC] = cooldown_sec;
            Internal_UpdateWorkPointLabelText(wpSlot);
            updated++;
        }
    }

    if (DB_IsConnected() && sWorkPointsTableExists)
    {
        new query[192];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprise_work_points` SET `cooldown_sec` = %d WHERE `enterprise_id` = %d;",
            cooldown_sec, ent_db_id);
        mysql_tquery(gMySQL, query);
    }
    return updated;
}

stock bool:WorkPoint_SetNodeCooldown(wp_slot, cooldown_sec)
{
    if (wp_slot < 0 || wp_slot >= MAX_ENTERPRISE_WORK_POINTS ||
        !sEnterpriseWorkPoints[wp_slot][E_EWP_VALID])
    {
        return false;
    }
    if (cooldown_sec < 5) cooldown_sec = 5;
    if (cooldown_sec > 600) cooldown_sec = 600;

    sEnterpriseWorkPoints[wp_slot][E_EWP_COOLDOWN_SEC] = cooldown_sec;
    Internal_UpdateWorkPointLabelText(wp_slot);

    if (DB_IsConnected() && sWorkPointsTableExists && sEnterpriseWorkPoints[wp_slot][E_EWP_DB_ID] > 0)
    {
        new query[192];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprise_work_points` SET `cooldown_sec` = %d WHERE `id` = %d;",
            cooldown_sec, sEnterpriseWorkPoints[wp_slot][E_EWP_DB_ID]);
        mysql_tquery(gMySQL, query);
    }
    return true;
}

stock Enterprise_GetRequiredWorkTool(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    new const E_ENTERPRISE_TYPE:type = Enterprise_GetType(enterprise_id);
    new const preset = Enterprise_GetVisualPreset(enterprise_id);
    new toolDefId = Internal_GetRequiredToolItem(type);
    if (toolDefId <= 0)
    {
        toolDefId = Internal_GetRequiredToolForPreset(preset, type);
    }
    return toolDefId;
}

stock bool:Enterprise_IssueWorkTool(playerid, enterprise_id = INVALID_ENTERPRISE_ID)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Work Tool]: Your character has not been loaded yet.");
        return false;
    }
    if (!Character_IsAlive(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Work Tool]: A dead character cannot obtain work tools.");
        return false;
    }
    if (IsPlayerInAnyVehicle(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Work Tool]: Exit your vehicle to obtain a work tool.");
        return false;
    }
    if (Survival_IsCuffed(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Work Tool]: You cannot obtain a tool while handcuffed.");
        return false;
    }

    if (!Enterprise_IsValid(enterprise_id))
    {
        new const nearWp = WorkPoint_FindNearest(playerid, WORK_NODE_INTERACT_RADIUS + 4.0);
        if (nearWp != INVALID_WORK_POINT_SLOT)
        {
            enterprise_id = Enterprise_FindByDbId(sEnterpriseWorkPoints[nearWp][E_EWP_ENTERPRISE_DB_ID]);
        }
        if (!Enterprise_IsValid(enterprise_id))
        {
            enterprise_id = Enterprise_FindNearest(playerid, ENTERPRISE_WORK_RADIUS);
        }
    }

    if (!Enterprise_IsValid(enterprise_id))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Work Tool]: Stand at an extraction enterprise (Quarry, Oil Rig, Sawmill, or Farm) to obtain a work tool.");
        return false;
    }

    new const E_ENTERPRISE_TYPE:entType = Enterprise_GetType(enterprise_id);
    new const E_ENTERPRISE_WORK_MODE:workMode = Enterprise_GetWorkMode(enterprise_id);
    if (!Internal_IsPrimaryEnterpriseType(entType) && workMode == ENT_WORK_NONE)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Work Tool]: On-site extraction tools are only issued at primary extraction enterprises (Quarry, Oil Rig, Sawmill, Farm).");
        return false;
    }

    new toolDefId = Enterprise_GetRequiredWorkTool(enterprise_id);
    if (toolDefId <= 0 || !Item_IsValid(toolDefId))
    {
        toolDefId = 6; // Default Shovel (ID 6)
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot) || !Storage_AreItemsReady(layer1Slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Work Tool]: Your Layer 1 inventory is not ready yet.");
        return false;
    }

    new toolName[64], entName[64];
    Item_GetName(toolDefId, toolName, sizeof(toolName));
    Enterprise_GetName(enterprise_id, entName, sizeof(entName));

    if (Storage_CountItemInTree(layer1Slot, toolDefId) > 0)
    {
        new msg[160];
        format(msg, sizeof(msg),
            "[Work Tool]: You already have a %s (#%d) in your Layer 1 inventory.",
            toolName, toolDefId);
        SendClientMessage(playerid, COLOR_UI_INFO, msg);
        return false;
    }

    new const toolWeightG = Item_CalculateInstanceWeight(toolDefId, 1);
    new const toolVolumeMl = Item_CalculateInstanceVolume(toolDefId, 1);
    if ((Storage_GetCurrentWeight(layer1Slot) + toolWeightG) > Storage_GetMaxWeight(layer1Slot) ||
        (Storage_GetCurrentVolume(layer1Slot) + toolVolumeMl) > Storage_GetMaxVolume(layer1Slot))
    {
        new msg[192];
        format(msg, sizeof(msg),
            "[Work Tool]: Not enough free space in Layer 1 for %s (%d.%02d kg, %d.%02d L). Free up capacity first.",
            toolName,
            toolWeightG / 1000, (toolWeightG % 1000) / 10,
            toolVolumeMl / 1000, (toolVolumeMl % 1000) / 10);
        SendClientMessage(playerid, COLOR_UI_ERROR, msg);
        return false;
    }

    new const bool:alreadyClaimedFree = Character_HasClaimedFreeTool(playerid);
    new const toolPriceUsd = alreadyClaimedFree ? 50 : 0;

    if (toolPriceUsd > 0)
    {
        if (Character_GetPhysicalCashUsd(playerid) < toolPriceUsd)
        {
            new msg[192];
            format(msg, sizeof(msg),
                "[Work Tool]: You have already used your free starter tool claim. Issuing a replacement %s costs $%d USD cash.",
                toolName, toolPriceUsd);
            SendClientMessage(playerid, COLOR_UI_ERROR, msg);
            return false;
        }
        if (!Character_RemovePhysicalCashUsd(playerid, toolPriceUsd))
        {
            SendClientMessage(playerid, COLOR_UI_ERROR, "[Work Tool]: Failed to debit $50 USD cash from your inventory.");
            return false;
        }
    }

    new outItemSlot = INVALID_STORAGE_ITEM_SLOT;
    new const E_STORAGE_RESULT:addRes = Storage_AddItem(
        layer1Slot,
        toolDefId,
        1,
        0,
        100.0,
        0,
        0,
        "",
        outItemSlot);

    if (addRes != STORAGE_RES_OK)
    {
        if (toolPriceUsd > 0)
        {
            Character_AddPhysicalCashUsd(playerid, toolPriceUsd, CASH_FLAG_CLEAN);
        }
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Work Tool]: Failed to place the tool into your Layer 1 inventory.");
        return false;
    }

    Character_SyncLayer1Weapons(playerid);
    Survival_RecalculateEncumbrance(playerid);

    if (!alreadyClaimedFree)
    {
        Character_SetClaimedFreeTool(playerid, true);

        new msg[224], auditDetails[192];
        format(msg, sizeof(msg),
            "[Work Tool]: Issued %s (#%d) at %s for $0 (Free First-Time Starter Tool). Subsequent tools cost $50 USD.",
            toolName, toolDefId, entName);
        SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

        format(auditDetails, sizeof(auditDetails),
            "Claimed 1st-time free starter tool '%s' (#%d) at Enterprise #%d (%s).",
            toolName, toolDefId, Enterprise_GetDbId(enterprise_id), entName);
        Audit_Log(
            Character_GetId(playerid),
            "WORK_TOOL_FREE",
            "ENTERPRISE_TOOL_ISSUER",
            "PLAYER_LAYER1",
            toolDefId,
            1,
            auditDetails);
    }
    else
    {
        Enterprise_AddReserve(enterprise_id, toolPriceUsd);
        Internal_RefreshEnterpriseLabel(enterprise_id);

        new msg[224], auditDetails[192];
        format(msg, sizeof(msg),
            "[Work Tool]: Purchased %s (#%d) at %s for $%d USD (deposited into enterprise reserve).",
            toolName, toolDefId, entName, toolPriceUsd);
        SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

        format(auditDetails, sizeof(auditDetails),
            "Purchased on-site work tool '%s' (#%d) for $%d USD at Enterprise #%d (%s).",
            toolName, toolDefId, toolPriceUsd, Enterprise_GetDbId(enterprise_id), entName);
        Audit_Log(
            Character_GetId(playerid),
            "WORK_TOOL_BUY",
            "ENTERPRISE_TOOL_ISSUER",
            "PLAYER_LAYER1",
            toolDefId,
            toolPriceUsd,
            auditDetails);
    }
    return true;
}

stock WorkPoint_AddNode(ent_db_id, Float:x, Float:y, Float:z, interior = 0, vw = 0, cooldown_sec = 30, object_model = 0, output_item_id = 0)
{
    if (ent_db_id <= 0 || Enterprise_FindByDbId(ent_db_id) == INVALID_ENTERPRISE_ID)
    {
        return INVALID_WORK_POINT_SLOT;
    }

    new const wpSlot = Iter_Free(WorkPointIter);
    if (wpSlot == INVALID_ITERATOR_SLOT)
    {
        return INVALID_WORK_POINT_SLOT;
    }

    new maxNodeIdx = 0;
    foreach (new existing : WorkPointIter)
    {
        if (sEnterpriseWorkPoints[existing][E_EWP_VALID] &&
            sEnterpriseWorkPoints[existing][E_EWP_ENTERPRISE_DB_ID] == ent_db_id &&
            sEnterpriseWorkPoints[existing][E_EWP_NODE_INDEX] > maxNodeIdx)
        {
            maxNodeIdx = sEnterpriseWorkPoints[existing][E_EWP_NODE_INDEX];
        }
    }

    Iter_Add(WorkPointIter, wpSlot);
    Internal_ResetWorkPoint(wpSlot);

    new const dbId = sNextWorkPointDbId++;
    new const nodeIndex = maxNodeIdx + 1;

    sEnterpriseWorkPoints[wpSlot][E_EWP_VALID] = true;
    sEnterpriseWorkPoints[wpSlot][E_EWP_DB_ID] = dbId;
    sEnterpriseWorkPoints[wpSlot][E_EWP_ENTERPRISE_DB_ID] = ent_db_id;
    sEnterpriseWorkPoints[wpSlot][E_EWP_NODE_INDEX] = nodeIndex;
    sEnterpriseWorkPoints[wpSlot][E_EWP_POS_X] = x;
    sEnterpriseWorkPoints[wpSlot][E_EWP_POS_Y] = y;
    sEnterpriseWorkPoints[wpSlot][E_EWP_POS_Z] = z;
    sEnterpriseWorkPoints[wpSlot][E_EWP_INTERIOR] = interior;
    sEnterpriseWorkPoints[wpSlot][E_EWP_VW] = vw;
    sEnterpriseWorkPoints[wpSlot][E_EWP_COOLDOWN_SEC] = (cooldown_sec >= 5 && cooldown_sec <= 600) ? cooldown_sec : 30;
    sEnterpriseWorkPoints[wpSlot][E_EWP_AVAILABLE_AT_UNIX] = 0;
    sEnterpriseWorkPoints[wpSlot][E_EWP_OBJECT_MODEL] = (object_model > 0) ? object_model : 0;
    sEnterpriseWorkPoints[wpSlot][E_EWP_OUTPUT_ITEM_ID] = (output_item_id > 0) ? output_item_id : 0;

    Internal_RefreshWorkPointVisuals(wpSlot);

    if (DB_IsConnected() && sWorkPointsTableExists)
    {
        new query[384];
        if (sWorkPointsPhase15Schema)
        {
            mysql_format(gMySQL, query, sizeof(query),
                "INSERT INTO `enterprise_work_points` (`id`, `enterprise_id`, `node_index`, `pos_x`, `pos_y`, `pos_z`, `interior`, `virtual_world`, `cooldown_sec`, `object_model`, `output_item_id`) VALUES (%d, %d, %d, %.3f, %.3f, %.3f, %d, %d, %d, %d, %d);",
                dbId, ent_db_id, nodeIndex, x, y, z, interior, vw,
                sEnterpriseWorkPoints[wpSlot][E_EWP_COOLDOWN_SEC],
                sEnterpriseWorkPoints[wpSlot][E_EWP_OBJECT_MODEL],
                sEnterpriseWorkPoints[wpSlot][E_EWP_OUTPUT_ITEM_ID]);
        }
        else
        {
            mysql_format(gMySQL, query, sizeof(query),
                "INSERT INTO `enterprise_work_points` (`id`, `enterprise_id`, `node_index`, `pos_x`, `pos_y`, `pos_z`, `interior`, `virtual_world`, `cooldown_sec`) VALUES (%d, %d, %d, %.3f, %.3f, %.3f, %d, %d, %d);",
                dbId, ent_db_id, nodeIndex, x, y, z, interior, vw,
                sEnterpriseWorkPoints[wpSlot][E_EWP_COOLDOWN_SEC]);
        }
        mysql_tquery(gMySQL, query);
    }
    return wpSlot;
}

stock bool:WorkPoint_MoveNode(wp_slot, Float:x, Float:y, Float:z, interior = 0, vw = 0)
{
    if (wp_slot < 0 || wp_slot >= MAX_ENTERPRISE_WORK_POINTS ||
        !sEnterpriseWorkPoints[wp_slot][E_EWP_VALID])
    {
        return false;
    }

    sEnterpriseWorkPoints[wp_slot][E_EWP_POS_X] = x;
    sEnterpriseWorkPoints[wp_slot][E_EWP_POS_Y] = y;
    sEnterpriseWorkPoints[wp_slot][E_EWP_POS_Z] = z;
    sEnterpriseWorkPoints[wp_slot][E_EWP_INTERIOR] = interior;
    sEnterpriseWorkPoints[wp_slot][E_EWP_VW] = vw;
    Internal_RefreshWorkPointVisuals(wp_slot);

    if (DB_IsConnected() && sWorkPointsTableExists && sEnterpriseWorkPoints[wp_slot][E_EWP_DB_ID] > 0)
    {
        new query[256];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprise_work_points` SET `pos_x` = %.3f, `pos_y` = %.3f, `pos_z` = %.3f, `interior` = %d, `virtual_world` = %d WHERE `id` = %d;",
            x, y, z, interior, vw, sEnterpriseWorkPoints[wp_slot][E_EWP_DB_ID]);
        mysql_tquery(gMySQL, query);
    }
    return true;
}

stock bool:WorkPoint_SetNodeModelAndOutput(wp_slot, object_model, output_item_id)
{
    if (wp_slot < 0 || wp_slot >= MAX_ENTERPRISE_WORK_POINTS ||
        !sEnterpriseWorkPoints[wp_slot][E_EWP_VALID])
    {
        return false;
    }

    sEnterpriseWorkPoints[wp_slot][E_EWP_OBJECT_MODEL] = (object_model > 0) ? object_model : 0;
    sEnterpriseWorkPoints[wp_slot][E_EWP_OUTPUT_ITEM_ID] = (output_item_id > 0) ? output_item_id : 0;
    Internal_RefreshWorkPointVisuals(wp_slot);

    if (DB_IsConnected() && sWorkPointsTableExists && sWorkPointsPhase15Schema &&
        sEnterpriseWorkPoints[wp_slot][E_EWP_DB_ID] > 0)
    {
        new query[224];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprise_work_points` SET `object_model` = %d, `output_item_id` = %d WHERE `id` = %d;",
            sEnterpriseWorkPoints[wp_slot][E_EWP_OBJECT_MODEL],
            sEnterpriseWorkPoints[wp_slot][E_EWP_OUTPUT_ITEM_ID],
            sEnterpriseWorkPoints[wp_slot][E_EWP_DB_ID]);
        mysql_tquery(gMySQL, query);
    }
    return true;
}

stock WorkPoint_GetObjectModel(wp_slot)
{
    if (wp_slot < 0 || wp_slot >= MAX_ENTERPRISE_WORK_POINTS ||
        !sEnterpriseWorkPoints[wp_slot][E_EWP_VALID])
    {
        return 0;
    }
    return sEnterpriseWorkPoints[wp_slot][E_EWP_OBJECT_MODEL];
}

stock WorkPoint_GetOutputItemId(wp_slot)
{
    if (wp_slot < 0 || wp_slot >= MAX_ENTERPRISE_WORK_POINTS ||
        !sEnterpriseWorkPoints[wp_slot][E_EWP_VALID])
    {
        return 0;
    }
    return sEnterpriseWorkPoints[wp_slot][E_EWP_OUTPUT_ITEM_ID];
}

stock bool:Enterprise_IsRegistered(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return true;
    }
    return sEnterprises[enterprise_id][E_ENT_IS_REGISTERED];
}

stock Enterprise_GetPropertyId(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    return sEnterprises[enterprise_id][E_ENT_PROPERTY_ID];
}

stock Enterprise_GetMaxWorkNodes(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return DEFAULT_PLAYER_ENT_MAX_NODES;
    }
    new const maxNodes = sEnterprises[enterprise_id][E_ENT_MAX_WORK_NODES];
    return (maxNodes > 0) ? maxNodes : DEFAULT_PLAYER_ENT_MAX_NODES;
}

stock Enterprise_GetInterior(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    return sEnterprises[enterprise_id][E_ENT_INTERIOR];
}

stock Enterprise_GetVirtualWorld(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    return sEnterprises[enterprise_id][E_ENT_VW];
}

stock Enterprise_GetPickupModel(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 1274;
    }
    new const m = sEnterprises[enterprise_id][E_ENT_PICKUP_MODEL];
    return (m > 0) ? m : 1274;
}

stock Enterprise_CountOwnedByChar(char_id)
{
    if (char_id <= 0)
    {
        return 0;
    }
    new count = 0;
    foreach (new e : EnterpriseIter)
    {
        if (sEnterprises[e][E_ENT_VALID] &&
            sEnterprises[e][E_ENT_OWNERSHIP] == ENTERPRISE_OWN_PRIVATE &&
            sEnterprises[e][E_ENT_OWNER_CHAR_ID] == char_id)
        {
            count++;
        }
    }
    return count;
}

stock Enterprise_CountOwnedByOrg(org_id)
{
    if (org_id <= 0)
    {
        return 0;
    }
    new count = 0;
    foreach (new e : EnterpriseIter)
    {
        if (sEnterprises[e][E_ENT_VALID] &&
            sEnterprises[e][E_ENT_OWNERSHIP] == ENTERPRISE_OWN_ORG_OWNED &&
            sEnterprises[e][E_ENT_OWNER_ORG_ID] == org_id)
        {
            count++;
        }
    }
    return count;
}

stock bool:Enterprise_CheckClearance(Float:x, Float:y, Float:z, interior, vw, Float:min_dist, exclude_ent_id = INVALID_ENTERPRISE_ID)
{
    new excludeDbId = 0;
    if (Enterprise_IsValid(exclude_ent_id))
    {
        excludeDbId = sEnterprises[exclude_ent_id][E_ENT_DB_ID];
    }

    foreach (new e : EnterpriseIter)
    {
        if (!sEnterprises[e][E_ENT_VALID] || e == exclude_ent_id)
        {
            continue;
        }
        if (sEnterprises[e][E_ENT_INTERIOR] != interior ||
            sEnterprises[e][E_ENT_VW] != vw)
        {
            continue;
        }
        new const Float:d = Utils_GetDistance3D(
            x, y, z,
            sEnterprises[e][E_ENT_POS_X],
            sEnterprises[e][E_ENT_POS_Y],
            sEnterprises[e][E_ENT_POS_Z]);
        if (d < min_dist)
        {
            return false;
        }
    }

    foreach (new wp : WorkPointIter)
    {
        if (!sEnterpriseWorkPoints[wp][E_EWP_VALID])
        {
            continue;
        }
        if (excludeDbId > 0 && sEnterpriseWorkPoints[wp][E_EWP_ENTERPRISE_DB_ID] == excludeDbId)
        {
            continue;
        }
        if (sEnterpriseWorkPoints[wp][E_EWP_INTERIOR] != interior ||
            sEnterpriseWorkPoints[wp][E_EWP_VW] != vw)
        {
            continue;
        }
        new const Float:d = Utils_GetDistance3D(
            x, y, z,
            sEnterpriseWorkPoints[wp][E_EWP_POS_X],
            sEnterpriseWorkPoints[wp][E_EWP_POS_Y],
            sEnterpriseWorkPoints[wp][E_EWP_POS_Z]);
        if (d < min_dist)
        {
            return false;
        }
    }
    return true;
}

stock bool:Enterprise_SetName(enterprise_id, const new_name[])
{
    if (!Enterprise_IsValid(enterprise_id) || new_name[0] == EOS)
    {
        return false;
    }
    format(sEnterprises[enterprise_id][E_ENT_NAME], 64, "%s", new_name);
    Internal_RefreshEnterpriseLabel(enterprise_id);
    Internal_RefreshEnterpriseWorkPointVisuals(sEnterprises[enterprise_id][E_ENT_DB_ID]);

    if (DB_IsConnected())
    {
        new query[224];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprises` SET `name` = '%e' WHERE `id` = %d;",
            sEnterprises[enterprise_id][E_ENT_NAME],
            sEnterprises[enterprise_id][E_ENT_DB_ID]);
        mysql_tquery(gMySQL, query);
    }
    return true;
}

stock bool:Enterprise_SetPosition(enterprise_id, Float:x, Float:y, Float:z, interior = 0, vw = 0)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return false;
    }
    sEnterprises[enterprise_id][E_ENT_POS_X] = x;
    sEnterprises[enterprise_id][E_ENT_POS_Y] = y;
    sEnterprises[enterprise_id][E_ENT_POS_Z] = z;
    sEnterprises[enterprise_id][E_ENT_INTERIOR] = interior;
    sEnterprises[enterprise_id][E_ENT_VW] = vw;

    new const warehouseSlot = Enterprise_GetWarehouseSlot(enterprise_id);
    if (Storage_IsValidSlot(warehouseSlot))
    {
        Storage_SetWorldPosition(warehouseSlot, x, y, z, interior, vw);
    }

    Internal_RefreshEnterpriseLabel(enterprise_id);

    if (DB_IsConnected())
    {
        new query[256];
        if (sEnterprisePhase15Schema)
        {
            mysql_format(gMySQL, query, sizeof(query),
                "UPDATE `enterprises` SET `pos_x` = %.3f, `pos_y` = %.3f, `pos_z` = %.3f, `interior` = %d, `virtual_world` = %d WHERE `id` = %d;",
                x, y, z, interior, vw, sEnterprises[enterprise_id][E_ENT_DB_ID]);
        }
        else
        {
            mysql_format(gMySQL, query, sizeof(query),
                "UPDATE `enterprises` SET `pos_x` = %.3f, `pos_y` = %.3f, `pos_z` = %.3f WHERE `id` = %d;",
                x, y, z, sEnterprises[enterprise_id][E_ENT_DB_ID]);
        }
        mysql_tquery(gMySQL, query);
    }
    return true;
}

stock bool:Enterprise_SetPickupModel(enterprise_id, pickup_model)
{
    if (!Enterprise_IsValid(enterprise_id) || pickup_model <= 0)
    {
        return false;
    }
    sEnterprises[enterprise_id][E_ENT_PICKUP_MODEL] = pickup_model;
    Internal_RefreshEnterpriseLabel(enterprise_id);

    if (DB_IsConnected() && sEnterprisePhase15Schema)
    {
        new query[160];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprises` SET `pickup_model` = %d WHERE `id` = %d;",
            pickup_model, sEnterprises[enterprise_id][E_ENT_DB_ID]);
        mysql_tquery(gMySQL, query);
    }
    return true;
}

stock bool:Enterprise_SetWorkMode(enterprise_id, E_ENTERPRISE_WORK_MODE:work_mode)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return false;
    }
    sEnterprises[enterprise_id][E_ENT_WORK_MODE] = work_mode;
    Internal_RefreshEnterpriseLabel(enterprise_id);
    Internal_RefreshEnterpriseWorkPointVisuals(sEnterprises[enterprise_id][E_ENT_DB_ID]);

    if (DB_IsConnected() && sEnterpriseExtendedSchema)
    {
        new modeStr[16], query[192];
        Internal_WorkModeToString(work_mode, modeStr, sizeof(modeStr));
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprises` SET `work_mode` = '%e' WHERE `id` = %d;",
            modeStr, sEnterprises[enterprise_id][E_ENT_DB_ID]);
        mysql_tquery(gMySQL, query);
    }
    return true;
}

stock bool:Enterprise_SetYieldAndPreset(enterprise_id, yield_item_def_id, visual_preset)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return false;
    }
    if (yield_item_def_id > 0 && Item_IsValid(yield_item_def_id))
    {
        sEnterprises[enterprise_id][E_ENT_YIELD_ITEM_DEF_ID] = yield_item_def_id;
    }
    if (visual_preset >= 1 && visual_preset <= 5)
    {
        sEnterprises[enterprise_id][E_ENT_VISUAL_PRESET] = visual_preset;
    }
    Internal_RefreshEnterpriseLabel(enterprise_id);
    Internal_RefreshEnterpriseWorkPointVisuals(sEnterprises[enterprise_id][E_ENT_DB_ID]);

    if (DB_IsConnected() && sEnterpriseExtendedSchema)
    {
        new query[224];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprises` SET `yield_item_def_id` = %d, `visual_preset` = %d WHERE `id` = %d;",
            sEnterprises[enterprise_id][E_ENT_YIELD_ITEM_DEF_ID],
            sEnterprises[enterprise_id][E_ENT_VISUAL_PRESET],
            sEnterprises[enterprise_id][E_ENT_DB_ID]);
        mysql_tquery(gMySQL, query);
    }
    return true;
}

stock bool:WorkPoint_DeleteNode(wp_slot)
{
    if (wp_slot < 0 || wp_slot >= MAX_ENTERPRISE_WORK_POINTS ||
        !sEnterpriseWorkPoints[wp_slot][E_EWP_VALID])
    {
        return false;
    }

    new const dbId = sEnterpriseWorkPoints[wp_slot][E_EWP_DB_ID];
    Internal_ResetWorkPoint(wp_slot);
    Iter_Remove(WorkPointIter, wp_slot);

    if (DB_IsConnected() && sWorkPointsTableExists && dbId > 0)
    {
        new query[160];
        mysql_format(gMySQL, query, sizeof(query),
            "DELETE FROM `enterprise_work_points` WHERE `id` = %d;",
            dbId);
        mysql_tquery(gMySQL, query);
    }
    return true;
}

stock WorkPoint_DeleteAllForEnterprise(ent_db_id)
{
    if (ent_db_id <= 0)
    {
        return 0;
    }

    new removed = 0;
    for (new wpSlot = 0; wpSlot < MAX_ENTERPRISE_WORK_POINTS; wpSlot++)
    {
        if (sEnterpriseWorkPoints[wpSlot][E_EWP_VALID] &&
            sEnterpriseWorkPoints[wpSlot][E_EWP_ENTERPRISE_DB_ID] == ent_db_id)
        {
            Internal_ResetWorkPoint(wpSlot);
            Iter_Remove(WorkPointIter, wpSlot);
            removed++;
        }
    }

    if (DB_IsConnected() && sWorkPointsTableExists)
    {
        new query[160];
        mysql_format(gMySQL, query, sizeof(query),
            "DELETE FROM `enterprise_work_points` WHERE `enterprise_id` = %d;",
            ent_db_id);
        mysql_tquery(gMySQL, query);
    }
    return removed;
}

stock bool:WorkPoint_IsPlayerCarrying(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return false;
    }
    return sPlayerWorkState[playerid][E_PWS_IS_CARRYING];
}

stock bool:WorkPoint_IsPlayerHarvesting(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return false;
    }
    return sPlayerWorkState[playerid][E_PWS_IS_HARVESTING];
}

stock WorkPoint_CancelPlayerWork(playerid, bool:notify = false)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0;
    }

    new const bool:wasActive = (sPlayerWorkState[playerid][E_PWS_IS_HARVESTING] ||
                                sPlayerWorkState[playerid][E_PWS_IS_CARRYING]);

    if (IsPlayerConnected(playerid))
    {
        if (IsPlayerAttachedObjectSlotUsed(playerid, WORK_CARRY_ATTACH_INDEX))
        {
            RemovePlayerAttachedObject(playerid, WORK_CARRY_ATTACH_INDEX);
        }
        if (sPlayerWorkState[playerid][E_PWS_IS_CARRYING])
        {
            SetPlayerSpecialAction(playerid, SPECIAL_ACTION_NONE);
            DisablePlayerCheckpoint(playerid);
        }
        if (notify && wasActive)
        {
            SendClientMessage(playerid, COLOR_UI_WARNING,
                "[Work]: Your active work/carry cycle was interrupted and the cargo was dropped.");
        }
    }

    sPlayerWorkState[playerid][E_PWS_IS_HARVESTING] = false;
    sPlayerWorkState[playerid][E_PWS_IS_CARRYING] = false;
    sPlayerWorkState[playerid][E_PWS_TOKEN] = 0;
    sPlayerWorkState[playerid][E_PWS_ENT_SLOT] = INVALID_ENTERPRISE_ID;
    sPlayerWorkState[playerid][E_PWS_ENT_DB_ID] = 0;
    sPlayerWorkState[playerid][E_PWS_WP_SLOT] = INVALID_WORK_POINT_SLOT;
    sPlayerWorkState[playerid][E_PWS_ITEM_DEF_ID] = 0;
    sPlayerWorkState[playerid][E_PWS_YIELD_AMOUNT] = 0;
    sPlayerWorkState[playerid][E_PWS_VISUAL_PRESET] = ENT_VISUAL_PRESET_ORE;
    sPlayerWorkState[playerid][E_PWS_BREAKDOWN][0] = EOS;
    return 1;
}

stock Enterprise_CreateDynamic(
    const name[],
    E_ENTERPRISE_TYPE:type,
    E_ENTERPRISE_OWNERSHIP:ownership,
    owner_char_id,
    owner_org_id,
    reserve_usd,
    wage_per_kg_usd,
    auction_price_usd,
    max_weight_g,
    max_volume_ml,
    Float:pos_x,
    Float:pos_y,
    Float:pos_z,
    E_ENTERPRISE_WORK_MODE:work_mode,
    visual_preset,
    bool:require_tool,
    work_duration_sec,
    yield_item_def_id,
    yield_min_g,
    yield_max_g,
    bool:is_registered = true,
    property_id = 0,
    max_work_nodes = DEFAULT_PLAYER_ENT_MAX_NODES,
    interior = 0,
    vw = 0,
    pickup_model = 1274)
{
    new const slotId = Iter_Free(EnterpriseIter);
    if (slotId == INVALID_ITERATOR_SLOT)
    {
        return INVALID_ENTERPRISE_ID;
    }

    new const entDbId = sNextEnterpriseDbId++;
    new const storageSlot = Storage_Create(
        STORAGE_ENTERPRISE_WAREHOUSE,
        entDbId,
        (max_weight_g > 0) ? max_weight_g : 100000000,
        (max_volume_ml > 0) ? max_volume_ml : 100000000,
        false,
        0,
        pos_x,
        pos_y,
        pos_z,
        interior,
        vw);

    if (storageSlot == INVALID_STORAGE_SLOT)
    {
        return INVALID_ENTERPRISE_ID;
    }

    new const storageDbId = Storage_GetDbId(storageSlot);

    Iter_Add(EnterpriseIter, slotId);
    Internal_ResetEnterprise(slotId);

    sEnterprises[slotId][E_ENT_VALID] = true;
    sEnterprises[slotId][E_ENT_DB_ID] = entDbId;
    format(sEnterprises[slotId][E_ENT_NAME], 64, "%s", name);
    sEnterprises[slotId][E_ENT_TYPE] = type;
    sEnterprises[slotId][E_ENT_OWNERSHIP] = ownership;
    sEnterprises[slotId][E_ENT_OWNER_CHAR_ID] = (ownership == ENTERPRISE_OWN_PRIVATE) ? owner_char_id : 0;
    sEnterprises[slotId][E_ENT_OWNER_ORG_ID] = (ownership == ENTERPRISE_OWN_ORG_OWNED || ownership == ENTERPRISE_OWN_STATE) ? owner_org_id : 0;
    sEnterprises[slotId][E_ENT_WAREHOUSE_DB_ID] = storageDbId;
    sEnterprises[slotId][E_ENT_WAREHOUSE_SLOT] = storageSlot;
    sEnterprises[slotId][E_ENT_RESERVE_USD] = (reserve_usd >= 0) ? reserve_usd : 0;
    sEnterprises[slotId][E_ENT_WAGE_PER_KG_USD] = (wage_per_kg_usd >= 1) ? wage_per_kg_usd : 5;
    sEnterprises[slotId][E_ENT_POS_X] = pos_x;
    sEnterprises[slotId][E_ENT_POS_Y] = pos_y;
    sEnterprises[slotId][E_ENT_POS_Z] = pos_z;
    sEnterprises[slotId][E_ENT_AUCTION_PRICE_USD] = (auction_price_usd >= 0) ? auction_price_usd : 0;
    sEnterprises[slotId][E_ENT_WORK_MODE] = work_mode;
    sEnterprises[slotId][E_ENT_VISUAL_PRESET] = (visual_preset >= 1 && visual_preset <= 5) ? visual_preset : ENT_VISUAL_PRESET_ORE;
    sEnterprises[slotId][E_ENT_REQUIRE_TOOL] = require_tool;
    sEnterprises[slotId][E_ENT_WORK_DURATION_SEC] = (work_duration_sec >= 2 && work_duration_sec <= 30) ? work_duration_sec : 5;
    sEnterprises[slotId][E_ENT_YIELD_ITEM_DEF_ID] = (yield_item_def_id > 0) ? yield_item_def_id : Internal_GetPrimaryResourceItem(type);
    sEnterprises[slotId][E_ENT_YIELD_MIN_G] = (yield_min_g >= 1) ? yield_min_g : 10;
    sEnterprises[slotId][E_ENT_YIELD_MAX_G] = (yield_max_g >= sEnterprises[slotId][E_ENT_YIELD_MIN_G]) ? yield_max_g : sEnterprises[slotId][E_ENT_YIELD_MIN_G];
    sEnterprises[slotId][E_ENT_IS_REGISTERED] = is_registered;
    sEnterprises[slotId][E_ENT_PROPERTY_ID] = (property_id > 0) ? property_id : 0;
    sEnterprises[slotId][E_ENT_MAX_WORK_NODES] = (max_work_nodes > 0) ? max_work_nodes : DEFAULT_PLAYER_ENT_MAX_NODES;
    sEnterprises[slotId][E_ENT_INTERIOR] = interior;
    sEnterprises[slotId][E_ENT_VW] = vw;
    sEnterprises[slotId][E_ENT_PICKUP_MODEL] = (pickup_model > 0) ? pickup_model : 1274;

    Internal_RefreshEnterpriseLabel(slotId);

    if (DB_IsConnected())
    {
        new typeStr[24], ownStr[16], modeStr[16];
        new ownerCharSql[16], ownerOrgSql[16], auctionSql[16], propIdSql[16];

        Internal_EnterpriseTypeToString(type, typeStr, sizeof(typeStr));
        Internal_OwnershipToString(ownership, ownStr, sizeof(ownStr));
        Internal_WorkModeToString(work_mode, modeStr, sizeof(modeStr));

        if (sEnterprises[slotId][E_ENT_OWNER_CHAR_ID] > 0)
            format(ownerCharSql, sizeof(ownerCharSql), "%d", sEnterprises[slotId][E_ENT_OWNER_CHAR_ID]);
        else
            format(ownerCharSql, sizeof(ownerCharSql), "NULL");

        if (sEnterprises[slotId][E_ENT_OWNER_ORG_ID] > 0)
            format(ownerOrgSql, sizeof(ownerOrgSql), "%d", sEnterprises[slotId][E_ENT_OWNER_ORG_ID]);
        else
            format(ownerOrgSql, sizeof(ownerOrgSql), "NULL");

        if (sEnterprises[slotId][E_ENT_AUCTION_PRICE_USD] > 0)
            format(auctionSql, sizeof(auctionSql), "%d", sEnterprises[slotId][E_ENT_AUCTION_PRICE_USD]);
        else
            format(auctionSql, sizeof(auctionSql), "NULL");

        if (sEnterprises[slotId][E_ENT_PROPERTY_ID] > 0)
            format(propIdSql, sizeof(propIdSql), "%d", sEnterprises[slotId][E_ENT_PROPERTY_ID]);
        else
            format(propIdSql, sizeof(propIdSql), "NULL");

        new query[1280];
        if (sEnterprisePhase15Schema)
        {
            mysql_format(gMySQL, query, sizeof(query),
                "INSERT INTO `enterprises` (`id`, `name`, `enterprise_type`, `ownership`, `owner_char_id`, `owner_org_id`, `warehouse_storage_id`, `reserve_usd`, `wage_per_kg_usd`, `pos_x`, `pos_y`, `pos_z`, `auction_price_usd`, `work_mode`, `visual_preset`, `require_tool`, `work_duration_sec`, `yield_item_def_id`, `yield_min_g`, `yield_max_g`, `is_registered`, `property_id`, `max_work_nodes`, `interior`, `virtual_world`, `pickup_model`) VALUES (%d, '%e', '%e', '%e', %s, %s, %d, %d, %d, %.3f, %.3f, %.3f, %s, '%e', %d, %d, %d, %d, %d, %d, %d, %s, %d, %d, %d, %d);",
                entDbId,
                sEnterprises[slotId][E_ENT_NAME],
                typeStr,
                ownStr,
                ownerCharSql,
                ownerOrgSql,
                storageDbId,
                sEnterprises[slotId][E_ENT_RESERVE_USD],
                sEnterprises[slotId][E_ENT_WAGE_PER_KG_USD],
                pos_x, pos_y, pos_z,
                auctionSql,
                modeStr,
                sEnterprises[slotId][E_ENT_VISUAL_PRESET],
                sEnterprises[slotId][E_ENT_REQUIRE_TOOL] ? 1 : 0,
                sEnterprises[slotId][E_ENT_WORK_DURATION_SEC],
                sEnterprises[slotId][E_ENT_YIELD_ITEM_DEF_ID],
                sEnterprises[slotId][E_ENT_YIELD_MIN_G],
                sEnterprises[slotId][E_ENT_YIELD_MAX_G],
                sEnterprises[slotId][E_ENT_IS_REGISTERED] ? 1 : 0,
                propIdSql,
                sEnterprises[slotId][E_ENT_MAX_WORK_NODES],
                sEnterprises[slotId][E_ENT_INTERIOR],
                sEnterprises[slotId][E_ENT_VW],
                sEnterprises[slotId][E_ENT_PICKUP_MODEL]);
        }
        else if (sEnterpriseExtendedSchema)
        {
            if (type == ENTERPRISE_WORKBENCH_CHEM)
            {
                format(typeStr, sizeof(typeStr), "FACTORY");
            }
            mysql_format(gMySQL, query, sizeof(query),
                "INSERT INTO `enterprises` (`id`, `name`, `enterprise_type`, `ownership`, `owner_char_id`, `owner_org_id`, `warehouse_storage_id`, `reserve_usd`, `wage_per_kg_usd`, `pos_x`, `pos_y`, `pos_z`, `auction_price_usd`, `work_mode`, `visual_preset`, `require_tool`, `work_duration_sec`, `yield_item_def_id`, `yield_min_g`, `yield_max_g`) VALUES (%d, '%e', '%e', '%e', %s, %s, %d, %d, %d, %.3f, %.3f, %.3f, %s, '%e', %d, %d, %d, %d, %d, %d);",
                entDbId,
                sEnterprises[slotId][E_ENT_NAME],
                typeStr,
                ownStr,
                ownerCharSql,
                ownerOrgSql,
                storageDbId,
                sEnterprises[slotId][E_ENT_RESERVE_USD],
                sEnterprises[slotId][E_ENT_WAGE_PER_KG_USD],
                pos_x, pos_y, pos_z,
                auctionSql,
                modeStr,
                sEnterprises[slotId][E_ENT_VISUAL_PRESET],
                sEnterprises[slotId][E_ENT_REQUIRE_TOOL] ? 1 : 0,
                sEnterprises[slotId][E_ENT_WORK_DURATION_SEC],
                sEnterprises[slotId][E_ENT_YIELD_ITEM_DEF_ID],
                sEnterprises[slotId][E_ENT_YIELD_MIN_G],
                sEnterprises[slotId][E_ENT_YIELD_MAX_G]);
        }
        else
        {
            if (type == ENTERPRISE_WORKBENCH_CHEM)
            {
                format(typeStr, sizeof(typeStr), "FACTORY");
            }
            if (ownership == ENTERPRISE_OWN_ORG_OWNED)
            {
                format(ownStr, sizeof(ownStr), "PRIVATE");
            }
            mysql_format(gMySQL, query, sizeof(query),
                "INSERT INTO `enterprises` (`id`, `name`, `enterprise_type`, `ownership`, `owner_char_id`, `owner_org_id`, `warehouse_storage_id`, `reserve_usd`, `wage_per_kg_usd`, `pos_x`, `pos_y`, `pos_z`, `auction_price_usd`) VALUES (%d, '%e', '%e', '%e', %s, %s, %d, %d, %d, %.3f, %.3f, %.3f, %s);",
                entDbId,
                sEnterprises[slotId][E_ENT_NAME],
                typeStr,
                ownStr,
                ownerCharSql,
                ownerOrgSql,
                storageDbId,
                sEnterprises[slotId][E_ENT_RESERVE_USD],
                sEnterprises[slotId][E_ENT_WAGE_PER_KG_USD],
                pos_x, pos_y, pos_z,
                auctionSql);
        }
        mysql_pquery(gMySQL, query);
    }
    return slotId;
}

stock bool:Enterprise_UpdateDynamic(
    enterprise_id,
    const name[],
    E_ENTERPRISE_TYPE:type,
    E_ENTERPRISE_OWNERSHIP:ownership,
    owner_char_id,
    owner_org_id,
    reserve_usd,
    wage_per_kg_usd,
    auction_price_usd,
    max_weight_g,
    max_volume_ml,
    Float:pos_x,
    Float:pos_y,
    Float:pos_z,
    E_ENTERPRISE_WORK_MODE:work_mode,
    visual_preset,
    bool:require_tool,
    work_duration_sec,
    yield_item_def_id,
    yield_min_g,
    yield_max_g)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return false;
    }

    format(sEnterprises[enterprise_id][E_ENT_NAME], 64, "%s", name);
    sEnterprises[enterprise_id][E_ENT_TYPE] = type;
    sEnterprises[enterprise_id][E_ENT_OWNERSHIP] = ownership;
    sEnterprises[enterprise_id][E_ENT_OWNER_CHAR_ID] = (ownership == ENTERPRISE_OWN_PRIVATE) ? owner_char_id : 0;
    sEnterprises[enterprise_id][E_ENT_OWNER_ORG_ID] = (ownership == ENTERPRISE_OWN_ORG_OWNED || ownership == ENTERPRISE_OWN_STATE) ? owner_org_id : 0;
    sEnterprises[enterprise_id][E_ENT_RESERVE_USD] = (reserve_usd >= 0) ? reserve_usd : 0;
    sEnterprises[enterprise_id][E_ENT_WAGE_PER_KG_USD] = (wage_per_kg_usd >= 1) ? wage_per_kg_usd : 5;
    sEnterprises[enterprise_id][E_ENT_POS_X] = pos_x;
    sEnterprises[enterprise_id][E_ENT_POS_Y] = pos_y;
    sEnterprises[enterprise_id][E_ENT_POS_Z] = pos_z;
    sEnterprises[enterprise_id][E_ENT_AUCTION_PRICE_USD] = (auction_price_usd >= 0) ? auction_price_usd : 0;
    sEnterprises[enterprise_id][E_ENT_WORK_MODE] = work_mode;
    sEnterprises[enterprise_id][E_ENT_VISUAL_PRESET] = (visual_preset >= 1 && visual_preset <= 5) ? visual_preset : ENT_VISUAL_PRESET_ORE;
    sEnterprises[enterprise_id][E_ENT_REQUIRE_TOOL] = require_tool;
    sEnterprises[enterprise_id][E_ENT_WORK_DURATION_SEC] = (work_duration_sec >= 2 && work_duration_sec <= 30) ? work_duration_sec : 5;
    sEnterprises[enterprise_id][E_ENT_YIELD_ITEM_DEF_ID] = (yield_item_def_id > 0) ? yield_item_def_id : Internal_GetPrimaryResourceItem(type);
    sEnterprises[enterprise_id][E_ENT_YIELD_MIN_G] = (yield_min_g >= 1) ? yield_min_g : 10;
    sEnterprises[enterprise_id][E_ENT_YIELD_MAX_G] = (yield_max_g >= sEnterprises[enterprise_id][E_ENT_YIELD_MIN_G]) ? yield_max_g : sEnterprises[enterprise_id][E_ENT_YIELD_MIN_G];

    new const warehouseSlot = Enterprise_GetWarehouseSlot(enterprise_id);
    if (Storage_IsValidSlot(warehouseSlot))
    {
        if (max_weight_g > 0 && max_volume_ml > 0)
        {
            Storage_SetMaxLimits(warehouseSlot, max_weight_g, max_volume_ml);
        }
        Storage_SetWorldPosition(
            warehouseSlot,
            pos_x, pos_y, pos_z,
            sEnterprises[enterprise_id][E_ENT_INTERIOR],
            sEnterprises[enterprise_id][E_ENT_VW]);
    }

    Internal_RefreshEnterpriseLabel(enterprise_id);
    Internal_RefreshEnterpriseWorkPointVisuals(sEnterprises[enterprise_id][E_ENT_DB_ID]);

    if (DB_IsConnected())
    {
        new typeStr[24], ownStr[16], modeStr[16];
        new ownerCharSql[16], ownerOrgSql[16], auctionSql[16], propIdSql[16];

        Internal_EnterpriseTypeToString(type, typeStr, sizeof(typeStr));
        Internal_OwnershipToString(ownership, ownStr, sizeof(ownStr));
        Internal_WorkModeToString(work_mode, modeStr, sizeof(modeStr));

        if (sEnterprises[enterprise_id][E_ENT_OWNER_CHAR_ID] > 0)
            format(ownerCharSql, sizeof(ownerCharSql), "%d", sEnterprises[enterprise_id][E_ENT_OWNER_CHAR_ID]);
        else
            format(ownerCharSql, sizeof(ownerCharSql), "NULL");

        if (sEnterprises[enterprise_id][E_ENT_OWNER_ORG_ID] > 0)
            format(ownerOrgSql, sizeof(ownerOrgSql), "%d", sEnterprises[enterprise_id][E_ENT_OWNER_ORG_ID]);
        else
            format(ownerOrgSql, sizeof(ownerOrgSql), "NULL");

        if (sEnterprises[enterprise_id][E_ENT_AUCTION_PRICE_USD] > 0)
            format(auctionSql, sizeof(auctionSql), "%d", sEnterprises[enterprise_id][E_ENT_AUCTION_PRICE_USD]);
        else
            format(auctionSql, sizeof(auctionSql), "NULL");

        if (sEnterprises[enterprise_id][E_ENT_PROPERTY_ID] > 0)
            format(propIdSql, sizeof(propIdSql), "%d", sEnterprises[enterprise_id][E_ENT_PROPERTY_ID]);
        else
            format(propIdSql, sizeof(propIdSql), "NULL");

        new query[1280];
        if (sEnterprisePhase15Schema)
        {
            mysql_format(gMySQL, query, sizeof(query),
                "UPDATE `enterprises` SET `name` = '%e', `enterprise_type` = '%e', `ownership` = '%e', `owner_char_id` = %s, `owner_org_id` = %s, `reserve_usd` = %d, `wage_per_kg_usd` = %d, `pos_x` = %.3f, `pos_y` = %.3f, `pos_z` = %.3f, `auction_price_usd` = %s, `work_mode` = '%e', `visual_preset` = %d, `require_tool` = %d, `work_duration_sec` = %d, `yield_item_def_id` = %d, `yield_min_g` = %d, `yield_max_g` = %d, `is_registered` = %d, `property_id` = %s, `max_work_nodes` = %d, `interior` = %d, `virtual_world` = %d, `pickup_model` = %d WHERE `id` = %d;",
                sEnterprises[enterprise_id][E_ENT_NAME],
                typeStr,
                ownStr,
                ownerCharSql,
                ownerOrgSql,
                sEnterprises[enterprise_id][E_ENT_RESERVE_USD],
                sEnterprises[enterprise_id][E_ENT_WAGE_PER_KG_USD],
                pos_x, pos_y, pos_z,
                auctionSql,
                modeStr,
                sEnterprises[enterprise_id][E_ENT_VISUAL_PRESET],
                sEnterprises[enterprise_id][E_ENT_REQUIRE_TOOL] ? 1 : 0,
                sEnterprises[enterprise_id][E_ENT_WORK_DURATION_SEC],
                sEnterprises[enterprise_id][E_ENT_YIELD_ITEM_DEF_ID],
                sEnterprises[enterprise_id][E_ENT_YIELD_MIN_G],
                sEnterprises[enterprise_id][E_ENT_YIELD_MAX_G],
                sEnterprises[enterprise_id][E_ENT_IS_REGISTERED] ? 1 : 0,
                propIdSql,
                sEnterprises[enterprise_id][E_ENT_MAX_WORK_NODES],
                sEnterprises[enterprise_id][E_ENT_INTERIOR],
                sEnterprises[enterprise_id][E_ENT_VW],
                sEnterprises[enterprise_id][E_ENT_PICKUP_MODEL],
                sEnterprises[enterprise_id][E_ENT_DB_ID]);
        }
        else if (sEnterpriseExtendedSchema)
        {
            if (type == ENTERPRISE_WORKBENCH_CHEM)
            {
                format(typeStr, sizeof(typeStr), "FACTORY");
            }
            mysql_format(gMySQL, query, sizeof(query),
                "UPDATE `enterprises` SET `name` = '%e', `enterprise_type` = '%e', `ownership` = '%e', `owner_char_id` = %s, `owner_org_id` = %s, `reserve_usd` = %d, `wage_per_kg_usd` = %d, `pos_x` = %.3f, `pos_y` = %.3f, `pos_z` = %.3f, `auction_price_usd` = %s, `work_mode` = '%e', `visual_preset` = %d, `require_tool` = %d, `work_duration_sec` = %d, `yield_item_def_id` = %d, `yield_min_g` = %d, `yield_max_g` = %d WHERE `id` = %d;",
                sEnterprises[enterprise_id][E_ENT_NAME],
                typeStr,
                ownStr,
                ownerCharSql,
                ownerOrgSql,
                sEnterprises[enterprise_id][E_ENT_RESERVE_USD],
                sEnterprises[enterprise_id][E_ENT_WAGE_PER_KG_USD],
                pos_x, pos_y, pos_z,
                auctionSql,
                modeStr,
                sEnterprises[enterprise_id][E_ENT_VISUAL_PRESET],
                sEnterprises[enterprise_id][E_ENT_REQUIRE_TOOL] ? 1 : 0,
                sEnterprises[enterprise_id][E_ENT_WORK_DURATION_SEC],
                sEnterprises[enterprise_id][E_ENT_YIELD_ITEM_DEF_ID],
                sEnterprises[enterprise_id][E_ENT_YIELD_MIN_G],
                sEnterprises[enterprise_id][E_ENT_YIELD_MAX_G],
                sEnterprises[enterprise_id][E_ENT_DB_ID]);
        }
        else
        {
            if (type == ENTERPRISE_WORKBENCH_CHEM)
            {
                format(typeStr, sizeof(typeStr), "FACTORY");
            }
            if (ownership == ENTERPRISE_OWN_ORG_OWNED)
            {
                format(ownStr, sizeof(ownStr), "PRIVATE");
            }
            mysql_format(gMySQL, query, sizeof(query),
                "UPDATE `enterprises` SET `name` = '%e', `enterprise_type` = '%e', `ownership` = '%e', `owner_char_id` = %s, `owner_org_id` = %s, `reserve_usd` = %d, `wage_per_kg_usd` = %d, `pos_x` = %.3f, `pos_y` = %.3f, `pos_z` = %.3f, `auction_price_usd` = %s WHERE `id` = %d;",
                sEnterprises[enterprise_id][E_ENT_NAME],
                typeStr,
                ownStr,
                ownerCharSql,
                ownerOrgSql,
                sEnterprises[enterprise_id][E_ENT_RESERVE_USD],
                sEnterprises[enterprise_id][E_ENT_WAGE_PER_KG_USD],
                pos_x, pos_y, pos_z,
                auctionSql,
                sEnterprises[enterprise_id][E_ENT_DB_ID]);
        }
        mysql_tquery(gMySQL, query);
    }
    return true;
}

stock bool:Enterprise_DeleteDynamic(enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return false;
    }

    new const entDbId = sEnterprises[enterprise_id][E_ENT_DB_ID];
    new const storageDbId = sEnterprises[enterprise_id][E_ENT_WAREHOUSE_DB_ID];
    new const storageSlot = sEnterprises[enterprise_id][E_ENT_WAREHOUSE_SLOT];

    foreach (new p : Player)
    {
        if ((sPlayerWorkState[p][E_PWS_IS_HARVESTING] || sPlayerWorkState[p][E_PWS_IS_CARRYING]) &&
            (sPlayerWorkState[p][E_PWS_ENT_SLOT] == enterprise_id || sPlayerWorkState[p][E_PWS_ENT_DB_ID] == entDbId))
        {
            WorkPoint_CancelPlayerWork(p, true);
        }
    }

    WorkPoint_DeleteAllForEnterprise(entDbId);

    if (sEnterpriseLabel[enterprise_id] != STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID)
    {
        DestroyDynamic3DTextLabel(sEnterpriseLabel[enterprise_id]);
        sEnterpriseLabel[enterprise_id] = STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID;
    }
    if (sEnterprisePickup[enterprise_id] != STREAMER_TAG_PICKUP:INVALID_STREAMER_ID)
    {
        DestroyDynamicPickup(sEnterprisePickup[enterprise_id]);
        sEnterprisePickup[enterprise_id] = STREAMER_TAG_PICKUP:INVALID_STREAMER_ID;
    }

    if (Storage_IsValidSlot(storageSlot))
    {
        Storage_Unload(storageSlot);
    }

    if (DB_IsConnected() && entDbId > 0)
    {
        new query[256];
        mysql_format(gMySQL, query, sizeof(query),
            "DELETE FROM `enterprises` WHERE `id` = %d;", entDbId);
        mysql_tquery(gMySQL, query);

        if (storageDbId > 0)
        {
            mysql_format(gMySQL, query, sizeof(query),
                "DELETE FROM `storages` WHERE `id` = %d;", storageDbId);
            mysql_tquery(gMySQL, query);
        }
    }

    Internal_ResetEnterprise(enterprise_id);
    Iter_Remove(EnterpriseIter, enterprise_id);
    return true;
}

// =============================================================================
//  6. ¬Õ”“–≈ÕÕ»≈ ‘”Õ ÷»» ƒŒ¡€◊» » œ≈–≈ƒ¿◊» —€–‹ﬂ (static stock)
// =============================================================================

static stock Internal_MoveItemTreeToStorage(
    playerid,
    storage_slot,
    target_slot,
    def_id,
    max_amount,
    depth = 0)
{
    if (!Storage_IsValidSlot(storage_slot) || !Storage_IsValidSlot(target_slot) ||
        max_amount <= 0 || depth > MAX_NESTING_DEPTH)
    {
        return 0;
    }

    new remaining = max_amount;
    new itemSlot = Storage_GetFirstItemSlot(storage_slot);

    while (itemSlot != INVALID_STORAGE_ITEM_SLOT && remaining > 0)
    {
        new const nextItemSlot = Storage_GetNextItemSlot(itemSlot);
        new const itemDefId = Storage_GetItemDefId(itemSlot);

        if (itemDefId == def_id)
        {
            new const itemAmount = Storage_GetItemAmount(itemSlot);
            new const takeAmount = (itemAmount < remaining) ? itemAmount : remaining;

            if (takeAmount > 0 &&
                Storage_TransferItem(
                    playerid,
                    storage_slot,
                    itemSlot,
                    target_slot,
                    takeAmount,
                    Character_GetId(playerid)) == STORAGE_RES_OK)
            {
                remaining -= takeAmount;
            }
        }
        else
        {
            new const nestedSlot = Storage_GetItemNestedSlot(itemSlot);
            if (Storage_IsValidSlot(nestedSlot) && depth < MAX_NESTING_DEPTH)
            {
                new const movedAmount = Internal_MoveItemTreeToStorage(
                    playerid,
                    nestedSlot,
                    target_slot,
                    def_id,
                    remaining,
                    depth + 1);
                if (movedAmount > 0)
                {
                    remaining -= movedAmount;
                }
            }
        }
        itemSlot = nextItemSlot;
    }

    return (max_amount - remaining);
}

static stock Internal_GetWeaponInitialAmmo(item_def_id)
{
    new const gtaWeaponId = Item_GetGtaWeaponId(item_def_id);
    switch (gtaWeaponId)
    {
        case 22: return 17; // œËÒÚÓÎÂÚ 9mm
        case 23: return 17; // œËÒÚÓÎÂÚ Ò „ÎÛ¯ËÚÂÎÂÏ
        case 24: return 7;  // Desert Eagle
        case 25: return 8;  // œÓÏÔÓ‚˚È ‰Ó·Ó‚ËÍ
        case 26: return 2;  // Œ·ÂÁ
        case 27: return 8;  // SPAS-12
        case 28: return 32; // Micro Uzi
        case 29: return 30; // MP5
        case 30: return 30; // AK-47
        case 31: return 30; // M4
        case 32: return 32; // Tec-9
        case 33: return 10; // ŒıÓÚÌË˜¸ˇ ‚ËÌÚÓ‚Í‡
        case 34: return 10; // —Ì‡ÈÔÂÒÍ‡ˇ ‚ËÌÚÓ‚Í‡
    }
    return 0;
}

static stock Internal_DropItemsToWorld(
    playerid,
    const itemIds[],
    const amounts[],
    count,
    Float:x,
    Float:y,
    Float:z,
    interior,
    virtualWorld,
    const reason[])
{
    if (count <= 0)
    {
        return 0;
    }

    new const dropSlot = Storage_CreateWorldDrop(x, y, z, interior, virtualWorld, itemIds[0]);
    if (dropSlot == INVALID_STORAGE_SLOT)
    {
        printf("%s [Systems/Crafting] [ERROR] Failed to create WORLD_DROP to return items (%s).",
            SERVER_LOG_PREFIX, reason);
        return 0;
    }

    new droppedCount = 0;
    for (new i = 0; i < count; i++)
    {
        if (itemIds[i] <= 0 || amounts[i] <= 0)
        {
            continue;
        }
        if (itemIds[i] == ITEM_ID_CASH_BUNDLE)
        {
            new remainingCash = amounts[i];
            while (remainingCash > 0)
            {
                new const chunk = (remainingCash > 10000) ? 10000 : remainingCash;
                new outCashSlot = INVALID_STORAGE_ITEM_SLOT;
                if (Storage_AddItem(dropSlot, ITEM_ID_CASH_BUNDLE, chunk, 0, 100.0, 0, 0, "", outCashSlot) != STORAGE_RES_OK)
                {
                    break;
                }
                remainingCash -= chunk;
            }
            droppedCount++;
        }
        else
        {
            new outItemSlot = INVALID_STORAGE_ITEM_SLOT;
            if (Storage_AddItem(dropSlot, itemIds[i], amounts[i], 0, 100.0, 0, 0, "", outItemSlot) == STORAGE_RES_OK)
            {
                droppedCount++;
            }
        }
    }

    if (playerid >= 0 && playerid < MAX_PLAYERS && IsPlayerConnected(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "Items have been returned to the ground near you: continue working or pick them up.");
    }
    return droppedCount;
}

static stock Internal_ClearCraftJob(playerid)
{
    sCraftJob[playerid][E_JOB_ACTIVE] = false;
    sCraftJob[playerid][E_JOB_TOKEN] = 0;
    sCraftJob[playerid][E_JOB_RECIPE_SLOT] = INVALID_CRAFT_RECIPE_SLOT;
    sCraftJob[playerid][E_JOB_OUTPUT_AMOUNT] = 0;
    sCraftJob[playerid][E_JOB_INPUT_COUNT] = 0;
    for (new i = 0; i < CRAFT_JOB_MAX_INPUTS; i++)
    {
        sCraftJob[playerid][E_JOB_INPUT_ITEM_ID][i] = 0;
        sCraftJob[playerid][E_JOB_INPUT_AMOUNT][i] = 0;
    }
}

static stock Internal_RefundCraftJob(playerid)
{
    if (!sCraftJob[playerid][E_JOB_ACTIVE])
    {
        return 0;
    }

    new itemIds[CRAFT_JOB_MAX_INPUTS];
    new amounts[CRAFT_JOB_MAX_INPUTS];
    new count = sCraftJob[playerid][E_JOB_INPUT_COUNT];

    for (new i = 0; i < count && i < CRAFT_JOB_MAX_INPUTS; i++)
    {
        itemIds[i] = sCraftJob[playerid][E_JOB_INPUT_ITEM_ID][i];
        amounts[i] = sCraftJob[playerid][E_JOB_INPUT_AMOUNT][i];
    }

    new const Float:x = sCraftJob[playerid][E_JOB_POS_X];
    new const Float:y = sCraftJob[playerid][E_JOB_POS_Y];
    new const Float:z = sCraftJob[playerid][E_JOB_POS_Z];
    new const interior = sCraftJob[playerid][E_JOB_INTERIOR];
    new const virtualWorld = sCraftJob[playerid][E_JOB_VW];

    Internal_ClearCraftJob(playerid);

    return Internal_DropItemsToWorld(
        playerid, itemIds, amounts, count, x, y, z, interior, virtualWorld,
        "return of interrupted crafting ingredients");
}

// =============================================================================
//  7. ¿—»Õ’–ŒÕÕŒ≈ «¿¬≈–ÿ≈Õ»≈  –¿‘“¿ (forward / public)
// =============================================================================

forward OnCraftingJobComplete(playerid, token);
public OnCraftingJobComplete(playerid, token)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0;
    }
    if (!sCraftJob[playerid][E_JOB_ACTIVE] || sCraftJob[playerid][E_JOB_TOKEN] != token)
    {
        return 0;
    }

    new const recipeSlot = sCraftJob[playerid][E_JOB_RECIPE_SLOT];
    new const outputAmount = sCraftJob[playerid][E_JOB_OUTPUT_AMOUNT];
    new const Float:x = sCraftJob[playerid][E_JOB_POS_X];
    new const Float:y = sCraftJob[playerid][E_JOB_POS_Y];
    new const Float:z = sCraftJob[playerid][E_JOB_POS_Z];
    new const interior = sCraftJob[playerid][E_JOB_INTERIOR];
    new const virtualWorld = sCraftJob[playerid][E_JOB_VW];

    if (recipeSlot < 0 || recipeSlot >= MAX_CRAFT_RECIPES || !sRecipes[recipeSlot][E_RECIPE_VALID])
    {
        Internal_RefundCraftJob(playerid);
        return 0;
    }

    if (!IsPlayerConnected(playerid) ||
        !Config_ValidatePlayerToken(playerid, sCraftJob[playerid][E_JOB_TOKEN]) ||
        !Character_IsLoaded(playerid))
    {
        Internal_RefundCraftJob(playerid);
        return 0;
    }

    new const outputItemId = sRecipes[recipeSlot][E_RECIPE_OUTPUT_ITEM_ID];
    new const outputItemAmount = (outputAmount > 0) ? outputAmount : sRecipes[recipeSlot][E_RECIPE_OUTPUT_AMOUNT];
    new const layer1Slot = Character_GetLayer1Slot(playerid);

    new outItemSlot = INVALID_STORAGE_ITEM_SLOT;
    new bool:delivered = false;
    new weaponSerial = 0;
    if (Item_GetGtaWeaponId(outputItemId) >= 22)
    {
        weaponSerial = Utils_GenerateWeaponSerial();
    }

    if (Storage_IsValidSlot(layer1Slot))
    {
        new const E_STORAGE_RESULT:result = Storage_AddItem(
            layer1Slot,
            outputItemId,
            outputItemAmount,
            Internal_GetWeaponInitialAmmo(outputItemId),
            100.0,
            0,
            weaponSerial,
            "",
            outItemSlot);
        delivered = (result == STORAGE_RES_OK);
    }

    if (!delivered)
    {
        new itemIds[1];
        new amounts[1];
        itemIds[0] = outputItemId;
        amounts[0] = outputItemAmount;
        Internal_DropItemsToWorld(
            playerid, itemIds, amounts, 1, x, y, z, interior, virtualWorld,
            "Inventory overflow when crafting is completed");
    }

    new itemName[64];
    Item_GetName(outputItemId, itemName);

    if (delivered)
    {
        new msg[160];
        format(msg, sizeof(msg), "[Production]: Ready: %s (Quantity: %d). The item has been added to inventory.",
            itemName, outputItemAmount);
        SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    }
    else
    {
        new msg[160];
        format(msg, sizeof(msg), "[Production]: Ready: %s (Quantity: %d). The inventory is full, the item is thrown to the ground.",
            itemName, outputItemAmount);
        SendClientMessage(playerid, COLOR_UI_WARNING, msg);
    }

    // œÓÍ‡˜Í‡ ÔÓÙËÎ¸ÌÓ„Ó Ì‡‚˚Í‡
    new const E_SKILL_TYPE:skillType = sRecipes[recipeSlot][E_RECIPE_SKILL];
    if (skillType >= SKILL_MELEE_BLUNT && skillType < MAX_SKILL_TYPES)
    {
        Skills_Add(playerid, skillType, 3);
    }

    new auditDetails[160];
    format(auditDetails, sizeof(auditDetails),
        "Craft the item '%s' (quantity: %d) at the workbench. Recipe #%d.",
        itemName, outputItemAmount, sRecipes[recipeSlot][E_RECIPE_DB_ID]);
    Audit_Log(
        Character_GetId(playerid),
        "CRAFT",
        "WORKBENCH",
        "PLAYER_LAYER1",
        outputItemId,
        outputItemAmount,
        auditDetails);

    Internal_ClearCraftJob(playerid);
    return 1;
}

// =============================================================================
//  8.  ŒÃ¿Õƒ€ ƒŒ¡€◊», —ƒ¿◊» —€–‹ﬂ »  –¿‘“¿ (Pawn.CMD)
// =============================================================================

static stock Internal_PlayWorkAnimation(playerid, visual_preset, duration_sec)
{
    new const durationMs = duration_sec * 1000;
    switch (visual_preset)
    {
        case ENT_VISUAL_PRESET_ORE, ENT_VISUAL_PRESET_TIMBER:
        {
            ApplyAnimation(playerid, "BASEBALL", "Bat_4", 4.1, true, false, false, false, durationMs, SYNC_ALL);
        }
        default:
        {
            ApplyAnimation(playerid, "BOMBER", "BOM_Plant", 4.1, true, false, false, false, durationMs, SYNC_ALL);
        }
    }
    return 1;
}

static stock Internal_CompleteCarryDropoff(playerid)
{
    if (!sPlayerWorkState[playerid][E_PWS_IS_CARRYING])
    {
        return 0;
    }

    new const entSlot = Enterprise_FindByDbId(sPlayerWorkState[playerid][E_PWS_ENT_DB_ID]);
    new const itemDefId = sPlayerWorkState[playerid][E_PWS_ITEM_DEF_ID];
    new const yieldAmount = sPlayerWorkState[playerid][E_PWS_YIELD_AMOUNT];

    WorkPoint_CancelPlayerWork(playerid, false);

    if (!Enterprise_IsValid(entSlot) || itemDefId <= 0 || yieldAmount <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Warehouse]: The target enterprise is no longer available.");
        return 0;
    }

    new const warehouseSlot = Enterprise_GetWarehouseSlot(entSlot);
    if (!Storage_IsValidSlot(warehouseSlot) || !Storage_AreItemsReady(warehouseSlot))
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "[Warehouse]: Enterprise warehouse is still initializing. Please try again in a moment.");
        return 0;
    }

    new outItemSlot = INVALID_STORAGE_ITEM_SLOT;
    new const E_STORAGE_RESULT:whRes = Storage_AddItem(
        warehouseSlot,
        itemDefId,
        yieldAmount,
        0,
        100.0,
        0,
        0,
        "",
        outItemSlot);

    if (whRes != STORAGE_RES_OK)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Warehouse]: The enterprise warehouse is full and cannot accept more cargo.");
        return 0;
    }

    new const deliveredWeightG = Item_CalculateInstanceWeight(itemDefId, yieldAmount);
    new const wagePerKg = Enterprise_GetWagePerKg(entSlot);
    new payoutUsd = (deliveredWeightG * wagePerKg) / 1000;
    if (payoutUsd < 1)
    {
        payoutUsd = yieldAmount * wagePerKg;
    }

    Skills_Add(playerid, SKILL_MINING_LOGGING, 5);

    new itemName[64], weightStr[32], msg[256];
    Item_GetName(itemDefId, itemName, sizeof(itemName));
    Utils_FormatWeightGrams(deliveredWeightG, weightStr);

    new const currentReserve = Enterprise_GetReserve(entSlot);
    if (currentReserve < payoutUsd)
    {
        GameTextForPlayer(playerid, "~y~CARGO STORED (NO FUNDS)", 3000, 3);
        format(msg, sizeof(msg),
            "[Warehouse]: Delivered %s (%d units, %s) to warehouse, but wage payout ($%d) was blocked: enterprise treasury lacks funds ($%d available).",
            itemName, yieldAmount, weightStr, payoutUsd, currentReserve);
        SendClientMessage(playerid, COLOR_UI_WARNING, msg);

        new auditDetails[192];
        format(auditDetails, sizeof(auditDetails),
            "Carry-prop delivery of '%s' (%d units, %d g) to Enterprise #%d. Payout blocked (reserve $%d < $%d).",
            itemName, yieldAmount, deliveredWeightG, Enterprise_GetDbId(entSlot), currentReserve, payoutUsd);
        Audit_Log(
            Character_GetId(playerid),
            "RAW_DELIVERY",
            "WORK_CARRY_PROP",
            "ENTERPRISE_WAREHOUSE",
            itemDefId,
            yieldAmount,
            auditDetails);
        return 1;
    }

    Enterprise_TakeReserve(entSlot, payoutUsd);
    if (!Character_AddPhysicalCashUsd(playerid, payoutUsd, CASH_FLAG_CLEAN))
    {
        new Float:px, Float:py, Float:pz;
        GetPlayerPos(playerid, px, py, pz);
        new cashIds[1], cashAmounts[1];
        cashIds[0] = ITEM_ID_CASH_BUNDLE;
        cashAmounts[0] = payoutUsd;
        Internal_DropItemsToWorld(
            playerid, cashIds, cashAmounts, 1, px, py, pz,
            GetPlayerInterior(playerid), GetPlayerVirtualWorld(playerid),
            "wage payout in cash");
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "[Warehouse]: Your pockets were full, so your cash wage was placed at your feet.");
    }

    GameTextForPlayer(playerid, "~g~CARGO DELIVERED!", 2500, 3);
    format(msg, sizeof(msg),
        "[Warehouse]: Delivered %s: %d units (%s). Paid $%d from the enterprise reserve. Skill: %d.",
        itemName, yieldAmount, weightStr, payoutUsd, Skills_Get(playerid, SKILL_MINING_LOGGING));
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    new auditDetails[192];
    format(auditDetails, sizeof(auditDetails),
        "Carry-prop delivery of '%s' (%d units, %d g) to Enterprise #%d. Wage paid: $%d.",
        itemName, yieldAmount, deliveredWeightG, Enterprise_GetDbId(entSlot), payoutUsd);
    Audit_Log(
        Character_GetId(playerid),
        "RAW_DELIVERY",
        "WORK_CARRY_PROP",
        "ENTERPRISE_WAREHOUSE",
        itemDefId,
        yieldAmount,
        auditDetails);
    return 1;
}

static stock Internal_FindItemSlotInTree(storage_slot, def_id, &out_owner_storage_slot, depth = 0)
{
    out_owner_storage_slot = INVALID_STORAGE_SLOT;
    if (!Storage_IsValidSlot(storage_slot) || !Item_IsValid(def_id) || depth > MAX_NESTING_DEPTH)
    {
        return INVALID_STORAGE_ITEM_SLOT;
    }

    new curr = Storage_GetFirstItemSlot(storage_slot);
    while (curr != INVALID_STORAGE_ITEM_SLOT)
    {
        if (Storage_GetItemDefId(curr) == defIdCheck(def_id))
        {
            out_owner_storage_slot = storage_slot;
            return curr;
        }
        new const nestedSlot = Storage_GetItemNestedSlot(curr);
        if (Storage_IsValidSlot(nestedSlot) && depth < MAX_NESTING_DEPTH)
        {
            new foundOwner = INVALID_STORAGE_SLOT;
            new const foundItem = Internal_FindItemSlotInTree(nestedSlot, def_id, foundOwner, depth + 1);
            if (foundItem != INVALID_STORAGE_ITEM_SLOT)
            {
                out_owner_storage_slot = foundOwner;
                return foundItem;
            }
        }
        curr = Storage_GetNextItemSlot(curr);
    }
    return INVALID_STORAGE_ITEM_SLOT;
}

static stock defIdCheck(def_id)
{
    return def_id;
}

static stock Internal_AppendYieldTag(buffer[], buf_len, const tag[])
{
    if (tag[0] == EOS)
    {
        return 0;
    }
    if (buffer[0] != EOS)
    {
        strcat(buffer, ", ", buf_len);
    }
    strcat(buffer, tag, buf_len);
    return 1;
}

stock Crafting_CalculateDynamicNodeYield(
    playerid,
    ent_slot,
    node_slot,
    breakdown[] = "",
    breakdown_len = sizeof(breakdown))
{
    if (breakdown_len > 0)
    {
        breakdown[0] = EOS;
    }
    if (!Enterprise_IsValid(ent_slot) || playerid < 0 || playerid >= MAX_PLAYERS || !Character_IsLoaded(playerid))
    {
        return 1;
    }

    // 1. Base Node Roll: random base roll between 6 and 14 units (scaled by node efficiency)
    new baseRoll = 6 + random(9); // 6..14
    new minCfg = 10, maxCfg = 20;
    Enterprise_GetYieldRange(ent_slot, minCfg, maxCfg);
    new const avgCfg = (minCfg + maxCfg) / 2;
    if (avgCfg > 0 && avgCfg != 15)
    {
        new effScale = (avgCfg * 100) / 15;
        if (effScale < 60) effScale = 60;
        if (effScale > 160) effScale = 160;
        baseRoll = (baseRoll * effScale) / 100;
        if (baseRoll < 4) baseRoll = 4;
    }

    new const E_ENTERPRISE_TYPE:entType = Enterprise_GetType(ent_slot);
    new const preset = Enterprise_GetVisualPreset(ent_slot);
    new const bool:isReg = Enterprise_IsRegistered(ent_slot);
    new const entInt = Enterprise_GetInterior(ent_slot);
    new const entVw = Enterprise_GetVirtualWorld(ent_slot);
    new itemDefId = 0;
    if (node_slot >= 0 && node_slot < MAX_ENTERPRISE_WORK_POINTS && sEnterpriseWorkPoints[node_slot][E_EWP_VALID])
    {
        itemDefId = sEnterpriseWorkPoints[node_slot][E_EWP_OUTPUT_ITEM_ID];
    }
    if (itemDefId <= 0)
    {
        itemDefId = Enterprise_GetResolvedYieldItem(ent_slot);
    }

    new totalModPermille = 1000; // 100.0%
    new tagBuf[48];

    // 2. Character Skill (MINING_LOGGING / CHEMISTRY / SURVIVALISM, 0..1000): +0% to +40% (+0.04% per skill point)
    new E_SKILL_TYPE:relSkill = SKILL_MINING_LOGGING;
    if (entType == ENTERPRISE_WORKBENCH_CHEM || entType == ENTERPRISE_REFINERY ||
        itemDefId == 81 || itemDefId == 66)
    {
        relSkill = SKILL_CHEMISTRY;
    }
    else if (entType == ENTERPRISE_FARM || itemDefId == 67 || itemDefId == 79 || itemDefId == 80)
    {
        relSkill = SKILL_SURVIVALISM;
    }
    new skillVal = Skills_Get(playerid, relSkill);
    if (skillVal < 0) skillVal = 0;
    if (skillVal > 1000) skillVal = 1000;
    new const skillPermille = (skillVal * 4) / 10; // 0..400 permille (0%..+40%)
    totalModPermille += skillPermille;
    if (skillPermille >= 10 && breakdown_len > 0)
    {
        format(tagBuf, sizeof(tagBuf), "Skill +%d%%", skillPermille / 10);
        Internal_AppendYieldTag(breakdown, breakdown_len, tagBuf);
    }

    // 3. Tool Quality & Condition (durability 0.0..100.0):
    //    > 80% durability -> +15% yield; < 30% durability -> -25% yield; degrades tool durability by 1.5% per harvest
    new const layer1Slot = Character_GetLayer1Slot(playerid);
    new const requiredTool = Enterprise_GetRequiredWorkTool(ent_slot);
    if (requiredTool > 0 && Storage_IsValidSlot(layer1Slot))
    {
        new toolOwnerStorage = INVALID_STORAGE_SLOT;
        new const toolItemSlot = Internal_FindItemSlotInTree(layer1Slot, requiredTool, toolOwnerStorage);
        if (toolItemSlot != INVALID_STORAGE_ITEM_SLOT)
        {
            new Float:toolDura = Storage_GetItemDurability(toolItemSlot);
            if (toolDura > 80.0)
            {
                totalModPermille += 150; // +15%
                if (breakdown_len > 0)
                {
                    Internal_AppendYieldTag(breakdown, breakdown_len, "Pristine Tool +15%");
                }
            }
            else if (toolDura < 30.0)
            {
                totalModPermille -= 250; // -25%
                if (breakdown_len > 0)
                {
                    Internal_AppendYieldTag(breakdown, breakdown_len, "Worn Tool -25%");
                }
            }

            toolDura -= 1.5;
            if (toolDura < 1.0)
            {
                toolDura = 1.0;
            }
            Storage_UpdateWeaponState(toolItemSlot, Storage_GetItemAmmo(toolItemSlot), toolDura, true);
        }
    }

    // 4. Character Physical & Survival State
    new const Float:hunger = Character_GetHunger(playerid);
    new const Float:thirst = Character_GetThirst(playerid);
    if (hunger > 70.0 && thirst > 70.0)
    {
        totalModPermille += 100; // +10%
        if (breakdown_len > 0)
        {
            Internal_AppendYieldTag(breakdown, breakdown_len, "Well-Fed +10%");
        }
    }
    else if (hunger < 25.0 || thirst < 25.0)
    {
        totalModPermille -= 200; // -20%
        if (breakdown_len > 0)
        {
            Internal_AppendYieldTag(breakdown, breakdown_len, "Exhausted -20%");
        }
    }

    if (Survival_IsOverweight(playerid))
    {
        totalModPermille -= 250; // -25%
        if (breakdown_len > 0)
        {
            Internal_AppendYieldTag(breakdown, breakdown_len, "Overencumbered -25%");
        }
    }

    // 5. Role Perks & Environmental Context
    new const roleId = Character_GetRoleId(playerid);
    if (Roles_HasPerk(roleId, PERK_MINING_YIELD_35) &&
        (entType == ENTERPRISE_MINE_ORE || entType == ENTERPRISE_SAWMILL ||
         preset == ENT_VISUAL_PRESET_ORE || preset == ENT_VISUAL_PRESET_TIMBER ||
         itemDefId == 77 || itemDefId == 78))
    {
        totalModPermille += 350; // +35%
        if (breakdown_len > 0)
        {
            Internal_AppendYieldTag(breakdown, breakdown_len, "Coal Miner +35%");
        }
    }

    if (Roles_HasPerk(roleId, PERK_CHEM_YIELD_40) &&
        (!isReg || entType == ENTERPRISE_WORKBENCH_CHEM || entType == ENTERPRISE_REFINERY ||
         itemDefId == 81 || itemDefId == 66 || itemDefId == 67))
    {
        totalModPermille += 400; // +40%
        if (breakdown_len > 0)
        {
            Internal_AppendYieldTag(breakdown, breakdown_len, "Chemist +40%");
        }
    }

    if (Roles_HasPerk(roleId, PERK_FOREST_RUNNER) && entInt == 0 && entVw == 0 &&
        (entType == ENTERPRISE_FARM || entType == ENTERPRISE_SAWMILL ||
         entType == ENTERPRISE_MINE_ORE || entType == ENTERPRISE_OIL_RIG))
    {
        totalModPermille += 200; // +20%
        if (breakdown_len > 0)
        {
            Internal_AppendYieldTag(breakdown, breakdown_len, "Swamp Redneck +20%");
        }
    }

    new pHour = 12, pMin = 0;
    GetPlayerTime(playerid, pHour, pMin);
    new const pWeather = GetPlayerWeather(playerid);
    new const bool:isNight = (pHour >= 0 && pHour <= 5);
    new const bool:isStorm = (pWeather == 8 || pWeather == 16);

    if (entType == ENTERPRISE_FARM && entInt == 0 && (isStorm || isNight))
    {
        totalModPermille -= 150; // -15%
        if (breakdown_len > 0)
        {
            Internal_AppendYieldTag(breakdown, breakdown_len, isStorm ? ("Storm Weather -15%") : ("Night Hours -15%"));
        }
    }
    else if (!isReg && (entInt > 0 || entVw > 0) && isNight)
    {
        totalModPermille += 100; // +10%
        if (breakdown_len > 0)
        {
            Internal_AppendYieldTag(breakdown, breakdown_len, "Night Stealth +10%");
        }
    }

    if (totalModPermille < 250)
    {
        totalModPermille = 250; // minimum 25% before crit
    }

    new yieldUnits = (baseRoll * totalModPermille + 500) / 1000;
    if (yieldUnits < 1)
    {
        yieldUnits = 1;
    }

    // 6. Node Diminishing Returns / Rich Vein Crit: 10% Rich Vein (1.5x), 10% Poor Seam (0.7x)
    new const critRoll = random(100);
    if (critRoll < 10)
    {
        yieldUnits = (yieldUnits * 150 + 50) / 100;
        if (breakdown_len > 0)
        {
            Internal_AppendYieldTag(breakdown, breakdown_len,
                (entType == ENTERPRISE_FARM) ? ("Bumper Crop x1.5") : ("Rich Vein x1.5"));
        }
    }
    else if (critRoll < 20)
    {
        yieldUnits = (yieldUnits * 70 + 50) / 100;
        if (breakdown_len > 0)
        {
            Internal_AppendYieldTag(breakdown, breakdown_len,
                (!isReg) ? ("Low Purity x0.7") : ("Poor Seam x0.7"));
        }
    }

    if (yieldUnits < 1)
    {
        yieldUnits = 1;
    }

    // Cap by player remaining PLAYER_LAYER1 weight/volume capacity when harvesting into INVENTORY
    new E_ENTERPRISE_WORK_MODE:workMode = Enterprise_GetWorkMode(ent_slot);
    if (workMode == ENT_WORK_NONE && Internal_IsPrimaryEnterpriseType(entType))
    {
        workMode = ENT_WORK_INVENTORY;
    }
    if (workMode == ENT_WORK_INVENTORY && Storage_IsValidSlot(layer1Slot) && Item_IsValid(itemDefId))
    {
        new const unitW = Item_GetBaseWeight(itemDefId);
        new const unitV = Item_GetBaseVolume(itemDefId);
        new const freeW = Storage_GetMaxWeight(layer1Slot) - Storage_GetCurrentWeight(layer1Slot);
        new const freeV = Storage_GetMaxVolume(layer1Slot) - Storage_GetCurrentVolume(layer1Slot);

        new maxByW = (unitW > 0) ? (freeW / unitW) : yieldUnits;
        new maxByV = (unitV > 0) ? (freeV / unitV) : yieldUnits;
        if (maxByW < 0) maxByW = 0;
        if (maxByV < 0) maxByV = 0;
        new const maxFit = (maxByW < maxByV) ? maxByW : maxByV;
        if (maxFit >= 1 && yieldUnits > maxFit)
        {
            yieldUnits = maxFit;
            if (breakdown_len > 0)
            {
                Internal_AppendYieldTag(breakdown, breakdown_len, "Capped by Layer 1");
            }
        }
    }

    if (breakdown_len > 0 && breakdown[0] == EOS)
    {
        format(breakdown, breakdown_len, "Standard Conditions");
    }
    return yieldUnits;
}

forward OnPlayerHarvestComplete(playerid, token);
public OnPlayerHarvestComplete(playerid, token)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0;
    }
    if (!sPlayerWorkState[playerid][E_PWS_IS_HARVESTING] ||
        sPlayerWorkState[playerid][E_PWS_TOKEN] != token)
    {
        return 0;
    }

    sPlayerWorkState[playerid][E_PWS_IS_HARVESTING] = false;

    if (!IsPlayerConnected(playerid) ||
        !Config_ValidatePlayerToken(playerid, token) ||
        !Character_IsLoaded(playerid) ||
        !Character_IsAlive(playerid) ||
        IsPlayerInAnyVehicle(playerid))
    {
        WorkPoint_CancelPlayerWork(playerid, false);
        return 0;
    }

    if (!Utils_IsPlayerNearPoint(
            playerid,
            5.0,
            sPlayerWorkState[playerid][E_PWS_START_X],
            sPlayerWorkState[playerid][E_PWS_START_Y],
            sPlayerWorkState[playerid][E_PWS_START_Z]))
    {
        WorkPoint_CancelPlayerWork(playerid, false);
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "[Work]: Extraction cancelled because you moved away from the work point.");
        return 0;
    }

    ClearAnimations(playerid, SYNC_ALL);

    new const entSlot = Enterprise_FindByDbId(sPlayerWorkState[playerid][E_PWS_ENT_DB_ID]);
    if (!Enterprise_IsValid(entSlot))
    {
        WorkPoint_CancelPlayerWork(playerid, false);
        return 0;
    }

    new const wpSlot = sPlayerWorkState[playerid][E_PWS_WP_SLOT];
    if (wpSlot >= 0 && wpSlot < MAX_ENTERPRISE_WORK_POINTS && sEnterpriseWorkPoints[wpSlot][E_EWP_VALID])
    {
        new cdSec = sEnterpriseWorkPoints[wpSlot][E_EWP_COOLDOWN_SEC];
        if (cdSec < 5) cdSec = 30;
        sEnterpriseWorkPoints[wpSlot][E_EWP_AVAILABLE_AT_UNIX] = gettime() + cdSec;
        Internal_UpdateWorkPointLabelText(wpSlot);
    }

    new const itemDefId = sPlayerWorkState[playerid][E_PWS_ITEM_DEF_ID];
    new const yieldAmount = sPlayerWorkState[playerid][E_PWS_YIELD_AMOUNT];
    new const preset = sPlayerWorkState[playerid][E_PWS_VISUAL_PRESET];
    new E_ENTERPRISE_WORK_MODE:workMode = Enterprise_GetWorkMode(entSlot);

    if (workMode == ENT_WORK_NONE && Internal_IsPrimaryEnterpriseType(Enterprise_GetType(entSlot)))
    {
        workMode = ENT_WORK_INVENTORY;
    }

    new itemName[64], weightStr[32], breakdown[128], msg[256];
    Item_GetName(itemDefId, itemName, sizeof(itemName));
    Utils_FormatWeightGrams(Item_CalculateInstanceWeight(itemDefId, yieldAmount), weightStr);
    format(breakdown, sizeof(breakdown), "%s", sPlayerWorkState[playerid][E_PWS_BREAKDOWN]);
    if (breakdown[0] == EOS)
    {
        format(breakdown, sizeof(breakdown), "Standard Conditions");
    }

    if (workMode == ENT_WORK_CARRY_PROP)
    {
        sPlayerWorkState[playerid][E_PWS_IS_CARRYING] = true;
        new const carryModel = Internal_GetVisualPresetCarryModel(preset);
        SetPlayerAttachedObject(
            playerid,
            WORK_CARRY_ATTACH_INDEX,
            carryModel,
            5,
            0.15, 0.35, 0.0,
            0.0, 90.0, 0.0,
            0.80, 0.80, 0.80);
        SetPlayerSpecialAction(playerid, SPECIAL_ACTION_CARRY);

        new Float:wx, Float:wy, Float:wz;
        Enterprise_GetPos(entSlot, wx, wy, wz);
        SetPlayerCheckpoint(playerid, wx, wy, wz, ENTERPRISE_DELIVERY_RADIUS);

        GameTextForPlayer(playerid, "~y~CARRY CARGO TO WAREHOUSE", 3000, 3);
        format(msg, sizeof(msg),
            "[Work]: Harvested %d units of %s (%s). Carry to warehouse (/deliver).",
            yieldAmount, itemName, breakdown);
        SendClientMessage(playerid, COLOR_UI_INFO, msg);
        return 1;
    }

    // Mode INVENTORY: deposit directly into PLAYER_LAYER1
    WorkPoint_CancelPlayerWork(playerid, false);

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Work]: Layer 1 inventory is unavailable.");
        return 0;
    }

    new outItemSlot = INVALID_STORAGE_ITEM_SLOT;
    new const E_STORAGE_RESULT:addRes = Storage_AddItem(
        layer1Slot,
        itemDefId,
        yieldAmount,
        0,
        100.0,
        0,
        0,
        "",
        outItemSlot);

    if (addRes != STORAGE_RES_OK)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Work]: Your Layer 1 inventory cannot hold that much weight/volume. Deliver existing materials via /deliver first.");
        return 0;
    }

    Survival_RecalculateEncumbrance(playerid);
    Skills_Add(playerid, SKILL_MINING_LOGGING, 4);

    format(msg, sizeof(msg),
        "[Work]: Harvested %d units of %s (%s) [%s]. Carry to warehouse (/deliver).",
        yieldAmount, itemName, breakdown, weightStr);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    return 1;
}

CMD:mine(playerid, params[])
{
    if (params[0] != EOS && (!strcmp(params, "tool", true) || !strcmp(params, "tools", true)))
    {
        Enterprise_IssueWorkTool(playerid, INVALID_ENTERPRISE_ID);
        return 1;
    }

    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Work]: Your character has not been loaded yet.");
        return 1;
    }
    if (!Character_IsAlive(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Work]: A dead character cannot perform extraction work.");
        return 1;
    }
    if (IsPlayerInAnyVehicle(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Work]: Exit your vehicle to harvest resources.");
        return 1;
    }
    if (Survival_IsCuffed(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Work]: You cannot work while handcuffed.");
        return 1;
    }
    if (Character_GetRoleId(playerid) == 25 ||
        Roles_HasPerk(Character_GetRoleId(playerid), PERK_FINE_WANTED_HALF))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Work]: Your background (The Trust-Fund Kid) refuses manual extraction labor.");
        return 1;
    }
    if (sPlayerWorkState[playerid][E_PWS_IS_HARVESTING])
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Work]: You are already harvesting at this node.");
        return 1;
    }
    if (sPlayerWorkState[playerid][E_PWS_IS_CARRYING])
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "[Work]: Deliver the cargo you are currently carrying to the warehouse checkpoint first (/deliver).");
        return 1;
    }
    if (sCraftJob[playerid][E_JOB_ACTIVE])
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Work]: You cannot harvest while a crafting order is active.");
        return 1;
    }

    new const nowTick = GetTickCount();
    if ((nowTick - sLastMiningTick[playerid]) < CRAFT_COMMAND_COOLDOWN_MS)
    {
        return 1;
    }

    new const wpSlot = WorkPoint_FindNearest(playerid, WORK_NODE_INTERACT_RADIUS);
    new enterpriseId = INVALID_ENTERPRISE_ID;

    if (wpSlot != INVALID_WORK_POINT_SLOT)
    {
        new const nowUnix = gettime();
        if (nowUnix < sEnterpriseWorkPoints[wpSlot][E_EWP_AVAILABLE_AT_UNIX])
        {
            Internal_UpdateWorkPointLabelText(wpSlot);
            new msg[160];
            format(msg, sizeof(msg),
                "[Work]: Node #%d is Depleted (%ds remaining). Wait for the node cooldown to expire.",
                sEnterpriseWorkPoints[wpSlot][E_EWP_NODE_INDEX],
                sEnterpriseWorkPoints[wpSlot][E_EWP_AVAILABLE_AT_UNIX] - nowUnix);
            SendClientMessage(playerid, COLOR_UI_WARNING, msg);
            return 1;
        }
        foreach (new otherPlayer : Player)
        {
            if (otherPlayer != playerid &&
                sPlayerWorkState[otherPlayer][E_PWS_IS_HARVESTING] &&
                sPlayerWorkState[otherPlayer][E_PWS_WP_SLOT] == wpSlot)
            {
                SendClientMessage(playerid, COLOR_UI_WARNING,
                    "[Work]: Another worker is currently harvesting this node.");
                return 1;
            }
        }
        enterpriseId = Enterprise_FindByDbId(sEnterpriseWorkPoints[wpSlot][E_EWP_ENTERPRISE_DB_ID]);
    }
    else
    {
        enterpriseId = Enterprise_FindNearest(playerid, ENTERPRISE_WORK_RADIUS);
        if (enterpriseId != INVALID_ENTERPRISE_ID)
        {
            new const entDbId = Enterprise_GetDbId(enterpriseId);
            if (WorkPoint_CountForEnterprise(entDbId) > 0)
            {
                SendClientMessage(playerid, COLOR_UI_INFO,
                    "[Work]: Move within 4.0m of a marked Work Node pickup (Node #1..#N) and press [Y] (/act) or type /mine.");
                return 1;
            }
            if ((nowTick - sLastMiningTick[playerid]) < CRAFT_MINING_COOLDOWN_MS)
            {
                SendClientMessage(playerid, COLOR_UI_WARNING, "[Work]: Your tool is cooling down. Wait a few seconds.");
                return 1;
            }
        }
    }

    if (enterpriseId == INVALID_ENTERPRISE_ID)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Work]: You are not near any extraction work node, quarry, oil rig, sawmill, or farm.");
        return 1;
    }

    new const E_ENTERPRISE_TYPE:type = Enterprise_GetType(enterpriseId);
    new E_ENTERPRISE_WORK_MODE:workMode = Enterprise_GetWorkMode(enterpriseId);
    if (workMode == ENT_WORK_NONE)
    {
        if (Internal_IsPrimaryEnterpriseType(type))
        {
            workMode = ENT_WORK_INVENTORY;
        }
        else
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Work]: Manual resource extraction is not enabled at this enterprise.");
            return 1;
        }
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Work]: Inventory unavailable.");
        return 1;
    }

    new const preset = Enterprise_GetVisualPreset(enterpriseId);
    if (Enterprise_GetRequireTool(enterpriseId))
    {
        new const requiredTool = Internal_GetRequiredToolForPreset(preset, type);
        if (requiredTool > 0 && Storage_CountItemInTree(layer1Slot, requiredTool) <= 0)
        {
            new toolName[64], msg[224];
            Item_GetName(requiredTool, toolName, sizeof(toolName));
            format(msg, sizeof(msg),
                "[Work]: This work zone requires %s (#%d) in Layer 1. Use /worktool (or press [Y] -> Obtain Work Tool) to get one on-site (%s).",
                toolName, requiredTool,
                Character_HasClaimedFreeTool(playerid) ? ("$50 USD") : ("FREE 1st-time starter issue"));
            SendClientMessage(playerid, COLOR_UI_ERROR, msg);
            return 1;
        }
    }

    new resourceItemId = 0;
    if (wpSlot != INVALID_WORK_POINT_SLOT)
    {
        resourceItemId = WorkPoint_GetOutputItemId(wpSlot);
    }
    if (resourceItemId <= 0)
    {
        resourceItemId = Enterprise_GetResolvedYieldItem(enterpriseId);
    }
    if (resourceItemId <= 0 || !Item_IsValid(resourceItemId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Work]: No valid output item is configured for this enterprise.");
        return 1;
    }

    if (workMode == ENT_WORK_INVENTORY)
    {
        new const oneUnitWeightG = Item_CalculateInstanceWeight(resourceItemId, 1);
        new const oneUnitVolumeMl = Item_CalculateInstanceVolume(resourceItemId, 1);
        if ((Storage_GetCurrentWeight(layer1Slot) + oneUnitWeightG) > Storage_GetMaxWeight(layer1Slot) ||
            (Storage_GetCurrentVolume(layer1Slot) + oneUnitVolumeMl) > Storage_GetMaxVolume(layer1Slot))
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Work]: Not enough free capacity in Layer 1. Deliver your current load at the warehouse (/deliver) first.");
            return 1;
        }
    }

    new yieldBreakdown[128];
    new const baseYield = Crafting_CalculateDynamicNodeYield(
        playerid,
        enterpriseId,
        wpSlot,
        yieldBreakdown,
        sizeof(yieldBreakdown));

    if (workMode == ENT_WORK_INVENTORY)
    {
        new const addWeightG = Item_CalculateInstanceWeight(resourceItemId, baseYield);
        new const addVolumeMl = Item_CalculateInstanceVolume(resourceItemId, baseYield);
        if ((Storage_GetCurrentWeight(layer1Slot) + addWeightG) > Storage_GetMaxWeight(layer1Slot) ||
            (Storage_GetCurrentVolume(layer1Slot) + addVolumeMl) > Storage_GetMaxVolume(layer1Slot))
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Work]: Not enough free capacity in Layer 1. Deliver your current load at the warehouse (/deliver) first.");
            return 1;
        }
    }

    new durationSec = Enterprise_GetWorkDurationSec(enterpriseId);
    if (durationSec < 2) durationSec = 2;
    if (durationSec > 30) durationSec = 30;

    if (wpSlot != INVALID_WORK_POINT_SLOT)
    {
        new cdSec = sEnterpriseWorkPoints[wpSlot][E_EWP_COOLDOWN_SEC];
        if (cdSec < 5) cdSec = 30;
        sEnterpriseWorkPoints[wpSlot][E_EWP_AVAILABLE_AT_UNIX] = gettime() + durationSec + cdSec;
        Internal_UpdateWorkPointLabelText(wpSlot);
    }
    sLastMiningTick[playerid] = nowTick;

    new const token = Config_GetPlayerSessionToken(playerid);
    sPlayerWorkState[playerid][E_PWS_IS_HARVESTING] = true;
    sPlayerWorkState[playerid][E_PWS_IS_CARRYING] = false;
    sPlayerWorkState[playerid][E_PWS_TOKEN] = token;
    sPlayerWorkState[playerid][E_PWS_ENT_SLOT] = enterpriseId;
    sPlayerWorkState[playerid][E_PWS_ENT_DB_ID] = Enterprise_GetDbId(enterpriseId);
    sPlayerWorkState[playerid][E_PWS_WP_SLOT] = wpSlot;
    sPlayerWorkState[playerid][E_PWS_ITEM_DEF_ID] = resourceItemId;
    sPlayerWorkState[playerid][E_PWS_YIELD_AMOUNT] = baseYield;
    sPlayerWorkState[playerid][E_PWS_VISUAL_PRESET] = preset;
    format(sPlayerWorkState[playerid][E_PWS_BREAKDOWN], 128, "%s", yieldBreakdown);
    GetPlayerPos(
        playerid,
        sPlayerWorkState[playerid][E_PWS_START_X],
        sPlayerWorkState[playerid][E_PWS_START_Y],
        sPlayerWorkState[playerid][E_PWS_START_Z]);

    Internal_PlayWorkAnimation(playerid, preset, durationSec);
    GameTextForPlayer(playerid, "~y~WORKING...", durationSec * 1000, 3);
    SetTimerEx("OnPlayerHarvestComplete", durationSec * 1000, false, "dd", playerid, token);

    new itemName[64], msg[192];
    Item_GetName(resourceItemId, itemName, sizeof(itemName));
    format(msg, sizeof(msg),
        "[Work]: Harvesting %s (%d sec)... Stay at the work node until completion.",
        itemName, durationSec);
    SendClientMessage(playerid, COLOR_UI_INFO, msg);
    return 1;
}
alias:mine("work");

CMD:worktool(playerid, params[])
{
    #pragma unused params
    Enterprise_IssueWorkTool(playerid, INVALID_ENTERPRISE_ID);
    return 1;
}
alias:worktool("gettool", "renttool", "buytool");

CMD:deliver(playerid, params[])
{
    #pragma unused params

    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Warehouse]: Your character has not been loaded yet.");
        return 1;
    }
    if (!Character_IsAlive(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Warehouse]: A dead character cannot deliver raw materials.");
        return 1;
    }

    if (sPlayerWorkState[playerid][E_PWS_IS_CARRYING])
    {
        new const carryEntSlot = Enterprise_FindByDbId(sPlayerWorkState[playerid][E_PWS_ENT_DB_ID]);
        if (!Enterprise_IsValid(carryEntSlot) || !Enterprise_IsPlayerNearWarehouse(playerid, carryEntSlot))
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Warehouse]: Walk into the red warehouse delivery checkpoint to drop off your carried cargo.");
            return 1;
        }
        Internal_CompleteCarryDropoff(playerid);
        return 1;
    }

    new const enterpriseId = Enterprise_FindNearest(playerid, ENTERPRISE_DELIVERY_RADIUS);
    if (enterpriseId == INVALID_ENTERPRISE_ID)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Warehouse]: Stand within 3.5m of the enterprise warehouse delivery point.");
        return 1;
    }

    new const E_ENTERPRISE_TYPE:type = Enterprise_GetType(enterpriseId);
    new const resourceItemId = Enterprise_GetResolvedYieldItem(enterpriseId);
    if (!Internal_IsPrimaryEnterpriseType(type) && resourceItemId <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Warehouse]: This enterprise does not accept raw material deliveries on a piece-rate basis.");
        return 1;
    }

    new const warehouseSlot = Enterprise_GetWarehouseSlot(enterpriseId);
    if (!Storage_IsValidSlot(warehouseSlot) || !Storage_AreItemsReady(warehouseSlot))
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Warehouse]: The enterprise warehouse is still loading. Try again in a second.");
        return 1;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Warehouse]: Inventory unavailable.");
        return 1;
    }

    new const availableAmount = Storage_CountItemInTree(layer1Slot, resourceItemId);
    if (resourceItemId <= 0 || availableAmount <= 0)
    {
        new itemName[64];
        Item_GetName(resourceItemId, itemName);
        new msg[160];
        format(msg, sizeof(msg), "[Warehouse]: You do not have any %s in your inventory to deliver.", itemName);
        SendClientMessage(playerid, COLOR_UI_ERROR, msg);
        return 1;
    }

    new const movedAmount = Internal_MoveItemTreeToStorage(
        playerid,
        layer1Slot,
        warehouseSlot,
        resourceItemId,
        availableAmount);

    if (movedAmount <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Warehouse]: Failed to transfer raw materials into the enterprise warehouse (warehouse may be full).");
        return 1;
    }

    Survival_RecalculateEncumbrance(playerid);
    Skills_Add(playerid, SKILL_MINING_LOGGING, 2);

    new const actualWeightG = Item_CalculateInstanceWeight(resourceItemId, movedAmount);
    new const wagePerKg = Enterprise_GetWagePerKg(enterpriseId);
    new actualPayoutUsd = (actualWeightG * wagePerKg) / 1000;
    if (actualPayoutUsd < 1)
    {
        actualPayoutUsd = movedAmount * wagePerKg;
    }

    new itemName[64], weightStr[32], msg[240];
    Item_GetName(resourceItemId, itemName);
    Utils_FormatWeightGrams(actualWeightG, weightStr);

    if (Enterprise_GetReserve(enterpriseId) < actualPayoutUsd)
    {
        format(msg, sizeof(msg),
            "[Warehouse]: Accepted %s: %d pcs. (%s), but cash payout ($%d) was blocked: the enterprise treasury lacks funds ($%d available).",
            itemName, movedAmount, weightStr, actualPayoutUsd, Enterprise_GetReserve(enterpriseId));
        SendClientMessage(playerid, COLOR_UI_WARNING, msg);

        new auditDetails[192];
        format(auditDetails, sizeof(auditDetails),
            "Delivery of raw materials '%s' (quantity: %d, weight: %d g) to Enterprise #%d. Payout blocked (insufficient reserve).",
            itemName, movedAmount, actualWeightG, Enterprise_GetDbId(enterpriseId));
        Audit_Log(
            Character_GetId(playerid),
            "RAW_DELIVERY",
            "PLAYER_LAYER1",
            "ENTERPRISE_WAREHOUSE",
            resourceItemId,
            movedAmount,
            auditDetails);
        return 1;
    }

    Enterprise_TakeReserve(enterpriseId, actualPayoutUsd);
    if (!Character_AddPhysicalCashUsd(playerid, actualPayoutUsd, CASH_FLAG_CLEAN))
    {
        new Float:px, Float:py, Float:pz;
        GetPlayerPos(playerid, px, py, pz);
        new cashIds[1];
        new cashAmounts[1];
        cashIds[0] = ITEM_ID_CASH_BUNDLE;
        cashAmounts[0] = actualPayoutUsd;
        Internal_DropItemsToWorld(
            playerid, cashIds, cashAmounts, 1, px, py, pz,
            GetPlayerInterior(playerid), GetPlayerVirtualWorld(playerid),
            "salary payment in cash");
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "[Warehouse]: Cash did not fit into inventory and was placed in a separate bundle on the ground.");
    }

    format(msg, sizeof(msg),
        "[Warehouse]: Accepted %s: %d pcs. (%s). Paid $%d from the enterprise treasury.",
        itemName, movedAmount, weightStr, actualPayoutUsd);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    new auditDetails[192];
    format(auditDetails, sizeof(auditDetails),
        "Delivery of raw materials '%s' (quantity: %d, weight: %d g) to the warehouse of enterprise #%d. Payout: $%d.",
        itemName, movedAmount, actualWeightG, Enterprise_GetDbId(enterpriseId), actualPayoutUsd);
    Audit_Log(
        Character_GetId(playerid),
        "RAW_DELIVERY",
        "PLAYER_LAYER1",
        "ENTERPRISE_WAREHOUSE",
        resourceItemId,
        movedAmount,
        auditDetails);
    return 1;
}

CMD:craft(playerid, params[])
{
    #pragma unused params

    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Crafting]: Your character has not yet been loaded.");
        return 1;
    }
    if (!Character_IsAlive(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Crafting]: A dead character cannot work at a workbench.");
        return 1;
    }
    if (IsPlayerInAnyVehicle(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Crafting]: Get out of the vehicle to work at the workbench.");
        return 1;
    }
    if (sCraftJob[playerid][E_JOB_ACTIVE])
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Crafting]: You are already completing a production order.");
        return 1;
    }

    new const nowTick = GetTickCount();
    if ((nowTick - sLastCraftCommandTick[playerid]) < CRAFT_COMMAND_COOLDOWN_MS)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Craft]: Not so fast. Wait a moment.");
        return 1;
    }
    sLastCraftCommandTick[playerid] = nowTick;

    new enterpriseId = INVALID_ENTERPRISE_ID;
    new E_ENTERPRISE_TYPE:enterpriseType = ENTERPRISE_NONE;
    new E_CRAFT_STATION:personalStation = CRAFT_STATION_HAND;
    Internal_ResolvePlayerCraftContext(playerid, enterpriseId, enterpriseType, personalStation);

    if (enterpriseId != INVALID_ENTERPRISE_ID)
    {
        if (Internal_IsPrimaryEnterpriseType(enterpriseType))
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "Primary extraction sites do not have manufacturing equipment. Deliver raw materials to a refinery or factory.");
            return 1;
        }
        if (enterpriseType != ENTERPRISE_REFINERY &&
            enterpriseType != ENTERPRISE_METALLURGY &&
            enterpriseType != ENTERPRISE_FACTORY &&
            enterpriseType != ENTERPRISE_CHOP_SHOP)
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Crafting]: This commercial enterprise does not have industrial manufacturing equipment.");
            return 1;
        }
    }

    new rowLine[256];
    new outputName[64];
    new stationTitle[32];
    new skillName[48];
    new skillValue, requiredSkill, timeSec;

    sCraftDialogBuffer[0] = '\0';
    sCraftDialogRecipeCount[playerid] = 0;

    new const layer1Slot = Character_GetLayer1Slot(playerid);

    foreach (new recipeSlot : RecipeIter)
    {
        if (!sRecipes[recipeSlot][E_RECIPE_VALID])
        {
            continue;
        }

        new const E_CRAFT_STATION:recipeStation = sRecipes[recipeSlot][E_RECIPE_STATION];
        if (!Internal_IsRecipeAllowedInContext(enterpriseType, personalStation, recipeStation))
        {
            continue;
        }

        if (sCraftDialogRecipeCount[playerid] >= MAX_VISIBLE_CRAFT_RECIPES)
        {
            break;
        }

        requiredSkill = sRecipes[recipeSlot][E_RECIPE_MIN_SKILL_LEVEL];
        skillValue = 0;
        if (sRecipes[recipeSlot][E_RECIPE_SKILL] >= SKILL_MELEE_BLUNT &&
            sRecipes[recipeSlot][E_RECIPE_SKILL] < MAX_SKILL_TYPES)
        {
            skillValue = Skills_Get(playerid, sRecipes[recipeSlot][E_RECIPE_SKILL]);
            Skills_GetNameRu(sRecipes[recipeSlot][E_RECIPE_SKILL], skillName, sizeof(skillName));
        }
        else
        {
            format(skillName, sizeof(skillName), "Without skill");
        }

        Item_GetName(sRecipes[recipeSlot][E_RECIPE_OUTPUT_ITEM_ID], outputName);
        Internal_GetStationTitleRu(recipeStation, stationTitle, sizeof(stationTitle));
        timeSec = sRecipes[recipeSlot][E_RECIPE_TIME_SEC];

        new const bool:skillOk = (skillValue >= requiredSkill);
        new inputSummary[160];
        inputSummary[0] = '\0';

        for (new inputIdx = 0; inputIdx < sRecipes[recipeSlot][E_RECIPE_INPUT_COUNT]; inputIdx++)
        {
            new inputItemName[64];
            Item_GetName(sRecipes[recipeSlot][E_RECIPE_INPUT_ITEM_ID][inputIdx], inputItemName);
            new const haveAmount = Storage_CountItemInTree(
                layer1Slot, sRecipes[recipeSlot][E_RECIPE_INPUT_ITEM_ID][inputIdx]);
            new part[96];
            format(part, sizeof(part), "%s %d/%d; ",
                inputItemName,
                haveAmount,
                sRecipes[recipeSlot][E_RECIPE_INPUT_AMOUNT][inputIdx]);
            strcat(inputSummary, part, sizeof(inputSummary));
        }

        format(rowLine, sizeof(rowLine),
            "%s%s | %s | %d sec | %s %d/%d | raw material: %s",
            skillOk ? ("") : ("[UNAVAILABLE]"),
            outputName,
            stationTitle,
            timeSec,
            skillName,
            skillValue,
            requiredSkill,
            inputSummary);

        strcat(sCraftDialogBuffer, rowLine, sizeof(sCraftDialogBuffer));
        strcat(sCraftDialogBuffer, "\n", sizeof(sCraftDialogBuffer));
        sCraftDialogRecipeMap[playerid][sCraftDialogRecipeCount[playerid]++] = recipeSlot;
    }

    if (sCraftDialogRecipeCount[playerid] <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "[Crafting]: There are no recipes available for this craft.");
        return 1;
    }

    new title[96];
    if (enterpriseId != INVALID_ENTERPRISE_ID)
    {
        new enterpriseName[64];
        Enterprise_GetName(enterpriseId, enterpriseName);
        format(title, sizeof(title), "Production: %s", enterpriseName);
    }
    else if (personalStation == CRAFT_STATION_WORKBENCH_WEAPON)
    {
        format(title, sizeof(title), "Property Workbench & Personal Crafting");
    }
    else
    {
        format(title, sizeof(title), "Personal Field Crafting (Handmade)");
    }
    ShowPlayerDialog(
        playerid,
        DIALOG_CRAFT_RECIPES,
        DIALOG_STYLE_LIST,
        title,
        sCraftDialogBuffer,
        "Make",
        "Close");
    return 1;
}

// =============================================================================
//  9. Œ¡–¿¡Œ“ ¿ ƒ»¿ÀŒ√Œ¬  –¿‘“¿
// =============================================================================

hook OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    if (dialogid != DIALOG_CRAFT_RECIPES)
    {
        return Y_HOOKS_CONTINUE_RETURN_0;
    }
    if (!Character_IsAlive(playerid))
    {
        return Y_HOOKS_BREAK_RETURN_1;
    }

    #pragma unused inputtext

    if (!response)
    {
        return Y_HOOKS_BREAK_RETURN_1;
    }
    if (!Character_IsLoaded(playerid) || IsPlayerInAnyVehicle(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Crafting]: Action not available.");
        return Y_HOOKS_BREAK_RETURN_1;
    }
    if (listitem < 0 || listitem >= sCraftDialogRecipeCount[playerid] ||
        listitem >= MAX_VISIBLE_CRAFT_RECIPES)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Crafting]: Incorrect recipe selection.");
        return Y_HOOKS_BREAK_RETURN_1;
    }

    new const recipeSlot = sCraftDialogRecipeMap[playerid][listitem];
    if (recipeSlot < 0 || recipeSlot >= MAX_CRAFT_RECIPES || !sRecipes[recipeSlot][E_RECIPE_VALID])
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Craft]: Recipe not found.");
        return Y_HOOKS_BREAK_RETURN_1;
    }

    new enterpriseId = INVALID_ENTERPRISE_ID;
    new E_ENTERPRISE_TYPE:enterpriseType = ENTERPRISE_NONE;
    new E_CRAFT_STATION:personalStation = CRAFT_STATION_HAND;
    Internal_ResolvePlayerCraftContext(playerid, enterpriseId, enterpriseType, personalStation);

    if (enterpriseId != INVALID_ENTERPRISE_ID && Internal_IsPrimaryEnterpriseType(enterpriseType))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Primary extraction sites do not have manufacturing equipment. Deliver raw materials to a refinery or factory.");
        return Y_HOOKS_BREAK_RETURN_1;
    }
    if (!Internal_IsRecipeAllowedInContext(enterpriseType, personalStation, sRecipes[recipeSlot][E_RECIPE_STATION]))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Crafting]: You have moved away from the workbench or this facility does not support the selected recipe.");
        return Y_HOOKS_BREAK_RETURN_1;
    }

    if (sCraftJob[playerid][E_JOB_ACTIVE])
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Crafting]: You are already completing a production order.");
        return Y_HOOKS_BREAK_RETURN_1;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Crafting]: Inventory not available.");
        return Y_HOOKS_BREAK_RETURN_1;
    }

    new const E_SKILL_TYPE:skillType = sRecipes[recipeSlot][E_RECIPE_SKILL];
    new const skillValue = (skillType >= SKILL_MELEE_BLUNT && skillType < MAX_SKILL_TYPES)
        ? Skills_Get(playerid, skillType)
        : 0;

    if (skillValue < sRecipes[recipeSlot][E_RECIPE_MIN_SKILL_LEVEL])
    {
        new msg[192];
        format(msg, sizeof(msg),
            "[Crafting]: Insufficient skill: required %d, you have %d.",
            sRecipes[recipeSlot][E_RECIPE_MIN_SKILL_LEVEL], skillValue);
        SendClientMessage(playerid, COLOR_UI_ERROR, msg);
        return Y_HOOKS_BREAK_RETURN_1;
    }

    // œÓ‚ÂÍ‡ Ë ‡Ò˜ÂÚ ‚ıÓ‰Ì˚ı ËÌ„Â‰ËÂÌÚÓ‚ Ò ÔÂÍÓÏ ÓÛÊÂÈÌËÍ‡
    new requiredAmounts[MAX_CRAFT_RECIPE_INPUTS];
    new const bool:hasGunsmithPerk = Roles_HasPerk(Character_GetRoleId(playerid), PERK_FIELD_GUNSMITH);

    for (new i = 0; i < sRecipes[recipeSlot][E_RECIPE_INPUT_COUNT]; i++)
    {
        new needed = sRecipes[recipeSlot][E_RECIPE_INPUT_AMOUNT][i];
        if (hasGunsmithPerk && sRecipes[recipeSlot][E_RECIPE_STATION] == CRAFT_STATION_WORKBENCH_WEAPON)
        {
            needed = ((needed * 3) + 3) / 4;
            if (needed < 1)
            {
                needed = 1;
            }
        }
        requiredAmounts[i] = needed;

        new const haveAmount = Storage_CountItemInTree(
            layer1Slot, sRecipes[recipeSlot][E_RECIPE_INPUT_ITEM_ID][i]);
        if (haveAmount < needed)
        {
            new itemName[64];
            Item_GetName(sRecipes[recipeSlot][E_RECIPE_INPUT_ITEM_ID][i], itemName);
            new msg[192];
            format(msg, sizeof(msg),
                "[Crafting]: Not enough raw materials: %s (need %d, have %d).",
                itemName, needed, haveAmount);
            SendClientMessage(playerid, COLOR_UI_ERROR, msg);
            return Y_HOOKS_BREAK_RETURN_1;
        }
    }

    new const bool:layer1WasLocked = Storage_IsMutexLocked(layer1Slot);
    if (!Storage_AcquireMutex(layer1Slot, playerid))
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "[Crafting]: Inventory is occupied by another action. Close the inventory window and repeat.");
        return Y_HOOKS_BREAK_RETURN_1;
    }

    new consumedAmounts[MAX_CRAFT_RECIPE_INPUTS];
    new bool:consumeFailed = false;

    for (new i = 0; i < sRecipes[recipeSlot][E_RECIPE_INPUT_COUNT]; i++)
    {
        new const consumed = Storage_RemoveItemInTree(
            layer1Slot, sRecipes[recipeSlot][E_RECIPE_INPUT_ITEM_ID][i], requiredAmounts[i]);
        consumedAmounts[i] = consumed;
        if (consumed < requiredAmounts[i])
        {
            consumeFailed = true;
            break;
        }
    }

    if (consumeFailed)
    {
        // ¬ÓÁ‚‡Ú ÛÊÂ ÒÔËÒ‡ÌÌ˚ı ËÌ„Â‰ËÂÌÚÓ‚ ‚ ËÌ‚ÂÌÚ‡¸
        for (new i = 0; i < sRecipes[recipeSlot][E_RECIPE_INPUT_COUNT]; i++)
        {
            if (consumedAmounts[i] <= 0)
            {
                continue;
            }
            new outItemSlot = INVALID_STORAGE_ITEM_SLOT;
            Storage_AddItem(
                layer1Slot,
                sRecipes[recipeSlot][E_RECIPE_INPUT_ITEM_ID][i],
                consumedAmounts[i],
                0, 100.0, 0, 0, "", outItemSlot);
        }

        if (!layer1WasLocked)
        {
            Storage_ReleaseMutex(layer1Slot);
        }
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Craft]: Failed to write off raw materials. The operation was cancelled, the ingredients were returned.");
        return Y_HOOKS_BREAK_RETURN_1;
    }

    if (!layer1WasLocked)
    {
        Storage_ReleaseMutex(layer1Slot);
    }

    // ‘ÓÏËÓ‚‡ÌËÂ Á‡‰‡ÌËˇ Ë Á‡ÔÛÒÍ Ú‡ÈÏÂ‡ ÔÓËÁ‚Ó‰ÒÚ‚‡
    Internal_ClearCraftJob(playerid);
    sCraftJob[playerid][E_JOB_ACTIVE] = true;
    sCraftJob[playerid][E_JOB_TOKEN] = Config_GetPlayerSessionToken(playerid);
    sCraftJob[playerid][E_JOB_RECIPE_SLOT] = recipeSlot;
    sCraftJob[playerid][E_JOB_INPUT_COUNT] = sRecipes[recipeSlot][E_RECIPE_INPUT_COUNT];

    for (new i = 0; i < sRecipes[recipeSlot][E_RECIPE_INPUT_COUNT]; i++)
    {
        sCraftJob[playerid][E_JOB_INPUT_ITEM_ID][i] = sRecipes[recipeSlot][E_RECIPE_INPUT_ITEM_ID][i];
        sCraftJob[playerid][E_JOB_INPUT_AMOUNT][i] = requiredAmounts[i];
    }

    new outputAmount = sRecipes[recipeSlot][E_RECIPE_OUTPUT_AMOUNT];
    if (sRecipes[recipeSlot][E_RECIPE_STATION] == CRAFT_STATION_WORKBENCH_CHEM &&
        Roles_HasPerk(Character_GetRoleId(playerid), PERK_CHEM_YIELD_40))
    {
        outputAmount = (outputAmount * 140) / 100;
        if (outputAmount < 1)
        {
            outputAmount = 1;
        }
    }
    sCraftJob[playerid][E_JOB_OUTPUT_AMOUNT] = outputAmount;

    GetPlayerPos(
        playerid,
        sCraftJob[playerid][E_JOB_POS_X],
        sCraftJob[playerid][E_JOB_POS_Y],
        sCraftJob[playerid][E_JOB_POS_Z]);
    sCraftJob[playerid][E_JOB_INTERIOR] = GetPlayerInterior(playerid);
    sCraftJob[playerid][E_JOB_VW] = GetPlayerVirtualWorld(playerid);

    new craftTimeSec = sRecipes[recipeSlot][E_RECIPE_TIME_SEC];
    new const speedBonus = skillValue / 10;
    if (speedBonus > 0)
    {
        craftTimeSec = (craftTimeSec * 100) / (100 + speedBonus);
    }
    if (craftTimeSec < 1)
    {
        craftTimeSec = 1;
    }

    new const token = sCraftJob[playerid][E_JOB_TOKEN];
    SetTimerEx("OnCraftingJobComplete", craftTimeSec * 1000, false, "dd", playerid, token);

    new outputName[64], msg[192];
    Item_GetName(sRecipes[recipeSlot][E_RECIPE_OUTPUT_ITEM_ID], outputName);
    format(msg, sizeof(msg),
        "[Crafting]: Order started: %s (quantity: %d). Production time: %d sec.",
        outputName, outputAmount, craftTimeSec);
    SendClientMessage(playerid, COLOR_UI_INFO, msg);
    return Y_HOOKS_BREAK_RETURN_1;
}

// =============================================================================
//  9.1. ÃŒ—“€ ƒÀﬂ MOD_VEHICLES (¿«— » ÿ–Œ“€)
// =============================================================================

public bool:Vehicles_FindGasStation(playerid, &enterprise_slot, &warehouse_slot)
{
    enterprise_slot = INVALID_ENTERPRISE_ID;
    warehouse_slot = INVALID_STORAGE_SLOT;

    new const ent = Enterprise_FindNearest(playerid, 10.0);
    if (ent == INVALID_ENTERPRISE_ID)
    {
        return false;
    }
    if (Enterprise_GetType(ent) != ENTERPRISE_GAS_STATION)
    {
        return false;
    }

    enterprise_slot = ent;
    warehouse_slot = Enterprise_GetWarehouseSlot(ent);
    return true;
}

public bool:Vehicles_FindChopShop(playerid, Float:radius, &enterprise_slot, &warehouse_slot)
{
    enterprise_slot = INVALID_ENTERPRISE_ID;
    warehouse_slot = INVALID_STORAGE_SLOT;

    new const ent = Enterprise_FindNearest(playerid, radius);
    if (ent == INVALID_ENTERPRISE_ID)
    {
        return false;
    }
    if (Enterprise_GetType(ent) != ENTERPRISE_CHOP_SHOP)
    {
        return false;
    }

    enterprise_slot = ent;
    warehouse_slot = Enterprise_GetWarehouseSlot(ent);
    return true;
}

// =============================================================================
// 10. —»—“≈ÃÕ€≈ ’” » (y_hooks)
// =============================================================================

hook OnGameModeInit()
{
    new const loadedEnterprises = Internal_LoadEnterprisesSync();
    new const loadedWorkPoints = Internal_LoadWorkPointsSync();
    new const loadedRecipes = Internal_LoadRecipesSync();

    Internal_CreateEnterpriseLabels();

    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        sCraftJob[i][E_JOB_ACTIVE] = false;
        sCraftDialogRecipeCount[i] = 0;
        sLastCraftCommandTick[i] = 0;
        sLastMiningTick[i] = 0;
        sLastCarrySprintWarnTick[i] = 0;
        WorkPoint_CancelPlayerWork(i, false);
    }

    printf("%s [Systems/Crafting] Production module launched (enterprises: %d, work_nodes: %d, recipes: %d).",
        SERVER_LOG_PREFIX, loadedEnterprises, loadedWorkPoints, loadedRecipes);
    return 1;
}

hook OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason

    if (sCraftJob[playerid][E_JOB_ACTIVE])
    {
        Internal_RefundCraftJob(playerid);
    }

    WorkPoint_CancelPlayerWork(playerid, false);
    sCraftDialogRecipeCount[playerid] = 0;
    sLastCraftCommandTick[playerid] = 0;
    sLastMiningTick[playerid] = 0;
    sLastCarrySprintWarnTick[playerid] = 0;
    return 1;
}

hook OnPlayerDeath(playerid, killerid, WEAPON:reason)
{
    #pragma unused killerid, reason
    WorkPoint_CancelPlayerWork(playerid, false);
    return 1;
}

hook OnPlayerStateChange(playerid, PLAYER_STATE:newstate, PLAYER_STATE:oldstate)
{
    #pragma unused oldstate
    if (newstate == PLAYER_STATE_DRIVER || newstate == PLAYER_STATE_PASSENGER)
    {
        if (sPlayerWorkState[playerid][E_PWS_IS_HARVESTING] || sPlayerWorkState[playerid][E_PWS_IS_CARRYING])
        {
            WorkPoint_CancelPlayerWork(playerid, true);
        }
    }
    return 1;
}

hook OnPlayerKeyStateChange(playerid, KEY:newkeys, KEY:oldkeys)
{
    #pragma unused oldkeys
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }

    if (sPlayerWorkState[playerid][E_PWS_IS_CARRYING] &&
        GetPlayerState(playerid) == PLAYER_STATE_ONFOOT &&
        ((newkeys & KEY_SPRINT) != KEY:0 || (newkeys & KEY_JUMP) != KEY:0))
    {
        ApplyAnimation(playerid, "CARRY", "crry_prtial", 4.1, false, true, true, true, 1, SYNC_ALL);
        SetPlayerSpecialAction(playerid, SPECIAL_ACTION_CARRY);

        new const nowTick = GetTickCount();
        if ((nowTick - sLastCarrySprintWarnTick[playerid]) >= WORK_CARRY_WARN_COOLDOWN_MS)
        {
            sLastCarrySprintWarnTick[playerid] = nowTick;
            SendClientMessage(playerid, COLOR_UI_WARNING,
                "[Carry]: You cannot sprint or jump while carrying cargo to the enterprise warehouse.");
        }
    }
    return 1;
}

hook OnPlayerEnterCheckpoint(playerid)
{
    if (sPlayerWorkState[playerid][E_PWS_IS_CARRYING])
    {
        new const entSlot = Enterprise_FindByDbId(sPlayerWorkState[playerid][E_PWS_ENT_DB_ID]);
        if (Enterprise_IsValid(entSlot) && Enterprise_IsPlayerNearWarehouse(playerid, entSlot))
        {
            Internal_CompleteCarryDropoff(playerid);
            return 1;
        }
    }
    return 1;
}

task Crafting_WorkNodeCooldownTask[1000]()
{
    if (Main_IsServerShuttingDown())
    {
        return;
    }

    new const nowUnix = gettime();
    foreach (new wpSlot : WorkPointIter)
    {
        if (!sEnterpriseWorkPoints[wpSlot][E_EWP_VALID])
        {
            continue;
        }
        new const availAt = sEnterpriseWorkPoints[wpSlot][E_EWP_AVAILABLE_AT_UNIX];
        if (availAt <= 0)
        {
            continue;
        }
        if (nowUnix < availAt)
        {
            Internal_UpdateWorkPointLabelText(wpSlot);
        }
        else
        {
            sEnterpriseWorkPoints[wpSlot][E_EWP_AVAILABLE_AT_UNIX] = 0;
            Internal_UpdateWorkPointLabelText(wpSlot);
        }
    }
}
