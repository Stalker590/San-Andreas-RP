/*
 * =============================================================================
 *  SAN ANDREAS RP - Universal Real Estate, Green/Blue Pickups & Constructor
 *  File:      gamemodes/modules/entities/mod_properties.pwn
 *  Items:     ROADMAP [8.3]  - Real Estate, Locks, Utilities & Garages
 *             ROADMAP [13.2] - Universal Property System, Green Pickups & Presets
 *             ROADMAP [13.3] - In-Game Admin Property Constructor (/createprop, /editprop, /delprop)
 *  Encoding:  Windows-1251 (CP1251) without BOM
 * =============================================================================
 */

#if defined _mod_properties_included
    #endinput
#endif
#define _mod_properties_included

#include <YSI_Coding\y_hooks>

// =============================================================================
//  1. CONSTANTS, DIALOGS, TYPES, PICKUPS & UTILITY TARIFFS
// =============================================================================

#define DIALOG_PROPERTY_MAIN                    (1800)
#define DIALOG_PROPERTY_CONFIRM                 (1801)
#define DIALOG_PROPERTY_INFO                    (1802)

#define DIALOG_PROP_CREATE_MAIN                 (1803)
#define DIALOG_PROP_CREATE_NAME                 (1804)
#define DIALOG_PROP_CREATE_TYPE                 (1805)
#define DIALOG_PROP_CREATE_OWNERSHIP            (1806)
#define DIALOG_PROP_CREATE_OWNER_ID             (1807)
#define DIALOG_PROP_CREATE_PRESET               (1808)
#define DIALOG_PROP_CREATE_PRICE                (1809)
#define DIALOG_PROP_CREATE_STORAGE              (1810)
#define DIALOG_PROP_CREATE_LOCK                 (1811)
#define DIALOG_PROP_CREATE_GARAGE               (1812)
#define DIALOG_PROP_EDIT_MAIN                   (1813)
#define DIALOG_PROP_DELETE_CONFIRM              (1814)
#define DIALOG_PROP_PRESET_CAT                  (1815)
#define DIALOG_PROP_PRESET_PAGE                 (1816)
#define DIALOG_GARAGE_EDIT_MAIN                 (1817)
#define DIALOG_GARAGE_EDIT_VW                   (1818)
#define DIALOG_GARAGE_EDIT_CAP                  (1819)
#define DIALOG_GARAGE_DELETE_CONFIRM            (1820)
#define DIALOG_GARAGE_PRESET_LIST               (1821)

#define INVALID_PROPERTY_ID                     (0)
#define PROPERTY_GARAGE_PLACE_MAX_DIST          (75.0)
#define PROPERTY_GARAGE_PICKUP_MODEL            (3096)
#define PROPERTY_GARAGE_VW_BASE                 (20000)
#define PROPERTY_PRESETS_PER_PAGE               (12)

#define PROPERTY_TYPE_NAME_LEN                  (48)
#define PROPERTY_ADDRESS_LEN                    (64)
#define PROPERTY_MAX_MENU_ACTIONS               (12)
#define PROPERTY_COMMAND_COOLDOWN_MS            (500)
#define PROPERTY_INTERACT_RADIUS                (4.0)
#define PROPERTY_GARAGE_RADIUS                  (12.0)
#define PROPERTY_LABEL_DRAW_DISTANCE            (18.0)
#define PROPERTY_LABEL_STREAM_DISTANCE          (80.0)

#define PROPERTY_PICKUP_FOR_SALE                (1273)
#define PROPERTY_PICKUP_OWNED                   (1272)

#define PROPERTY_BILLING_INTERVAL_SECONDS       (3600)
#define PROPERTY_UTILITY_DISCONNECT_LIMIT_USD   (500)
#define PROPERTY_UTILITY_CONFISCATE_LIMIT_USD   (5000)
#define PROPERTY_RENT_FRACTION_HOURS            (24)

#define PROPERTY_STORAGE_TRAILER_WEIGHT_G       (30000)
#define PROPERTY_STORAGE_TRAILER_VOLUME_ML      (40000)
#define PROPERTY_STORAGE_APARTMENT_WEIGHT_G     (60000)
#define PROPERTY_STORAGE_APARTMENT_VOLUME_ML    (90000)
#define PROPERTY_STORAGE_HOUSE_WEIGHT_G         (180000)
#define PROPERTY_STORAGE_HOUSE_VOLUME_ML        (260000)
#define PROPERTY_STORAGE_MANSION_WEIGHT_G       (500000)
#define PROPERTY_STORAGE_MANSION_VOLUME_ML      (800000)
#define PROPERTY_STORAGE_COMMERCIAL_WEIGHT_G    (120000)
#define PROPERTY_STORAGE_COMMERCIAL_VOLUME_ML   (220000)
#define PROPERTY_STORAGE_WAREHOUSE_WEIGHT_G     (5000000)
#define PROPERTY_STORAGE_WAREHOUSE_VOLUME_ML    (10000000)
#define PROPERTY_STORAGE_GARAGE_WEIGHT_G        (120000)
#define PROPERTY_STORAGE_GARAGE_VOLUME_ML       (220000)
#define PROPERTY_STORAGE_ORG_HQ_WEIGHT_G        (1000000)
#define PROPERTY_STORAGE_ORG_HQ_VOLUME_ML       (2000000)

#define PROPERTY_INTERIOR_ID                    (2)
#define PROPERTY_INTERIOR_X                     (225.75)
#define PROPERTY_INTERIOR_Y                     (1022.50)
#define PROPERTY_INTERIOR_Z                     (1084.00)
#define PROPERTY_VIRTUAL_WORLD_BASE             (10000)
#define PROPERTY_PREVIEW_VW_BASE                (19000)

#define MAX_INTERIOR_PRESETS                    (68)

#define ROLE_ID_EX_SWAT                         (24)
#define PROPERTY_MAX_LIST_ROWS                  (32)
#define PROPERTY_KEY_COPY_COST_USD              (150)

// Cross-module contracts with modules compiled after entities/mod_properties.pwn
forward bool:Banking_DebitAccount(playerid, amount, const reason[]);
forward bool:Banking_CreditAccount(playerid, amount, const reason[]);
forward Banking_GetBalance(playerid);
forward Dialogs_OpenExternalContainer(playerid, ext_storage_slot);
forward Forensics_CreateLockpickScratch(suspect_char_id, Float:x, Float:y, Float:z, interior, virtual_world);
forward bool:Admin_CheckPropCreatePerm(playerid, const action[]);
forward bool:Admin_CheckPropEditPerm(playerid, const action[]);
forward bool:Admin_HasPropEditPermSilent(playerid);
forward Admin_AuditPropertyAction(playerid, prop_db_id, const action[], amount, const details[]);
forward bool:Organizations_IsValidId(org_db_id);
forward Organizations_CopyName(org_db_id, output[], len);
forward bool:Organizations_CanUseOrgProperty(playerid, org_db_id);

// =============================================================================
//  2. ENUMERATIONS, INTERIOR PRESET CATALOG & STATIC POOLS (static stock)
// =============================================================================

enum E_PROPERTY_TYPE
{
    PROPERTY_TYPE_NONE = 0,
    PROPERTY_TYPE_TRAILER,
    PROPERTY_TYPE_APARTMENT,
    PROPERTY_TYPE_HOUSE,
    PROPERTY_TYPE_MANSION,
    PROPERTY_TYPE_COMMERCIAL,
    PROPERTY_TYPE_WAREHOUSE,
    PROPERTY_TYPE_GARAGE,
    PROPERTY_TYPE_ORG_HQ
};

enum E_PROPERTY_OWNERSHIP
{
    PROPERTY_OWN_STATE_FOR_SALE = 0,
    PROPERTY_OWN_STATE_FOR_RENT,
    PROPERTY_OWN_PRIVATE,
    PROPERTY_OWN_ORG_OWNED
};

enum E_PROPERTY_MENU_ACTION
{
    PROPERTY_MENU_NONE = 0,
    PROPERTY_MENU_INFO,
    PROPERTY_MENU_ENTER,
    PROPERTY_MENU_EXIT,
    PROPERTY_MENU_BUY,
    PROPERTY_MENU_RENT,
    PROPERTY_MENU_STORAGE,
    PROPERTY_MENU_PAY_UTILS,
    PROPERTY_MENU_LOCK,
    PROPERTY_MENU_GARAGE,
    PROPERTY_MENU_GARAGE_PLACE
};

enum E_INTERIOR_CATEGORY
{
    INT_CAT_RESIDENTIAL = 0,
    INT_CAT_COMMERCIAL,
    INT_CAT_INDUSTRIAL,
    INT_CAT_GARAGE,
    INT_CAT_GOVERNMENT,
    INT_CAT_SPECIAL
};

enum E_PROPERTY_CONFIRM_ACTION
{
    PROPERTY_CONFIRM_NONE = 0,
    PROPERTY_CONFIRM_BUY,
    PROPERTY_CONFIRM_RENT
};

enum E_INTERIOR_PRESET
{
    E_IP_ID,
    E_IP_NAME[48],
    E_PROPERTY_TYPE:E_IP_REC_TYPE,
    E_IP_INTERIOR_ID,
    Float:E_IP_INT_X,
    Float:E_IP_INT_Y,
    Float:E_IP_INT_Z,
    E_INTERIOR_CATEGORY:E_IP_CATEGORY,
    E_IP_CODE[40],
    Float:E_IP_ANGLE
};

enum E_PROPERTY_DATA
{
    bool:E_PROP_VALID,
    E_PROP_DB_ID,
    E_PROP_NAME[PROPERTY_ADDRESS_LEN],
    E_PROPERTY_TYPE:E_PROP_TYPE,
    E_PROPERTY_OWNERSHIP:E_PROP_OWNERSHIP,
    E_PROP_OWNER_CHAR_ID,
    E_PROP_OWNER_ORG_ID,
    E_PROP_PRICE_USD,
    E_PROP_RENT_PER_DAY_USD,
    E_PROP_UTILITY_DEBT_USD,
    bool:E_PROP_UTILITIES_ACTIVE,
    E_PROP_LOCK_LEVEL,
    bool:E_PROP_IS_LOCKED,
    E_PROP_STORAGE_DB_ID,
    E_PROP_STORAGE_SLOT,
    E_PROP_GARAGE_CAPACITY,
    Float:E_PROP_EXT_X,
    Float:E_PROP_EXT_Y,
    Float:E_PROP_EXT_Z,
    Float:E_PROP_EXT_A,
    Float:E_PROP_INT_X,
    Float:E_PROP_INT_Y,
    Float:E_PROP_INT_Z,
    E_PROP_INTERIOR_ID,
    E_PROP_VIRTUAL_WORLD,
    E_PROP_PRESET_ID,
    Float:E_PROP_GARAGE_X,
    Float:E_PROP_GARAGE_Y,
    Float:E_PROP_GARAGE_Z,
    Float:E_PROP_GARAGE_A,
    STREAMER_TAG_3D_TEXT_LABEL:E_PROP_LABEL,
    STREAMER_TAG_PICKUP:E_PROP_PICKUP,
    bool:E_PROP_IS_RENTED,
    bool:E_PROP_GARAGE_ENABLED,
    E_PROP_GARAGE_PRESET_ID,
    E_PROP_GARAGE_VW,
    bool:E_PROP_GARAGE_LOCKED,
    Float:E_PROP_GARAGE_EXIT_X,
    Float:E_PROP_GARAGE_EXIT_Y,
    Float:E_PROP_GARAGE_EXIT_Z,
    STREAMER_TAG_3D_TEXT_LABEL:E_PROP_GARAGE_LABEL,
    STREAMER_TAG_PICKUP:E_PROP_GARAGE_PICKUP
};

enum E_PROP_BUILDER_STATE
{
    bool:E_PB_ACTIVE,
    bool:E_PB_EDIT_MODE,
    E_PB_EDIT_DB_ID,
    E_PB_NAME[PROPERTY_ADDRESS_LEN],
    E_PROPERTY_TYPE:E_PB_TYPE,
    E_PROPERTY_OWNERSHIP:E_PB_OWNERSHIP,
    E_PB_OWNER_CHAR_ID,
    E_PB_OWNER_ORG_ID,
    E_PB_PRESET_ID,
    E_PB_PRICE_USD,
    E_PB_RENT_USD,
    E_PB_WEIGHT_G,
    E_PB_VOLUME_ML,
    E_PB_LOCK_LEVEL,
    E_PB_GARAGE_CAP,
    Float:E_PB_EXT_X,
    Float:E_PB_EXT_Y,
    Float:E_PB_EXT_Z,
    Float:E_PB_EXT_A,
    Float:E_PB_GARAGE_X,
    Float:E_PB_GARAGE_Y,
    Float:E_PB_GARAGE_Z,
    Float:E_PB_GARAGE_A,
    bool:E_PB_PREVIEWING,
    Float:E_PB_SAVED_X,
    Float:E_PB_SAVED_Y,
    Float:E_PB_SAVED_Z,
    E_PB_SAVED_INT,
    E_PB_SAVED_VW
};

enum E_BUILTIN_PROPERTY
{
    E_PROPERTY_TYPE:E_BP_TYPE,
    E_BP_PRESET_ID,
    E_BP_PRICE_USD,
    E_BP_RENT_PER_DAY_USD,
    E_BP_GARAGE_CAPACITY,
    Float:E_BP_EXT_X,
    Float:E_BP_EXT_Y,
    Float:E_BP_EXT_Z,
    Float:E_BP_EXT_A
};

static stock const gInteriorPresets[MAX_INTERIOR_PRESETS][E_INTERIOR_PRESET] =
{
    // Житлові (1..25)
    { 1,  "Сільський трейлер",                 PROPERTY_TYPE_TRAILER,    1,   244.41,   305.03,   999.14, INT_CAT_RESIDENTIAL, "INT_TRAILER_BASIC",         270.0 },
    { 2,  "Оновлений мобільний дім",           PROPERTY_TYPE_TRAILER,    2,   226.30,  1240.00,  1082.14, INT_CAT_RESIDENTIAL, "INT_TRAILER_CLEAN",          90.0 },
    { 3,  "Економ-студія",                     PROPERTY_TYPE_APARTMENT,  5,  2233.69, -1115.26,  1050.88, INT_CAT_RESIDENTIAL, "INT_APT_STUDIO",              0.0 },
    { 4,  "Недорога квартира в Гентоні",       PROPERTY_TYPE_APARTMENT,  8,  2365.22, -1135.59,  1050.88, INT_CAT_RESIDENTIAL, "INT_APT_LOW",                 0.0 },
    { 5,  "Двокімнатна квартира в центрі",     PROPERTY_TYPE_APARTMENT, 10,  2260.76, -1210.45,  1049.02, INT_CAT_RESIDENTIAL, "INT_APT_MEDIUM",             90.0 },
    { 6,  "Пентхаус у Темпл",                  PROPERTY_TYPE_APARTMENT,  6,  2317.82, -1026.75,  1050.21, INT_CAT_RESIDENTIAL, "INT_APT_LUXURY",              0.0 },
    { 7,  "Приміський сімейний будинок",       PROPERTY_TYPE_HOUSE,      6,  2196.79, -1204.35,  1049.02, INT_CAT_RESIDENTIAL, "INT_HOUSE_SUBURBAN",         90.0 },
    { 8,  "Бунгало Райдера в Гентоні",         PROPERTY_TYPE_HOUSE,      2,  2468.84, -1698.36,  1013.51, INT_CAT_RESIDENTIAL, "INT_HOUSE_RYDER",            90.0 },
    { 9,  "Сімейний дім Світа",                PROPERTY_TYPE_HOUSE,      1,  2527.02, -1679.21,  1015.50, INT_CAT_RESIDENTIAL, "INT_HOUSE_SWEET",           270.0 },
    { 10, "Будинок полковника Фюрбергера",     PROPERTY_TYPE_HOUSE,      8,  2807.62, -1174.10,  1025.57, INT_CAT_RESIDENTIAL, "INT_HOUSE_COLONEL",           0.0 },
    { 11, "Вікторіанський будинок СФ",         PROPERTY_TYPE_HOUSE,      5,  2308.79, -1212.88,  1049.02, INT_CAT_RESIDENTIAL, "INT_HOUSE_VICTORIAN",         0.0 },
    { 12, "Будинок сім'ї Джонсонів (CJ)",      PROPERTY_TYPE_HOUSE,      3,  2496.05, -1692.92,  1014.74, INT_CAT_RESIDENTIAL, "INT_HOUSE_CJ",              180.0 },
    { 13, "Особняк Медд Догга у Вайнвуді",     PROPERTY_TYPE_MANSION,    5,  1261.11,  -785.40,  1091.91, INT_CAT_RESIDENTIAL, "INT_MANSION_MADD_DOGG",     270.0 },
    { 14, "Маєток у Малхолланді",              PROPERTY_TYPE_MANSION,   12,  2324.42, -1149.55,  1050.71, INT_CAT_RESIDENTIAL, "INT_MANSION_EXECUTIVE",       0.0 },
    { 15, "Магазин 24/7 (#1)",                 PROPERTY_TYPE_COMMERCIAL,18,   -25.88,  -185.87,  1003.55, INT_CAT_COMMERCIAL,  "INT_COMM_247_STORE",          0.0 },
    { 16, "Корпоративний офіс",                PROPERTY_TYPE_COMMERCIAL, 3,  1494.33,  1304.94,  1093.29, INT_CAT_COMMERCIAL,  "INT_COMM_OFFICE_SUITE",     270.0 },
    { 17, "Малий вантажний склад",             PROPERTY_TYPE_WAREHOUSE,  1,  1412.64,    -1.79,  1000.92, INT_CAT_INDUSTRIAL,  "INT_WAREHOUSE_SMALL",        90.0 },
    { 18, "Сервісний ангар у Доерті",          PROPERTY_TYPE_GARAGE,    18,  1302.51,    -1.78,  1001.02, INT_CAT_GARAGE,      "INT_GARAGE_DOHERTY",         90.0 },
    { 19, "Штаб-квартира LSPD",                PROPERTY_TYPE_ORG_HQ,     6,   246.78,    63.90,  1003.64, INT_CAT_GOVERNMENT,  "INT_LSPD_HQ",                 0.0 },
    { 20, "Штаб-квартира SFPD",                PROPERTY_TYPE_ORG_HQ,    10,   246.37,   109.25,  1003.22, INT_CAT_GOVERNMENT,  "INT_SFPD_HQ",                 0.0 },
    { 21, "Штаб-квартира LVPD",                PROPERTY_TYPE_ORG_HQ,     3,   288.74,   169.35,  1007.17, INT_CAT_GOVERNMENT,  "INT_LVPD_HQ",                 0.0 },
    { 22, "Командний центр FBI",               PROPERTY_TYPE_ORG_HQ,     3,   238.66,   139.35,  1003.02, INT_CAT_GOVERNMENT,  "INT_FBI_COMMAND",             0.0 },
    // Додаткові житлові інтер'єри (23..33)
    { 23, "Сейфхаус у Гешбері",                PROPERTY_TYPE_HOUSE,      1,   223.04,  1287.08,  1082.14, INT_CAT_RESIDENTIAL, "INT_HOUSE_SAFEHOUSE_1",       0.0 },
    { 24, "Сейфхаус у Редсендс-Вест",          PROPERTY_TYPE_HOUSE,      4,   260.98,  1284.30,  1080.26, INT_CAT_RESIDENTIAL, "INT_HOUSE_SAFEHOUSE_2",       0.0 },
    { 25, "Сейфхаус у Прікл-Пайн",             PROPERTY_TYPE_HOUSE,      5,   226.78,  1114.29,  1080.99, INT_CAT_RESIDENTIAL, "INT_HOUSE_SAFEHOUSE_3",     270.0 },
    { 26, "Сейфхаус у Вердант-Блаффс",         PROPERTY_TYPE_HOUSE,     15,   295.14,  1472.26,  1080.26, INT_CAT_RESIDENTIAL, "INT_HOUSE_SAFEHOUSE_4",       0.0 },
    { 27, "Сейфхаус в Ель-Короні",             PROPERTY_TYPE_HOUSE,     15,   328.05,  1477.73,  1084.44, INT_CAT_RESIDENTIAL, "INT_HOUSE_SAFEHOUSE_5",       0.0 },
    { 28, "Сейфхаус у Віллоуфілді",            PROPERTY_TYPE_HOUSE,     15,   387.22,  1471.73,  1080.19, INT_CAT_RESIDENTIAL, "INT_HOUSE_SAFEHOUSE_6",      90.0 },
    { 29, "Кімната Деніз",                     PROPERTY_TYPE_HOUSE,      1,   245.23,   304.76,   999.15, INT_CAT_RESIDENTIAL, "INT_HOUSE_DENISE",          270.0 },
    { 30, "Люкс Міллі",                        PROPERTY_TYPE_HOUSE,      6,   346.87,   309.26,   999.16, INT_CAT_RESIDENTIAL, "INT_HOUSE_MILLIE",          270.0 },
    { 31, "Будинок Кеті в СФ",                 PROPERTY_TYPE_HOUSE,      2,   266.50,   305.00,   999.15, INT_CAT_RESIDENTIAL, "INT_HOUSE_KATIE",           270.0 },
    { 32, "Мотель Джефферсон",                 PROPERTY_TYPE_APARTMENT, 15,  2216.12, -1150.51,  1025.80, INT_CAT_RESIDENTIAL, "INT_HOUSE_JEFFERSON_MOTEL", 270.0 },
    { 33, "Люкс готелю V-Rock",                PROPERTY_TYPE_MANSION,    1,  2233.80,  1712.23,  1011.76, INT_CAT_RESIDENTIAL, "INT_MANSION_HOTEL_SUITE",   180.0 },
    // Комерційні (34..54)
    { 34, "Супермаркет 24/7 (#2)",             PROPERTY_TYPE_COMMERCIAL,17,   -25.13,  -139.07,  1003.55, INT_CAT_COMMERCIAL,  "INT_COMM_247_SUPER",          0.0 },
    { 35, "Міні-маркет 24/7 (#3)",             PROPERTY_TYPE_COMMERCIAL,16,   -25.88,  -139.07,  1003.55, INT_CAT_COMMERCIAL,  "INT_COMM_247_MINI",           0.0 },
    { 36, "Гіпермаркет 24/7 (#4)",             PROPERTY_TYPE_COMMERCIAL,10,     6.09,   -29.27,  1003.55, INT_CAT_COMMERCIAL,  "INT_COMM_247_LARGE",          0.0 },
    { 37, "Бар Ten Green Bottles",             PROPERTY_TYPE_COMMERCIAL,11,   501.98,   -69.15,   998.76, INT_CAT_COMMERCIAL,  "INT_COMM_BAR_LOUNGE",       180.0 },
    { 38, "Нічний клуб Альгамбра",             PROPERTY_TYPE_COMMERCIAL,17,   493.39,   -22.72,  1000.68, INT_CAT_COMMERCIAL,  "INT_COMM_ALHAMBRA_CLUB",      0.0 },
    { 39, "Стрип-клуб Pig Pen",                PROPERTY_TYPE_COMMERCIAL, 2,  1204.81,   -11.59,  1000.92, INT_CAT_COMMERCIAL,  "INT_COMM_PIG_PEN",            0.0 },
    { 40, "Клуб Джіззі (Pleasure Domes)",      PROPERTY_TYPE_COMMERCIAL, 3, -2636.69,  1402.42,   906.46, INT_CAT_COMMERCIAL,  "INT_COMM_JIZZY_CLUB",         0.0 },
    { 41, "Закусочна Burger Shot",             PROPERTY_TYPE_COMMERCIAL,10,   363.41,   -74.57,  1001.51, INT_CAT_COMMERCIAL,  "INT_COMM_BURGER_SHOT",      315.0 },
    { 42, "Ресторан Cluckin' Bell",            PROPERTY_TYPE_COMMERCIAL, 9,   365.67,   -11.61,  1001.85, INT_CAT_COMMERCIAL,  "INT_COMM_CLUCKIN_BELL",       0.0 },
    { 43, "Піцерія Well Stacked Pizza",        PROPERTY_TYPE_COMMERCIAL, 5,   372.35,  -133.55,  1001.49, INT_CAT_COMMERCIAL,  "INT_COMM_PIZZA_STACK",        0.0 },
    { 44, "Пончикова Rusty Brown's",           PROPERTY_TYPE_COMMERCIAL,17,   377.15,  -193.30,  1000.64, INT_CAT_COMMERCIAL,  "INT_COMM_DONUT_SHOP",         0.0 },
    { 45, "Магазин одягу Binco",               PROPERTY_TYPE_COMMERCIAL,15,   207.74,  -109.02,  1005.13, INT_CAT_COMMERCIAL,  "INT_COMM_BINCO",              0.0 },
    { 46, "Магазин одягу SubUrban",            PROPERTY_TYPE_COMMERCIAL, 1,   203.78,   -48.49,  1001.80, INT_CAT_COMMERCIAL,  "INT_COMM_SUBURBAN",           0.0 },
    { 47, "Магазин одягу ZIP",                 PROPERTY_TYPE_COMMERCIAL,18,   161.39,   -93.16,  1001.80, INT_CAT_COMMERCIAL,  "INT_COMM_ZIP",                0.0 },
    { 48, "Бутик Didier Sachs",                PROPERTY_TYPE_COMMERCIAL,14,   204.33,  -166.69,  1000.52, INT_CAT_COMMERCIAL,  "INT_COMM_DIDIER_SACHS",       0.0 },
    { 49, "Магазин одягу Victim",              PROPERTY_TYPE_COMMERCIAL, 5,   226.29,    -7.43,  1002.21, INT_CAT_COMMERCIAL,  "INT_COMM_VICTIM",            90.0 },
    { 50, "Спорттовари ProLaps",               PROPERTY_TYPE_COMMERCIAL, 3,   207.06,  -138.80,  1003.51, INT_CAT_COMMERCIAL,  "INT_COMM_PROLAPS",            0.0 },
    { 51, "Збройовий Ammu-Nation #1",          PROPERTY_TYPE_COMMERCIAL, 1,   286.15,   -40.64,  1001.52, INT_CAT_COMMERCIAL,  "INT_COMM_AMMUNATION_1",       0.0 },
    { 52, "Тир Ammu-Nation #2",                PROPERTY_TYPE_COMMERCIAL, 4,   285.80,   -84.55,  1001.52, INT_CAT_COMMERCIAL,  "INT_COMM_AMMUNATION_2",       0.0 },
    { 53, "Перукарня Old Reece",               PROPERTY_TYPE_COMMERCIAL, 2,   411.63,   -21.43,  1001.80, INT_CAT_COMMERCIAL,  "INT_COMM_BARBER",             0.0 },
    { 54, "Казино Four Dragons",               PROPERTY_TYPE_COMMERCIAL,10,  2016.27,  1017.78,   996.88, INT_CAT_COMMERCIAL,  "INT_COMM_CASINO_DRAGONS",    90.0 },
    // Промислові (55..58)
    { 55, "Великий вантажний склад",           PROPERTY_TYPE_WAREHOUSE, 18,  1302.52,    -1.79,  1001.03, INT_CAT_INDUSTRIAL,  "INT_WAREHOUSE_INDUSTRIAL",   90.0 },
    { 56, "М'ясокомбінат Сіндакко",            PROPERTY_TYPE_WAREHOUSE,  1,   965.00,  2160.00,  1011.03, INT_CAT_INDUSTRIAL,  "INT_IND_MEAT_FACTORY",       90.0 },
    { 57, "Палац креку Біг Смоука",            PROPERTY_TYPE_WAREHOUSE,  2,  2543.46, -1308.38,  1026.73, INT_CAT_INDUSTRIAL,  "INT_IND_CRACK_PALACE",        0.0 },
    { 58, "Лабораторія електроніки Zero RC",   PROPERTY_TYPE_WAREHOUSE,  6, -2240.47,   137.06,  1035.41, INT_CAT_INDUSTRIAL,  "INT_IND_RC_SHOP",           270.0 },
    // Гаражі (59..62)
    { 59, "Приватний гараж (2-4 авто)",        PROPERTY_TYPE_GARAGE,     3,   617.53,  -124.21,   997.99, INT_CAT_GARAGE,      "INT_GARAGE_SMALL",           90.0 },
    { 60, "Автомайстерня TransFender",         PROPERTY_TYPE_GARAGE,     1,   617.54,    -1.99,  1000.68, INT_CAT_GARAGE,      "INT_GARAGE_TRANSFENDER",     90.0 },
    { 61, "Тюнінг-бокс Loco Low Co",           PROPERTY_TYPE_GARAGE,     2,   615.28,   -74.29,   997.99, INT_CAT_GARAGE,      "INT_GARAGE_LOCO_LOW",        90.0 },
    { 62, "Тюнінг-бокс Wheel Arch Angels",     PROPERTY_TYPE_GARAGE,     1,   616.78,  -124.40,   997.99, INT_CAT_GARAGE,      "INT_GARAGE_WHEEL_ARCH",      90.0 },
    // Державні та Спеціальні (63..68)
    { 63, "Департамент планування мерії",      PROPERTY_TYPE_ORG_HQ,     3,   384.81,   173.80,  1008.38, INT_CAT_GOVERNMENT,  "INT_GOV_PLANNING",           90.0 },
    { 64, "Автошкола Сан-Фієрро",              PROPERTY_TYPE_ORG_HQ,     3, -2029.80,  -106.68,  1035.17, INT_CAT_GOVERNMENT,  "INT_GOV_DRIVING_SCHOOL",      0.0 },
    { 65, "Бункер Зони 69",                    PROPERTY_TYPE_ORG_HQ,     0,   268.57,  1883.99,   -30.09, INT_CAT_GOVERNMENT,  "INT_GOV_AREA69",            270.0 },
    { 66, "Спортзал у Гентоні (LS Gym)",       PROPERTY_TYPE_COMMERCIAL, 5,   772.11,    -3.89,  1000.73, INT_CAT_SPECIAL,     "INT_SPEC_GYM_LS",             0.0 },
    { 67, "Салон приватного літака Shamal",    PROPERTY_TYPE_MANSION,    1,     1.81,    32.38,  1199.59, INT_CAT_SPECIAL,     "INT_SPEC_SHAMAL_CABIN",       0.0 },
    { 68, "Арена Bloodbowl Stadium",           PROPERTY_TYPE_COMMERCIAL,15, -1394.20,   987.62,  1023.96, INT_CAT_SPECIAL,     "INT_SPEC_BLOODBOWL",          0.0 }
};

static stock sProperties[MAX_PROPERTIES][E_PROPERTY_DATA];
new Iterator:PropertyIter<MAX_PROPERTIES>;
static stock sNextPropertyDbId = 1;

static stock E_PROPERTY_MENU_ACTION:sPropertyMenuAction[MAX_PLAYERS][PROPERTY_MAX_MENU_ACTIONS];
static stock sPropertyMenuActionCount[MAX_PLAYERS];
static stock sPropertyPendingDbId[MAX_PLAYERS];
static stock E_PROPERTY_CONFIRM_ACTION:sPropertyConfirmAction[MAX_PLAYERS];
static stock sPropertyInsideDbId[MAX_PLAYERS];
static stock sPropertyLastCommandTick[MAX_PLAYERS];
static stock sPlayerGaragePlacementProp[MAX_PLAYERS];
static stock sPlayerGarageEditProp[MAX_PLAYERS];
static stock sPlayerInGarageProp[MAX_PLAYERS];
static stock sPlayerGarageDialogMap[MAX_PLAYERS][12];
static stock E_INTERIOR_CATEGORY:sPlayerPresetCat[MAX_PLAYERS];
static stock sPlayerPresetPage[MAX_PLAYERS];
static stock sPlayerPresetListMap[MAX_PLAYERS][PROPERTY_PRESETS_PER_PAGE + 4];
static stock sPlayerPresetListCount[MAX_PLAYERS];
static stock bool:sPlayerPresetForGarage[MAX_PLAYERS];

forward OnPropInteriorUnfreeze(playerid, session_token);
public OnPropInteriorUnfreeze(playerid, session_token)
{
    if (!IsPlayerConnected(playerid) || gPlayerSessionToken[playerid] != session_token)
    {
        return 0;
    }
    TogglePlayerControllable(playerid, true);
    return 1;
}

static stock Internal_TeleportWithFreezeGuard(playerid, interior_id, virtual_world, Float:x, Float:y, Float:z, Float:angle)
{
    SetPlayerVirtualWorld(playerid, virtual_world);
    SetPlayerInterior(playerid, interior_id);
    TogglePlayerControllable(playerid, false);
    Utils_SetPlayerPos(playerid, x, y, z);
    SetPlayerFacingAngle(playerid, angle);
    SetCameraBehindPlayer(playerid);
    SetTimerEx("OnPropInteriorUnfreeze", 1000, false, "dd", playerid, gPlayerSessionToken[playerid]);
    return 1;
}

static stock Internal_GetPresetCodeById(preset_id, output[], len = sizeof(output))
{
    for (new i = 0; i < MAX_INTERIOR_PRESETS; i++)
    {
        if (gInteriorPresets[i][E_IP_ID] == preset_id)
        {
            format(output, len, "%s", gInteriorPresets[i][E_IP_CODE]);
            return 1;
        }
    }
    format(output, len, "INT_GARAGE_SMALL");
    return 0;
}

static stock Internal_FindPresetIndexByCode(const code[])
{
    for (new i = 0; i < MAX_INTERIOR_PRESETS; i++)
    {
        if (!strcmp(gInteriorPresets[i][E_IP_CODE], code, true))
        {
            return i;
        }
    }
    return 58; // INT_GARAGE_SMALL
}
static stock sPropertyBillingCounter = 0;
static stock sPropBuilder[MAX_PLAYERS][E_PROP_BUILDER_STATE];

static stock const sBuiltinProperties[12][E_BUILTIN_PROPERTY] =
{
    { PROPERTY_TYPE_TRAILER,    1,  15000,   0,     0, 2222.0,  -1150.0, 25.8,  0.0 },
    { PROPERTY_TYPE_APARTMENT,  3,  80000,   0,     0, 2233.0,  -1159.0, 25.8,  90.0 },
    { PROPERTY_TYPE_HOUSE,      7,  250000,  0,     2, 2495.0,  -1690.0, 14.8,  180.0 },
    { PROPERTY_TYPE_MANSION,    12, 2000000, 0,     4, 2800.0,  -1170.0, 25.5,  270.0 },
    { PROPERTY_TYPE_COMMERCIAL, 16, 500000,  0,     0, 1352.0,  -1759.0, 13.5,  0.0 },
    { PROPERTY_TYPE_WAREHOUSE,  17, 1000000, 0,     0, 2403.0,  -1406.0, 24.0,  0.0 },
    { PROPERTY_TYPE_GARAGE,     18, 150000,  0,     3, 1940.0,  -1772.0, 13.4,  0.0 },
    { PROPERTY_TYPE_HOUSE,      8,  0,      1500,   2, -1981.0, 137.0,   27.7,  90.0 },
    { PROPERTY_TYPE_APARTMENT,  5,  0,      800,    0, 2134.0,  1990.0,  10.8,  180.0 },
    { PROPERTY_TYPE_TRAILER,    2,  0,      300,    0, -382.0,  -1426.0, 25.7,  270.0 },
    { PROPERTY_TYPE_COMMERCIAL, 15, 0,      2500,   0, 1658.0,  2196.0,  10.8,  0.0 },
    { PROPERTY_TYPE_GARAGE,     18, 0,      500,    2, -1676.0, 413.0,   7.2,   0.0 }
};

// =============================================================================
//  3. INTERNAL HELPER FUNCTIONS (static stock)
// =============================================================================

static stock Internal_GetTypeString(E_PROPERTY_TYPE:propType, output[], len = sizeof(output))
{
    switch (propType)
    {
        case PROPERTY_TYPE_TRAILER:    format(output, len, "TRAILER");
        case PROPERTY_TYPE_APARTMENT:  format(output, len, "APARTMENT");
        case PROPERTY_TYPE_HOUSE:      format(output, len, "HOUSE");
        case PROPERTY_TYPE_MANSION:    format(output, len, "MANSION");
        case PROPERTY_TYPE_COMMERCIAL: format(output, len, "COMMERCIAL");
        case PROPERTY_TYPE_WAREHOUSE:  format(output, len, "WAREHOUSE");
        case PROPERTY_TYPE_GARAGE:     format(output, len, "GARAGE");
        case PROPERTY_TYPE_ORG_HQ:     format(output, len, "ORG_HQ");
        default:                       format(output, len, "TRAILER");
    }
    return 1;
}

static stock E_PROPERTY_TYPE:Internal_ParseType(const typeStr[])
{
    if (!strcmp(typeStr, "APARTMENT", true))  return PROPERTY_TYPE_APARTMENT;
    if (!strcmp(typeStr, "HOUSE", true))      return PROPERTY_TYPE_HOUSE;
    if (!strcmp(typeStr, "MANSION", true))    return PROPERTY_TYPE_MANSION;
    if (!strcmp(typeStr, "COMMERCIAL", true)) return PROPERTY_TYPE_COMMERCIAL;
    if (!strcmp(typeStr, "WAREHOUSE", true))  return PROPERTY_TYPE_WAREHOUSE;
    if (!strcmp(typeStr, "GARAGE", true))     return PROPERTY_TYPE_GARAGE;
    if (!strcmp(typeStr, "ORG_HQ", true))     return PROPERTY_TYPE_ORG_HQ;
    return PROPERTY_TYPE_TRAILER;
}

static stock Internal_GetOwnershipString(E_PROPERTY_OWNERSHIP:ownership, output[], len = sizeof(output))
{
    switch (ownership)
    {
        case PROPERTY_OWN_STATE_FOR_RENT: format(output, len, "STATE_FOR_RENT");
        case PROPERTY_OWN_PRIVATE:        format(output, len, "PRIVATE");
        case PROPERTY_OWN_ORG_OWNED:      format(output, len, "ORG_OWNED");
        default:                          format(output, len, "STATE_FOR_SALE");
    }
    return 1;
}

static stock E_PROPERTY_OWNERSHIP:Internal_ParseOwnership(const ownershipStr[])
{
    if (!strcmp(ownershipStr, "STATE_FOR_RENT", true)) return PROPERTY_OWN_STATE_FOR_RENT;
    if (!strcmp(ownershipStr, "PRIVATE", true))        return PROPERTY_OWN_PRIVATE;
    if (!strcmp(ownershipStr, "ORG_OWNED", true))      return PROPERTY_OWN_ORG_OWNED;
    return PROPERTY_OWN_STATE_FOR_SALE;
}

stock Properties_GetTypeTitleRu(E_PROPERTY_TYPE:propType, output[], len = sizeof(output))
{
    switch (propType)
    {
        case PROPERTY_TYPE_TRAILER:    format(output, len, "Трейлер");
        case PROPERTY_TYPE_APARTMENT:  format(output, len, "Квартира");
        case PROPERTY_TYPE_HOUSE:      format(output, len, "Будинок");
        case PROPERTY_TYPE_MANSION:    format(output, len, "Особняк");
        case PROPERTY_TYPE_COMMERCIAL: format(output, len, "Комерційне приміщення");
        case PROPERTY_TYPE_WAREHOUSE:  format(output, len, "Склад");
        case PROPERTY_TYPE_GARAGE:     format(output, len, "Гараж");
        case PROPERTY_TYPE_ORG_HQ:     format(output, len, "Штаб організації");
        default:                       format(output, len, "Нерухомість");
    }
    return 1;
}

static stock Internal_GetDefaultPresetForType(E_PROPERTY_TYPE:propType)
{
    switch (propType)
    {
        case PROPERTY_TYPE_TRAILER:    return 1;
        case PROPERTY_TYPE_APARTMENT:  return 3;
        case PROPERTY_TYPE_HOUSE:      return 7;
        case PROPERTY_TYPE_MANSION:    return 12;
        case PROPERTY_TYPE_COMMERCIAL: return 16;
        case PROPERTY_TYPE_WAREHOUSE:  return 17;
        case PROPERTY_TYPE_GARAGE:     return 18;
        case PROPERTY_TYPE_ORG_HQ:     return 19;
        default:                       return 3;
    }
    return 3;
}

static stock Internal_GetPresetCoords(presetId, &interiorId, &Float:intX, &Float:intY, &Float:intZ)
{
    new idx = presetId - 1;
    if (idx < 0 || idx >= MAX_INTERIOR_PRESETS)
    {
        idx = 2;
    }
    interiorId = gInteriorPresets[idx][E_IP_INTERIOR_ID];
    intX = gInteriorPresets[idx][E_IP_INT_X];
    intY = gInteriorPresets[idx][E_IP_INT_Y];
    intZ = gInteriorPresets[idx][E_IP_INT_Z];
    return 1;
}

static stock Internal_GetPresetName(presetId, output[], len = sizeof(output))
{
    new idx = presetId - 1;
    if (idx < 0 || idx >= MAX_INTERIOR_PRESETS)
    {
        format(output, len, "Власний інтер'єр");
        return 0;
    }
    format(output, len, "%s", gInteriorPresets[idx][E_IP_NAME]);
    return 1;
}

static stock Internal_GetPickupModel(E_PROPERTY_OWNERSHIP:ownership)
{
    if (ownership == PROPERTY_OWN_PRIVATE || ownership == PROPERTY_OWN_ORG_OWNED)
    {
        return PROPERTY_PICKUP_OWNED;
    }
    return PROPERTY_PICKUP_FOR_SALE;
}

static stock Internal_GetPropertyLabelText(property_db_id, output[], len = sizeof(output))
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        output[0] = EOS;
        return 0;
    }

    new typeName[PROPERTY_TYPE_NAME_LEN], priceStr[32], rentStr[32];
    Properties_GetTypeTitleRu(sProperties[slot][E_PROP_TYPE], typeName, sizeof(typeName));
    Utils_FormatMoney(sProperties[slot][E_PROP_PRICE_USD], priceStr);
    Utils_FormatMoney(sProperties[slot][E_PROP_RENT_PER_DAY_USD], rentStr);

    new titleLine[96];
    if (sProperties[slot][E_PROP_NAME][0] != EOS &&
        strcmp(sProperties[slot][E_PROP_NAME], "Property", true) != 0 &&
        strcmp(sProperties[slot][E_PROP_NAME], typeName, true) != 0)
    {
        format(titleLine, sizeof(titleLine), "%s (%s #%d)", sProperties[slot][E_PROP_NAME], typeName, property_db_id);
    }
    else
    {
        format(titleLine, sizeof(titleLine), "%s #%d", typeName, property_db_id);
    }

    if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_ORG_OWNED)
    {
        new orgName[64];
        Organizations_CopyName(sProperties[slot][E_PROP_OWNER_ORG_ID], orgName, sizeof(orgName));
        if (orgName[0] == EOS)
        {
            format(orgName, sizeof(orgName), "Організація #%d", sProperties[slot][E_PROP_OWNER_ORG_ID]);
        }
        format(output, len,
            "%s\nОрганізація: %s\nНатисніть [Y] (/act) або /property",
            titleLine, orgName);
    }
    else if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_PRIVATE)
    {
        format(output, len,
            "%s\nПриватна власність (Власник #%d)\nНатисніть [Y] (/act) або /property",
            titleLine, sProperties[slot][E_PROP_OWNER_CHAR_ID]);
    }
    else if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_STATE_FOR_RENT)
    {
        format(output, len,
            "%s\nОренда: %s / добу\nНатисніть [Y] (/act) або /property",
            titleLine, rentStr);
    }
    else
    {
        format(output, len,
            "%s\nПродається: %s\nНатисніть [Y] (/act) або /property",
            titleLine, priceStr);
    }
    return 1;
}

static stock Internal_RefreshVisuals(property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }

    new text[256];
    Internal_GetPropertyLabelText(property_db_id, text, sizeof(text));

    if (sProperties[slot][E_PROP_LABEL] != STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID)
    {
        DestroyDynamic3DTextLabel(sProperties[slot][E_PROP_LABEL]);
        sProperties[slot][E_PROP_LABEL] = STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID;
    }
    sProperties[slot][E_PROP_LABEL] = CreateDynamic3DTextLabel(
        text,
        COLOR_UI_INFO,
        sProperties[slot][E_PROP_EXT_X],
        sProperties[slot][E_PROP_EXT_Y],
        sProperties[slot][E_PROP_EXT_Z] + 0.85,
        PROPERTY_LABEL_DRAW_DISTANCE,
        INVALID_PLAYER_ID,
        INVALID_VEHICLE_ID,
        0,
        0, 0, -1,
        PROPERTY_LABEL_STREAM_DISTANCE);

    if (sProperties[slot][E_PROP_PICKUP] != STREAMER_TAG_PICKUP:INVALID_STREAMER_ID)
    {
        DestroyDynamicPickup(sProperties[slot][E_PROP_PICKUP]);
        sProperties[slot][E_PROP_PICKUP] = STREAMER_TAG_PICKUP:INVALID_STREAMER_ID;
    }
    new const pickupModel = Internal_GetPickupModel(sProperties[slot][E_PROP_OWNERSHIP]);
    sProperties[slot][E_PROP_PICKUP] = CreateDynamicPickup(
        pickupModel,
        1,
        sProperties[slot][E_PROP_EXT_X],
        sProperties[slot][E_PROP_EXT_Y],
        sProperties[slot][E_PROP_EXT_Z] + 0.2,
        0,
        0,
        -1,
        PROPERTY_LABEL_STREAM_DISTANCE);

    // Standalone garage pickup & 3D text label
    if (sProperties[slot][E_PROP_GARAGE_LABEL] != STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID)
    {
        DestroyDynamic3DTextLabel(sProperties[slot][E_PROP_GARAGE_LABEL]);
        sProperties[slot][E_PROP_GARAGE_LABEL] = STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID;
    }
    if (sProperties[slot][E_PROP_GARAGE_PICKUP] != STREAMER_TAG_PICKUP:INVALID_STREAMER_ID)
    {
        DestroyDynamicPickup(sProperties[slot][E_PROP_GARAGE_PICKUP]);
        sProperties[slot][E_PROP_GARAGE_PICKUP] = STREAMER_TAG_PICKUP:INVALID_STREAMER_ID;
    }
    if (sProperties[slot][E_PROP_GARAGE_ENABLED] &&
        (sProperties[slot][E_PROP_GARAGE_X] != 0.0 || sProperties[slot][E_PROP_GARAGE_Y] != 0.0))
    {
        new gText[160];
        format(gText, sizeof(gText),
            "{FFC800}Гараж #%d{FFFFFF}\nМісткість: %d авто | %s\nВведіть /garage або [Y]",
            property_db_id,
            sProperties[slot][E_PROP_GARAGE_CAPACITY],
            sProperties[slot][E_PROP_GARAGE_LOCKED] ? ("{FF6666}Замкнено") : ("{66FF66}Відчинено"));
        sProperties[slot][E_PROP_GARAGE_LABEL] = CreateDynamic3DTextLabel(
            gText,
            COLOR_UI_INFO,
            sProperties[slot][E_PROP_GARAGE_X],
            sProperties[slot][E_PROP_GARAGE_Y],
            sProperties[slot][E_PROP_GARAGE_Z] + 0.85,
            PROPERTY_LABEL_DRAW_DISTANCE,
            INVALID_PLAYER_ID,
            INVALID_VEHICLE_ID,
            0,
            0, 0, -1,
            PROPERTY_LABEL_STREAM_DISTANCE);
        sProperties[slot][E_PROP_GARAGE_PICKUP] = CreateDynamicPickup(
            PROPERTY_GARAGE_PICKUP_MODEL,
            1,
            sProperties[slot][E_PROP_GARAGE_X],
            sProperties[slot][E_PROP_GARAGE_Y],
            sProperties[slot][E_PROP_GARAGE_Z] + 0.2,
            0, 0, -1,
            PROPERTY_LABEL_STREAM_DISTANCE);
    }
    return 1;
}

static stock Internal_RefreshLabel(property_db_id)
{
    return Internal_RefreshVisuals(property_db_id);
}

static stock Internal_GetStorageLimits(E_PROPERTY_TYPE:propType, &weightG, &volumeMl)
{
    switch (propType)
    {
        case PROPERTY_TYPE_TRAILER:
        {
            weightG = PROPERTY_STORAGE_TRAILER_WEIGHT_G;
            volumeMl = PROPERTY_STORAGE_TRAILER_VOLUME_ML;
        }
        case PROPERTY_TYPE_APARTMENT:
        {
            weightG = PROPERTY_STORAGE_APARTMENT_WEIGHT_G;
            volumeMl = PROPERTY_STORAGE_APARTMENT_VOLUME_ML;
        }
        case PROPERTY_TYPE_HOUSE:
        {
            weightG = PROPERTY_STORAGE_HOUSE_WEIGHT_G;
            volumeMl = PROPERTY_STORAGE_HOUSE_VOLUME_ML;
        }
        case PROPERTY_TYPE_MANSION:
        {
            weightG = PROPERTY_STORAGE_MANSION_WEIGHT_G;
            volumeMl = PROPERTY_STORAGE_MANSION_VOLUME_ML;
        }
        case PROPERTY_TYPE_COMMERCIAL:
        {
            weightG = PROPERTY_STORAGE_COMMERCIAL_WEIGHT_G;
            volumeMl = PROPERTY_STORAGE_COMMERCIAL_VOLUME_ML;
        }
        case PROPERTY_TYPE_WAREHOUSE:
        {
            weightG = PROPERTY_STORAGE_WAREHOUSE_WEIGHT_G;
            volumeMl = PROPERTY_STORAGE_WAREHOUSE_VOLUME_ML;
        }
        case PROPERTY_TYPE_ORG_HQ:
        {
            weightG = PROPERTY_STORAGE_ORG_HQ_WEIGHT_G;
            volumeMl = PROPERTY_STORAGE_ORG_HQ_VOLUME_ML;
        }
        default:
        {
            weightG = PROPERTY_STORAGE_GARAGE_WEIGHT_G;
            volumeMl = PROPERTY_STORAGE_GARAGE_VOLUME_ML;
        }
    }
    return 1;
}

static stock Internal_GetUtilityHourlyUsd(E_PROPERTY_TYPE:propType)
{
    switch (propType)
    {
        case PROPERTY_TYPE_NONE:       return 10;
        case PROPERTY_TYPE_TRAILER:    return 5;
        case PROPERTY_TYPE_APARTMENT:  return 15;
        case PROPERTY_TYPE_HOUSE:      return 30;
        case PROPERTY_TYPE_MANSION:    return 100;
        case PROPERTY_TYPE_COMMERCIAL: return 40;
        case PROPERTY_TYPE_WAREHOUSE:  return 80;
        case PROPERTY_TYPE_GARAGE:     return 20;
        case PROPERTY_TYPE_ORG_HQ:     return 0;
    }
    return 10;
}

static stock Internal_GetLockLevel(E_PROPERTY_TYPE:propType)
{
    switch (propType)
    {
        case PROPERTY_TYPE_NONE:       return 1;
        case PROPERTY_TYPE_ORG_HQ:     return 5;
        case PROPERTY_TYPE_MANSION:    return 4;
        case PROPERTY_TYPE_WAREHOUSE:  return 3;
        case PROPERTY_TYPE_COMMERCIAL: return 3;
        case PROPERTY_TYPE_HOUSE:      return 2;
        case PROPERTY_TYPE_APARTMENT:  return 2;
        case PROPERTY_TYPE_GARAGE:     return 2;
        case PROPERTY_TYPE_TRAILER:    return 1;
    }
    return 1;
}

static stock Internal_DestroyPropertyVisuals(slot)
{
    if (slot < 0 || slot >= MAX_PROPERTIES)
    {
        return 0;
    }
    if (sProperties[slot][E_PROP_LABEL] != STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID)
    {
        DestroyDynamic3DTextLabel(sProperties[slot][E_PROP_LABEL]);
        sProperties[slot][E_PROP_LABEL] = STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID;
    }
    if (sProperties[slot][E_PROP_PICKUP] != STREAMER_TAG_PICKUP:INVALID_STREAMER_ID)
    {
        DestroyDynamicPickup(sProperties[slot][E_PROP_PICKUP]);
        sProperties[slot][E_PROP_PICKUP] = STREAMER_TAG_PICKUP:INVALID_STREAMER_ID;
    }
    return 1;
}

static stock Internal_ResetPropertySlot(slot)
{
    Internal_DestroyPropertyVisuals(slot);
    sProperties[slot][E_PROP_VALID] = false;
    sProperties[slot][E_PROP_DB_ID] = 0;
    format(sProperties[slot][E_PROP_NAME], PROPERTY_ADDRESS_LEN, "Property");
    sProperties[slot][E_PROP_TYPE] = PROPERTY_TYPE_NONE;
    sProperties[slot][E_PROP_OWNERSHIP] = PROPERTY_OWN_STATE_FOR_SALE;
    sProperties[slot][E_PROP_OWNER_CHAR_ID] = 0;
    sProperties[slot][E_PROP_OWNER_ORG_ID] = 0;
    sProperties[slot][E_PROP_PRICE_USD] = 0;
    sProperties[slot][E_PROP_RENT_PER_DAY_USD] = 0;
    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = 0;
    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
    sProperties[slot][E_PROP_LOCK_LEVEL] = 1;
    sProperties[slot][E_PROP_IS_LOCKED] = true;
    sProperties[slot][E_PROP_STORAGE_DB_ID] = 0;
    sProperties[slot][E_PROP_STORAGE_SLOT] = INVALID_STORAGE_SLOT;
    sProperties[slot][E_PROP_GARAGE_CAPACITY] = 0;
    sProperties[slot][E_PROP_EXT_X] = 0.0;
    sProperties[slot][E_PROP_EXT_Y] = 0.0;
    sProperties[slot][E_PROP_EXT_Z] = 0.0;
    sProperties[slot][E_PROP_EXT_A] = 0.0;
    sProperties[slot][E_PROP_INT_X] = PROPERTY_INTERIOR_X;
    sProperties[slot][E_PROP_INT_Y] = PROPERTY_INTERIOR_Y;
    sProperties[slot][E_PROP_INT_Z] = PROPERTY_INTERIOR_Z;
    sProperties[slot][E_PROP_INTERIOR_ID] = PROPERTY_INTERIOR_ID;
    sProperties[slot][E_PROP_VIRTUAL_WORLD] = 0;
    sProperties[slot][E_PROP_PRESET_ID] = 3;
    sProperties[slot][E_PROP_GARAGE_X] = 0.0;
    sProperties[slot][E_PROP_GARAGE_Y] = 0.0;
    sProperties[slot][E_PROP_GARAGE_Z] = 0.0;
    sProperties[slot][E_PROP_GARAGE_A] = 0.0;
    sProperties[slot][E_PROP_LABEL] = STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID;
    sProperties[slot][E_PROP_PICKUP] = STREAMER_TAG_PICKUP:INVALID_STREAMER_ID;
    sProperties[slot][E_PROP_IS_RENTED] = false;
    return 1;
}

stock Properties_FindByDbId(property_db_id)
{
    if (property_db_id <= 0)
    {
        return -1;
    }
    foreach (new slot : PropertyIter)
    {
        if (sProperties[slot][E_PROP_VALID] && sProperties[slot][E_PROP_DB_ID] == property_db_id)
        {
            return slot;
        }
    }
    return -1;
}

stock bool:Properties_IsValid(property_db_id)
{
    return (Properties_FindByDbId(property_db_id) >= 0);
}

stock Properties_GetDbId(slot)
{
    if (slot < 0 || slot >= MAX_PROPERTIES || !sProperties[slot][E_PROP_VALID])
    {
        return 0;
    }
    return sProperties[slot][E_PROP_DB_ID];
}

static stock Internal_AddProperty(
    db_id,
    E_PROPERTY_TYPE:propType,
    E_PROPERTY_OWNERSHIP:ownership,
    owner_char_id,
    owner_org_id,
    price_usd,
    rent_per_day_usd,
    utility_debt_usd,
    bool:utilities_active,
    lock_level,
    bool:is_locked,
    storage_db_id,
    garage_capacity,
    Float:ext_x,
    Float:ext_y,
    Float:ext_z,
    Float:ext_a,
    interior_id,
    virtual_world,
    preset_id = 0,
    const prop_name[] = "Property",
    custom_weight_g = 0,
    custom_volume_ml = 0)
{
    new const slot = Iter_Free(PropertyIter);
    if (slot == INVALID_ITERATOR_SLOT)
    {
        return -1;
    }

    Iter_Add(PropertyIter, slot);
    Internal_ResetPropertySlot(slot);

    new resolvedPreset = preset_id;
    if (resolvedPreset < 1 || resolvedPreset > MAX_INTERIOR_PRESETS)
    {
        resolvedPreset = Internal_GetDefaultPresetForType(propType);
    }

    new presetInt = interior_id;
    new Float:intX = PROPERTY_INTERIOR_X;
    new Float:intY = PROPERTY_INTERIOR_Y;
    new Float:intZ = PROPERTY_INTERIOR_Z;
    Internal_GetPresetCoords(resolvedPreset, presetInt, intX, intY, intZ);
    if (interior_id > 0 && preset_id <= 0)
    {
        presetInt = interior_id;
    }

    new const resolvedVw = (virtual_world >= PROPERTY_VIRTUAL_WORLD_BASE)
        ? virtual_world
        : (PROPERTY_VIRTUAL_WORLD_BASE + db_id);

    sProperties[slot][E_PROP_VALID] = true;
    sProperties[slot][E_PROP_DB_ID] = db_id;
    if (prop_name[0] != EOS)
    {
        format(sProperties[slot][E_PROP_NAME], PROPERTY_ADDRESS_LEN, "%s", prop_name);
    }
    else
    {
        Properties_GetTypeTitleRu(propType, sProperties[slot][E_PROP_NAME], PROPERTY_ADDRESS_LEN);
    }
    sProperties[slot][E_PROP_TYPE] = propType;
    sProperties[slot][E_PROP_OWNERSHIP] = ownership;
    sProperties[slot][E_PROP_OWNER_CHAR_ID] = owner_char_id;
    sProperties[slot][E_PROP_OWNER_ORG_ID] = owner_org_id;
    sProperties[slot][E_PROP_PRICE_USD] = price_usd;
    sProperties[slot][E_PROP_RENT_PER_DAY_USD] = rent_per_day_usd;
    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = utility_debt_usd;
    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = utilities_active;
    sProperties[slot][E_PROP_LOCK_LEVEL] = lock_level;
    sProperties[slot][E_PROP_IS_LOCKED] = is_locked;
    sProperties[slot][E_PROP_GARAGE_CAPACITY] = garage_capacity;
    sProperties[slot][E_PROP_EXT_X] = ext_x;
    sProperties[slot][E_PROP_EXT_Y] = ext_y;
    sProperties[slot][E_PROP_EXT_Z] = ext_z;
    sProperties[slot][E_PROP_EXT_A] = ext_a;
    sProperties[slot][E_PROP_INT_X] = intX;
    sProperties[slot][E_PROP_INT_Y] = intY;
    sProperties[slot][E_PROP_INT_Z] = intZ;
    sProperties[slot][E_PROP_INTERIOR_ID] = presetInt;
    sProperties[slot][E_PROP_VIRTUAL_WORLD] = resolvedVw;
    sProperties[slot][E_PROP_PRESET_ID] = resolvedPreset;
    sProperties[slot][E_PROP_IS_RENTED] = (rent_per_day_usd > 0 && price_usd <= 0);

    new weightG = custom_weight_g;
    new volumeMl = custom_volume_ml;
    if (weightG <= 0 || volumeMl <= 0)
    {
        Internal_GetStorageLimits(propType, weightG, volumeMl);
    }

    new storageSlot = INVALID_STORAGE_SLOT;
    if (storage_db_id > 0)
    {
        storageSlot = Storage_FindByDbId(storage_db_id);
        sProperties[slot][E_PROP_STORAGE_DB_ID] = storage_db_id;
    }
    if (storageSlot != INVALID_STORAGE_SLOT)
    {
        sProperties[slot][E_PROP_STORAGE_SLOT] = storageSlot;
    }
    else if (storage_db_id > 0)
    {
        storageSlot = Storage_Create(
            STORAGE_PROPERTY_STASH,
            db_id,
            weightG,
            volumeMl,
            false,
            lock_level,
            intX,
            intY,
            intZ,
            presetInt,
            resolvedVw,
            0,
            storage_db_id);
    }
    else
    {
        storageSlot = Storage_Create(
            STORAGE_PROPERTY_STASH,
            db_id,
            weightG,
            volumeMl,
            false,
            lock_level,
            intX,
            intY,
            intZ,
            presetInt,
            resolvedVw);
        if (storageSlot != INVALID_STORAGE_SLOT)
        {
            sProperties[slot][E_PROP_STORAGE_DB_ID] = Storage_GetDbId(storageSlot);
        }
    }
    sProperties[slot][E_PROP_STORAGE_SLOT] = storageSlot;

    Internal_RefreshVisuals(db_id);
    return slot;
}

static stock Internal_EncodePresetCode(preset_id, output[], max_len = sizeof(output))
{
    switch (preset_id)
    {
        case 1, 2:   format(output, max_len, "INT_TRAILER_BASIC");
        case 3, 4:   format(output, max_len, "INT_APT_LOW");
        case 5, 6:   format(output, max_len, "INT_APT_LUXURY");
        case 7, 8, 9, 10: format(output, max_len, "INT_HOUSE_SUBURBAN");
        case 11:     format(output, max_len, "INT_HOUSE_VICTORIAN");
        case 12, 13: format(output, max_len, "INT_MANSION_MADD_DOGG");
        case 14:     format(output, max_len, "INT_MANSION_EXECUTIVE");
        case 19:     format(output, max_len, "INT_LSPD_HQ");
        case 20:     format(output, max_len, "INT_SFPD_HQ");
        case 21:     format(output, max_len, "INT_LVPD_HQ");
        case 22:     format(output, max_len, "INT_FBI_COMMAND");
        default:     format(output, max_len, "INT_PRESET_%d", preset_id);
    }
    return 1;
}

static stock Internal_ParsePresetCode(const code[])
{
    if (!strcmp(code, "INT_TRAILER_BASIC", true)) return 1;
    if (!strcmp(code, "INT_APT_LOW", true) || !strcmp(code, "INT_ECONOMY_APT", true)) return 4;
    if (!strcmp(code, "INT_APT_LUXURY", true) || !strcmp(code, "INT_SF_LUXURY_LOFT", true)) return 5;
    if (!strcmp(code, "INT_HOUSE_SUBURBAN", true) || !strcmp(code, "INT_MEDIUM_HOUSE", true)) return 7;
    if (!strcmp(code, "INT_HOUSE_VICTORIAN", true)) return 11;
    if (!strcmp(code, "INT_MANSION_MADD_DOGG", true) || !strcmp(code, "INT_VINEWOOD_MANSION", true)) return 13;
    if (!strcmp(code, "INT_MANSION_EXECUTIVE", true) || !strcmp(code, "INT_LV_PENTHOUSE", true)) return 14;
    if (!strcmp(code, "INT_LSPD_HQ", true)) return 19;
    if (!strcmp(code, "INT_SFPD_HQ", true)) return 20;
    if (!strcmp(code, "INT_LVPD_HQ", true)) return 21;
    if (!strcmp(code, "INT_FBI_COMMAND", true)) return 22;
    if (!strcmp(code, "INT_PRESET_", true, 11))
    {
        new const parsed = strval(code[11]);
        if (parsed >= 1 && parsed <= MAX_INTERIOR_PRESETS) return parsed;
    }
    return 1;
}

static stock Internal_InsertPropertyDb(slot)
{
    if (slot < 0 || slot >= MAX_PROPERTIES || !sProperties[slot][E_PROP_VALID] || !DB_IsConnected())
    {
        return 0;
    }

    new typeStr[24], ownershipStr[24], presetCode[48], intCode[48], escName[128];
    Internal_GetTypeString(sProperties[slot][E_PROP_TYPE], typeStr, sizeof(typeStr));
    Internal_GetOwnershipString(sProperties[slot][E_PROP_OWNERSHIP], ownershipStr, sizeof(ownershipStr));
    Internal_EncodePresetCode(sProperties[slot][E_PROP_PRESET_ID], presetCode, sizeof(presetCode));
    Bridge_EncodeInteriorCode(sProperties[slot][E_PROP_INTERIOR_ID], intCode, sizeof(intCode));
    Bridge_EscapeJson(sProperties[slot][E_PROP_NAME], escName, sizeof(escName));

    new payload[1152];
    format(payload, sizeof(payload),
        "{\"action\":\"create\",\"id\":%d,\"name\":\"%s\",\"prop_type\":\"%s\",\"ownership\":\"%s\",\"owner_char_id\":%d,\"owner_org_id\":%d,\"interior_preset_code\":\"%s\",\"purchase_price_usd\":%d,\"rent_per_day_usd\":%d,\"utility_debt_usd\":%d,\"utilities_active\":%s,\"lock_level\":%d,\"is_locked\":%s,\"storage_id\":%d,\"garage_capacity\":%d,\"ext_x\":%.3f,\"ext_y\":%.3f,\"ext_z\":%.3f,\"int_x\":%.3f,\"int_y\":%.3f,\"int_z\":%.3f,\"interior_code\":\"%s\",\"dimension_id\":%d,\"garage_x\":%.3f,\"garage_y\":%.3f,\"garage_z\":%.3f,\"garage_a\":%.3f}",
        sProperties[slot][E_PROP_DB_ID],
        escName,
        typeStr,
        ownershipStr,
        sProperties[slot][E_PROP_OWNER_CHAR_ID],
        sProperties[slot][E_PROP_OWNER_ORG_ID],
        presetCode,
        sProperties[slot][E_PROP_PRICE_USD],
        sProperties[slot][E_PROP_RENT_PER_DAY_USD],
        sProperties[slot][E_PROP_UTILITY_DEBT_USD],
        sProperties[slot][E_PROP_UTILITIES_ACTIVE] ? ("true") : ("false"),
        sProperties[slot][E_PROP_LOCK_LEVEL],
        sProperties[slot][E_PROP_IS_LOCKED] ? ("true") : ("false"),
        sProperties[slot][E_PROP_STORAGE_DB_ID],
        sProperties[slot][E_PROP_GARAGE_CAPACITY],
        sProperties[slot][E_PROP_EXT_X],
        sProperties[slot][E_PROP_EXT_Y],
        sProperties[slot][E_PROP_EXT_Z],
        sProperties[slot][E_PROP_INT_X],
        sProperties[slot][E_PROP_INT_Y],
        sProperties[slot][E_PROP_INT_Z],
        intCode,
        sProperties[slot][E_PROP_VIRTUAL_WORLD],
        sProperties[slot][E_PROP_GARAGE_X],
        sProperties[slot][E_PROP_GARAGE_Y],
        sProperties[slot][E_PROP_GARAGE_Z],
        sProperties[slot][E_PROP_GARAGE_A]);
    Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/properties/save", payload);
    return 1;
}

static stock Internal_SeedBuiltinProperties()
{
    for (new i = 0; i < sizeof(sBuiltinProperties); i++)
    {
        new const dbId = i + 1;
        new const E_PROPERTY_OWNERSHIP:ownership = (sBuiltinProperties[i][E_BP_PRICE_USD] > 0)
            ? PROPERTY_OWN_STATE_FOR_SALE
            : PROPERTY_OWN_STATE_FOR_RENT;

        new presetInt = PROPERTY_INTERIOR_ID;
        new Float:intX, Float:intY, Float:intZ;
        Internal_GetPresetCoords(sBuiltinProperties[i][E_BP_PRESET_ID], presetInt, intX, intY, intZ);

        new typeTitle[PROPERTY_ADDRESS_LEN];
        Properties_GetTypeTitleRu(sBuiltinProperties[i][E_BP_TYPE], typeTitle, sizeof(typeTitle));

        new const slot = Internal_AddProperty(
            dbId,
            sBuiltinProperties[i][E_BP_TYPE],
            ownership,
            0,
            0,
            sBuiltinProperties[i][E_BP_PRICE_USD],
            sBuiltinProperties[i][E_BP_RENT_PER_DAY_USD],
            0,
            true,
            Internal_GetLockLevel(sBuiltinProperties[i][E_BP_TYPE]),
            true,
            0,
            sBuiltinProperties[i][E_BP_GARAGE_CAPACITY],
            sBuiltinProperties[i][E_BP_EXT_X],
            sBuiltinProperties[i][E_BP_EXT_Y],
            sBuiltinProperties[i][E_BP_EXT_Z],
            sBuiltinProperties[i][E_BP_EXT_A],
            presetInt,
            PROPERTY_VIRTUAL_WORLD_BASE + dbId,
            sBuiltinProperties[i][E_BP_PRESET_ID],
            typeTitle);

        if (slot >= 0)
        {
            Internal_InsertPropertyDb(slot);
        }
    }

    if (sNextPropertyDbId < (sizeof(sBuiltinProperties) + 1))
    {
        sNextPropertyDbId = sizeof(sBuiltinProperties) + 1;
    }
    return 1;
}

static stock Internal_LoadPropertiesSync()
{
    if (!Engine_CallSyncInit("GET", "/properties/list", "{}"))
    {
        printf("%s [Entities/Properties] [ERROR] Failed to fetch /api/v1/properties/list from sarpEngine!",
            SERVER_LOG_PREFIX);
        return 0;
    }

    new const rows = Bridge_RespArraySize("properties");
    new maxId = 0;

    for (new r = 0; r < rows; r++)
    {
        new typeStr[24], ownershipStr[24], propName[PROPERTY_ADDRESS_LEN], presetCode[48], intCode[48];
        new const dbId = Bridge_RespArrayGetInt("properties", r, "id", 0);
        if (dbId > maxId)
        {
            maxId = dbId;
        }
        Bridge_RespArrayGetString("properties", r, "name", propName, sizeof(propName));
        if (propName[0] == '\0')
        {
            format(propName, sizeof(propName), "Нерухомість #%d", dbId);
        }
        Bridge_RespArrayGetString("properties", r, "prop_type", typeStr, sizeof(typeStr));
        Bridge_RespArrayGetString("properties", r, "ownership", ownershipStr, sizeof(ownershipStr));
        new const ownerChar = Bridge_RespArrayGetInt("properties", r, "owner_char_id", 0);
        new const ownerOrg = Bridge_RespArrayGetInt("properties", r, "owner_org_id", 0);
        Bridge_RespArrayGetString("properties", r, "interior_preset_code", presetCode, sizeof(presetCode));
        new const presetId = Internal_ParsePresetCode(presetCode);
        new const price = Bridge_RespArrayGetInt("properties", r, "purchase_price_usd", 25000);
        new const rent = Bridge_RespArrayGetInt("properties", r, "rent_per_day_usd", 0);
        new const debt = Bridge_RespArrayGetInt("properties", r, "utility_debt_usd", 0);
        new const utilitiesInt = Bridge_RespArrayGetInt("properties", r, "utilities_active", 1);
        new const lockLevel = Bridge_RespArrayGetInt("properties", r, "lock_level", 1);
        new const lockedInt = Bridge_RespArrayGetInt("properties", r, "is_locked", 1);
        new const storageDbId = Bridge_RespArrayGetInt("properties", r, "storage_id", 0);
        new const garageCapacity = Bridge_RespArrayGetInt("properties", r, "garage_capacity", 0);
        new const Float:extX = Bridge_RespArrayGetFloat("properties", r, "ext_x", 0.0);
        new const Float:extY = Bridge_RespArrayGetFloat("properties", r, "ext_y", 0.0);
        new const Float:extZ = Bridge_RespArrayGetFloat("properties", r, "ext_z", 0.0);
        new const Float:intX = Bridge_RespArrayGetFloat("properties", r, "int_x", 0.0);
        new const Float:intY = Bridge_RespArrayGetFloat("properties", r, "int_y", 0.0);
        new const Float:intZ = Bridge_RespArrayGetFloat("properties", r, "int_z", 0.0);
        Bridge_RespArrayGetString("properties", r, "interior_code", intCode, sizeof(intCode));
        new const interiorId = Bridge_ResolveInteriorId(intCode);
        new const vw = Bridge_RespArrayGetInt("properties", r, "dimension_id", 10000 + dbId);
        new const Float:gx = Bridge_RespArrayGetFloat("properties", r, "garage_x", 0.0);
        new const Float:gy = Bridge_RespArrayGetFloat("properties", r, "garage_y", 0.0);
        new const Float:gz = Bridge_RespArrayGetFloat("properties", r, "garage_z", 0.0);
        new const Float:ga = Bridge_RespArrayGetFloat("properties", r, "garage_a", 0.0);

        new const slot = Internal_AddProperty(
            dbId,
            Internal_ParseType(typeStr),
            Internal_ParseOwnership(ownershipStr),
            ownerChar, ownerOrg,
            price, rent,
            debt, (utilitiesInt != 0),
            lockLevel, (lockedInt != 0),
            storageDbId, garageCapacity,
            extX, extY, extZ, 0.0,
            interiorId, vw,
            presetId, propName);

        if (slot >= 0)
        {
            sProperties[slot][E_PROP_INT_X] = intX;
            sProperties[slot][E_PROP_INT_Y] = intY;
            sProperties[slot][E_PROP_INT_Z] = intZ;
            sProperties[slot][E_PROP_INTERIOR_ID] = interiorId;
            new const gEnabled = Bridge_RespArrayGetInt("properties", r, "garage_enabled", 0);
            new const Float:gAngle = Bridge_RespArrayGetFloat("properties", r, "garage_angle", ga);
            new gIntCode[48];
            Bridge_RespArrayGetString("properties", r, "garage_interior_code", gIntCode, sizeof(gIntCode));
            new const gDim = Bridge_RespArrayGetInt("properties", r, "garage_dimension_id", PROPERTY_GARAGE_VW_BASE + dbId);
            new const gLocked = Bridge_RespArrayGetInt("properties", r, "garage_is_locked", 1);
            new const Float:gEx = Bridge_RespArrayGetFloat("properties", r, "garage_exit_x", gx);
            new const Float:gEy = Bridge_RespArrayGetFloat("properties", r, "garage_exit_y", gy);
            new const Float:gEz = Bridge_RespArrayGetFloat("properties", r, "garage_exit_z", gz);

            sProperties[slot][E_PROP_GARAGE_X] = gx;
            sProperties[slot][E_PROP_GARAGE_Y] = gy;
            sProperties[slot][E_PROP_GARAGE_Z] = gz;
            sProperties[slot][E_PROP_GARAGE_A] = gAngle;
            sProperties[slot][E_PROP_GARAGE_ENABLED] = (gEnabled != 0);
            new const gPresetIdx = Internal_FindPresetIndexByCode(gIntCode);
            sProperties[slot][E_PROP_GARAGE_PRESET_ID] = gInteriorPresets[gPresetIdx][E_IP_ID];
            sProperties[slot][E_PROP_GARAGE_VW] = (gDim > 0) ? gDim : (PROPERTY_GARAGE_VW_BASE + dbId);
            sProperties[slot][E_PROP_GARAGE_LOCKED] = (gLocked != 0);
            sProperties[slot][E_PROP_GARAGE_EXIT_X] = gEx;
            sProperties[slot][E_PROP_GARAGE_EXIT_Y] = gEy;
            sProperties[slot][E_PROP_GARAGE_EXIT_Z] = gEz;
            sProperties[slot][E_PROP_GARAGE_LABEL] = STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID;
            sProperties[slot][E_PROP_GARAGE_PICKUP] = STREAMER_TAG_PICKUP:INVALID_STREAMER_ID;
            Internal_RefreshVisuals(dbId);
        }
    }

    if (maxId >= sNextPropertyDbId)
    {
        sNextPropertyDbId = maxId + 1;
    }


    return 1;
}

// =============================================================================
//  4. PUBLIC REAL ESTATE API (Properties_*)
// =============================================================================

stock Properties_GetNearestProperty(playerid, Float:radius, &property_db_id)
{
    property_db_id = 0;
    if (!IsPlayerConnected(playerid))
    {
        return -1;
    }

    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);

    new bestSlot = -1;
    new Float:bestDistance = radius + 0.001;

    foreach (new slot : PropertyIter)
    {
        if (!sProperties[slot][E_PROP_VALID])
        {
            continue;
        }
        new const Float:dist = Utils_GetDistance3D(px, py, pz,
            sProperties[slot][E_PROP_EXT_X],
            sProperties[slot][E_PROP_EXT_Y],
            sProperties[slot][E_PROP_EXT_Z]);
        if (dist <= bestDistance)
        {
            bestDistance = dist;
            bestSlot = slot;
        }
    }

    if (bestSlot >= 0)
    {
        property_db_id = sProperties[bestSlot][E_PROP_DB_ID];
    }
    return bestSlot;
}

public bool:Properties_GetExteriorPos(property_db_id, &Float:x, &Float:y, &Float:z, &Float:a)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        x = 0.0;
        y = 0.0;
        z = 0.0;
        a = 0.0;
        return false;
    }
    x = sProperties[slot][E_PROP_EXT_X];
    y = sProperties[slot][E_PROP_EXT_Y];
    z = sProperties[slot][E_PROP_EXT_Z];
    a = sProperties[slot][E_PROP_EXT_A];
    return true;
}

public bool:Properties_GetGarageSpawnPos(property_db_id, &Float:x, &Float:y, &Float:z, &Float:a)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        x = 0.0;
        y = 0.0;
        z = 0.0;
        a = 0.0;
        return false;
    }
    if (sProperties[slot][E_PROP_GARAGE_X] != 0.0 || sProperties[slot][E_PROP_GARAGE_Y] != 0.0)
    {
        x = sProperties[slot][E_PROP_GARAGE_X];
        y = sProperties[slot][E_PROP_GARAGE_Y];
        z = sProperties[slot][E_PROP_GARAGE_Z];
        a = sProperties[slot][E_PROP_GARAGE_A];
        return true;
    }
    x = sProperties[slot][E_PROP_EXT_X] + 3.0;
    y = sProperties[slot][E_PROP_EXT_Y] + 3.0;
    z = sProperties[slot][E_PROP_EXT_Z];
    a = sProperties[slot][E_PROP_EXT_A];
    return true;
}

stock bool:Properties_GetInteriorPos(property_db_id, &Float:x, &Float:y, &Float:z, &interior, &virtual_world)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        x = 0.0;
        y = 0.0;
        z = 0.0;
        interior = 0;
        virtual_world = 0;
        return false;
    }
    x = sProperties[slot][E_PROP_INT_X];
    y = sProperties[slot][E_PROP_INT_Y];
    z = sProperties[slot][E_PROP_INT_Z];
    interior = sProperties[slot][E_PROP_INTERIOR_ID];
    virtual_world = sProperties[slot][E_PROP_VIRTUAL_WORLD];
    return true;
}

stock bool:Properties_PlayerHasKey(playerid, property_db_id)
{
    if (!Character_IsLoaded(playerid))
    {
        return false;
    }
    new slots[2];
    slots[0] = Character_GetLayer1Slot(playerid);
    slots[1] = Character_GetLayer2Slot(playerid);
    for (new s = 0; s < 2; s++)
    {
        if (!Storage_IsValidSlot(slots[s]))
        {
            continue;
        }
        new itemSlot = Storage_GetFirstItemSlot(slots[s]);
        while (itemSlot != INVALID_STORAGE_ITEM_SLOT)
        {
            if (Storage_GetItemDefId(itemSlot) == ITEM_ID_PHYSICAL_KEYS &&
                Storage_GetItemMetaInt2(itemSlot) == property_db_id)
            {
                return true;
            }
            itemSlot = Storage_GetNextItemSlot(itemSlot);
        }
    }
    return false;
}

stock bool:Properties_IsOwner(playerid, property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0 || !Character_IsLoaded(playerid))
    {
        return false;
    }
    if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_PRIVATE &&
        sProperties[slot][E_PROP_OWNER_CHAR_ID] == Character_GetId(playerid))
    {
        return true;
    }
    if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_ORG_OWNED &&
        sProperties[slot][E_PROP_OWNER_ORG_ID] > 0 &&
        Character_GetOrgId(playerid) == sProperties[slot][E_PROP_OWNER_ORG_ID] &&
        Organizations_CanUseOrgProperty(playerid, sProperties[slot][E_PROP_OWNER_ORG_ID]))
    {
        return true;
    }
    return false;
}

stock bool:Properties_IsOrgMemberAccess(playerid, property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0 || !Character_IsLoaded(playerid))
    {
        return false;
    }
    if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_ORG_OWNED &&
        sProperties[slot][E_PROP_OWNER_ORG_ID] > 0 &&
        Character_GetOrgId(playerid) == sProperties[slot][E_PROP_OWNER_ORG_ID])
    {
        return true;
    }
    return false;
}

stock bool:Properties_IsPlayerInsideOrgProperty(playerid, org_db_id)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || org_db_id <= 0)
    {
        return false;
    }
    new const propDbId = sPropertyInsideDbId[playerid];
    if (propDbId <= 0)
    {
        return false;
    }
    new const slot = Properties_FindByDbId(propDbId);
    if (slot < 0)
    {
        return false;
    }
    return (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_ORG_OWNED &&
            sProperties[slot][E_PROP_OWNER_ORG_ID] == org_db_id);
}

public bool:Properties_GetNearestOwnedGarage(playerid, &property_db_id, &capacity)
{
    property_db_id = 0;
    capacity = 0;
    if (!Character_IsLoaded(playerid))
    {
        return false;
    }

    new nearestDbId = 0;
    new const nearestSlot = Properties_GetNearestProperty(playerid, PROPERTY_GARAGE_RADIUS, nearestDbId);
    if (nearestSlot < 0)
    {
        return false;
    }
    if (sProperties[nearestSlot][E_PROP_GARAGE_CAPACITY] <= 0)
    {
        return false;
    }
    if (!Properties_IsOwner(playerid, nearestDbId) && !Properties_IsOrgMemberAccess(playerid, nearestDbId))
    {
        return false;
    }

    property_db_id = nearestDbId;
    capacity = sProperties[nearestSlot][E_PROP_GARAGE_CAPACITY];
    return true;
}

static stock bool:Internal_PlayerHasPropertyKeyOrOwner(playerid, property_db_id)
{
    return (Properties_IsOwner(playerid, property_db_id) ||
            Properties_IsOrgMemberAccess(playerid, property_db_id) ||
            Properties_PlayerHasKey(playerid, property_db_id));
}

static stock bool:Internal_CommandAllowed(playerid)
{
    new const nowTick = GetTickCount();
    if ((nowTick - sPropertyLastCommandTick[playerid]) < PROPERTY_COMMAND_COOLDOWN_MS)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "Не так швидко: дочекайтеся завершення попередньої операції.");
        return false;
    }
    sPropertyLastCommandTick[playerid] = nowTick;
    return true;
}

static stock Internal_IssuePropertyKey(playerid, property_db_id)
{
    new const layer1 = Character_GetLayer1Slot(playerid);
    new const layer2 = Character_GetLayer2Slot(playerid);
    new targetStorage = Storage_IsValidSlot(layer1) ? layer1 : layer2;
    if (!Storage_IsValidSlot(targetStorage))
    {
        return false;
    }

    new keyMeta[64];
    format(keyMeta, sizeof(keyMeta), "PROPERTY-%d", property_db_id);
    new outItem = INVALID_STORAGE_ITEM_SLOT;
    new E_STORAGE_RESULT:result = Storage_AddItem(
        targetStorage,
        ITEM_ID_PHYSICAL_KEYS,
        1,
        0,
        100.0,
        0,
        property_db_id,
        keyMeta,
        outItem);

    if (result != STORAGE_RES_OK && Storage_IsValidSlot(layer2) && targetStorage != layer2)
    {
        result = Storage_AddItem(
            layer2,
            ITEM_ID_PHYSICAL_KEYS,
            1,
            0,
            100.0,
            0,
            property_db_id,
            keyMeta,
            outItem);
    }
    return (result == STORAGE_RES_OK);
}

static stock Internal_UpdatePropertyDb(slot)
{
    if (slot < 0 || slot >= MAX_PROPERTIES || !sProperties[slot][E_PROP_VALID] || !DB_IsConnected())
    {
        return 0;
    }

    new typeStr[24], ownershipStr[24], presetCode[48], intCode[48], escName[128];
    Internal_GetTypeString(sProperties[slot][E_PROP_TYPE], typeStr, sizeof(typeStr));
    Internal_GetOwnershipString(sProperties[slot][E_PROP_OWNERSHIP], ownershipStr, sizeof(ownershipStr));
    Internal_EncodePresetCode(sProperties[slot][E_PROP_PRESET_ID], presetCode, sizeof(presetCode));
    Bridge_EncodeInteriorCode(sProperties[slot][E_PROP_INTERIOR_ID], intCode, sizeof(intCode));
    Bridge_EscapeJson(sProperties[slot][E_PROP_NAME], escName, sizeof(escName));

    new payload[1152];
    format(payload, sizeof(payload),
        "{\"id\":%d,\"name\":\"%s\",\"prop_type\":\"%s\",\"ownership\":\"%s\",\"owner_char_id\":%d,\"owner_org_id\":%d,\"interior_preset_code\":\"%s\",\"purchase_price_usd\":%d,\"rent_per_day_usd\":%d,\"utility_debt_usd\":%d,\"utilities_active\":%s,\"lock_level\":%d,\"is_locked\":%s,\"garage_capacity\":%d,\"ext_x\":%.3f,\"ext_y\":%.3f,\"ext_z\":%.3f,\"int_x\":%.3f,\"int_y\":%.3f,\"int_z\":%.3f,\"interior_code\":\"%s\",\"dimension_id\":%d,\"garage_x\":%.3f,\"garage_y\":%.3f,\"garage_z\":%.3f,\"garage_a\":%.3f}",
        sProperties[slot][E_PROP_DB_ID],
        escName,
        typeStr,
        ownershipStr,
        sProperties[slot][E_PROP_OWNER_CHAR_ID],
        sProperties[slot][E_PROP_OWNER_ORG_ID],
        presetCode,
        sProperties[slot][E_PROP_PRICE_USD],
        sProperties[slot][E_PROP_RENT_PER_DAY_USD],
        sProperties[slot][E_PROP_UTILITY_DEBT_USD],
        sProperties[slot][E_PROP_UTILITIES_ACTIVE] ? ("true") : ("false"),
        sProperties[slot][E_PROP_LOCK_LEVEL],
        sProperties[slot][E_PROP_IS_LOCKED] ? ("true") : ("false"),
        sProperties[slot][E_PROP_GARAGE_CAPACITY],
        sProperties[slot][E_PROP_EXT_X],
        sProperties[slot][E_PROP_EXT_Y],
        sProperties[slot][E_PROP_EXT_Z],
        sProperties[slot][E_PROP_INT_X],
        sProperties[slot][E_PROP_INT_Y],
        sProperties[slot][E_PROP_INT_Z],
        intCode,
        sProperties[slot][E_PROP_VIRTUAL_WORLD],
        sProperties[slot][E_PROP_GARAGE_X],
        sProperties[slot][E_PROP_GARAGE_Y],
        sProperties[slot][E_PROP_GARAGE_Z],
        sProperties[slot][E_PROP_GARAGE_A]);
    Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/properties/save", payload);
    return 1;
}

static stock Internal_OpenPropertyMenu(playerid, property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Нерухомість не знайдено.");
        return 0;
    }

    new count = 0;
    new body[1024];
    body[0] = '\0';

    if (sPropertyInsideDbId[playerid] == property_db_id)
    {
        strcat(body, "Інформація про нерухомість\n", sizeof(body));
        sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_INFO;
        strcat(body, "Відкрити сховище нерухомості\n", sizeof(body));
        sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_STORAGE;
        strcat(body, "Сплатити комунальні послуги\n", sizeof(body));
        sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_PAY_UTILS;
        strcat(body, "Замкнути / Відімкнути двері\n", sizeof(body));
        sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_LOCK;
        if (sProperties[slot][E_PROP_GARAGE_CAPACITY] > 0 || sProperties[slot][E_PROP_GARAGE_ENABLED])
        {
            strcat(body, "Керування гаражем (/garage, /editgarage, /vpark)\n", sizeof(body));
            sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_GARAGE;
        }
        if (Internal_PlayerHasPropertyKeyOrOwner(playerid, property_db_id) ||
            Admin_HasPropEditPermSilent(playerid))
        {
            strcat(body, "Режим вибору точки гаража\n", sizeof(body));
            sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_GARAGE_PLACE;
        }
        strcat(body, "Вийти на вулицю\n", sizeof(body));
        sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_EXIT;
    }
    else
    {
        strcat(body, "Інформація про нерухомість\n", sizeof(body));
        sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_INFO;
        strcat(body, "Увійти всередину\n", sizeof(body));
        sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_ENTER;
        if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_STATE_FOR_SALE)
        {
            strcat(body, "Купити нерухомість\n", sizeof(body));
            sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_BUY;
        }
        else if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_STATE_FOR_RENT)
        {
            strcat(body, "Орендувати нерухомість\n", sizeof(body));
            sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_RENT;
        }
        strcat(body, "Перевірити стан замка\n", sizeof(body));
        sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_LOCK;
    }

    sPropertyMenuActionCount[playerid] = count;
    sPropertyPendingDbId[playerid] = property_db_id;

    new typeName[PROPERTY_TYPE_NAME_LEN], caption[160];
    Properties_GetTypeTitleRu(sProperties[slot][E_PROP_TYPE], typeName, sizeof(typeName));
    format(caption, sizeof(caption),
        "{FFC800}%s #%d {FFFFFF}| %s", typeName, property_db_id, sProperties[slot][E_PROP_NAME]);

    ShowPlayerDialog(playerid, DIALOG_PROPERTY_MAIN, DIALOG_STYLE_LIST, caption, body,
        "Обрати", "Закрити");
    return 1;
}

static stock Internal_ShowPropertyInfo(playerid, property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }

    new typeName[PROPERTY_TYPE_NAME_LEN], presetName[48], priceStr[32], rentStr[32], debtStr[32], ownerText[96];
    Properties_GetTypeTitleRu(sProperties[slot][E_PROP_TYPE], typeName, sizeof(typeName));
    Internal_GetPresetName(sProperties[slot][E_PROP_PRESET_ID], presetName, sizeof(presetName));
    Utils_FormatMoney(sProperties[slot][E_PROP_PRICE_USD], priceStr);
    Utils_FormatMoney(sProperties[slot][E_PROP_RENT_PER_DAY_USD], rentStr);
    Utils_FormatMoney(sProperties[slot][E_PROP_UTILITY_DEBT_USD], debtStr);

    if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_ORG_OWNED)
    {
        new orgName[64];
        Organizations_CopyName(sProperties[slot][E_PROP_OWNER_ORG_ID], orgName, sizeof(orgName));
        if (orgName[0] == EOS)
            format(ownerText, sizeof(ownerText), "Організація #%d", sProperties[slot][E_PROP_OWNER_ORG_ID]);
        else
            format(ownerText, sizeof(ownerText), "Організація: %s (#%d)", orgName, sProperties[slot][E_PROP_OWNER_ORG_ID]);
    }
    else if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_PRIVATE)
    {
        if (sProperties[slot][E_PROP_IS_RENTED])
            format(ownerText, sizeof(ownerText), "Орендар: персонаж #%d", sProperties[slot][E_PROP_OWNER_CHAR_ID]);
        else
            format(ownerText, sizeof(ownerText), "Власник: персонаж #%d", sProperties[slot][E_PROP_OWNER_CHAR_ID]);
    }
    else if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_STATE_FOR_RENT)
    {
        format(ownerText, sizeof(ownerText), "Державна оренда (доступно для оренди)");
    }
    else
    {
        format(ownerText, sizeof(ownerText), "Державний продаж (доступно для купівлі)");
    }

    new body[1024];
    format(body, sizeof(body),
        "{FFC800}Назва / Адреса:{FFFFFF} %s\n" \
        "{FFC800}Тип нерухомості:{FFFFFF} %s\n" \
        "{FFC800}Інтер'єр:{FFFFFF} #%d (%s | Int %d | VW %d)\n" \
        "{FFC800}Статус володіння:{FFFFFF} %s\n" \
        "{FFC800}Ціна купівлі:{FFFFFF} %s\n" \
        "{FFC800}Оренда за добу:{FFFFFF} %s\n" \
        "{FFC800}Борг за комунальні:{FFFFFF} %s\n" \
        "{FFC800}Комунальні послуги:{FFFFFF} %s\n" \
        "{FFC800}Дверний замок:{FFFFFF} Рівень %d (%s)\n" \
        "{FFC800}Місткість гаража:{FFFFFF} %d авто\n" \
        "{FFC800}Зовнішні координати:{FFFFFF} %.1f, %.1f, %.1f",
        sProperties[slot][E_PROP_NAME],
        typeName,
        sProperties[slot][E_PROP_PRESET_ID],
        presetName,
        sProperties[slot][E_PROP_INTERIOR_ID],
        sProperties[slot][E_PROP_VIRTUAL_WORLD],
        ownerText,
        priceStr,
        rentStr,
        debtStr,
        sProperties[slot][E_PROP_UTILITIES_ACTIVE] ? ("Активні") : ("Відключено за несплату"),
        sProperties[slot][E_PROP_LOCK_LEVEL],
        sProperties[slot][E_PROP_IS_LOCKED] ? ("Замкнено") : ("Відімкнено"),
        sProperties[slot][E_PROP_GARAGE_CAPACITY],
        sProperties[slot][E_PROP_EXT_X],
        sProperties[slot][E_PROP_EXT_Y],
        sProperties[slot][E_PROP_EXT_Z]);

    ShowPlayerDialog(playerid, DIALOG_PROPERTY_INFO, DIALOG_STYLE_MSGBOX,
        "{FFC800}Інформація про нерухомість", body, "Назад", "Закрити");
    return 1;
}

static stock bool:Internal_PlayerCanAfford(playerid, amount)
{
    if (Banking_GetBalance(playerid) >= amount)
    {
        return true;
    }
    return (Character_GetPhysicalCashUsd(playerid) >= amount);
}

static stock bool:Internal_ChargePlayer(playerid, amount, const reason[])
{
    if (amount <= 0)
    {
        return true;
    }
    if (Banking_DebitAccount(playerid, amount, reason))
    {
        return true;
    }
    return Character_RemovePhysicalCashUsd(playerid, amount);
}

static stock Internal_AcquireProperty(playerid, property_db_id, bool:rent)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }
    if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_PRIVATE ||
        sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_ORG_OWNED)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Ця нерухомість уже має власника.");
        return 0;
    }

    new cost = rent ? sProperties[slot][E_PROP_RENT_PER_DAY_USD] : sProperties[slot][E_PROP_PRICE_USD];
    if (!rent &&
        (sProperties[slot][E_PROP_TYPE] == PROPERTY_TYPE_COMMERCIAL ||
         sProperties[slot][E_PROP_TYPE] == PROPERTY_TYPE_WAREHOUSE) &&
        Roles_HasPerk(Character_GetRoleId(playerid), PERK_CORP_DISCOUNT_25))
    {
        cost = cost - ((cost * 25) / 100);
    }
    if (cost <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Ціну цієї нерухомості ще не встановлено.");
        return 0;
    }
    if (!Internal_PlayerCanAfford(playerid, cost))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Недостатньо коштів для оформлення угоди з нерухомістю.");
        return 0;
    }
    if (!Internal_ChargePlayer(playerid, cost, "Купівля або оренда нерухомості"))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося провести оплату угоди.");
        return 0;
    }

    sProperties[slot][E_PROP_OWNERSHIP] = PROPERTY_OWN_PRIVATE;
    sProperties[slot][E_PROP_OWNER_CHAR_ID] = Character_GetId(playerid);
    sProperties[slot][E_PROP_OWNER_ORG_ID] = 0;
    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = 0;
    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
    sProperties[slot][E_PROP_IS_RENTED] = rent;
    sProperties[slot][E_PROP_IS_LOCKED] = false;
    Internal_UpdatePropertyDb(slot);
    Internal_RefreshVisuals(property_db_id);
    Internal_IssuePropertyKey(playerid, property_db_id);

    new typeName[PROPERTY_TYPE_NAME_LEN], costStr[32], msg[256];
    Properties_GetTypeTitleRu(sProperties[slot][E_PROP_TYPE], typeName, sizeof(typeName));
    Utils_FormatMoney(cost, costStr);
    format(msg, sizeof(msg),
        "Угоду завершено: %s #%d (%s) за %s. Фізичні ключі додано до інвентарю.",
        typeName, property_db_id, rent ? ("оренда") : ("купівля"), costStr);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    Audit_Log(Character_GetId(playerid),
        rent ? "PROPERTY_RENT" : "PROPERTY_BUY",
        "BANK", "PROPERTY", 0, cost,
        rent ? "Renting a property" : "Purchasing a property");
    return 1;
}

static stock Internal_EnterProperty(playerid, property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }
    if (sProperties[slot][E_PROP_IS_LOCKED] && !Internal_PlayerHasPropertyKeyOrOwner(playerid, property_db_id))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Двері замкнено. Потрібен ключ, злам (/lockpick) або вибивання (/kickdoor).");
        return 0;
    }

    sPropertyInsideDbId[playerid] = property_db_id;
    Internal_TeleportWithFreezeGuard(
        playerid,
        sProperties[slot][E_PROP_INTERIOR_ID],
        sProperties[slot][E_PROP_VIRTUAL_WORLD],
        sProperties[slot][E_PROP_INT_X],
        sProperties[slot][E_PROP_INT_Y],
        sProperties[slot][E_PROP_INT_Z],
        0.0);

    new typeName[PROPERTY_TYPE_NAME_LEN], msg[192];
    Properties_GetTypeTitleRu(sProperties[slot][E_PROP_TYPE], typeName, sizeof(typeName));
    format(msg, sizeof(msg), "Ви увійшли до \"%s\" (%s #%d).",
        sProperties[slot][E_PROP_NAME], typeName, property_db_id);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    return 1;
}

static stock Internal_ExitProperty(playerid)
{
    new const propertyDbId = sPropertyInsideDbId[playerid];
    if (propertyDbId <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "Ви не перебуваєте всередині нерухомості.");
        return 0;
    }
    new const slot = Properties_FindByDbId(propertyDbId);
    if (slot < 0)
    {
        sPropertyInsideDbId[playerid] = 0;
        return 0;
    }

    SetPlayerInterior(playerid, 0);
    SetPlayerVirtualWorld(playerid, 0);
    Utils_SetPlayerPos(playerid,
        sProperties[slot][E_PROP_EXT_X],
        sProperties[slot][E_PROP_EXT_Y],
        sProperties[slot][E_PROP_EXT_Z]);
    SetCameraBehindPlayer(playerid);
    sPropertyInsideDbId[playerid] = 0;
    SendClientMessage(playerid, COLOR_UI_INFO, "Ви вийшли на вулицю.");
    return 1;
}

static stock Internal_OpenPropertyStorage(playerid, property_db_id)
{
    if (sPropertyInsideDbId[playerid] != property_db_id)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Сховище нерухомості доступне лише зсередини інтер'єру.");
        return 0;
    }
    if (!Internal_PlayerHasPropertyKeyOrOwner(playerid, property_db_id))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "У вас немає доступу до сховища цієї нерухомості.");
        return 0;
    }

    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }
    new storageSlot = sProperties[slot][E_PROP_STORAGE_SLOT];
    if (!Storage_IsValidSlot(storageSlot))
    {
        storageSlot = Storage_FindByDbId(sProperties[slot][E_PROP_STORAGE_DB_ID]);
        sProperties[slot][E_PROP_STORAGE_SLOT] = storageSlot;
    }
    if (!Storage_IsValidSlot(storageSlot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Сховище нерухомості недоступне.");
        return 0;
    }

    Dialogs_OpenExternalContainer(playerid, storageSlot);
    return 1;
}

static stock Internal_PayUtilities(playerid, property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }
    if (!Internal_PlayerHasPropertyKeyOrOwner(playerid, property_db_id))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Сплатити комунальні послуги може лише власник, орендар або учасник фракції.");
        return 0;
    }

    new const debt = sProperties[slot][E_PROP_UTILITY_DEBT_USD];
    if (debt <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_INFO, "Заборгованості за комунальні послуги немає.");
        if (!sProperties[slot][E_PROP_UTILITIES_ACTIVE])
        {
            sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
            Internal_UpdatePropertyDb(slot);
            SendClientMessage(playerid, COLOR_UI_SUCCESS, "Комунальні послуги відновлено.");
        }
        return 1;
    }
    if (!Internal_PlayerCanAfford(playerid, debt))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Недостатньо коштів для погашення комунального боргу.");
        return 0;
    }
    if (!Internal_ChargePlayer(playerid, debt, "Оплата комунальних послуг"))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося сплатити комунальні послуги.");
        return 0;
    }

    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = 0;
    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
    Internal_UpdatePropertyDb(slot);

    new debtStr[32], msg[192];
    Utils_FormatMoney(debt, debtStr);
    format(msg, sizeof(msg), "Комунальний борг %s повністю сплачено. Послуги активні.", debtStr);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    Audit_Log(Character_GetId(playerid), "PROPERTY_UTILITIES", "BANK", "PROPERTY", 0, debt,
        "Payment of utilities for the property");
    return 1;
}

static stock Internal_ConfiscateProperty(slot)
{
    if (slot < 0 || slot >= MAX_PROPERTIES || !sProperties[slot][E_PROP_VALID])
    {
        return 0;
    }

    new const oldOwner = sProperties[slot][E_PROP_OWNER_CHAR_ID];
    new const propertyDbId = sProperties[slot][E_PROP_DB_ID];
    new Float:gx, Float:gy, Float:gz, Float:ga;
    Properties_GetGarageSpawnPos(propertyDbId, gx, gy, gz, ga);
    Vehicle_ReleaseGarage(propertyDbId, gx, gy, gz, ga);

    sProperties[slot][E_PROP_OWNERSHIP] = (sProperties[slot][E_PROP_RENT_PER_DAY_USD] > 0)
        ? PROPERTY_OWN_STATE_FOR_RENT
        : PROPERTY_OWN_STATE_FOR_SALE;
    sProperties[slot][E_PROP_OWNER_CHAR_ID] = 0;
    sProperties[slot][E_PROP_OWNER_ORG_ID] = 0;
    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = 0;
    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
    sProperties[slot][E_PROP_IS_LOCKED] = true;
    sProperties[slot][E_PROP_IS_RENTED] = false;
    Internal_UpdatePropertyDb(slot);
    Internal_RefreshVisuals(propertyDbId);

    foreach (new playerid : Player)
    {
        if (Character_IsLoaded(playerid) && Character_GetId(playerid) == oldOwner)
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "Вашу нерухомість конфісковано державою через несплачені комунальні рахунки.");
            break;
        }
    }

    Audit_Log(oldOwner, "PROPERTY_CONFISCATE", "PROPERTY", "STATE", 0, 0,
        "State confiscation of a property for unpaid utility debt");
    return 1;
}

// =============================================================================
//  5. ADMINISTRATIVE REAL ESTATE MANAGEMENT & IN-GAME CONSTRUCTOR (Phase 10 & 13)
// =============================================================================

stock Properties_GetOwnerCharId(property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }
    return sProperties[slot][E_PROP_OWNER_CHAR_ID];
}

stock E_PROPERTY_TYPE:Properties_GetType(property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return PROPERTY_TYPE_TRAILER;
    }
    return sProperties[slot][E_PROP_TYPE];
}

stock E_PROPERTY_OWNERSHIP:Properties_GetOwnership(property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return PROPERTY_OWN_STATE_FOR_SALE;
    }
    return sProperties[slot][E_PROP_OWNERSHIP];
}

stock Properties_GetOwnerOrgId(property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }
    return sProperties[slot][E_PROP_OWNER_ORG_ID];
}

stock Properties_GetTypeNameRu(property_db_id, output[], len = sizeof(output))
{
    output[0] = EOS;
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }
    return Properties_GetTypeTitleRu(sProperties[slot][E_PROP_TYPE], output, len);
}

stock bool:Properties_AdminAssign(property_db_id, owner_char_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0 || owner_char_id <= 0)
    {
        return false;
    }

    sProperties[slot][E_PROP_OWNERSHIP] = PROPERTY_OWN_PRIVATE;
    sProperties[slot][E_PROP_OWNER_CHAR_ID] = owner_char_id;
    sProperties[slot][E_PROP_OWNER_ORG_ID] = 0;
    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = 0;
    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
    sProperties[slot][E_PROP_IS_RENTED] = false;
    sProperties[slot][E_PROP_IS_LOCKED] = false;
    Internal_UpdatePropertyDb(slot);
    Internal_RefreshVisuals(property_db_id);

    foreach (new playerid : Player)
    {
        if (Character_IsLoaded(playerid) && Character_GetId(playerid) == owner_char_id)
        {
            Internal_IssuePropertyKey(playerid, property_db_id);
            break;
        }
    }
    return true;
}

stock bool:Properties_AdminAssignOrg(property_db_id, owner_org_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0 || owner_org_id <= 0 || !Organizations_IsValidId(owner_org_id))
    {
        return false;
    }

    sProperties[slot][E_PROP_OWNERSHIP] = PROPERTY_OWN_ORG_OWNED;
    sProperties[slot][E_PROP_OWNER_CHAR_ID] = 0;
    sProperties[slot][E_PROP_OWNER_ORG_ID] = owner_org_id;
    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = 0;
    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
    sProperties[slot][E_PROP_IS_RENTED] = false;
    sProperties[slot][E_PROP_IS_LOCKED] = false;
    Internal_UpdatePropertyDb(slot);
    Internal_RefreshVisuals(property_db_id);
    return true;
}

stock bool:Properties_AdminClear(property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return false;
    }

    new Float:gx, Float:gy, Float:gz, Float:ga;
    Properties_GetGarageSpawnPos(property_db_id, gx, gy, gz, ga);
    Vehicle_ReleaseGarage(property_db_id, gx, gy, gz, ga);

    sProperties[slot][E_PROP_OWNERSHIP] = (sProperties[slot][E_PROP_RENT_PER_DAY_USD] > 0)
        ? PROPERTY_OWN_STATE_FOR_RENT
        : PROPERTY_OWN_STATE_FOR_SALE;
    sProperties[slot][E_PROP_OWNER_CHAR_ID] = 0;
    sProperties[slot][E_PROP_OWNER_ORG_ID] = 0;
    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = 0;
    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
    sProperties[slot][E_PROP_IS_LOCKED] = true;
    sProperties[slot][E_PROP_IS_RENTED] = false;
    Internal_UpdatePropertyDb(slot);
    Internal_RefreshVisuals(property_db_id);
    return true;
}

stock Properties_GetNearestDbId(playerid, Float:radius)
{
    new propertyDbId = 0;
    if (Properties_GetNearestProperty(playerid, radius, propertyDbId) >= 0)
    {
        return propertyDbId;
    }
    return 0;
}

static stock Internal_ResetBuilder(playerid)
{
    sPropBuilder[playerid][E_PB_ACTIVE] = false;
    sPropBuilder[playerid][E_PB_EDIT_MODE] = false;
    sPropBuilder[playerid][E_PB_EDIT_DB_ID] = 0;
    format(sPropBuilder[playerid][E_PB_NAME], PROPERTY_ADDRESS_LEN, "Приміський будинок");
    sPropBuilder[playerid][E_PB_TYPE] = PROPERTY_TYPE_HOUSE;
    sPropBuilder[playerid][E_PB_OWNERSHIP] = PROPERTY_OWN_STATE_FOR_SALE;
    sPropBuilder[playerid][E_PB_OWNER_CHAR_ID] = 0;
    sPropBuilder[playerid][E_PB_OWNER_ORG_ID] = 0;
    sPropBuilder[playerid][E_PB_PRESET_ID] = 7;
    sPropBuilder[playerid][E_PB_PRICE_USD] = 250000;
    sPropBuilder[playerid][E_PB_RENT_USD] = 0;
    sPropBuilder[playerid][E_PB_WEIGHT_G] = PROPERTY_STORAGE_HOUSE_WEIGHT_G;
    sPropBuilder[playerid][E_PB_VOLUME_ML] = PROPERTY_STORAGE_HOUSE_VOLUME_ML;
    sPropBuilder[playerid][E_PB_LOCK_LEVEL] = 2;
    sPropBuilder[playerid][E_PB_GARAGE_CAP] = 2;
    sPropBuilder[playerid][E_PB_EXT_X] = 0.0;
    sPropBuilder[playerid][E_PB_EXT_Y] = 0.0;
    sPropBuilder[playerid][E_PB_EXT_Z] = 0.0;
    sPropBuilder[playerid][E_PB_EXT_A] = 0.0;
    sPropBuilder[playerid][E_PB_GARAGE_X] = 0.0;
    sPropBuilder[playerid][E_PB_GARAGE_Y] = 0.0;
    sPropBuilder[playerid][E_PB_GARAGE_Z] = 0.0;
    sPropBuilder[playerid][E_PB_GARAGE_A] = 0.0;
    sPropBuilder[playerid][E_PB_PREVIEWING] = false;
    return 1;
}

static stock Internal_EndPreviewIfActive(playerid)
{
    if (!sPropBuilder[playerid][E_PB_PREVIEWING])
    {
        return 0;
    }
    sPropBuilder[playerid][E_PB_PREVIEWING] = false;
    if (IsPlayerConnected(playerid))
    {
        SetPlayerInterior(playerid, sPropBuilder[playerid][E_PB_SAVED_INT]);
        SetPlayerVirtualWorld(playerid, sPropBuilder[playerid][E_PB_SAVED_VW]);
        Utils_SetPlayerPos(playerid,
            sPropBuilder[playerid][E_PB_SAVED_X],
            sPropBuilder[playerid][E_PB_SAVED_Y],
            sPropBuilder[playerid][E_PB_SAVED_Z]);
        SetCameraBehindPlayer(playerid);
        SendClientMessage(playerid, COLOR_UI_INFO,
            "[Конструктор нерухомості]: Ви повернулися на вулицю з перегляду інтер'єру.");
    }
    return 1;
}

static stock Internal_StartPresetPreview(playerid)
{
    if (!sPropBuilder[playerid][E_PB_PREVIEWING])
    {
        GetPlayerPos(playerid,
            sPropBuilder[playerid][E_PB_SAVED_X],
            sPropBuilder[playerid][E_PB_SAVED_Y],
            sPropBuilder[playerid][E_PB_SAVED_Z]);
        sPropBuilder[playerid][E_PB_SAVED_INT] = GetPlayerInterior(playerid);
        sPropBuilder[playerid][E_PB_SAVED_VW] = GetPlayerVirtualWorld(playerid);
        sPropBuilder[playerid][E_PB_PREVIEWING] = true;
    }

    new interiorId = 0;
    new Float:intX, Float:intY, Float:intZ;
    Internal_GetPresetCoords(sPropBuilder[playerid][E_PB_PRESET_ID], interiorId, intX, intY, intZ);

    SetPlayerInterior(playerid, interiorId);
    SetPlayerVirtualWorld(playerid, PROPERTY_PREVIEW_VW_BASE + playerid);
    Utils_SetPlayerPos(playerid, intX, intY, intZ);
    SetCameraBehindPlayer(playerid);

    new presetName[48], msg[192];
    Internal_GetPresetName(sPropBuilder[playerid][E_PB_PRESET_ID], presetName, sizeof(presetName));
    format(msg, sizeof(msg),
        "[Перегляд]: Пресет #%d (%s | Int %d). Введіть /createprop або /editprop для повернення.",
        sPropBuilder[playerid][E_PB_PRESET_ID], presetName, interiorId);
    SendClientMessage(playerid, COLOR_UI_INFO, msg);
    return 1;
}

static stock Internal_ShowBuilderDialog(playerid)
{
    if (!sPropBuilder[playerid][E_PB_ACTIVE])
    {
        return 0;
    }

    new typeName[PROPERTY_TYPE_NAME_LEN], ownStr[64], presetName[48], priceStr[32], rentStr[32], garageStr[64];
    Properties_GetTypeTitleRu(sPropBuilder[playerid][E_PB_TYPE], typeName, sizeof(typeName));
    Internal_GetPresetName(sPropBuilder[playerid][E_PB_PRESET_ID], presetName, sizeof(presetName));
    Utils_FormatMoney(sPropBuilder[playerid][E_PB_PRICE_USD], priceStr);
    Utils_FormatMoney(sPropBuilder[playerid][E_PB_RENT_USD], rentStr);

    switch (sPropBuilder[playerid][E_PB_OWNERSHIP])
    {
        case PROPERTY_OWN_STATE_FOR_SALE: format(ownStr, sizeof(ownStr), "STATE_FOR_SALE (Зелений пікап 1273)");
        case PROPERTY_OWN_STATE_FOR_RENT: format(ownStr, sizeof(ownStr), "STATE_FOR_RENT (Зелений пікап 1273)");
        case PROPERTY_OWN_PRIVATE:        format(ownStr, sizeof(ownStr), "PRIVATE (Персонаж #%d | Синій 1272)", sPropBuilder[playerid][E_PB_OWNER_CHAR_ID]);
        case PROPERTY_OWN_ORG_OWNED:      format(ownStr, sizeof(ownStr), "ORG_OWNED (Орг. #%d | Синій 1272)", sPropBuilder[playerid][E_PB_OWNER_ORG_ID]);
    }

    if (sPropBuilder[playerid][E_PB_GARAGE_X] != 0.0 || sPropBuilder[playerid][E_PB_GARAGE_Y] != 0.0)
    {
        format(garageStr, sizeof(garageStr), "%d авто (Точка %.1f, %.1f)",
            sPropBuilder[playerid][E_PB_GARAGE_CAP],
            sPropBuilder[playerid][E_PB_GARAGE_X],
            sPropBuilder[playerid][E_PB_GARAGE_Y]);
    }
    else
    {
        format(garageStr, sizeof(garageStr), "%d авто (Стандартний виїзд)",
            sPropBuilder[playerid][E_PB_GARAGE_CAP]);
    }

    new body[1280];
    if (!sPropBuilder[playerid][E_PB_EDIT_MODE])
    {
        format(body, sizeof(body),
            "Параметр\tПоточне значення\n" \
            "1. Назва / Адреса\t%s\n" \
            "2. Тип нерухомості\t%s\n" \
            "3. Режим володіння\t%s\n" \
            "4. Пресет інтер'єру (1..22)\t#%d: %s\n" \
            "5. Перегляд інтер'єру\t%s\n" \
            "6. Ціна купівлі / Оренда за добу\tПродаж: %s | Оренда: %s/добу\n" \
            "7. Сховище (Вага / Об'єм)\t%d г (%d кг) / %d мл (%d л)\n" \
            "8. Рівень замка (0..5)\tРівень %d\n" \
            "9. Гараж та точка спавну\t%s\n" \
            "10. Задати спавн гаража тут\tЗберегти поточні XYZ і кут\n" \
            "{66BB6A}11. [Підтвердити та створити]\tСтворити пікап, сховище і зберегти",
            sPropBuilder[playerid][E_PB_NAME],
            typeName,
            ownStr,
            sPropBuilder[playerid][E_PB_PRESET_ID], presetName,
            sPropBuilder[playerid][E_PB_PREVIEWING] ? ("Повернутися з перегляду") : ("Телепортуватися в пресет"),
            priceStr, rentStr,
            sPropBuilder[playerid][E_PB_WEIGHT_G], sPropBuilder[playerid][E_PB_WEIGHT_G] / 1000,
            sPropBuilder[playerid][E_PB_VOLUME_ML], sPropBuilder[playerid][E_PB_VOLUME_ML] / 1000,
            sPropBuilder[playerid][E_PB_LOCK_LEVEL],
            garageStr);

        ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_MAIN, DIALOG_STYLE_TABLIST_HEADERS,
            "{FFC800}Конструктор нерухомості (/createprop)", body, "Обрати", "Скасувати");
    }
    else
    {
        new const propDbId = sPropBuilder[playerid][E_PB_EDIT_DB_ID];
        new const slot = Properties_FindByDbId(propDbId);
        new const bool:utilsActive = (slot >= 0) ? sProperties[slot][E_PROP_UTILITIES_ACTIVE] : true;
        new const debtUsd = (slot >= 0) ? sProperties[slot][E_PROP_UTILITY_DEBT_USD] : 0;

        format(body, sizeof(body),
            "Параметр\tПоточне значення\n" \
            "1. Назва / Адреса\t%s\n" \
            "2. Тип нерухомості\t%s\n" \
            "3. Режим володіння\t%s\n" \
            "4. Пресет інтер'єру (1..22)\t#%d: %s\n" \
            "5. Перегляд інтер'єру\t%s\n" \
            "6. Ціна купівлі / Оренда за добу\tПродаж: %s | Оренда: %s/добу\n" \
            "7. Сховище (Вага / Об'єм)\t%d г (%d кг) / %d мл (%d л)\n" \
            "8. Рівень замка (0..5)\tРівень %d\n" \
            "9. Гараж та точка спавну\t%s\n" \
            "10. Перенести вхід сюди\tПеремістити пікап і 3D-текст сюди\n" \
            "11. Перенести вихід всередині сюди\tЗадати вихід інтер'єру тут\n" \
            "12. Списати борг і відновити послуги\tБорг: $%d | Активні: %s\n" \
            "{EF5350}13. [Видалити нерухомість #%d]\tВидалити зі світу та бази",
            sPropBuilder[playerid][E_PB_NAME],
            typeName,
            ownStr,
            sPropBuilder[playerid][E_PB_PRESET_ID], presetName,
            sPropBuilder[playerid][E_PB_PREVIEWING] ? ("Повернутися з перегляду") : ("Телепортуватися в пресет"),
            priceStr, rentStr,
            sPropBuilder[playerid][E_PB_WEIGHT_G], sPropBuilder[playerid][E_PB_WEIGHT_G] / 1000,
            sPropBuilder[playerid][E_PB_VOLUME_ML], sPropBuilder[playerid][E_PB_VOLUME_ML] / 1000,
            sPropBuilder[playerid][E_PB_LOCK_LEVEL],
            garageStr,
            debtUsd, utilsActive ? ("Так") : ("Ні"),
            propDbId);

        new title[128];
        format(title, sizeof(title), "{FFC800}Редактор нерухомості (/editprop #%d | VW %d)",
            propDbId, PROPERTY_VIRTUAL_WORLD_BASE + propDbId);
        ShowPlayerDialog(playerid, DIALOG_PROP_EDIT_MAIN, DIALOG_STYLE_TABLIST_HEADERS,
            title, body, "Застосувати", "Закрити");
    }
    return 1;
}

static stock Internal_ShowPresetPage(playerid, E_INTERIOR_CATEGORY:cat, page)
{
    new matchedIdx[MAX_INTERIOR_PRESETS];
    new matchCount = 0;
    for (new i = 0; i < MAX_INTERIOR_PRESETS; i++)
    {
        if (gInteriorPresets[i][E_IP_CATEGORY] == cat)
        {
            matchedIdx[matchCount++] = i;
        }
    }
    new totalPages = (matchCount + PROPERTY_PRESETS_PER_PAGE - 1) / PROPERTY_PRESETS_PER_PAGE;
    if (totalPages < 1) totalPages = 1;
    if (page < 0) page = 0;
    if (page >= totalPages) page = totalPages - 1;

    sPlayerPresetCat[playerid] = cat;
    sPlayerPresetPage[playerid] = page;

    new body[2048];
    body[0] = '\0';
    strcat(body, "#\tНазва інтер'єру\tТип\tInt ID\n", sizeof(body));

    new rowIdx = 0;
    new const startIdx = page * PROPERTY_PRESETS_PER_PAGE;
    new const endIdx = ((startIdx + PROPERTY_PRESETS_PER_PAGE) < matchCount) ? (startIdx + PROPERTY_PRESETS_PER_PAGE) : matchCount;
    for (new m = startIdx; m < endIdx; m++)
    {
        new const idx = matchedIdx[m];
        new recType[32], row[128];
        Properties_GetTypeTitleRu(gInteriorPresets[idx][E_IP_REC_TYPE], recType, sizeof(recType));
        format(row, sizeof(row), "%d\t%s\t%s\tInt %d\n",
            gInteriorPresets[idx][E_IP_ID],
            gInteriorPresets[idx][E_IP_NAME],
            recType,
            gInteriorPresets[idx][E_IP_INTERIOR_ID]);
        strcat(body, row, sizeof(body));
        sPlayerPresetListMap[playerid][rowIdx++] = gInteriorPresets[idx][E_IP_ID];
    }
    if (page + 1 < totalPages)
    {
        strcat(body, ">>\tНаступна сторінка\t-\t-\n", sizeof(body));
        sPlayerPresetListMap[playerid][rowIdx++] = -1;
    }
    if (page > 0)
    {
        strcat(body, "<<\tПопередня сторінка\t-\t-\n", sizeof(body));
        sPlayerPresetListMap[playerid][rowIdx++] = -2;
    }
    sPlayerPresetListCount[playerid] = rowIdx;

    new title[96];
    format(title, sizeof(title), "{FFC800}Каталог інтер'єрів GTA SA (стор. %d/%d)", page + 1, totalPages);
    ShowPlayerDialog(playerid, DIALOG_PROP_PRESET_PAGE, DIALOG_STYLE_TABLIST_HEADERS,
        title, body, "Обрати", "Назад");
    return 1;
}

static stock Internal_ShowPresetSelector(playerid, bool:for_garage = false)
{
    sPlayerPresetForGarage[playerid] = for_garage;
    if (for_garage)
    {
        return Internal_ShowPresetPage(playerid, INT_CAT_GARAGE, 0);
    }
    ShowPlayerDialog(playerid, DIALOG_PROP_PRESET_CAT, DIALOG_STYLE_LIST,
        "{FFC800}Каталог інтер'єрів GTA SA — Категорії (68 пресетів)",
        "1. Житлові (трейлери, квартири, будинки, маєтки)\n" \
        "2. Комерційні (24/7, бари, клуби, ресторани, магазини, казино, офіси)\n" \
        "3. Промислові (склади, заводи, лабораторії)\n" \
        "4. Гаражі та автомайстерні\n" \
        "5. Державні та силові (LSPD, SFPD, LVPD, FBI, мерія, автошкола, Зона 69)\n" \
        "6. Спеціальні (спортзали, приватний літак, стадіон)",
        "Обрати", "Назад");
    return 1;
}

static stock Internal_ShowGarageEditor(playerid, prop_db_id)
{
    new const slot = Properties_FindByDbId(prop_db_id);
    if (slot < 0)
    {
        return 0;
    }
    sPlayerGarageEditProp[playerid] = prop_db_id;
    new presetName[48];
    Internal_GetPresetName(sProperties[slot][E_PROP_GARAGE_PRESET_ID], presetName, sizeof(presetName));

    new body[768], idx = 0;
    body[0] = '\0';
    format(body, sizeof(body),
        "1. Перемістити точку гаража (режим вибору)\n" \
        "2. Обрати інтер'єр гаража [%s]\n" \
        "3. Змінити Virtual World [%d]\n" \
        "4. Змінити місткість гаража [%d/10]\n" \
        "5. Стан замка гаража [%s]\n" \
        "6. Задати точку виходу тут (поточна позиція)\n" \
        "7. {FF5555}Видалити гараж",
        presetName,
        sProperties[slot][E_PROP_GARAGE_VW],
        sProperties[slot][E_PROP_GARAGE_CAPACITY],
        sProperties[slot][E_PROP_GARAGE_LOCKED] ? ("Замкнено") : ("Відчинено"));
    for (new i = 0; i < 7; i++)
    {
        sPlayerGarageDialogMap[playerid][idx++] = i + 1;
    }
    new title[96];
    format(title, sizeof(title), "{FFC800}Редактор гаража #%d (%s)", prop_db_id, sProperties[slot][E_PROP_NAME]);
    ShowPlayerDialog(playerid, DIALOG_GARAGE_EDIT_MAIN, DIALOG_STYLE_LIST, title, body, "Обрати", "Закрити");
    return 1;
}

static stock Internal_SyncEditBuilderToSlot(playerid)
{
    if (!sPropBuilder[playerid][E_PB_EDIT_MODE])
    {
        return 0;
    }
    new const propDbId = sPropBuilder[playerid][E_PB_EDIT_DB_ID];
    new const slot = Properties_FindByDbId(propDbId);
    if (slot < 0)
    {
        return 0;
    }

    format(sProperties[slot][E_PROP_NAME], PROPERTY_ADDRESS_LEN, "%s", sPropBuilder[playerid][E_PB_NAME]);
    sProperties[slot][E_PROP_TYPE] = sPropBuilder[playerid][E_PB_TYPE];
    sProperties[slot][E_PROP_OWNERSHIP] = sPropBuilder[playerid][E_PB_OWNERSHIP];
    sProperties[slot][E_PROP_OWNER_CHAR_ID] = sPropBuilder[playerid][E_PB_OWNER_CHAR_ID];
    sProperties[slot][E_PROP_OWNER_ORG_ID] = sPropBuilder[playerid][E_PB_OWNER_ORG_ID];
    sProperties[slot][E_PROP_PRICE_USD] = sPropBuilder[playerid][E_PB_PRICE_USD];
    sProperties[slot][E_PROP_RENT_PER_DAY_USD] = sPropBuilder[playerid][E_PB_RENT_USD];
    sProperties[slot][E_PROP_IS_RENTED] = (sPropBuilder[playerid][E_PB_RENT_USD] > 0 && sPropBuilder[playerid][E_PB_PRICE_USD] <= 0);
    sProperties[slot][E_PROP_LOCK_LEVEL] = sPropBuilder[playerid][E_PB_LOCK_LEVEL];
    sProperties[slot][E_PROP_GARAGE_CAPACITY] = sPropBuilder[playerid][E_PB_GARAGE_CAP];
    sProperties[slot][E_PROP_GARAGE_X] = sPropBuilder[playerid][E_PB_GARAGE_X];
    sProperties[slot][E_PROP_GARAGE_Y] = sPropBuilder[playerid][E_PB_GARAGE_Y];
    sProperties[slot][E_PROP_GARAGE_Z] = sPropBuilder[playerid][E_PB_GARAGE_Z];
    sProperties[slot][E_PROP_GARAGE_A] = sPropBuilder[playerid][E_PB_GARAGE_A];

    if (sProperties[slot][E_PROP_PRESET_ID] != sPropBuilder[playerid][E_PB_PRESET_ID])
    {
        sProperties[slot][E_PROP_PRESET_ID] = sPropBuilder[playerid][E_PB_PRESET_ID];
        new presetInt = PROPERTY_INTERIOR_ID;
        new Float:intX, Float:intY, Float:intZ;
        Internal_GetPresetCoords(sProperties[slot][E_PROP_PRESET_ID], presetInt, intX, intY, intZ);
        sProperties[slot][E_PROP_INTERIOR_ID] = presetInt;
        sProperties[slot][E_PROP_INT_X] = intX;
        sProperties[slot][E_PROP_INT_Y] = intY;
        sProperties[slot][E_PROP_INT_Z] = intZ;
    }

    new const storageSlot = sProperties[slot][E_PROP_STORAGE_SLOT];
    if (Storage_IsValidSlot(storageSlot))
    {
        Storage_SetMaxLimits(storageSlot, sPropBuilder[playerid][E_PB_WEIGHT_G], sPropBuilder[playerid][E_PB_VOLUME_ML]);
        Storage_SetWorldPosition(storageSlot,
            sProperties[slot][E_PROP_INT_X],
            sProperties[slot][E_PROP_INT_Y],
            sProperties[slot][E_PROP_INT_Z],
            sProperties[slot][E_PROP_INTERIOR_ID],
            sProperties[slot][E_PROP_VIRTUAL_WORLD]);
    }

    Internal_UpdatePropertyDb(slot);
    Internal_RefreshVisuals(propDbId);

    new details[160];
    format(details, sizeof(details), "Updated property #%d (%s) via /editprop", propDbId, sProperties[slot][E_PROP_NAME]);
    Admin_AuditPropertyAction(playerid, propDbId, "ADMIN_PROP_EDIT", sProperties[slot][E_PROP_PRICE_USD], details);
    return 1;
}

static stock Internal_FinalizeCreateProperty(playerid)
{
    Internal_EndPreviewIfActive(playerid);

    if (Iter_Free(PropertyIter) == INVALID_ITERATOR_SLOT)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Ліміт нерухомості на сервері вичерпано (досягнуто MAX_PROPERTIES).");
        return 0;
    }

    new const dbId = sNextPropertyDbId++;
    new presetInt = PROPERTY_INTERIOR_ID;
    new Float:intX, Float:intY, Float:intZ;
    Internal_GetPresetCoords(sPropBuilder[playerid][E_PB_PRESET_ID], presetInt, intX, intY, intZ);

    new const bool:initialLocked = (sPropBuilder[playerid][E_PB_OWNERSHIP] == PROPERTY_OWN_STATE_FOR_SALE ||
                                    sPropBuilder[playerid][E_PB_OWNERSHIP] == PROPERTY_OWN_STATE_FOR_RENT);

    new const slot = Internal_AddProperty(
        dbId,
        sPropBuilder[playerid][E_PB_TYPE],
        sPropBuilder[playerid][E_PB_OWNERSHIP],
        sPropBuilder[playerid][E_PB_OWNER_CHAR_ID],
        sPropBuilder[playerid][E_PB_OWNER_ORG_ID],
        sPropBuilder[playerid][E_PB_PRICE_USD],
        sPropBuilder[playerid][E_PB_RENT_USD],
        0,
        true,
        sPropBuilder[playerid][E_PB_LOCK_LEVEL],
        initialLocked,
        0,
        sPropBuilder[playerid][E_PB_GARAGE_CAP],
        sPropBuilder[playerid][E_PB_EXT_X],
        sPropBuilder[playerid][E_PB_EXT_Y],
        sPropBuilder[playerid][E_PB_EXT_Z],
        sPropBuilder[playerid][E_PB_EXT_A],
        presetInt,
        PROPERTY_VIRTUAL_WORLD_BASE + dbId,
        sPropBuilder[playerid][E_PB_PRESET_ID],
        sPropBuilder[playerid][E_PB_NAME],
        sPropBuilder[playerid][E_PB_WEIGHT_G],
        sPropBuilder[playerid][E_PB_VOLUME_ML]);

    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося виділити слот для нерухомості.");
        return 0;
    }

    sProperties[slot][E_PROP_GARAGE_X] = sPropBuilder[playerid][E_PB_GARAGE_X];
    sProperties[slot][E_PROP_GARAGE_Y] = sPropBuilder[playerid][E_PB_GARAGE_Y];
    sProperties[slot][E_PROP_GARAGE_Z] = sPropBuilder[playerid][E_PB_GARAGE_Z];
    sProperties[slot][E_PROP_GARAGE_A] = sPropBuilder[playerid][E_PB_GARAGE_A];

    Internal_InsertPropertyDb(slot);
    Internal_RefreshVisuals(dbId);

    if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_PRIVATE &&
        sProperties[slot][E_PROP_OWNER_CHAR_ID] > 0)
    {
        foreach (new target : Player)
        {
            if (Character_IsLoaded(target) && Character_GetId(target) == sProperties[slot][E_PROP_OWNER_CHAR_ID])
            {
                Internal_IssuePropertyKey(target, dbId);
                break;
            }
        }
    }

    new typeName[PROPERTY_TYPE_NAME_LEN], msg[256], details[160];
    Properties_GetTypeTitleRu(sProperties[slot][E_PROP_TYPE], typeName, sizeof(typeName));
    format(msg, sizeof(msg),
        "[Конструктор нерухомості]: Створено %s #%d \"%s\" (Пресет #%d | VW %d | Пікап %d).",
        typeName, dbId, sProperties[slot][E_PROP_NAME],
        sProperties[slot][E_PROP_PRESET_ID],
        sProperties[slot][E_PROP_VIRTUAL_WORLD],
        Internal_GetPickupModel(sProperties[slot][E_PROP_OWNERSHIP]));
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    format(details, sizeof(details), "Created property #%d (%s - %s)", dbId, typeName, sProperties[slot][E_PROP_NAME]);
    Admin_AuditPropertyAction(playerid, dbId, "ADMIN_PROP_CREATE", sProperties[slot][E_PROP_PRICE_USD], details);

    Internal_ResetBuilder(playerid);
    return 1;
}

static stock bool:Internal_DeletePropertyById(playerid, property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Нерухомість не знайдено.");
        return false;
    }

    Internal_EndPreviewIfActive(playerid);

    foreach (new p : Player)
    {
        if (sPropertyInsideDbId[p] == property_db_id)
        {
            SetPlayerInterior(p, 0);
            SetPlayerVirtualWorld(p, 0);
            Utils_SetPlayerPos(p,
                sProperties[slot][E_PROP_EXT_X],
                sProperties[slot][E_PROP_EXT_Y],
                sProperties[slot][E_PROP_EXT_Z]);
            sPropertyInsideDbId[p] = 0;
            SendClientMessage(p, COLOR_UI_WARNING,
                "Нерухомість, у якій ви перебували, була видалена адміністратором.");
        }
    }

    new Float:gx, Float:gy, Float:gz, Float:ga;
    Properties_GetGarageSpawnPos(property_db_id, gx, gy, gz, ga);
    Vehicle_ReleaseGarage(property_db_id, gx, gy, gz, ga);

    new const storageDbId = sProperties[slot][E_PROP_STORAGE_DB_ID];
    new const storageSlot = sProperties[slot][E_PROP_STORAGE_SLOT];
    if (Storage_IsValidSlot(storageSlot))
    {
        Storage_Unload(storageSlot);
    }

    if (DB_IsConnected())
    {
        new payload[128];
        format(payload, sizeof(payload),
            "{\"property_id\":%d,\"storage_id\":%d}",
            property_db_id,
            storageDbId);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/properties/delete", payload);
    }

    new propName[PROPERTY_ADDRESS_LEN];
    format(propName, sizeof(propName), "%s", sProperties[slot][E_PROP_NAME]);

    Internal_ResetPropertySlot(slot);
    Iter_Remove(PropertyIter, slot);

    new msg[192], details[160];
    format(msg, sizeof(msg), "[Конструктор нерухомості]: Видалено нерухомість #%d (\"%s\") зі світу та бази.",
        property_db_id, propName);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    format(details, sizeof(details), "Deleted property #%d (%s)", property_db_id, propName);
    Admin_AuditPropertyAction(playerid, property_db_id, "ADMIN_PROP_DELETE", property_db_id, details);
    return true;
}

static stock Internal_RunPropertyBilling()
{
    foreach (new slot : PropertyIter)
    {
        if (!sProperties[slot][E_PROP_VALID] || sProperties[slot][E_PROP_OWNERSHIP] != PROPERTY_OWN_PRIVATE)
        {
            continue;
        }

        new const utility = Internal_GetUtilityHourlyUsd(sProperties[slot][E_PROP_TYPE]);
        new const rent = sProperties[slot][E_PROP_IS_RENTED]
            ? (sProperties[slot][E_PROP_RENT_PER_DAY_USD] / PROPERTY_RENT_FRACTION_HOURS)
            : 0;
        sProperties[slot][E_PROP_UTILITY_DEBT_USD] += utility + rent;

        if (sProperties[slot][E_PROP_UTILITY_DEBT_USD] > PROPERTY_UTILITY_CONFISCATE_LIMIT_USD)
        {
            Internal_ConfiscateProperty(slot);
            continue;
        }

        if (sProperties[slot][E_PROP_UTILITY_DEBT_USD] > PROPERTY_UTILITY_DISCONNECT_LIMIT_USD &&
            sProperties[slot][E_PROP_UTILITIES_ACTIVE])
        {
            sProperties[slot][E_PROP_UTILITIES_ACTIVE] = false;
            Internal_UpdatePropertyDb(slot);

            foreach (new playerid : Player)
            {
                if (Character_IsLoaded(playerid) &&
                    Character_GetId(playerid) == sProperties[slot][E_PROP_OWNER_CHAR_ID])
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR,
                        "Комунальні послуги відключено за борг. Сплатіть рахунок через /property.");
                    break;
                }
            }
        }

        Internal_UpdatePropertyDb(slot);
    }
}

// =============================================================================
//  6. PUBLIC DOOR LOCKPICKING HANDLER (called from /lockpick)
// =============================================================================

public bool:Properties_TryLockpickNearest(playerid)
{
    new propertyDbId = 0;
    new const slot = Properties_GetNearestProperty(playerid, PROPERTY_INTERACT_RADIUS, propertyDbId);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Поруч немає дверей або транспорту для зламу.");
        return false;
    }
    if (!sProperties[slot][E_PROP_IS_LOCKED])
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "Двері цієї нерухомості вже відімкнено.");
        return false;
    }
    if (Internal_PlayerHasPropertyKeyOrOwner(playerid, propertyDbId))
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "У вас уже є ключ або доступ до цих дверей.");
        return false;
    }

    new chance = 18 + (Skills_Get(playerid, SKILL_LOCKPICKING) / 14);
    if (Roles_HasPerk(Character_GetRoleId(playerid), PERK_LOCKPICK_BONUS_35))
    {
        chance += 35;
    }
    chance -= (sProperties[slot][E_PROP_LOCK_LEVEL] * 5);
    if (chance > 90) chance = 90;
    if (chance < 5) chance = 5;

    if (random(100) < chance)
    {
        sProperties[slot][E_PROP_IS_LOCKED] = false;
        Internal_UpdatePropertyDb(slot);
        Skills_Add(playerid, SKILL_LOCKPICKING, 2);
        SendClientMessage(playerid, COLOR_UI_SUCCESS,
            "Замок дверей зламано! Тепер ви можете увійти через /property.");
        Audit_Log(Character_GetId(playerid), "PROPERTY_LOCKPICK", "PROPERTY", "CHARACTER",
            0, 1, "Successfully picked a property door lock");
        return true;
    }

    Forensics_CreateLockpickScratch(Character_GetId(playerid),
        sProperties[slot][E_PROP_EXT_X],
        sProperties[slot][E_PROP_EXT_Y],
        sProperties[slot][E_PROP_EXT_Z],
        0, 0);
    Skills_Add(playerid, SKILL_LOCKPICKING, 1);
    SendClientMessage(playerid, COLOR_UI_ERROR,
        "Замок не піддався, на личинці залишилися характерні подряпини від відмички.");
    return false;
}

// =============================================================================
//  7. DIALOGS & COMMANDS
// =============================================================================

hook OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    switch (dialogid)
    {
        case DIALOG_PROPERTY_MAIN:
        {
            if (!response || listitem < 0 || listitem >= sPropertyMenuActionCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const E_PROPERTY_MENU_ACTION:action = sPropertyMenuAction[playerid][listitem];
            new const propertyDbId = sPropertyPendingDbId[playerid];
            switch (action)
            {
                case PROPERTY_MENU_NONE:
                {
                    return Y_HOOKS_BREAK_RETURN_1;
                }
                case PROPERTY_MENU_INFO:
                {
                    Internal_ShowPropertyInfo(playerid, propertyDbId);
                }
                case PROPERTY_MENU_ENTER:
                {
                    Internal_EnterProperty(playerid, propertyDbId);
                }
                case PROPERTY_MENU_EXIT:
                {
                    Internal_ExitProperty(playerid);
                }
                case PROPERTY_MENU_BUY:
                {
                    new const slot = Properties_FindByDbId(propertyDbId);
                    if (slot < 0)
                    {
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    new priceStr[32];
                    Utils_FormatMoney(sProperties[slot][E_PROP_PRICE_USD], priceStr);
                    new body[256];
                    format(body, sizeof(body),
                        "Бажаєте придбати цю нерухомість за %s?\nПісля купівлі фізичні ключі буде видано у ваш інвентар.",
                        priceStr);
                    sPropertyConfirmAction[playerid] = PROPERTY_CONFIRM_BUY;
                    sPropertyPendingDbId[playerid] = propertyDbId;
                    ShowPlayerDialog(playerid, DIALOG_PROPERTY_CONFIRM, DIALOG_STYLE_MSGBOX,
                        "{FFC800}Підтвердження купівлі", body, "Купити", "Скасувати");
                }
                case PROPERTY_MENU_RENT:
                {
                    new const slot = Properties_FindByDbId(propertyDbId);
                    if (slot < 0)
                    {
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    new rentStr[32];
                    Utils_FormatMoney(sProperties[slot][E_PROP_RENT_PER_DAY_USD], rentStr);
                    new body[256];
                    format(body, sizeof(body),
                        "Добова оренда цієї нерухомості становить %s на добу.\nОплата за першу добу спишеться одразу.",
                        rentStr);
                    sPropertyConfirmAction[playerid] = PROPERTY_CONFIRM_RENT;
                    sPropertyPendingDbId[playerid] = propertyDbId;
                    ShowPlayerDialog(playerid, DIALOG_PROPERTY_CONFIRM, DIALOG_STYLE_MSGBOX,
                        "{FFC800}Підтвердження оренди", body, "Орендувати", "Скасувати");
                }
                case PROPERTY_MENU_STORAGE:
                {
                    Internal_OpenPropertyStorage(playerid, propertyDbId);
                }
                case PROPERTY_MENU_PAY_UTILS:
                {
                    Internal_PayUtilities(playerid, propertyDbId);
                }
                case PROPERTY_MENU_LOCK:
                {
                    new const slot = Properties_FindByDbId(propertyDbId);
                    if (slot < 0)
                    {
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    if (!Internal_PlayerHasPropertyKeyOrOwner(playerid, propertyDbId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Для керування замком потрібен фізичний ключ або право власності.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    sProperties[slot][E_PROP_IS_LOCKED] = !sProperties[slot][E_PROP_IS_LOCKED];
                    Internal_UpdatePropertyDb(slot);
                    if (sProperties[slot][E_PROP_IS_LOCKED])
                        SendClientMessage(playerid, COLOR_UI_SUCCESS, "Двері замкнено.");
                    else
                        SendClientMessage(playerid, COLOR_UI_SUCCESS, "Двері відімкнено.");
                }
                case PROPERTY_MENU_GARAGE:
                {
                    new const gSlot = Properties_FindByDbId(propertyDbId);
                    if (gSlot >= 0 && sProperties[gSlot][E_PROP_GARAGE_ENABLED])
                    {
                        Internal_ShowGarageEditor(playerid, propertyDbId);
                    }
                    else
                    {
                        SendClientMessage(playerid, COLOR_UI_INFO,
                            "Гараж ще не встановлено. Оберіть «Режим вибору точки гаража» та введіть /setgarage.");
                    }
                }
                case PROPERTY_MENU_GARAGE_PLACE:
                {
                    if (!Internal_PlayerHasPropertyKeyOrOwner(playerid, propertyDbId) &&
                        !Admin_HasPropEditPermSilent(playerid))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Недостатньо прав для налаштування гаража цієї нерухомості.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    sPlayerGaragePlacementProp[playerid] = propertyDbId;
                    if (sPropertyInsideDbId[playerid] == propertyDbId)
                    {
                        Internal_ExitProperty(playerid);
                    }
                    SendClientMessage(playerid, COLOR_UI_SUCCESS,
                        "Режим вибору гаража увімкнено. Добіжіть до потрібної точки та введіть /setgarage (/cancelgarage для скасування).");
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROPERTY_CONFIRM:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new const propertyDbId = sPropertyPendingDbId[playerid];
            new const E_PROPERTY_CONFIRM_ACTION:action = sPropertyConfirmAction[playerid];
            sPropertyConfirmAction[playerid] = PROPERTY_CONFIRM_NONE;
            if (action == PROPERTY_CONFIRM_BUY)
            {
                Internal_AcquireProperty(playerid, propertyDbId, false);
            }
            else if (action == PROPERTY_CONFIRM_RENT)
            {
                Internal_AcquireProperty(playerid, propertyDbId, true);
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROPERTY_INFO:
        {
            if (response)
            {
                Internal_OpenPropertyMenu(playerid, sPropertyPendingDbId[playerid]);
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_MAIN:
        {
            if (!response)
            {
                Internal_EndPreviewIfActive(playerid);
                Internal_ResetBuilder(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!Admin_CheckPropCreatePerm(playerid, "ADMIN_PROP_CREATE"))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            switch (listitem)
            {
                case 0:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_NAME, DIALOG_STYLE_INPUT,
                        "{FFC800}Назва / Адреса нерухомості",
                        "Введіть назву або адресу нерухомості (3..60 символів):",
                        "Зберегти", "Назад");
                }
                case 1:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_TYPE, DIALOG_STYLE_LIST,
                        "{FFC800}Вибір типу нерухомості",
                        "1. Трейлер (TRAILER)\n" \
                        "2. Квартира (APARTMENT)\n" \
                        "3. Будинок (HOUSE)\n" \
                        "4. Особняк (MANSION)\n" \
                        "5. Комерційне приміщення (COMMERCIAL)\n" \
                        "6. Склад (WAREHOUSE)\n" \
                        "7. Гараж (GARAGE)\n" \
                        "8. Штаб організації (ORG_HQ)",
                        "Обрати", "Назад");
                }
                case 2:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_OWNERSHIP, DIALOG_STYLE_LIST,
                        "{FFC800}Вибір режиму володіння",
                        "1. STATE_FOR_SALE (Продаж | Зелений пікап 1273)\n" \
                        "2. STATE_FOR_RENT (Оренда | Зелений пікап 1273)\n" \
                        "3. PRIVATE (Призначити персонажу за ID | Синій пікап 1272)\n" \
                        "4. ORG_OWNED (Призначити організації 1..21+ | Синій пікап 1272)",
                        "Обрати", "Назад");
                }
                case 3:
                {
                    Internal_ShowPresetSelector(playerid);
                }
                case 4:
                {
                    if (sPropBuilder[playerid][E_PB_PREVIEWING])
                    {
                        Internal_EndPreviewIfActive(playerid);
                        Internal_ShowBuilderDialog(playerid);
                    }
                    else
                    {
                        Internal_StartPresetPreview(playerid);
                    }
                }
                case 5:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_PRICE, DIALOG_STYLE_INPUT,
                        "{FFC800}Ціна купівлі та добова оренда (USD)",
                        "Введіть ціну купівлі та оренду за добу через пробіл:\nПриклад (продаж): 250000 0\nПриклад (оренда): 0 1500",
                        "Зберегти", "Назад");
                }
                case 6:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_STORAGE, DIALOG_STYLE_INPUT,
                        "{FFC800}Вага (г) та об'єм (мл) сховища",
                        "Введіть max_weight_g та max_volume_ml через пробіл:\nПриклад (180 кг / 260 л): 180000 260000",
                        "Зберегти", "Назад");
                }
                case 7:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_LOCK, DIALOG_STYLE_INPUT,
                        "{FFC800}Рівень дверного замка (0..5)",
                        "Введіть рівень захисту замка від 0 (без замка) до 5 (сейфові двері):",
                        "Зберегти", "Назад");
                }
                case 8:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_GARAGE, DIALOG_STYLE_INPUT,
                        "{FFC800}Місткість гаража (0..10 авто)",
                        "Введіть кількість паркомісць у гаражі (0..10):",
                        "Зберегти", "Назад");
                }
                case 9:
                {
                    GetPlayerPos(playerid,
                        sPropBuilder[playerid][E_PB_GARAGE_X],
                        sPropBuilder[playerid][E_PB_GARAGE_Y],
                        sPropBuilder[playerid][E_PB_GARAGE_Z]);
                    GetPlayerFacingAngle(playerid, sPropBuilder[playerid][E_PB_GARAGE_A]);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS,
                        "[Конструктор нерухомості]: Точку спавну гаража збережено на вашій поточній позиції.");
                    Internal_ShowBuilderDialog(playerid);
                }
                case 10:
                {
                    Internal_FinalizeCreateProperty(playerid);
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_EDIT_MAIN:
        {
            if (!response)
            {
                Internal_EndPreviewIfActive(playerid);
                Internal_ResetBuilder(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!Admin_CheckPropEditPerm(playerid, "ADMIN_PROP_EDIT"))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const propDbId = sPropBuilder[playerid][E_PB_EDIT_DB_ID];
            new const slot = Properties_FindByDbId(propDbId);
            if (slot < 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Редагована нерухомість більше не існує.");
                Internal_ResetBuilder(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            switch (listitem)
            {
                case 0:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_NAME, DIALOG_STYLE_INPUT,
                        "{FFC800}Змінити назву / адресу",
                        "Введіть нову назву або адресу нерухомості (3..60 символів):",
                        "Зберегти", "Назад");
                }
                case 1:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_TYPE, DIALOG_STYLE_LIST,
                        "{FFC800}Змінити тип нерухомості",
                        "1. Трейлер (TRAILER)\n" \
                        "2. Квартира (APARTMENT)\n" \
                        "3. Будинок (HOUSE)\n" \
                        "4. Особняк (MANSION)\n" \
                        "5. Комерційне приміщення (COMMERCIAL)\n" \
                        "6. Склад (WAREHOUSE)\n" \
                        "7. Гараж (GARAGE)\n" \
                        "8. Штаб організації (ORG_HQ)",
                        "Обрати", "Назад");
                }
                case 2:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_OWNERSHIP, DIALOG_STYLE_LIST,
                        "{FFC800}Змінити режим володіння",
                        "1. STATE_FOR_SALE (Продаж | Зелений пікап 1273)\n" \
                        "2. STATE_FOR_RENT (Оренда | Зелений пікап 1273)\n" \
                        "3. PRIVATE (Призначити персонажу за ID | Синій пікап 1272)\n" \
                        "4. ORG_OWNED (Призначити організації 1..21+ | Синій пікап 1272)",
                        "Обрати", "Назад");
                }
                case 3:
                {
                    Internal_ShowPresetSelector(playerid);
                }
                case 4:
                {
                    if (sPropBuilder[playerid][E_PB_PREVIEWING])
                    {
                        Internal_EndPreviewIfActive(playerid);
                        Internal_ShowBuilderDialog(playerid);
                    }
                    else
                    {
                        Internal_StartPresetPreview(playerid);
                    }
                }
                case 5:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_PRICE, DIALOG_STYLE_INPUT,
                        "{FFC800}Змінити ціну купівлі та оренду (USD)",
                        "Введіть ціну купівлі та оренду за добу через пробіл:\nПриклад: 250000 0",
                        "Зберегти", "Назад");
                }
                case 6:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_STORAGE, DIALOG_STYLE_INPUT,
                        "{FFC800}Змінити вагу (г) та об'єм (мл) сховища",
                        "Введіть max_weight_g та max_volume_ml через пробіл:\nПриклад: 180000 260000",
                        "Зберегти", "Назад");
                }
                case 7:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_LOCK, DIALOG_STYLE_INPUT,
                        "{FFC800}Змінити рівень замка (0..5)",
                        "Введіть рівень захисту замка від 0 до 5:",
                        "Зберегти", "Назад");
                }
                case 8:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_GARAGE, DIALOG_STYLE_INPUT,
                        "{FFC800}Змінити місткість гаража (0..10 авто)",
                        "Введіть кількість паркомісць у гаражі (0..10):",
                        "Зберегти", "Назад");
                }
                case 9:
                {
                    Internal_EndPreviewIfActive(playerid);
                    GetPlayerPos(playerid,
                        sProperties[slot][E_PROP_EXT_X],
                        sProperties[slot][E_PROP_EXT_Y],
                        sProperties[slot][E_PROP_EXT_Z]);
                    GetPlayerFacingAngle(playerid, sProperties[slot][E_PROP_EXT_A]);
                    sPropBuilder[playerid][E_PB_EXT_X] = sProperties[slot][E_PROP_EXT_X];
                    sPropBuilder[playerid][E_PB_EXT_Y] = sProperties[slot][E_PROP_EXT_Y];
                    sPropBuilder[playerid][E_PB_EXT_Z] = sProperties[slot][E_PROP_EXT_Z];
                    sPropBuilder[playerid][E_PB_EXT_A] = sProperties[slot][E_PROP_EXT_A];
                    Internal_UpdatePropertyDb(slot);
                    Internal_RefreshVisuals(propDbId);
                    Admin_AuditPropertyAction(playerid, propDbId, "ADMIN_PROP_RELOCATE_EXT", propDbId, "Relocated property exterior entrance");
                    SendClientMessage(playerid, COLOR_UI_SUCCESS,
                        "[Редактор нерухомості]: Пікап входу та 3D-текст перенесено на вашу позицію.");
                    Internal_ShowBuilderDialog(playerid);
                }
                case 10:
                {
                    GetPlayerPos(playerid,
                        sProperties[slot][E_PROP_INT_X],
                        sProperties[slot][E_PROP_INT_Y],
                        sProperties[slot][E_PROP_INT_Z]);
                    sProperties[slot][E_PROP_INTERIOR_ID] = GetPlayerInterior(playerid);
                    Internal_UpdatePropertyDb(slot);
                    Admin_AuditPropertyAction(playerid, propDbId, "ADMIN_PROP_RELOCATE_INT", propDbId, "Relocated property interior exit");
                    SendClientMessage(playerid, COLOR_UI_SUCCESS,
                        "[Редактор нерухомості]: Координати виходу з інтер'єру оновлено на вашу позицію.");
                    Internal_ShowBuilderDialog(playerid);
                }
                case 11:
                {
                    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = 0;
                    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
                    Internal_UpdatePropertyDb(slot);
                    Admin_AuditPropertyAction(playerid, propDbId, "ADMIN_PROP_RESET_UTILS", propDbId, "Cleared utility debt and reconnected utilities");
                    SendClientMessage(playerid, COLOR_UI_SUCCESS,
                        "[Редактор нерухомості]: Борг за комунальні списано, послуги відновлено.");
                    Internal_ShowBuilderDialog(playerid);
                }
                case 12:
                {
                    new confirmBody[256];
                    format(confirmBody, sizeof(confirmBody),
                        "Ви впевнені, що хочете назавжди видалити нерухомість #%d (\"%s\")?\nУвесь транспорт із її гаража буде вигнано на вулицю.",
                        propDbId, sProperties[slot][E_PROP_NAME]);
                    ShowPlayerDialog(playerid, DIALOG_PROP_DELETE_CONFIRM, DIALOG_STYLE_MSGBOX,
                        "{EF5350}Підтвердження видалення", confirmBody, "Видалити", "Назад");
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_DELETE_CONFIRM:
        {
            if (!response)
            {
                Internal_ShowBuilderDialog(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!Admin_CheckPropEditPerm(playerid, "ADMIN_PROP_DELETE"))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new const propDbId = sPropBuilder[playerid][E_PB_EDIT_DB_ID];
            Internal_ResetBuilder(playerid);
            Internal_DeletePropertyById(playerid, propDbId);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_NAME:
        {
            if (response)
            {
                if (strlen(inputtext) < 3 || strlen(inputtext) >= PROPERTY_ADDRESS_LEN)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Назва має містити від 3 до 60 символів.");
                }
                else
                {
                    format(sPropBuilder[playerid][E_PB_NAME], PROPERTY_ADDRESS_LEN, "%s", inputtext);
                    Internal_SyncEditBuilderToSlot(playerid);
                }
            }
            Internal_ShowBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_TYPE:
        {
            if (response && listitem >= 0 && listitem < 8)
            {
                new const E_PROPERTY_TYPE:newType = E_PROPERTY_TYPE:(listitem + 1);
                sPropBuilder[playerid][E_PB_TYPE] = newType;
                sPropBuilder[playerid][E_PB_PRESET_ID] = Internal_GetDefaultPresetForType(newType);
                sPropBuilder[playerid][E_PB_LOCK_LEVEL] = Internal_GetLockLevel(newType);
                new wG, vMl;
                Internal_GetStorageLimits(newType, wG, vMl);
                sPropBuilder[playerid][E_PB_WEIGHT_G] = wG;
                sPropBuilder[playerid][E_PB_VOLUME_ML] = vMl;
                Internal_SyncEditBuilderToSlot(playerid);
            }
            Internal_ShowBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_OWNERSHIP:
        {
            if (!response)
            {
                Internal_ShowBuilderDialog(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            switch (listitem)
            {
                case 0:
                {
                    sPropBuilder[playerid][E_PB_OWNERSHIP] = PROPERTY_OWN_STATE_FOR_SALE;
                    sPropBuilder[playerid][E_PB_OWNER_CHAR_ID] = 0;
                    sPropBuilder[playerid][E_PB_OWNER_ORG_ID] = 0;
                    if (sPropBuilder[playerid][E_PB_PRICE_USD] <= 0)
                        sPropBuilder[playerid][E_PB_PRICE_USD] = 250000;
                    sPropBuilder[playerid][E_PB_RENT_USD] = 0;
                    Internal_SyncEditBuilderToSlot(playerid);
                    Internal_ShowBuilderDialog(playerid);
                }
                case 1:
                {
                    sPropBuilder[playerid][E_PB_OWNERSHIP] = PROPERTY_OWN_STATE_FOR_RENT;
                    sPropBuilder[playerid][E_PB_OWNER_CHAR_ID] = 0;
                    sPropBuilder[playerid][E_PB_OWNER_ORG_ID] = 0;
                    sPropBuilder[playerid][E_PB_PRICE_USD] = 0;
                    if (sPropBuilder[playerid][E_PB_RENT_USD] <= 0)
                        sPropBuilder[playerid][E_PB_RENT_USD] = 1500;
                    Internal_SyncEditBuilderToSlot(playerid);
                    Internal_ShowBuilderDialog(playerid);
                }
                case 2:
                {
                    sPropBuilder[playerid][E_PB_OWNERSHIP] = PROPERTY_OWN_PRIVATE;
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_OWNER_ID, DIALOG_STYLE_INPUT,
                        "{FFC800}Призначити власника (ID гравця в мережі)",
                        "Введіть ID гравця в мережі (від 0):",
                        "Призначити", "Назад");
                }
                case 3:
                {
                    sPropBuilder[playerid][E_PB_OWNERSHIP] = PROPERTY_OWN_ORG_OWNED;
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_OWNER_ID, DIALOG_STYLE_INPUT,
                        "{FFC800}Призначити організацію (ID фракції)",
                        "Введіть ID організації (напр., 1=GOV, 2=LSPD, 3=SFPD, 4=LVPD, 9=FBI, 16=GROVE):",
                        "Призначити", "Назад");
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_OWNER_ID:
        {
            if (response)
            {
                new const targetId = strval(inputtext);
                if (sPropBuilder[playerid][E_PB_OWNERSHIP] == PROPERTY_OWN_ORG_OWNED)
                {
                    if (targetId <= 0 || !Organizations_IsValidId(targetId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Некоректний ID організації. Вкажіть існуючу організацію (1..21+).");
                        sPropBuilder[playerid][E_PB_OWNERSHIP] = PROPERTY_OWN_STATE_FOR_SALE;
                    }
                    else
                    {
                        sPropBuilder[playerid][E_PB_OWNER_ORG_ID] = targetId;
                        sPropBuilder[playerid][E_PB_OWNER_CHAR_ID] = 0;
                        Internal_SyncEditBuilderToSlot(playerid);
                    }
                }
                else
                {
                    new bool:isNumeric = (inputtext[0] != '\0');
                    for (new cIdx = 0; inputtext[cIdx] != '\0'; cIdx++)
                    {
                        if (inputtext[cIdx] < '0' || inputtext[cIdx] > '9')
                        {
                            isNumeric = false;
                            break;
                        }
                    }
                    if (!isNumeric || targetId < 0 || targetId >= MAX_PLAYERS || !IsPlayerConnected(targetId) || !Character_IsLoaded(targetId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Помилка: вкажіть коректний ID гравця в мережі (від 0).");
                        Audit_Log(
                            Character_GetId(playerid),
                            "PROP_OWNER_DENIED",
                            "ADMIN",
                            "PROPERTY_OWNER",
                            sPropBuilder[playerid][E_PB_EDIT_DB_ID],
                            targetId,
                            "Rejected invalid/offline target player ID for property owner");
                        sPropBuilder[playerid][E_PB_OWNERSHIP] = PROPERTY_OWN_STATE_FOR_SALE;
                    }
                    else
                    {
                        new const resolvedCharId = Character_GetId(targetId);
                        sPropBuilder[playerid][E_PB_OWNER_CHAR_ID] = resolvedCharId;
                        sPropBuilder[playerid][E_PB_OWNER_ORG_ID] = 0;
                        Internal_SyncEditBuilderToSlot(playerid);
                        if (sPropBuilder[playerid][E_PB_EDIT_MODE] && sPropBuilder[playerid][E_PB_EDIT_DB_ID] > 0)
                        {
                            Bridge_AssignPropertyOwnerAsync(
                                playerid,
                                sPropBuilder[playerid][E_PB_EDIT_DB_ID],
                                "PRIVATE",
                                targetId,
                                resolvedCharId,
                                0);
                        }
                        Audit_Log(
                            Character_GetId(playerid),
                            "PROP_SET_OWNER",
                            "ADMIN",
                            "PROPERTY_OWNER",
                            sPropBuilder[playerid][E_PB_EDIT_DB_ID],
                            resolvedCharId,
                            "Assigned private property owner");
                    }
                }
            }
            Internal_ShowBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_PRESET:
        {
            if (response && listitem >= 0 && listitem < MAX_INTERIOR_PRESETS)
            {
                sPropBuilder[playerid][E_PB_PRESET_ID] = gInteriorPresets[listitem][E_IP_ID];
                Internal_SyncEditBuilderToSlot(playerid);
            }
            Internal_ShowBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_PRESET_CAT:
        {
            if (!response)
            {
                Internal_ShowBuilderDialog(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem >= 0 && listitem <= 5)
            {
                Internal_ShowPresetPage(playerid, E_INTERIOR_CATEGORY:listitem, 0);
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_PRESET_PAGE:
        {
            if (!response)
            {
                if (sPlayerPresetForGarage[playerid])
                {
                    Internal_ShowGarageEditor(playerid, sPlayerGarageEditProp[playerid]);
                }
                else
                {
                    Internal_ShowPresetSelector(playerid, false);
                }
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem >= 0 && listitem < sPlayerPresetListCount[playerid])
            {
                new const mappedId = sPlayerPresetListMap[playerid][listitem];
                if (mappedId == -1)
                {
                    Internal_ShowPresetPage(playerid, sPlayerPresetCat[playerid], sPlayerPresetPage[playerid] + 1);
                    return Y_HOOKS_BREAK_RETURN_1;
                }
                if (mappedId == -2)
                {
                    Internal_ShowPresetPage(playerid, sPlayerPresetCat[playerid], sPlayerPresetPage[playerid] - 1);
                    return Y_HOOKS_BREAK_RETURN_1;
                }
                if (mappedId > 0)
                {
                    if (sPlayerPresetForGarage[playerid])
                    {
                        new const gPropId = sPlayerGarageEditProp[playerid];
                        new const gSlot = Properties_FindByDbId(gPropId);
                        if (gSlot >= 0)
                        {
                            sProperties[gSlot][E_PROP_GARAGE_PRESET_ID] = mappedId;
                            new gCode[40];
                            Internal_GetPresetCodeById(mappedId, gCode, sizeof(gCode));
                            Bridge_SavePropertyGarageAsync(
                                playerid, gPropId, "update",
                                sProperties[gSlot][E_PROP_GARAGE_X], sProperties[gSlot][E_PROP_GARAGE_Y],
                                sProperties[gSlot][E_PROP_GARAGE_Z], sProperties[gSlot][E_PROP_GARAGE_A],
                                gCode, sProperties[gSlot][E_PROP_GARAGE_VW], sProperties[gSlot][E_PROP_GARAGE_CAPACITY],
                                sProperties[gSlot][E_PROP_GARAGE_LOCKED],
                                sProperties[gSlot][E_PROP_GARAGE_EXIT_X], sProperties[gSlot][E_PROP_GARAGE_EXIT_Y],
                                sProperties[gSlot][E_PROP_GARAGE_EXIT_Z]);
                            SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Гараж]: Інтер'єр гаража оновлено.");
                            Internal_ShowGarageEditor(playerid, gPropId);
                        }
                    }
                    else
                    {
                        sPropBuilder[playerid][E_PB_PRESET_ID] = mappedId;
                        Internal_SyncEditBuilderToSlot(playerid);
                        Internal_ShowBuilderDialog(playerid);
                    }
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_GARAGE_EDIT_MAIN:
        {
            if (!response || listitem < 0 || listitem >= 12)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new const gPropId = sPlayerGarageEditProp[playerid];
            new const gSlot = Properties_FindByDbId(gPropId);
            if (gSlot < 0)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!Internal_PlayerHasPropertyKeyOrOwner(playerid, gPropId) &&
                !Admin_HasPropEditPermSilent(playerid))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Недостатньо прав для редагування цього гаража.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new const action = sPlayerGarageDialogMap[playerid][listitem];
            switch (action)
            {
                case 1:
                {
                    sPlayerGaragePlacementProp[playerid] = gPropId;
                    SendClientMessage(playerid, COLOR_UI_SUCCESS,
                        "Режим вибору гаража увімкнено. Добіжіть до потрібної точки та введіть /setgarage (/cancelgarage для скасування).");
                }
                case 2:
                {
                    Internal_ShowPresetSelector(playerid, true);
                }
                case 3:
                {
                    ShowPlayerDialog(playerid, DIALOG_GARAGE_EDIT_VW, DIALOG_STYLE_INPUT,
                        "{FFC800}Virtual World гаража",
                        "Введіть новий Virtual World (рекомендовано > 20000):",
                        "Зберегти", "Назад");
                }
                case 4:
                {
                    ShowPlayerDialog(playerid, DIALOG_GARAGE_EDIT_CAP, DIALOG_STYLE_INPUT,
                        "{FFC800}Місткість гаража (1..10)",
                        "Введіть кількість паркомісць (від 1 до 10):",
                        "Зберегти", "Назад");
                }
                case 5:
                {
                    sProperties[gSlot][E_PROP_GARAGE_LOCKED] = !sProperties[gSlot][E_PROP_GARAGE_LOCKED];
                    new gCode[40];
                    Internal_GetPresetCodeById(sProperties[gSlot][E_PROP_GARAGE_PRESET_ID], gCode, sizeof(gCode));
                    Bridge_SavePropertyGarageAsync(
                        playerid, gPropId, "update",
                        sProperties[gSlot][E_PROP_GARAGE_X], sProperties[gSlot][E_PROP_GARAGE_Y],
                        sProperties[gSlot][E_PROP_GARAGE_Z], sProperties[gSlot][E_PROP_GARAGE_A],
                        gCode, sProperties[gSlot][E_PROP_GARAGE_VW], sProperties[gSlot][E_PROP_GARAGE_CAPACITY],
                        sProperties[gSlot][E_PROP_GARAGE_LOCKED],
                        sProperties[gSlot][E_PROP_GARAGE_EXIT_X], sProperties[gSlot][E_PROP_GARAGE_EXIT_Y],
                        sProperties[gSlot][E_PROP_GARAGE_EXIT_Z]);
                    Internal_RefreshVisuals(gPropId);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS,
                        sProperties[gSlot][E_PROP_GARAGE_LOCKED] ? ("[Гараж]: Гараж замкнено.") : ("[Гараж]: Гараж відімкнено."));
                    Internal_ShowGarageEditor(playerid, gPropId);
                }
                case 6:
                {
                    GetPlayerPos(playerid,
                        sProperties[gSlot][E_PROP_GARAGE_EXIT_X],
                        sProperties[gSlot][E_PROP_GARAGE_EXIT_Y],
                        sProperties[gSlot][E_PROP_GARAGE_EXIT_Z]);
                    new gCode[40];
                    Internal_GetPresetCodeById(sProperties[gSlot][E_PROP_GARAGE_PRESET_ID], gCode, sizeof(gCode));
                    Bridge_SavePropertyGarageAsync(
                        playerid, gPropId, "update",
                        sProperties[gSlot][E_PROP_GARAGE_X], sProperties[gSlot][E_PROP_GARAGE_Y],
                        sProperties[gSlot][E_PROP_GARAGE_Z], sProperties[gSlot][E_PROP_GARAGE_A],
                        gCode, sProperties[gSlot][E_PROP_GARAGE_VW], sProperties[gSlot][E_PROP_GARAGE_CAPACITY],
                        sProperties[gSlot][E_PROP_GARAGE_LOCKED],
                        sProperties[gSlot][E_PROP_GARAGE_EXIT_X], sProperties[gSlot][E_PROP_GARAGE_EXIT_Y],
                        sProperties[gSlot][E_PROP_GARAGE_EXIT_Z]);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Гараж]: Точку виходу з гаража оновлено.");
                    Internal_ShowGarageEditor(playerid, gPropId);
                }
                case 7:
                {
                    ShowPlayerDialog(playerid, DIALOG_GARAGE_DELETE_CONFIRM, DIALOG_STYLE_MSGBOX,
                        "{FF4444}Видалення гаража",
                        "Ви впевнені, що хочете видалити точку гаража?\nПрипаркований транспорт буде переміщено на вулицю без втрати багажників/бардачків.",
                        "Видалити", "Скасувати");
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_GARAGE_EDIT_VW:
        {
            new const gPropId = sPlayerGarageEditProp[playerid];
            new const gSlot = Properties_FindByDbId(gPropId);
            if (response && gSlot >= 0)
            {
                new const newVw = strval(inputtext);
                if (newVw <= 0)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "[Гараж]: Virtual World має бути додатним числом.");
                }
                else
                {
                    sProperties[gSlot][E_PROP_GARAGE_VW] = newVw;
                    new gCode[40];
                    Internal_GetPresetCodeById(sProperties[gSlot][E_PROP_GARAGE_PRESET_ID], gCode, sizeof(gCode));
                    Bridge_SavePropertyGarageAsync(
                        playerid, gPropId, "update",
                        sProperties[gSlot][E_PROP_GARAGE_X], sProperties[gSlot][E_PROP_GARAGE_Y],
                        sProperties[gSlot][E_PROP_GARAGE_Z], sProperties[gSlot][E_PROP_GARAGE_A],
                        gCode, sProperties[gSlot][E_PROP_GARAGE_VW], sProperties[gSlot][E_PROP_GARAGE_CAPACITY],
                        sProperties[gSlot][E_PROP_GARAGE_LOCKED],
                        sProperties[gSlot][E_PROP_GARAGE_EXIT_X], sProperties[gSlot][E_PROP_GARAGE_EXIT_Y],
                        sProperties[gSlot][E_PROP_GARAGE_EXIT_Z]);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Гараж]: Virtual World гаража оновлено.");
                }
            }
            if (gSlot >= 0) Internal_ShowGarageEditor(playerid, gPropId);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_GARAGE_EDIT_CAP:
        {
            new const gPropId = sPlayerGarageEditProp[playerid];
            new const gSlot = Properties_FindByDbId(gPropId);
            if (response && gSlot >= 0)
            {
                new const newCap = strval(inputtext);
                if (newCap < 1 || newCap > 10)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "[Гараж]: Місткість гаража має бути від 1 до 10.");
                }
                else
                {
                    sProperties[gSlot][E_PROP_GARAGE_CAPACITY] = newCap;
                    new gCode[40];
                    Internal_GetPresetCodeById(sProperties[gSlot][E_PROP_GARAGE_PRESET_ID], gCode, sizeof(gCode));
                    Bridge_SavePropertyGarageAsync(
                        playerid, gPropId, "update",
                        sProperties[gSlot][E_PROP_GARAGE_X], sProperties[gSlot][E_PROP_GARAGE_Y],
                        sProperties[gSlot][E_PROP_GARAGE_Z], sProperties[gSlot][E_PROP_GARAGE_A],
                        gCode, sProperties[gSlot][E_PROP_GARAGE_VW], sProperties[gSlot][E_PROP_GARAGE_CAPACITY],
                        sProperties[gSlot][E_PROP_GARAGE_LOCKED],
                        sProperties[gSlot][E_PROP_GARAGE_EXIT_X], sProperties[gSlot][E_PROP_GARAGE_EXIT_Y],
                        sProperties[gSlot][E_PROP_GARAGE_EXIT_Z]);
                    Internal_RefreshVisuals(gPropId);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Гараж]: Місткість гаража оновлено.");
                }
            }
            if (gSlot >= 0) Internal_ShowGarageEditor(playerid, gPropId);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_GARAGE_DELETE_CONFIRM:
        {
            new const gPropId = sPlayerGarageEditProp[playerid];
            new const gSlot = Properties_FindByDbId(gPropId);
            if (response && gSlot >= 0)
            {
                new const Float:fallbackX = (sProperties[gSlot][E_PROP_GARAGE_EXIT_X] != 0.0) ? sProperties[gSlot][E_PROP_GARAGE_EXIT_X] : sProperties[gSlot][E_PROP_EXT_X];
                new const Float:fallbackY = (sProperties[gSlot][E_PROP_GARAGE_EXIT_Y] != 0.0) ? sProperties[gSlot][E_PROP_GARAGE_EXIT_Y] : sProperties[gSlot][E_PROP_EXT_Y];
                new const Float:fallbackZ = (sProperties[gSlot][E_PROP_GARAGE_EXIT_Z] != 0.0) ? sProperties[gSlot][E_PROP_GARAGE_EXIT_Z] : sProperties[gSlot][E_PROP_EXT_Z];
                Vehicle_ReleaseGarage(gPropId, fallbackX, fallbackY, fallbackZ, 0.0);

                // Evict any players currently inside this garage
                foreach (new p : Player)
                {
                    if (sPlayerInGarageProp[p] == gPropId)
                    {
                        sPlayerInGarageProp[p] = INVALID_PROPERTY_ID;
                        Internal_TeleportWithFreezeGuard(p, 0, 0, fallbackX, fallbackY, fallbackZ, 0.0);
                    }
                }

                sProperties[gSlot][E_PROP_GARAGE_ENABLED] = false;
                sProperties[gSlot][E_PROP_GARAGE_X] = 0.0;
                sProperties[gSlot][E_PROP_GARAGE_Y] = 0.0;
                sProperties[gSlot][E_PROP_GARAGE_Z] = 0.0;
                sProperties[gSlot][E_PROP_GARAGE_A] = 0.0;
                Bridge_SavePropertyGarageAsync(
                    playerid, gPropId, "delete",
                    0.0, 0.0, 0.0, 0.0, "INT_GARAGE_SMALL", 0, 0, true, 0.0, 0.0, 0.0);
                Internal_RefreshVisuals(gPropId);
                Audit_Log(Character_GetId(playerid), "PROP_GARAGE_DELETE", "PROPERTY", "GARAGE", gPropId, 0, "Deleted standalone garage anchor");
                SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Гараж]: Точку гаража видалено, транспорт переміщено на вулицю.");
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_PRICE:
        {
            if (response)
            {
                new salePrice = 0, rentPrice = 0;
                new spaceIdx = -1;
                for (new i = 0, len = strlen(inputtext); i < len; i++)
                {
                    if (inputtext[i] == ' ')
                    {
                        spaceIdx = i;
                        break;
                    }
                }
                salePrice = strval(inputtext);
                if (spaceIdx > 0)
                {
                    rentPrice = strval(inputtext[spaceIdx + 1]);
                }
                if (salePrice < 0 || rentPrice < 0 || salePrice > 500000000 || rentPrice > 50000000)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Некоректне значення ціни або добової оренди.");
                }
                else
                {
                    sPropBuilder[playerid][E_PB_PRICE_USD] = salePrice;
                    sPropBuilder[playerid][E_PB_RENT_USD] = rentPrice;
                    Internal_SyncEditBuilderToSlot(playerid);
                }
            }
            Internal_ShowBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_STORAGE:
        {
            if (response)
            {
                new weightG = 0, volumeMl = 0;
                new spaceIdx = -1;
                for (new i = 0, len = strlen(inputtext); i < len; i++)
                {
                    if (inputtext[i] == ' ')
                    {
                        spaceIdx = i;
                        break;
                    }
                }
                weightG = strval(inputtext);
                if (spaceIdx > 0)
                {
                    volumeMl = strval(inputtext[spaceIdx + 1]);
                }
                if (weightG < 1000 || volumeMl < 1000 || weightG > 50000000 || volumeMl > 50000000)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Вага (г) та об'єм (мл) мають бути від 1 000 до 50 000 000.");
                }
                else
                {
                    sPropBuilder[playerid][E_PB_WEIGHT_G] = weightG;
                    sPropBuilder[playerid][E_PB_VOLUME_ML] = volumeMl;
                    Internal_SyncEditBuilderToSlot(playerid);
                }
            }
            Internal_ShowBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_LOCK:
        {
            if (response)
            {
                new const lockLvl = strval(inputtext);
                if (lockLvl < 0 || lockLvl > 5)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Рівень замка має бути від 0 до 5.");
                }
                else
                {
                    sPropBuilder[playerid][E_PB_LOCK_LEVEL] = lockLvl;
                    Internal_SyncEditBuilderToSlot(playerid);
                }
            }
            Internal_ShowBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_GARAGE:
        {
            if (response)
            {
                new const cap = strval(inputtext);
                if (cap < 0 || cap > 10)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Місткість гаража має бути від 0 до 10 авто.");
                }
                else
                {
                    sPropBuilder[playerid][E_PB_GARAGE_CAP] = cap;
                    Internal_SyncEditBuilderToSlot(playerid);
                }
            }
            Internal_ShowBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }
    }
    return Y_HOOKS_CONTINUE_RETURN_1;
}

hook OnPlayerConnect(playerid)
{
    sPropertyMenuActionCount[playerid] = 0;
    sPropertyPendingDbId[playerid] = 0;
    sPropertyConfirmAction[playerid] = PROPERTY_CONFIRM_NONE;
    sPropertyInsideDbId[playerid] = 0;
    sPropertyLastCommandTick[playerid] = 0;
    sPlayerGaragePlacementProp[playerid] = INVALID_PROPERTY_ID;
    sPlayerGarageEditProp[playerid] = INVALID_PROPERTY_ID;
    sPlayerInGarageProp[playerid] = INVALID_PROPERTY_ID;
    sPlayerPresetForGarage[playerid] = false;
    Internal_ResetBuilder(playerid);
    return 1;
}

hook OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason
    sPropertyMenuActionCount[playerid] = 0;
    sPropertyPendingDbId[playerid] = 0;
    sPropertyInsideDbId[playerid] = 0;
    sPlayerGaragePlacementProp[playerid] = INVALID_PROPERTY_ID;
    sPlayerGarageEditProp[playerid] = INVALID_PROPERTY_ID;
    sPlayerInGarageProp[playerid] = INVALID_PROPERTY_ID;
    sPlayerPresetForGarage[playerid] = false;
    Internal_ResetBuilder(playerid);
    return 1;
}

hook OnPlayerSpawn(playerid)
{
    sPropertyInsideDbId[playerid] = 0;
    if (!Character_IsLoaded(playerid) || !IsPlayerConnected(playerid))
    {
        return 1;
    }

    // Restore interior context after reconnecting inside a property virtual world
    new const vw = GetPlayerVirtualWorld(playerid);
    if (vw < 1000)
    {
        return 1;
    }

    foreach (new slot : PropertyIter)
    {
        if (!sProperties[slot][E_PROP_VALID])
        {
            continue;
        }
        if (sProperties[slot][E_PROP_VIRTUAL_WORLD] == vw &&
            sProperties[slot][E_PROP_INTERIOR_ID] == GetPlayerInterior(playerid))
        {
            sPropertyInsideDbId[playerid] = sProperties[slot][E_PROP_DB_ID];
            SendClientMessage(playerid, COLOR_UI_INFO,
                "Ви всередині нерухомості. Використайте /property (або [Y]) для виходу.");
            break;
        }
    }
    return 1;
}

hook OnGameModeInit()
{
    for (new i = 0; i < MAX_PROPERTIES; i++)
    {
        Internal_ResetPropertySlot(i);
    }
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        sPropertyMenuActionCount[i] = 0;
        sPropertyPendingDbId[i] = 0;
        sPropertyConfirmAction[i] = PROPERTY_CONFIRM_NONE;
        sPropertyInsideDbId[i] = 0;
        sPropertyLastCommandTick[i] = 0;
        Internal_ResetBuilder(i);
    }
    sPropertyBillingCounter = 0;

    Internal_LoadPropertiesSync();
    printf("%s [Entities/Properties] Loaded property entities: %d (Interior presets: %d).",
        SERVER_LOG_PREFIX, Iter_Count(PropertyIter), MAX_INTERIOR_PRESETS);
    return 1;
}

task Tick_PropertyBilling[60000]()
{
    if (Main_IsServerShuttingDown())
    {
        return;
    }
    sPropertyBillingCounter++;
    if (sPropertyBillingCounter < (PROPERTY_BILLING_INTERVAL_SECONDS / 60))
    {
        return;
    }
    sPropertyBillingCounter = 0;
    Internal_RunPropertyBilling();
}

CMD:property(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    if (sPropertyInsideDbId[playerid] > 0)
    {
        Internal_OpenPropertyMenu(playerid, sPropertyInsideDbId[playerid]);
        return 1;
    }

    new propertyDbId = 0;
    new const slot = Properties_GetNearestProperty(playerid, PROPERTY_INTERACT_RADIUS, propertyDbId);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_INFO,
            "Поруч немає входу до нерухомості. Підійдіть до пікапа або 3D-маркера.");
        return 1;
    }

    Internal_OpenPropertyMenu(playerid, propertyDbId);
    return 1;
}
alias:property("prop", "house", "rent");

CMD:payutils(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    new propertyDbId = sPropertyInsideDbId[playerid];
    if (propertyDbId <= 0)
    {
        new const slot = Properties_GetNearestProperty(playerid, PROPERTY_INTERACT_RADIUS, propertyDbId);
        if (slot < 0)
        {
            SendClientMessage(playerid, COLOR_UI_ERROR, "Підійдіть до нерухомості або зайдіть усередину.");
            return 1;
        }
    }
    Internal_PayUtilities(playerid, propertyDbId);
    return 1;
}
alias:payutils("paybills");

CMD:kickdoor(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }
    if (Character_GetRoleId(playerid) != ROLE_ID_EX_SWAT)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Лише колишній боєць SWAT може вибити замкнені двері одним ударом ноги.");
        return 1;
    }

    new propertyDbId = 0;
    new const slot = Properties_GetNearestProperty(playerid, PROPERTY_INTERACT_RADIUS, propertyDbId);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Поруч немає дверей нерухомості.");
        return 1;
    }
    if (!sProperties[slot][E_PROP_IS_LOCKED])
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "Ці двері вже відімкнено.");
        return 1;
    }

    sProperties[slot][E_PROP_IS_LOCKED] = false;
    Internal_UpdatePropertyDb(slot);
    SendClientMessage(playerid, COLOR_UI_SUCCESS,
        "Ви вибили двері одним тактичним ударом! Приміщення тепер відчинено.");
    Audit_Log(Character_GetId(playerid), "PROPERTY_KICK_DOOR", "CHARACTER", "PROPERTY", 0, 1,
        "Breaching a property door as Former SWAT");
    return 1;
}

CMD:plock(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    new propertyDbId = sPropertyInsideDbId[playerid];
    if (propertyDbId <= 0)
    {
        new const slot = Properties_GetNearestProperty(playerid, PROPERTY_INTERACT_RADIUS, propertyDbId);
        if (slot < 0)
        {
            SendClientMessage(playerid, COLOR_UI_ERROR, "Підійдіть до нерухомості або зайдіть усередину.");
            return 1;
        }
    }
    if (!Internal_PlayerHasPropertyKeyOrOwner(playerid, propertyDbId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Для керування замком потрібен фізичний ключ або право власності.");
        return 1;
    }

    new const slot = Properties_FindByDbId(propertyDbId);
    if (slot < 0)
    {
        return 1;
    }
    sProperties[slot][E_PROP_IS_LOCKED] = !sProperties[slot][E_PROP_IS_LOCKED];
    Internal_UpdatePropertyDb(slot);
    if (sProperties[slot][E_PROP_IS_LOCKED])
        SendClientMessage(playerid, COLOR_UI_SUCCESS, "Двері нерухомості замкнено.");
    else
        SendClientMessage(playerid, COLOR_UI_SUCCESS, "Двері нерухомості відімкнено.");
    return 1;
}

CMD:propertykey(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    new propertyDbId = sPropertyInsideDbId[playerid];
    if (propertyDbId <= 0)
    {
        new const slot = Properties_GetNearestProperty(playerid, PROPERTY_INTERACT_RADIUS, propertyDbId);
        if (slot < 0)
        {
            SendClientMessage(playerid, COLOR_UI_ERROR, "Підійдіть до нерухомості або зайдіть усередину.");
            return 1;
        }
    }
    if (!Properties_IsOwner(playerid, propertyDbId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Замовити дублікат ключа може лише власник нерухомості.");
        return 1;
    }
    if (Character_GetPhysicalCashUsd(playerid) < PROPERTY_KEY_COPY_COST_USD)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Недостатньо готівки для дубліката ключів (потрібно $150).");
        return 1;
    }
    if (!Character_RemovePhysicalCashUsd(playerid, PROPERTY_KEY_COPY_COST_USD))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося оплатити виготовлення дубліката ключів.");
        return 1;
    }
    if (!Internal_IssuePropertyKey(playerid, propertyDbId))
    {
        Character_AddPhysicalCashUsd(playerid, PROPERTY_KEY_COPY_COST_USD);
        SendClientMessage(playerid, COLOR_UI_ERROR, "В інвентарі недостатньо місця для ключа.");
        return 1;
    }

    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Дублікат ключа від цієї нерухомості видано.");
    Audit_Log(Character_GetId(playerid), "PROPERTY_KEY_COPY", "CHARACTER", "PROPERTY",
        0, PROPERTY_KEY_COPY_COST_USD, "Making a duplicate of property keys");
    return 1;
}

// =============================================================================
//  8. IN-GAME ADMIN PROPERTY CONSTRUCTOR COMMANDS (/createprop, /editprop, /delprop, /setpropgarage)
// =============================================================================

CMD:createprop(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Admin_CheckPropCreatePerm(playerid, "ADMIN_PROP_CREATE"))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    if (sPropBuilder[playerid][E_PB_ACTIVE] && !sPropBuilder[playerid][E_PB_EDIT_MODE])
    {
        if (sPropBuilder[playerid][E_PB_PREVIEWING])
        {
            Internal_EndPreviewIfActive(playerid);
        }
        Internal_ShowBuilderDialog(playerid);
        return 1;
    }

    if (GetPlayerInterior(playerid) != 0 || GetPlayerVirtualWorld(playerid) != 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Станьте на вулиці (Interior 0, Virtual World 0) біля входу, щоб використати /createprop.");
        return 1;
    }

    Internal_ResetBuilder(playerid);
    sPropBuilder[playerid][E_PB_ACTIVE] = true;
    sPropBuilder[playerid][E_PB_EDIT_MODE] = false;
    GetPlayerPos(playerid,
        sPropBuilder[playerid][E_PB_EXT_X],
        sPropBuilder[playerid][E_PB_EXT_Y],
        sPropBuilder[playerid][E_PB_EXT_Z]);
    GetPlayerFacingAngle(playerid, sPropBuilder[playerid][E_PB_EXT_A]);

    Internal_ShowBuilderDialog(playerid);
    return 1;
}
alias:createprop("addprop", "newprop");

CMD:editprop(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Admin_CheckPropEditPerm(playerid, "ADMIN_PROP_EDIT"))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    if (sPropBuilder[playerid][E_PB_ACTIVE] && sPropBuilder[playerid][E_PB_EDIT_MODE] &&
        sPropBuilder[playerid][E_PB_PREVIEWING] && params[0] == EOS)
    {
        Internal_EndPreviewIfActive(playerid);
        Internal_ShowBuilderDialog(playerid);
        return 1;
    }

    new propDbId = strval(params);
    if (propDbId <= 0)
    {
        propDbId = sPropertyInsideDbId[playerid];
    }
    if (propDbId <= 0)
    {
        Properties_GetNearestProperty(playerid, 5.0, propDbId);
    }

    new const slot = Properties_FindByDbId(propDbId);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_INFO,
            "Використання: /editprop [ID] (або станьте за 5 м від пікапа / всередині нерухомості).");
        return 1;
    }

    Internal_EndPreviewIfActive(playerid);
    Internal_ResetBuilder(playerid);

    sPropBuilder[playerid][E_PB_ACTIVE] = true;
    sPropBuilder[playerid][E_PB_EDIT_MODE] = true;
    sPropBuilder[playerid][E_PB_EDIT_DB_ID] = propDbId;
    format(sPropBuilder[playerid][E_PB_NAME], PROPERTY_ADDRESS_LEN, "%s", sProperties[slot][E_PROP_NAME]);
    sPropBuilder[playerid][E_PB_TYPE] = sProperties[slot][E_PROP_TYPE];
    sPropBuilder[playerid][E_PB_OWNERSHIP] = sProperties[slot][E_PROP_OWNERSHIP];
    sPropBuilder[playerid][E_PB_OWNER_CHAR_ID] = sProperties[slot][E_PROP_OWNER_CHAR_ID];
    sPropBuilder[playerid][E_PB_OWNER_ORG_ID] = sProperties[slot][E_PROP_OWNER_ORG_ID];
    sPropBuilder[playerid][E_PB_PRESET_ID] = sProperties[slot][E_PROP_PRESET_ID];
    sPropBuilder[playerid][E_PB_PRICE_USD] = sProperties[slot][E_PROP_PRICE_USD];
    sPropBuilder[playerid][E_PB_RENT_USD] = sProperties[slot][E_PROP_RENT_PER_DAY_USD];
    sPropBuilder[playerid][E_PB_LOCK_LEVEL] = sProperties[slot][E_PROP_LOCK_LEVEL];
    sPropBuilder[playerid][E_PB_GARAGE_CAP] = sProperties[slot][E_PROP_GARAGE_CAPACITY];
    sPropBuilder[playerid][E_PB_EXT_X] = sProperties[slot][E_PROP_EXT_X];
    sPropBuilder[playerid][E_PB_EXT_Y] = sProperties[slot][E_PROP_EXT_Y];
    sPropBuilder[playerid][E_PB_EXT_Z] = sProperties[slot][E_PROP_EXT_Z];
    sPropBuilder[playerid][E_PB_EXT_A] = sProperties[slot][E_PROP_EXT_A];
    sPropBuilder[playerid][E_PB_GARAGE_X] = sProperties[slot][E_PROP_GARAGE_X];
    sPropBuilder[playerid][E_PB_GARAGE_Y] = sProperties[slot][E_PROP_GARAGE_Y];
    sPropBuilder[playerid][E_PB_GARAGE_Z] = sProperties[slot][E_PROP_GARAGE_Z];
    sPropBuilder[playerid][E_PB_GARAGE_A] = sProperties[slot][E_PROP_GARAGE_A];

    new const storageSlot = sProperties[slot][E_PROP_STORAGE_SLOT];
    if (Storage_IsValidSlot(storageSlot))
    {
        sPropBuilder[playerid][E_PB_WEIGHT_G] = Storage_GetMaxWeight(storageSlot);
        sPropBuilder[playerid][E_PB_VOLUME_ML] = Storage_GetMaxVolume(storageSlot);
    }
    else
    {
        new wG, vMl;
        Internal_GetStorageLimits(sProperties[slot][E_PROP_TYPE], wG, vMl);
        sPropBuilder[playerid][E_PB_WEIGHT_G] = wG;
        sPropBuilder[playerid][E_PB_VOLUME_ML] = vMl;
    }

    Internal_ShowBuilderDialog(playerid);
    return 1;
}

CMD:delprop(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Admin_CheckPropEditPerm(playerid, "ADMIN_PROP_DELETE"))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    new propDbId = strval(params);
    if (propDbId <= 0)
    {
        propDbId = sPropertyInsideDbId[playerid];
    }
    if (propDbId <= 0)
    {
        Properties_GetNearestProperty(playerid, 5.0, propDbId);
    }

    new const slot = Properties_FindByDbId(propDbId);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_INFO,
            "Використання: /delprop [ID] (або станьте за 5 м від пікапа нерухомості).");
        return 1;
    }

    Internal_DeletePropertyById(playerid, propDbId);
    return 1;
}
alias:delprop("removeprop", "deleteprop");

CMD:setpropgarage(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Admin_CheckPropEditPerm(playerid, "ADMIN_PROP_GARAGE"))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    new propDbId = strval(params);
    if (propDbId <= 0)
    {
        Properties_GetNearestProperty(playerid, 25.0, propDbId);
    }

    new const slot = Properties_FindByDbId(propDbId);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_INFO,
            "Використання: /setpropgarage [ID] (або станьте в радіусі 25 м від нерухомості).");
        return 1;
    }

    GetPlayerPos(playerid,
        sProperties[slot][E_PROP_GARAGE_X],
        sProperties[slot][E_PROP_GARAGE_Y],
        sProperties[slot][E_PROP_GARAGE_Z]);
    GetPlayerFacingAngle(playerid, sProperties[slot][E_PROP_GARAGE_A]);
    if (sProperties[slot][E_PROP_GARAGE_CAPACITY] <= 0)
    {
        sProperties[slot][E_PROP_GARAGE_CAPACITY] = 2;
    }
    Internal_UpdatePropertyDb(slot);

    new msg[192], details[160];
    format(msg, sizeof(msg),
        "[Редактор нерухомості]: Точку спавну гаража #%d (\"%s\") задано: (%.2f, %.2f, %.2f, кут %.1f).",
        propDbId, sProperties[slot][E_PROP_NAME],
        sProperties[slot][E_PROP_GARAGE_X],
        sProperties[slot][E_PROP_GARAGE_Y],
        sProperties[slot][E_PROP_GARAGE_Z],
        sProperties[slot][E_PROP_GARAGE_A]);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    format(details, sizeof(details), "Updated garage spawn for property #%d", propDbId);
    Admin_AuditPropertyAction(playerid, propDbId, "ADMIN_PROP_GARAGE", propDbId, details);
    return 1;
}

stock bool:Properties_IsPlayerInside(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return false;
    }
    return (sPropertyInsideDbId[playerid] > 0);
}

stock Properties_GetInsideDbId(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0;
    }
    return sPropertyInsideDbId[playerid];
}

stock Properties_StartGaragePlacement(playerid, prop_db_id)
{
    new const slot = Properties_FindByDbId(prop_db_id);
    if (slot < 0)
    {
        return 0;
    }
    if (!Internal_PlayerHasPropertyKeyOrOwner(playerid, prop_db_id) &&
        !Admin_HasPropEditPermSilent(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Недостатньо прав для вибору точки гаража цієї нерухомості.");
        return 0;
    }
    sPlayerGaragePlacementProp[playerid] = prop_db_id;
    if (sPropertyInsideDbId[playerid] == prop_db_id)
    {
        Internal_ExitProperty(playerid);
    }
    SendClientMessage(playerid, COLOR_UI_SUCCESS,
        "Режим вибору гаража увімкнено. Добіжіть до потрібної точки та введіть /setgarage (/cancelgarage для скасування).");
    return 1;
}

CMD:setgarage(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }
    new const propDbId = sPlayerGaragePlacementProp[playerid];
    if (propDbId == INVALID_PROPERTY_ID)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Гараж]: Спочатку увімкніть «Режим вибору точки гаража» у меню вашої нерухомості (/prop або [Y]).");
        return 1;
    }
    new const slot = Properties_FindByDbId(propDbId);
    if (slot < 0)
    {
        sPlayerGaragePlacementProp[playerid] = INVALID_PROPERTY_ID;
        return 1;
    }
    new const bool:isAdmin = Admin_HasPropEditPermSilent(playerid);
    if (!Internal_PlayerHasPropertyKeyOrOwner(playerid, propDbId) && !isAdmin)
    {
        sPlayerGaragePlacementProp[playerid] = INVALID_PROPERTY_ID;
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Гараж]: Недостатньо прав для розміщення гаража.");
        return 1;
    }
    if (GetPlayerInterior(playerid) != 0 || GetPlayerVirtualWorld(playerid) != 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Гараж]: Точку гаража можна встановити лише на вулиці (зовнішній світ).");
        return 1;
    }

    new Float:px = 0.0, Float:py = 0.0, Float:pz = 0.0, Float:pa = 0.0;
    GetPlayerPos(playerid, px, py, pz);
    GetPlayerFacingAngle(playerid, pa);

    new const Float:dist = Utils_GetDistance3D(
        px, py, pz,
        sProperties[slot][E_PROP_EXT_X],
        sProperties[slot][E_PROP_EXT_Y],
        sProperties[slot][E_PROP_EXT_Z]);
    if (!isAdmin && dist > PROPERTY_GARAGE_PLACE_MAX_DIST)
    {
        new errMsg[144];
        format(errMsg, sizeof(errMsg),
            "[Гараж]: Точка надто далеко від нерухомості (%.1f м, ліміт %.0f м).",
            dist, PROPERTY_GARAGE_PLACE_MAX_DIST);
        SendClientMessage(playerid, COLOR_UI_ERROR, errMsg);
        return 1;
    }

    sProperties[slot][E_PROP_GARAGE_ENABLED] = true;
    sProperties[slot][E_PROP_GARAGE_X] = px;
    sProperties[slot][E_PROP_GARAGE_Y] = py;
    sProperties[slot][E_PROP_GARAGE_Z] = pz;
    sProperties[slot][E_PROP_GARAGE_A] = pa;
    sProperties[slot][E_PROP_GARAGE_EXIT_X] = px;
    sProperties[slot][E_PROP_GARAGE_EXIT_Y] = py;
    sProperties[slot][E_PROP_GARAGE_EXIT_Z] = pz;
    if (sProperties[slot][E_PROP_GARAGE_PRESET_ID] <= 0)
    {
        sProperties[slot][E_PROP_GARAGE_PRESET_ID] = 59; // INT_GARAGE_SMALL
    }
    if (sProperties[slot][E_PROP_GARAGE_VW] <= 0)
    {
        sProperties[slot][E_PROP_GARAGE_VW] = PROPERTY_GARAGE_VW_BASE + propDbId;
    }
    if (sProperties[slot][E_PROP_GARAGE_CAPACITY] < 1)
    {
        sProperties[slot][E_PROP_GARAGE_CAPACITY] = 2;
    }

    new gCode[40];
    Internal_GetPresetCodeById(sProperties[slot][E_PROP_GARAGE_PRESET_ID], gCode, sizeof(gCode));
    Bridge_SavePropertyGarageAsync(
        playerid, propDbId, "set",
        px, py, pz, pa,
        gCode, sProperties[slot][E_PROP_GARAGE_VW], sProperties[slot][E_PROP_GARAGE_CAPACITY],
        sProperties[slot][E_PROP_GARAGE_LOCKED],
        px, py, pz);
    Internal_RefreshVisuals(propDbId);
    sPlayerGaragePlacementProp[playerid] = INVALID_PROPERTY_ID;

    Audit_Log(Character_GetId(playerid), "PROP_GARAGE_SET", "PROPERTY", "GARAGE", propDbId, sProperties[slot][E_PROP_GARAGE_CAPACITY], "Placed standalone garage anchor");

    new okMsg[160];
    format(okMsg, sizeof(okMsg),
        "[Гараж]: Точку гаража #%d встановлено (%.1f, %.1f, %.1f). Використовуйте /garage для входу або /editgarage %d для налаштування.",
        propDbId, px, py, pz, propDbId);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, okMsg);
    return 1;
}

CMD:cancelgarage(playerid, params[])
{
    #pragma unused params
    if (sPlayerGaragePlacementProp[playerid] == INVALID_PROPERTY_ID)
    {
        SendClientMessage(playerid, COLOR_UI_INFO, "[Гараж]: Режим вибору точки гаража не активний.");
        return 1;
    }
    sPlayerGaragePlacementProp[playerid] = INVALID_PROPERTY_ID;
    SendClientMessage(playerid, COLOR_UI_WARNING, "[Гараж]: Режим вибору точки гаража скасовано.");
    return 1;
}

CMD:editgarage(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }
    new propDbId = strval(params);
    if (propDbId <= 0 && sPlayerInGarageProp[playerid] != INVALID_PROPERTY_ID)
    {
        propDbId = sPlayerInGarageProp[playerid];
    }
    if (propDbId <= 0 && sPropertyInsideDbId[playerid] > 0)
    {
        propDbId = sPropertyInsideDbId[playerid];
    }
    if (propDbId <= 0)
    {
        new Float:px = 0.0, Float:py = 0.0, Float:pz = 0.0;
        GetPlayerPos(playerid, px, py, pz);
        new Float:bestDist = 15.0;
        foreach (new s : PropertyIter)
        {
            if (!sProperties[s][E_PROP_GARAGE_ENABLED]) continue;
            new const Float:d = Utils_GetDistance3D(px, py, pz, sProperties[s][E_PROP_GARAGE_X], sProperties[s][E_PROP_GARAGE_Y], sProperties[s][E_PROP_GARAGE_Z]);
            if (d < bestDist)
            {
                bestDist = d;
                propDbId = sProperties[s][E_PROP_DB_ID];
            }
        }
    }
    if (propDbId <= 0)
    {
        Properties_GetNearestProperty(playerid, 12.0, propDbId);
    }
    new const slot = Properties_FindByDbId(propDbId);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_INFO, "Використання: /editgarage [ID нерухомості] (або підійдіть до гаража).");
        return 1;
    }
    if (!Internal_PlayerHasPropertyKeyOrOwner(playerid, propDbId) &&
        !Admin_HasPropEditPermSilent(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Гараж]: Недостатньо прав для редагування цього гаража.");
        return 1;
    }
    Internal_ShowGarageEditor(playerid, propDbId);
    return 1;
}

CMD:garage(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    // Exit garage if currently inside one
    if (sPlayerInGarageProp[playerid] != INVALID_PROPERTY_ID)
    {
        new const gPropId = sPlayerInGarageProp[playerid];
        new const gSlot = Properties_FindByDbId(gPropId);
        sPlayerInGarageProp[playerid] = INVALID_PROPERTY_ID;
        if (gSlot >= 0)
        {
            new const Float:ex = (sProperties[gSlot][E_PROP_GARAGE_EXIT_X] != 0.0) ? sProperties[gSlot][E_PROP_GARAGE_EXIT_X] : sProperties[gSlot][E_PROP_GARAGE_X];
            new const Float:ey = (sProperties[gSlot][E_PROP_GARAGE_EXIT_Y] != 0.0) ? sProperties[gSlot][E_PROP_GARAGE_EXIT_Y] : sProperties[gSlot][E_PROP_GARAGE_Y];
            new const Float:ez = (sProperties[gSlot][E_PROP_GARAGE_EXIT_Z] != 0.0) ? sProperties[gSlot][E_PROP_GARAGE_EXIT_Z] : sProperties[gSlot][E_PROP_GARAGE_Z];
            Internal_TeleportWithFreezeGuard(playerid, 0, 0, ex, ey, ez, sProperties[gSlot][E_PROP_GARAGE_A]);
        }
        else
        {
            SetPlayerInterior(playerid, 0);
            SetPlayerVirtualWorld(playerid, 0);
        }
        SendClientMessage(playerid, COLOR_UI_INFO, "[Гараж]: Ви вийшли з гаража на вулицю.");
        return 1;
    }

    // Find nearest standalone garage anchor
    new Float:px = 0.0, Float:py = 0.0, Float:pz = 0.0;
    GetPlayerPos(playerid, px, py, pz);
    new bestSlot = -1;
    new Float:bestDist = 6.0;
    foreach (new s : PropertyIter)
    {
        if (!sProperties[s][E_PROP_GARAGE_ENABLED]) continue;
        new const Float:d = Utils_GetDistance3D(px, py, pz, sProperties[s][E_PROP_GARAGE_X], sProperties[s][E_PROP_GARAGE_Y], sProperties[s][E_PROP_GARAGE_Z]);
        if (d < bestDist)
        {
            bestDist = d;
            bestSlot = s;
        }
    }
    if (bestSlot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Гараж]: Поруч немає точки гаража. Використовуйте /vpark або /vunpark для авто.");
        return 1;
    }
    new const propDbId = sProperties[bestSlot][E_PROP_DB_ID];
    if (sProperties[bestSlot][E_PROP_GARAGE_LOCKED] &&
        !Internal_PlayerHasPropertyKeyOrOwner(playerid, propDbId) &&
        !Admin_HasPropEditPermSilent(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Гараж]: Ворота гаража замкнено.");
        return 1;
    }

    new presetIdx = 58; // default INT_GARAGE_SMALL
    for (new i = 0; i < MAX_INTERIOR_PRESETS; i++)
    {
        if (gInteriorPresets[i][E_IP_ID] == sProperties[bestSlot][E_PROP_GARAGE_PRESET_ID])
        {
            presetIdx = i;
            break;
        }
    }
    sPlayerInGarageProp[playerid] = propDbId;
    Internal_TeleportWithFreezeGuard(
        playerid,
        gInteriorPresets[presetIdx][E_IP_INTERIOR_ID],
        sProperties[bestSlot][E_PROP_GARAGE_VW],
        gInteriorPresets[presetIdx][E_IP_INT_X],
        gInteriorPresets[presetIdx][E_IP_INT_Y],
        gInteriorPresets[presetIdx][E_IP_INT_Z],
        gInteriorPresets[presetIdx][E_IP_ANGLE]);

    new msg[144];
    format(msg, sizeof(msg), "[Гараж]: Ви увійшли в гараж #%d. Введіть /garage знову, щоб вийти, або /editgarage %d для редагування.", propDbId, propDbId);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    return 1;
}
