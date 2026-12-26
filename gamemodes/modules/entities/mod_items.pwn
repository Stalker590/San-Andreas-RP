/*
 * =============================================================================
 *  SAN ANDREAS RP — Реестр определений предметов и физика массы/объема
 *  Файл:      gamemodes/modules/entities/mod_items.pwn
 *  Пункт:     ROADMAP [2.1, 14.1] — Реестр определений предметов (entities/mod_items.pwn)
 *  Кодировка: Windows-1251 (CP1251) без BOM
 * =============================================================================
 */

#if defined _mod_items_included
    #endinput
#endif
#define _mod_items_included

#include <YSI_Coding\y_hooks>

// =============================================================================
//  1. КОНСТАНТЫ И СТРУКТУРЫ ОПРЕДЕЛЕНИЙ ПРЕДМЕТОВ (enum & static stock)
// =============================================================================

#define ITEM_CODE_NAME_LEN                      (48)
#define ITEM_DISPLAY_NAME_LEN                   (64)
#define TOTAL_SEED_ITEM_DEFS                    (114)

enum E_ITEM_DEF
{
    bool:E_ITEM_VALID,
    E_ITEM_ID,
    E_ITEM_CODE_NAME[ITEM_CODE_NAME_LEN],
    E_ITEM_DISPLAY_NAME[ITEM_DISPLAY_NAME_LEN],
    E_ITEM_CATEGORY:E_ITEM_CAT,
    E_ITEM_BASE_WEIGHT_G,
    E_ITEM_BASE_VOLUME_ML,
    bool:E_ITEM_STACKABLE,
    E_ITEM_MAX_STACK,
    E_ITEM_GTA_WEAPON_ID,
    E_ITEM_AMMO_WEIGHT_G,
    E_ITEM_INNER_MAX_WEIGHT_G,
    E_ITEM_INNER_MAX_VOLUME_ML,
    bool:E_ITEM_CAN_LAYER2
};

// Главный кеш определений предметов в оперативной памяти O(1) по ID (1..MAX_ITEM_DEFS-1)
static stock sItemDefs[MAX_ITEM_DEFS][E_ITEM_DEF];
static stock sLoadedItemDefsCount = 0;

// Эталонная встроенная таблица всех 114 предметов (sql/002_seed_data.sql + sql/006_ballistics_ammo_armor.sql)
static stock const sBuiltinItemDefs[TOTAL_SEED_ITEM_DEFS][E_ITEM_DEF] =
{
    // А. Ближний бой и инструменты (ID 1..12)
    { true, 1,   "MELEE_BRASS_KNUCKLES",  "Кастет",                             ITEM_CAT_MELEE,             300,   200,   false, 1,     1,  0,    0,     0,     true  },
    { true, 2,   "MELEE_GOLF_CLUB",       "Ключка для гольфу",                                  ITEM_CAT_MELEE,             900,   1500,  false, 1,     2,  0,    0,     0,     false },
    { true, 3,   "MELEE_NIGHTSTICK",      "Поліцейський кийок",                          ITEM_CAT_MELEE,             700,   800,   false, 1,     3,  0,    0,     0,     false },
    { true, 4,   "MELEE_KNIFE",           "Бойовий ніж",                               ITEM_CAT_MELEE,             400,   300,   false, 1,     4,  0,    0,     0,     true  },
    { true, 5,   "MELEE_BASEBALL_BAT",    "Бейсбольна бита",                               ITEM_CAT_MELEE,             1200,  2000,  false, 1,     5,  0,    0,     0,     false },
    { true, 6,   "MELEE_SHOVEL",          "Лопата",                                     ITEM_CAT_MELEE,             2500,  4000,  false, 1,     6,  0,    0,     0,     false },
    { true, 7,   "MELEE_POOL_CUE",        "Більярдний кий",                                   ITEM_CAT_MELEE,             600,   1500,  false, 1,     7,  0,    0,     0,     false },
    { true, 8,   "MELEE_KATANA",          "Катана",                                     ITEM_CAT_MELEE,             1800,  2500,  false, 1,     8,  0,    0,     0,     false },
    { true, 9,   "MELEE_CHAINSAW",        "Бензопила",                                   ITEM_CAT_MELEE,             6500,  7000,  false, 1,     9,  0,    0,     0,     false },
    { true, 10,  "MELEE_CANE",            "Тростина",                                       ITEM_CAT_MELEE,             800,   1200,  false, 1,     15, 0,    0,     0,     false },
    { true, 11,  "MELEE_FLOWERS",         "Букет квітів",                         ITEM_CAT_MELEE,             300,   1000,  false, 1,     14, 0,    0,     0,     false },
    { true, 12,  "MELEE_DILDO",           "Іграшка для дорослих",                                  ITEM_CAT_MELEE,             500,   500,   false, 1,     10, 0,    0,     0,     false },

    // Б. Огнестрельное оружие (ID 13..25)
    { true, 13,  "WEAPON_PISTOL_9MM",     "Пістолет 9мм",                                 ITEM_CAT_FIREARM,           1100,  1000,  false, 1,     22, 8,    0,     0,     false },
    { true, 14,  "WEAPON_SILENCED_9MM",   "Пістолет 9мм з глушником",                        ITEM_CAT_FIREARM,           1300,  1500,  false, 1,     23, 8,    0,     0,     false },
    { true, 15,  "WEAPON_DESERT_EAGLE",   "Desert Eagle",                               ITEM_CAT_FIREARM,           2000,  1500,  false, 1,     24, 20,   0,     0,     false },
    { true, 16,  "WEAPON_PUMP_SHOTGUN",   "Помпова рушниця",                               ITEM_CAT_FIREARM,           3600,  4000,  false, 1,     25, 45,   0,     0,     false },
    { true, 17,  "WEAPON_SAWNOFF",        "Обріз",                          ITEM_CAT_FIREARM,           2200,  2500,  false, 1,     26, 45,   0,     0,     false },
    { true, 18,  "WEAPON_SPAS12",         "Бойова рушниця SPAS-12",                     ITEM_CAT_FIREARM,           4400,  4500,  false, 1,     27, 45,   0,     0,     false },
    { true, 19,  "WEAPON_MICRO_UZI",      "Micro Uzi",                                  ITEM_CAT_FIREARM,           1500,  1500,  false, 1,     28, 8,    0,     0,     false },
    { true, 20,  "WEAPON_TEC9",           "Tec-9",                                      ITEM_CAT_FIREARM,           1400,  1500,  false, 1,     32, 8,    0,     0,     false },
    { true, 21,  "WEAPON_MP5",            "MP5",                                        ITEM_CAT_FIREARM,           2900,  3000,  false, 1,     29, 8,    0,     0,     false },
    { true, 22,  "WEAPON_AK47",           "Автомат АК-47",                        ITEM_CAT_FIREARM,           4300,  4500,  false, 1,     30, 16,   0,     0,     false },
    { true, 23,  "WEAPON_M4",             "Штурмова гвинтівка M4",                           ITEM_CAT_FIREARM,           3400,  4000,  false, 1,     31, 12,   0,     0,     false },
    { true, 24,  "WEAPON_COUNTRY_RIFLE",  "Мисливська гвинтівка",                              ITEM_CAT_FIREARM,           3800,  4500,  false, 1,     33, 24,   0,     0,     false },
    { true, 25,  "WEAPON_SNIPER_RIFLE",   "Снайперська гвинтівка",                               ITEM_CAT_FIREARM,           6500,  6000,  false, 1,     34, 24,   0,     0,     false },

    // В. Тяжелое, метательное и спецсредства (ID 26..39)
    { true, 26,  "HEAVY_GRENADE",         "Осколкова граната",                               ITEM_CAT_HEAVY_THROWABLE,   600,   500,   false, 1,     16, 0,    0,     0,     false },
    { true, 27,  "HEAVY_TEARGAS",         "Сльозогінний газ",                                   ITEM_CAT_HEAVY_THROWABLE,   500,   500,   false, 1,     17, 0,    0,     0,     false },
    { true, 28,  "HEAVY_MOLOTOV",         "Коктейль Молотова",                           ITEM_CAT_HEAVY_THROWABLE,   800,   800,   false, 1,     18, 0,    0,     0,     false },
    { true, 29,  "HEAVY_SATCHEL_CHARGE",  "Вибуховий пакет",                             ITEM_CAT_HEAVY_THROWABLE,   3000,  2500,  false, 1,     39, 0,    0,     0,     false },
    { true, 30,  "HEAVY_RPG7",            "РПГ-7",                                      ITEM_CAT_HEAVY_THROWABLE,   7000,  12000, false, 1,     35, 2200, 0,     0,     false },
    { true, 31,  "HEAVY_HS_ROCKET",       "ПЗРК з тепловим наведенням",                  ITEM_CAT_HEAVY_THROWABLE,   10500, 15000, false, 1,     36, 3000, 0,     0,     false },
    { true, 32,  "HEAVY_FLAMETHROWER",    "Вогнемет",                               ITEM_CAT_HEAVY_THROWABLE,   12000, 14000, false, 1,     37, 100,  0,     0,     false },
    { true, 33,  "HEAVY_MINIGUN",         "Мініган",                                    ITEM_CAT_HEAVY_THROWABLE,   38000, 25000, false, 1,     38, 12,   0,     0,     false },
    { true, 34,  "SPEC_SPRAYCAN",         "Перцевий балончик",                               ITEM_CAT_HEAVY_THROWABLE,   500,   500,   false, 1,     41, 1,    0,     0,     false },
    { true, 35,  "SPEC_FIRE_EXT",         "Вогнегасник",                          ITEM_CAT_HEAVY_THROWABLE,   6000,  5000,  false, 1,     42, 5,    0,     0,     false },
    { true, 36,  "SPEC_CAMERA",           "Фотоапарат",                                     ITEM_CAT_HEAVY_THROWABLE,   900,   1000,  false, 1,     43, 1,    0,     0,     false },
    { true, 37,  "SPEC_NV_GOGGLES",       "Окуляри нічного бачення",                       ITEM_CAT_HEAVY_THROWABLE,   800,   1000,  false, 1,     44, 0,    0,     0,     false },
    { true, 38,  "SPEC_THERMAL_GOGGLES",  "Тепловізор",                            ITEM_CAT_HEAVY_THROWABLE,   1000,  1200,  false, 1,     45, 0,    0,     0,     false },
    { true, 39,  "SPEC_PARACHUTE",        "Парашут",                                  ITEM_CAT_HEAVY_THROWABLE,   11000, 15000, false, 1,     46, 0,    0,     0,     false },

    // Г. Снаряжение, инструменты и электроника (ID 40..55)
    { true, 40,  "GEAR_BODY_ARMOR",       "Важкий бронежилет",                           ITEM_CAT_GEAR_ELECTRONICS,  6500,  8000,  false, 1,     0,  0,    0,     0,     false },
    { true, 41,  "GEAR_BACKPACK",         "Туристичний рюкзак",                            ITEM_CAT_GEAR_ELECTRONICS,  1500,  2000,  false, 1,     0,  0,    25000, 35000, false },
    { true, 42,  "GEAR_DUFFLE_BAG",       "Спортивна сумка",                                 ITEM_CAT_GEAR_ELECTRONICS,  1200,  2500,  false, 1,     0,  0,    35000, 45000, false },
    { true, 43,  "GEAR_BALACLAVA",        "Тактична балаклава",                         ITEM_CAT_GEAR_ELECTRONICS,  200,   300,   false, 1,     0,  0,    0,     0,     true  },
    { true, 44,  "GEAR_HANDCUFFS",        "Сталеві кайданки",                            ITEM_CAT_GEAR_ELECTRONICS,  500,   400,   true,  10,    0,  0,    0,     0,     false },
    { true, 45,  "TOOL_LOCKPICK_SET",     "Набір відмичок",                               ITEM_CAT_GEAR_ELECTRONICS,  300,   300,   true,  20,    0,  0,    0,     0,     true  },
    { true, 46,  "TOOL_WRENCH_KIT",       "Набір ключів механіка",                      ITEM_CAT_GEAR_ELECTRONICS,  4500,  3500,  false, 1,     0,  0,    10000, 8000,  false },
    { true, 47,  "TOOL_GUNSMITH_KIT",     "Набір зброяра",                               ITEM_CAT_GEAR_ELECTRONICS,  2500,  2000,  false, 1,     0,  0,    0,     0,     false },
    { true, 48,  "TOOL_FUEL_CANISTER",    "Каністра пального 20л",                          ITEM_CAT_GEAR_ELECTRONICS,  2500,  3500,  false, 1,     0,  0,    0,     0,     false },
    { true, 49,  "TOOL_BOLT_CUTTERS",     "Болторіз",                               ITEM_CAT_GEAR_ELECTRONICS,  3200,  2500,  false, 1,     0,  0,    0,     0,     false },
    { true, 50,  "ELEC_MOBILE_PHONE",     "Смартфон",                                 ITEM_CAT_GEAR_ELECTRONICS,  200,   200,   false, 1,     0,  0,    0,     0,     true  },
    { true, 51,  "ELEC_BURNER_PHONE",     "Одноразовий телефон",                               ITEM_CAT_GEAR_ELECTRONICS,  150,   100,   false, 1,     0,  0,    0,     0,     true  },
    { true, 52,  "ELEC_SIM_CARD",         "SIM-карта",                                   ITEM_CAT_GEAR_ELECTRONICS,  10,    10,    false, 1,     0,  0,    0,     0,     true  },
    { true, 53,  "ELEC_WALKIE_TALKIE",    "Рація",                              ITEM_CAT_GEAR_ELECTRONICS,  600,   700,   false, 1,     0,  0,    0,     0,     false },
    { true, 54,  "TOOL_MINING_PICKAXE",   "Шахтарська кирка",                             ITEM_CAT_GEAR_ELECTRONICS,  3800,  3000,  false, 1,     0,  0,    0,     0,     false },
    { true, 55,  "TOOL_FORENSICS_KIT",    "Набір криміналіста",                              ITEM_CAT_GEAR_ELECTRONICS,  2000,  2500,  false, 1,     0,  0,    0,     0,     false },

    // Д. Медицина, еда, напитки и нелегал (ID 56..67)
    { true, 56,  "MED_FIRST_AID_KIT",     "Аптечка",                              ITEM_CAT_MEDICAL_FOOD,      1500,  2000,  true,  10,    0,  0,    0,     0,     false },
    { true, 57,  "MED_SURGICAL_KIT",      "Хірургічний набір",                               ITEM_CAT_MEDICAL_FOOD,      2200,  2500,  false, 1,     0,  0,    0,     0,     false },
    { true, 58,  "MED_BANDAGE",           "Стерильний бинт",                            ITEM_CAT_MEDICAL_FOOD,      100,   100,   true,  50,    0,  0,    0,     0,     true  },
    { true, 59,  "MED_TOURNIQUET",        "Турнікет",                                 ITEM_CAT_MEDICAL_FOOD,      200,   200,   true,  20,    0,  0,    0,     0,     true  },
    { true, 60,  "MED_MORPHINE_SYRINGE",  "Шприц з морфіном",                           ITEM_CAT_MEDICAL_FOOD,      100,   100,   true,  20,    0,  0,    0,     0,     true  },
    { true, 61,  "FOOD_WATER_BOTTLE",     "Пляшка води 1л",                            ITEM_CAT_MEDICAL_FOOD,      1000,  1000,  true,  20,    0,  0,    0,     0,     false },
    { true, 62,  "FOOD_MRE_RATION",       "Армійський сухпайок MRE",                        ITEM_CAT_MEDICAL_FOOD,      800,   1000,  true,  20,    0,  0,    0,     0,     false },
    { true, 63,  "FOOD_FASTFOOD_BURGER",  "Гарячий бургер",                                 ITEM_CAT_MEDICAL_FOOD,      400,   500,   true,  20,    0,  0,    0,     0,     false },
    { true, 64,  "FOOD_LIQUOR_BOTTLE",    "Пляшка віскі",                             ITEM_CAT_MEDICAL_FOOD,      1200,  1000,  true,  20,    0,  0,    0,     0,     false },
    { true, 65,  "FOOD_CIGARETTE_PACK",   "Пачка цигарок",                             ITEM_CAT_MEDICAL_FOOD,      50,    50,    true,  50,    0,  0,    0,     0,     true  },
    { true, 66,  "ILLEGAL_HARD_DRUG",     "Доза метамфетаміну",                       ITEM_CAT_ILLEGAL,           50,    50,    true,  100,   0,  0,    0,     0,     false },
    { true, 67,  "ILLEGAL_WEED_PACK",     "Брикет марихуани",                            ITEM_CAT_ILLEGAL,           1000,  1000,  true,  50,    0,  0,    0,     0,     false },

    // Е. Документы, валюта и промышленные товарные партии (ID 68..75)
    { true, 68,  "DOC_PASSPORT_ID",       "Паспорт / ID-карта",                              ITEM_CAT_DOCUMENT_CURRENCY, 50,    50,    false, 1,     0,  0,    0,     0,     true  },
    { true, 69,  "DOC_WEAPON_LICENSE",    "Ліцензія на зброю",                             ITEM_CAT_DOCUMENT_CURRENCY, 20,    20,    false, 1,     0,  0,    0,     0,     true  },
    { true, 70,  "DOC_VEHICLE_TITLE",     "Техпаспорт на транспорт",                              ITEM_CAT_DOCUMENT_CURRENCY, 20,    20,    false, 1,     0,  0,    0,     0,     true  },
    { true, 71,  "DOC_BANK_CARD",         "Банківська картка",                            ITEM_CAT_DOCUMENT_CURRENCY, 10,    10,    false, 1,     0,  0,    0,     0,     true  },
    { true, 72,  "ITEM_PHYSICAL_KEYS",    "Зв'язка ключів",                                ITEM_CAT_DOCUMENT_CURRENCY, 100,   50,    false, 1,     0,  0,    0,     0,     true  },
    { true, 73,  "CURR_CASH_BUNDLE",      "Пачка готівки",                                ITEM_CAT_DOCUMENT_CURRENCY, 500,   400,   true,  10000, 0,  0,    0,     0,     false },
    { true, 74,  "RAW_COMMODITY_UNIT",    "Одиниця сировини",                         ITEM_CAT_RAW,               1000,  1000,  true,  5000,  0,  0,    0,     0,     false },
    { true, 75,  "INT_PROCESSED_METAL",   "Оброблений метал",                       ITEM_CAT_INTERMEDIATE,      1000,  800,   true,  5000,  0,  0,    0,     0,     false },

    // Ж. Базовое сырье нулевого уровня цепочки (ID 76..81)
    { true, 76,  "RAW_CRUDE_OIL",         "Сира нафта",                                  ITEM_CAT_RAW,               1000,  1000,  true,  10000, 0,  0,    0,     0,     false },
    { true, 77,  "RAW_IRON_ORE",          "Залізна руда",                                   ITEM_CAT_RAW,               1000,  1000,  true,  10000, 0,  0,    0,     0,     false },
    { true, 78,  "RAW_WOOD_LOG",          "Колода",                                    ITEM_CAT_RAW,               1000,  1000,  true,  10000, 0,  0,    0,     0,     false },
    { true, 79,  "RAW_TECH_WATER",        "Технічна вода",                                  ITEM_CAT_RAW,               1000,  1000,  true,  10000, 0,  0,    0,     0,     false },
    { true, 80,  "RAW_GRAIN_FLOUR",       "Зерно та борошно",                            ITEM_CAT_RAW,               1000,  1000,  true,  10000, 0,  0,    0,     0,     false },
    { true, 81,  "RAW_CHEM_PRECURSORS",   "Хімічні прекурсори",                        ITEM_CAT_RAW,               1000,  1000,  true,  5000,  0,  0,    0,     0,     false },

    // З. Промежуточные заводские компоненты первого уровня (ID 82..90)
    { true, 82,  "INT_STEEL_SHEET",       "Сталевий лист",                                ITEM_CAT_INTERMEDIATE,      1000,  800,   true,  5000,  0,  0,    0,     0,     false },
    { true, 83,  "INT_SPRINGS_PINS",      "Пружини та штифти",                           ITEM_CAT_INTERMEDIATE,      500,   300,   true,  5000,  0,  0,    0,     0,     false },
    { true, 84,  "INT_BEARINGS",          "Підшипники",                                   ITEM_CAT_INTERMEDIATE,      200,   100,   true,  5000,  0,  0,    0,     0,     false },
    { true, 85,  "INT_NAILS_FASTENERS",   "Цвяхи та кріплення",                        ITEM_CAT_INTERMEDIATE,      100,   50,    true,  5000,  0,  0,    0,     0,     false },
    { true, 86,  "INT_SYNTH_PLASTIC",     "Синтетичний пластик",                          ITEM_CAT_INTERMEDIATE,      1000,  1200,  true,  5000,  0,  0,    0,     0,     false },
    { true, 87,  "INT_GUNPOWDER",         "Бездимний порох",                        ITEM_CAT_INTERMEDIATE,      500,   500,   true,  5000,  0,  0,    0,     0,     false },
    { true, 88,  "INT_WOOD_PLANKS",       "Дошки",                                     ITEM_CAT_INTERMEDIATE,      1000,  1000,  true,  5000,  0,  0,    0,     0,     false },
    { true, 89,  "INT_TEXTILE_FABRIC",    "Тканина",                                     ITEM_CAT_INTERMEDIATE,      500,   800,   true,  5000,  0,  0,    0,     0,     false },
    { true, 90,  "INT_REFINED_FUEL",      "Очищене пальне",                               ITEM_CAT_INTERMEDIATE,      1000,  1000,  true,  10000, 0,  0,    0,     0,     false },

    // И. Комплект одежды / Внешний скин персонажа (ID 91)
    { true, 91,  "GEAR_CLOTHING_OUTFIT",  "Комплект одягу",                            ITEM_CAT_GEAR_ELECTRONICS,  3000,  3000,  false, 1,     0,  0,    0,     0,     true  },

    // К. Phase 14: Physical Caliber Ammunition & Heavy Ordnance Rounds (ID 92..101)
    { true, 92,  "AMMO_9X19_PARABELLUM",   "Набої 9x19мм Parabellum",                         ITEM_CAT_GEAR_ELECTRONICS,  8,     5,     true,  500,   0,  0,    0,     0,     true  },
    { true, 93,  "AMMO_50_AE",             "Набої .50 Action Express",                        ITEM_CAT_GEAR_ELECTRONICS,  20,    12,    true,  300,   0,  0,    0,     0,     true  },
    { true, 94,  "AMMO_12_GAUGE_BUCKSHOT", "Картеч 12-го калібру",                         ITEM_CAT_GEAR_ELECTRONICS,  45,    30,    true,  200,   0,  0,    0,     0,     false },
    { true, 95,  "AMMO_545X39_SOVIET",     "Набої 5.45x39мм",                          ITEM_CAT_GEAR_ELECTRONICS,  11,    8,     true,  600,   0,  0,    0,     0,     false },
    { true, 96,  "AMMO_762X39_SOVIET",     "Набої 7.62x39мм",                          ITEM_CAT_GEAR_ELECTRONICS,  16,    11,    true,  600,   0,  0,    0,     0,     false },
    { true, 97,  "AMMO_556X45_NATO",       "Набої 5.56x45мм NATO",                            ITEM_CAT_GEAR_ELECTRONICS,  12,    9,     true,  600,   0,  0,    0,     0,     false },
    { true, 98,  "AMMO_762X51_NATO",       "Набої 7.62x51мм NATO",                            ITEM_CAT_GEAR_ELECTRONICS,  24,    16,    true,  400,   0,  0,    0,     0,     false },
    { true, 99,  "AMMO_PG7V_ROCKET",       "Постріл ПГ-7В",                              ITEM_CAT_HEAVY_THROWABLE,   2200,  3500,  true,  10,    0,  0,    0,     0,     false },
    { true, 100, "AMMO_FIM92_MISSILE",     "Ракета FIM-92",                            ITEM_CAT_HEAVY_THROWABLE,   3000,  4500,  true,  10,    0,  0,    0,     0,     false },
    { true, 101, "AMMO_NAPALM_FUEL_CAN",   "Бак з напалмом",                           ITEM_CAT_HEAVY_THROWABLE,   100,   100,   true,  500,   0,  0,    0,     0,     false },

    // Л. Phase 14: AK-74, Weapon Maintenance & Tactical Modifications (ID 102..109)
    { true, 102, "WEAPON_AK74",            "Автомат АК-74",                       ITEM_CAT_FIREARM,           3600,  4200,  false, 1,     30, 11,   0,     0,     false },
    { true, 103, "TOOL_WEAPON_OIL",        "Збройове мастило",                                ITEM_CAT_GEAR_ELECTRONICS,  250,   250,   true,  20,    0,  0,    0,     0,     true  },
    { true, 104, "MOD_SUPPRESSOR",         "Глушник (9мм / 5.45 / 5.56 / 7.62)",     ITEM_CAT_GEAR_ELECTRONICS,  450,   350,   false, 1,     0,  0,    0,     0,     true  },
    { true, 105, "MOD_OPTICAL_SCOPE_4X",   "Оптичний приціл 4x ACOG / ПСО-1",             ITEM_CAT_GEAR_ELECTRONICS,  600,   500,   false, 1,     0,  0,    0,     0,     true  },
    { true, 106, "MOD_TACTICAL_STOCK",     "Тактичний приклад",                            ITEM_CAT_GEAR_ELECTRONICS,  550,   600,   false, 1,     0,  0,    0,     0,     false },
    { true, 107, "MOD_VERTICAL_FOREGRIP",  "Вертикальна рукоятка",                         ITEM_CAT_GEAR_ELECTRONICS,  250,   200,   false, 1,     0,  0,    0,     0,     true  },
    { true, 108, "MOD_EXTENDED_MAG_45",    "Збільшений магазин на 45 набоїв",                  ITEM_CAT_GEAR_ELECTRONICS,  400,   350,   false, 1,     0,  0,    0,     0,     true  },
    { true, 109, "MOD_TACTICAL_SLING",     "Тактичний ремінь",                            ITEM_CAT_GEAR_ELECTRONICS,  300,   250,   false, 1,     0,  0,    0,     0,     true  },

    // М. Phase 14: Multi-Class Body Armor, Ballistic Helmet & Ceramic Plate (ID 110..114)
    { true, 110, "GEAR_ARMOR_CLASS_II",    "Прихований кевларовий жилет (II клас)",          ITEM_CAT_GEAR_ELECTRONICS,  2200,  2500,  false, 1,     0,  0,    0,     0,     true  },
    { true, 111, "GEAR_ARMOR_CLASS_IIIA",  "Тактичний плитник (IIIA клас)",       ITEM_CAT_GEAR_ELECTRONICS,  5500,  6500,  false, 1,     0,  0,    0,     0,     false },
    { true, 112, "GEAR_ARMOR_CLASS_IV",    "Важкий керамічний бронежилет (IV клас)",            ITEM_CAT_GEAR_ELECTRONICS,  11500, 12000, false, 1,     0,  0,    0,     0,     false },
    { true, 113, "GEAR_BALLISTIC_HELMET",  "Балістичний шолом",                          ITEM_CAT_GEAR_ELECTRONICS,  2000,  3000,  false, 1,     0,  0,    0,     0,     false },
    { true, 114, "INT_CERAMIC_PLATE",      "Керамічна бронеплита",                       ITEM_CAT_INTERMEDIATE,      1500,  1000,  true,  500,   0,  0,    0,     0,     false }
};

// =============================================================================
//  2. ВНУТРЕННИЕ ФУНКЦИИ ЗАГРУЗКИ И ПАРСИНГА КАТЕГОРИЙ (static stock)
// =============================================================================

static stock E_ITEM_CATEGORY:Internal_ParseItemCategory(const catStr[])
{
    if (!strcmp(catStr, "RAW", true))               return ITEM_CAT_RAW;
    if (!strcmp(catStr, "INTERMEDIATE", true))      return ITEM_CAT_INTERMEDIATE;
    if (!strcmp(catStr, "MELEE", true))             return ITEM_CAT_MELEE;
    if (!strcmp(catStr, "FIREARM", true))           return ITEM_CAT_FIREARM;
    if (!strcmp(catStr, "HEAVY_THROWABLE", true))   return ITEM_CAT_HEAVY_THROWABLE;
    if (!strcmp(catStr, "GEAR_ELECTRONICS", true))  return ITEM_CAT_GEAR_ELECTRONICS;
    if (!strcmp(catStr, "MEDICAL_FOOD", true))      return ITEM_CAT_MEDICAL_FOOD;
    if (!strcmp(catStr, "ILLEGAL", true))           return ITEM_CAT_ILLEGAL;
    if (!strcmp(catStr, "DOCUMENT_CURRENCY", true)) return ITEM_CAT_DOCUMENT_CURRENCY;
    return ITEM_CAT_NONE;
}

static stock Internal_SeedBuiltinItemDefinitions()
{
    for (new i = 0; i < MAX_ITEM_DEFS; i++)
    {
        sItemDefs[i][E_ITEM_VALID] = false;
    }

    sLoadedItemDefsCount = 0;
    for (new idx = 0; idx < TOTAL_SEED_ITEM_DEFS; idx++)
    {
        new const defId = sBuiltinItemDefs[idx][E_ITEM_ID];
        if (defId <= 0 || defId >= MAX_ITEM_DEFS)
        {
            continue;
        }
        sItemDefs[defId] = sBuiltinItemDefs[idx];
        sLoadedItemDefsCount++;
    }
}

static stock Internal_LoadItemDefinitionsFromDbSync()
{
    sLoadedItemDefsCount = 0;
    for (new i = 0; i < MAX_ITEM_DEFS; i++)
    {
        sItemDefs[i][E_ITEM_VALID] = false;
    }

    if (!Engine_CallSyncInit("GET", "/items/definitions", "{}"))
    {
        printf("%s [Entities/Items] [ERROR] Failed to fetch /api/v1/items/definitions from sarpEngine!",
            SERVER_LOG_PREFIX);
        return 0;
    }

    new const rows = Bridge_RespArraySize("items");
    if (rows > 0)
    {
        new catStr[32];
        new weaponCode[48];

        for (new r = 0; r < rows; r++)
        {
            new const defId = Bridge_RespArrayGetInt("items", r, "id", 0);
            if (defId <= 0 || defId >= MAX_ITEM_DEFS)
            {
                continue;
            }

            new const bool:wasValid = sItemDefs[defId][E_ITEM_VALID];
            sItemDefs[defId][E_ITEM_VALID] = true;
            sItemDefs[defId][E_ITEM_ID] = defId;

            Bridge_RespArrayGetString("items", r, "code_name", sItemDefs[defId][E_ITEM_CODE_NAME], ITEM_CODE_NAME_LEN);
            Bridge_RespArrayGetString("items", r, "display_name", sItemDefs[defId][E_ITEM_DISPLAY_NAME], ITEM_DISPLAY_NAME_LEN);
            Bridge_RespArrayGetString("items", r, "category", catStr, sizeof(catStr));
            Bridge_RespArrayGetString("items", r, "weapon_code", weaponCode, sizeof(weaponCode));

            sItemDefs[defId][E_ITEM_CAT] = Internal_ParseItemCategory(catStr);
            sItemDefs[defId][E_ITEM_BASE_WEIGHT_G] = Bridge_RespArrayGetInt("items", r, "base_weight_g", 0);
            sItemDefs[defId][E_ITEM_BASE_VOLUME_ML] = Bridge_RespArrayGetInt("items", r, "base_volume_ml", 0);
            sItemDefs[defId][E_ITEM_STACKABLE] = (Bridge_RespArrayGetInt("items", r, "is_stackable", 0) != 0);
            sItemDefs[defId][E_ITEM_MAX_STACK] = Bridge_RespArrayGetInt("items", r, "max_stack", 1);
            sItemDefs[defId][E_ITEM_AMMO_WEIGHT_G] = Bridge_RespArrayGetInt("items", r, "ammo_unit_weight_g", 0);
            sItemDefs[defId][E_ITEM_INNER_MAX_WEIGHT_G] = Bridge_RespArrayGetInt("items", r, "inner_max_weight_g", 0);
            sItemDefs[defId][E_ITEM_INNER_MAX_VOLUME_ML] = Bridge_RespArrayGetInt("items", r, "inner_max_volume_ml", 0);
            sItemDefs[defId][E_ITEM_CAN_LAYER2] = (Bridge_RespArrayGetInt("items", r, "can_layer2", 0) != 0);

            if (weaponCode[0] != '\0' && strcmp(weaponCode, "NONE", true) != 0)
            {
                new const resolvedWep = Bridge_ResolveWeaponId(weaponCode);
                if (resolvedWep > 0)
                {
                    sItemDefs[defId][E_ITEM_GTA_WEAPON_ID] = resolvedWep;
                }
            }
            else
            {
                sItemDefs[defId][E_ITEM_GTA_WEAPON_ID] = 0;
            }

            if (!wasValid)
            {
                sLoadedItemDefsCount++;
            }
        }
    }

    if (sItemDefs[48][E_ITEM_VALID] &&
        (sItemDefs[48][E_ITEM_BASE_WEIGHT_G] > 2500 || sItemDefs[48][E_ITEM_BASE_VOLUME_ML] > 3500))
    {
        sItemDefs[48][E_ITEM_BASE_WEIGHT_G] = 2500;
        sItemDefs[48][E_ITEM_BASE_VOLUME_ML] = 3500;
    }
    return sLoadedItemDefsCount;
}

// =============================================================================
//  3. ПУБЛИЧНЫЙ API РЕЕСТРА ПРЕДМЕТОВ (Item_*)
// =============================================================================

stock bool:Item_IsValid(def_id)
{
    if (def_id <= 0 || def_id >= MAX_ITEM_DEFS)
    {
        return false;
    }
    return sItemDefs[def_id][E_ITEM_VALID];
}

stock Item_GetName(def_id, output[], len = sizeof(output))
{
    if (!Item_IsValid(def_id))
    {
        format(output, len, "Невідомий предмет");
        return 0;
    }
    format(output, len, "%s", sItemDefs[def_id][E_ITEM_DISPLAY_NAME]);
    return 1;
}

stock Item_GetCodeName(def_id, output[], len = sizeof(output))
{
    if (!Item_IsValid(def_id))
    {
        format(output, len, "UNKNOWN_ITEM");
        return 0;
    }
    format(output, len, "%s", sItemDefs[def_id][E_ITEM_CODE_NAME]);
    return 1;
}

stock E_ITEM_CATEGORY:Item_GetCategory(def_id)
{
    if (!Item_IsValid(def_id))
    {
        return ITEM_CAT_NONE;
    }
    return sItemDefs[def_id][E_ITEM_CAT];
}

stock Item_GetBaseWeight(def_id)
{
    if (!Item_IsValid(def_id))
    {
        return 0;
    }
    return sItemDefs[def_id][E_ITEM_BASE_WEIGHT_G];
}

stock Item_GetBaseVolume(def_id)
{
    if (!Item_IsValid(def_id))
    {
        return 0;
    }
    return sItemDefs[def_id][E_ITEM_BASE_VOLUME_ML];
}

stock bool:Item_IsStackable(def_id)
{
    if (!Item_IsValid(def_id))
    {
        return false;
    }
    return sItemDefs[def_id][E_ITEM_STACKABLE];
}

stock Item_GetMaxStack(def_id)
{
    if (!Item_IsValid(def_id))
    {
        return 1;
    }
    if (def_id == ITEM_ID_CASH_BUNDLE)
    {
        return 100000000;
    }
    return sItemDefs[def_id][E_ITEM_MAX_STACK];
}

stock Item_GetAmmoUnitWeight(def_id)
{
    if (!Item_IsValid(def_id))
    {
        return 0;
    }
    return sItemDefs[def_id][E_ITEM_AMMO_WEIGHT_G];
}

stock bool:Item_IsContainer(def_id)
{
    if (!Item_IsValid(def_id))
    {
        return false;
    }
    return (sItemDefs[def_id][E_ITEM_INNER_MAX_WEIGHT_G] > 0 &&
            sItemDefs[def_id][E_ITEM_INNER_MAX_VOLUME_ML] > 0);
}

stock Item_GetInnerMaxWeight(def_id)
{
    if (!Item_IsValid(def_id))
    {
        return 0;
    }
    return sItemDefs[def_id][E_ITEM_INNER_MAX_WEIGHT_G];
}

stock Item_GetInnerMaxVolume(def_id)
{
    if (!Item_IsValid(def_id))
    {
        return 0;
    }
    return sItemDefs[def_id][E_ITEM_INNER_MAX_VOLUME_ML];
}

stock bool:Item_CanStoreInLayer2(def_id)
{
    if (!Item_IsValid(def_id))
    {
        return false;
    }
    return sItemDefs[def_id][E_ITEM_CAN_LAYER2];
}

stock Item_GetGtaWeaponId(def_id)
{
    if (!Item_IsValid(def_id))
    {
        return 0;
    }
    return sItemDefs[def_id][E_ITEM_GTA_WEAPON_ID];
}

// Phase 14: возвращает item_def_id физического калибра для указанного оружия (0, если не использует патроны)
stock Item_GetCaliberDefIdForWeapon(def_id)
{
    switch (def_id)
    {
        case 13, 14, 19, 20, 21: return ITEM_ID_AMMO_9X19;          // 9x19mm Parabellum (8g)
        case 15:                 return ITEM_ID_AMMO_50AE;          // .50 Action Express (20g)
        case 16, 17, 18:         return ITEM_ID_AMMO_12GAUGE;       // 12 Gauge Buckshot (45g)
        case ITEM_ID_WEAPON_AK74:return ITEM_ID_AMMO_545X39;        // 5.45x39mm Soviet (11g)
        case 22:                 return ITEM_ID_AMMO_762X39;        // 7.62x39mm Soviet (16g)
        case 23, 33:             return ITEM_ID_AMMO_556X45;        // 5.56x45mm NATO (12g)
        case 24, 25:             return ITEM_ID_AMMO_762X51;        // 7.62x51mm NATO (24g)
        case 30:                 return ITEM_ID_AMMO_PG7V_ROCKET;   // PG-7V Rocket (2200g)
        case 31:                 return ITEM_ID_AMMO_FIM92_MISSILE; // FIM-92 Missile (3000g)
        case 32:                 return ITEM_ID_AMMO_NAPALM_FUEL;   // Napalm Fuel Can (100g)
    }
    return 0;
}

stock bool:Item_IsCaliberAmmo(def_id)
{
    return (def_id >= ITEM_ID_AMMO_9X19 && def_id <= ITEM_ID_AMMO_NAPALM_FUEL);
}

stock bool:Item_IsWeaponAttachment(def_id)
{
    return (def_id >= ITEM_ID_MOD_SUPPRESSOR && def_id <= ITEM_ID_MOD_TACTICAL_SLING);
}

stock bool:Item_IsBodyArmorOrHelmet(def_id)
{
    return (def_id == ITEM_ID_BODY_ARMOR ||
            (def_id >= ITEM_ID_ARMOR_CLASS_II && def_id <= ITEM_ID_BALLISTIC_HELMET));
}

// Расчет массы одного экземпляра с учетом боезапаса и тактического ремня (в граммах, строго INT):
// W_instance = N_amount * W_base + N_ammo * W_round
// При установленном Tactical Sling (WEAPON_MOD_TACTICAL_SLING в meta_int1 огнестрела) масса ствола снижается на 25%.
stock Item_CalculateInstanceWeight(def_id, amount, ammo_count = 0, meta_int1 = 0)
{
    if (!Item_IsValid(def_id) || amount <= 0)
    {
        return 0;
    }
    if (def_id == ITEM_ID_CASH_BUNDLE)
    {
        new const bundles = (amount + 999) / 1000;
        return (bundles * sItemDefs[def_id][E_ITEM_BASE_WEIGHT_G]);
    }
    new const safeAmmo = (ammo_count > 0) ? ammo_count : 0;
    new baseWeight = sItemDefs[def_id][E_ITEM_BASE_WEIGHT_G] * amount;
    if (sItemDefs[def_id][E_ITEM_CAT] == ITEM_CAT_FIREARM &&
        (meta_int1 & _:WEAPON_MOD_TACTICAL_SLING) != 0)
    {
        baseWeight = (baseWeight * 75) / 100;
    }
    new const ammoWeight = sItemDefs[def_id][E_ITEM_AMMO_WEIGHT_G] * safeAmmo;
    return (baseWeight + ammoWeight);
}

// Расчет объема одного экземпляра предмета (в миллилитрах, строго INT)
stock Item_CalculateInstanceVolume(def_id, amount)
{
    if (!Item_IsValid(def_id) || amount <= 0)
    {
        return 0;
    }
    if (def_id == ITEM_ID_CASH_BUNDLE)
    {
        new const bundles = (amount + 999) / 1000;
        return (bundles * sItemDefs[def_id][E_ITEM_BASE_VOLUME_ML]);
    }
    return (sItemDefs[def_id][E_ITEM_BASE_VOLUME_ML] * amount);
}

// Выбор 3D-модели объекта GTA SA для отображения выброшенного предмета на земле (WORLD_DROP)
stock Item_GetWorldObjectModel(def_id)
{
    if (!Item_IsValid(def_id))
    {
        return 1271;
    }
    switch (sItemDefs[def_id][E_ITEM_CAT])
    {
        case ITEM_CAT_FIREARM, ITEM_CAT_HEAVY_THROWABLE:
        {
            return 2061; // Оружейный кейс / боевой ящик
        }
        case ITEM_CAT_MEDICAL_FOOD:
        {
            return 11738; // Медицинская сумка / паек
        }
        case ITEM_CAT_DOCUMENT_CURRENCY:
        {
            return (def_id == ITEM_ID_CASH_BUNDLE) ? 1212 : 1271;
        }
        case ITEM_CAT_GEAR_ELECTRONICS:
        {
            if (def_id == ITEM_ID_BACKPACK || def_id == ITEM_ID_DUFFLE_BAG)
            {
                return 1550; // Спортивная сумка / вещмешок
            }
            if (Item_IsCaliberAmmo(def_id))
            {
                return 2061; // Патронный цинк / ящик боеприпасов
            }
            return 1271;
        }
    }
    return 1271; // Деревянный ящик / коробка для сырья и деталей
}

stock Item_GetLoadedCount()
{
    return sLoadedItemDefsCount;
}

// =============================================================================
//  4. СИСТЕМНЫЕ ХУКИ И САМОПРОВЕРКА ФИЗИКИ ВЕСА (hook OnGameModeInit)
// =============================================================================

hook OnGameModeInit()
{
    new const startTick = GetTickCount();
    new const count = Internal_LoadItemDefinitionsFromDbSync();
    new const elapsedMs = GetTickCount() - startTick;

    // Контрольный тест из DoD 2.1 & Phase 14: "200 M4" (ID 23, 1 ствол 3400 г + 200 патронов 5.56x45mm по 12 г = 5800 г)
    new const m4TestWeightG = Item_CalculateInstanceWeight(23, 1, 200);
    new const ak74SlingWeightG = Item_CalculateInstanceWeight(ITEM_ID_WEAPON_AK74, 1, 0, _:WEAPON_MOD_TACTICAL_SLING);
    new m4Name[ITEM_DISPLAY_NAME_LEN];
    Item_GetName(23, m4Name);

    printf("%s [Entities/Items] Loaded %d item definitions into RAM in %d ms.",
        SERVER_LOG_PREFIX, count, elapsedMs);
    printf("%s [Entities/Items] Weight physics control: '200 %s' = %d g (ref: 5800 g), AK-74 w/ Sling = %d g (ref: 2700 g) [%s].",
        SERVER_LOG_PREFIX,
        m4Name,
        m4TestWeightG,
        ak74SlingWeightG,
        (m4TestWeightG == 5800 && ak74SlingWeightG == 2700) ? ("SUCCESS") : ("ERROR"));
    return 1;
}
