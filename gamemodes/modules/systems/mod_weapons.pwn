/*
 * =============================================================================
 *  SAN ANDREAS RP — Декаплированная калибровая система боеприпасов,
 *                   тактические модификации оружия и обслуживание стволов
 *  Файл:      gamemodes/modules/systems/mod_weapons.pwn
 *  Пункт:     ROADMAP [5.1, 14.2] — Физика оружия, калибровые патроны и обвесы
 *  Кодировка: Windows-1251 (CP1251) без BOM
 * =============================================================================
 */

#if defined _mod_weapons_included
    #endinput
#endif
#define _mod_weapons_included

#include <YSI_Coding\y_hooks>

// =============================================================================
//  1. КОНСТАНТЫ ОРУЖЕЙНОЙ СИСТЕМЫ И МОДИФИКАЦИЙ (PHASE 14)
// =============================================================================

#define WEAPON_MAX_AMMO_COUNT                   (9999)
#define WEAPON_JAM_BLOCK_MS                     (1500)
#define WEAPON_COMMAND_COOLDOWN_MS              (400)
#define WEAPON_DURABILITY_WEAR_PER_SHOT         (0.05)
#define WEAPON_JAM_DURABILITY_THRESHOLD         (30.0)
#define WEAPON_JAM_CHANCE_PER_POINT             (80)
#define WEAPON_SKILL_GROW_CHANCE_PERCENT        (12)
#define WEAPON_HUD_REFRESH_AMMO_STEP            (10)
#define WEAPON_PERSIST_AMMO_STEP                (5)
#define WEAPON_SLOT_CACHE_SIZE                  (47)

// Требования к навыку GUNSMITHING для операций со стволом (Phase 14)
#define WEAPON_GUNSMITH_FILE_SERIAL_SKILL       (400)
#define WEAPON_GUNSMITH_DISASSEMBLE_SKILL       (500)
#define WEAPON_GUNSMITH_KIT_WEAR_CLEAN          (10.0)
#define WEAPON_GUNSMITH_KIT_WEAR_SERIAL         (20.0)

// =============================================================================
//  2. ИНКАПСУЛИРОВАННОЕ СОСТОЯНИЕ ОРУЖЕЙНЫХ СЛОТОВ (static stock)
// =============================================================================

// Кэш соответствия GTA-слота оружия (ID 0..46) экземпляру предмета в Слое 1
static stock sWeaponItemSlot[MAX_PLAYERS][WEAPON_SLOT_CACHE_SIZE];

// Выбранный (экипированный) пользователем ствол в Слое 1 (INVALID_STORAGE_ITEM_SLOT = все стволы)
static stock sPlayerEquippedFirearmSlot[MAX_PLAYERS];

// Активный режим оптического прицела (/scope или прицеливание с установленным 4x Optical Scope)
static stock bool:sPlayerScopeZoomActive[MAX_PLAYERS];
static stock sPlayerScopeBaseWeapon[MAX_PLAYERS];

// Серверная блокировка стрельбы после заклинивания затвора
static stock sWeaponJamUntil[MAX_PLAYERS];
static stock sLastJamNoticeTick[MAX_PLAYERS];

// Антифлуд команд оружейного модуля
static stock sLastWeaponCommandTick[MAX_PLAYERS];

// Кластерна система вибухівки (Phase 17.3)
#if !defined ITEM_ID_SATCHEL_CHARGE
    #define ITEM_ID_SATCHEL_CHARGE              (29)
#endif
#define MAX_PLANTED_EXPLOSIVES                  (64)
#define MAX_EXPLOSION_FX_OBJECTS                (32)
#define EXPLOSIVE_CLUSTER_RADIUS_M              (15.0)
#define EXPLOSIVE_MAX_CLUSTER_COUNT             (25)
#define EXPLOSIVE_TRIGGER_COOLDOWN_MS           (300)
#define EXPLOSIVE_MAX_VISUAL_CALLS              (24)

enum E_PLANTED_EXPLOSIVE
{
    bool:E_PE_ACTIVE,
    E_PE_OWNER_CHAR_ID,
    E_PE_OWNER_PLAYERID,
    Float:E_PE_X,
    Float:E_PE_Y,
    Float:E_PE_Z,
    E_PE_VW,
    E_PE_INTERIOR,
    E_PE_MASS_G,
    E_PE_OBJECT_ID,
    Text3D:E_PE_LABEL,
    E_PE_PLANTED_TICK
};

static stock sPlantedExplosives[MAX_PLANTED_EXPLOSIVES][E_PLANTED_EXPLOSIVE];
static stock sExplosiveFxObjects[MAX_EXPLOSION_FX_OBJECTS];
static stock sLastExplosiveTriggerTick[MAX_PLAYERS];

forward OnExplosiveFxCleanup(fx_slot);

// =============================================================================
//  3. ВНУТРЕННИЕ ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ (static stock)
// =============================================================================

stock bool:Weapons_IsTrackedFirearm(weaponid)
{
    return ((weaponid >= 22 && weaponid <= 38) && weaponid != 34) || (weaponid == 34);
}

static stock E_SKILL_TYPE:Internal_GetSkillForWeapon(WEAPON:weaponid)
{
    switch (_:weaponid)
    {
        case 22: return SKILL_PISTOL;
        case 23: return SKILL_PISTOL_SILENCED;
        case 24: return SKILL_DESERT_EAGLE;
        case 25: return SKILL_SHOTGUN;
        case 26: return SKILL_SAWNOFF_SHOTGUN;
        case 27: return SKILL_SPAS12_SHOTGUN;
        case 28: return SKILL_MICRO_UZI;
        case 29: return SKILL_MP5;
        case 30: return SKILL_AK47;
        case 31: return SKILL_M4;
        case 32: return SKILL_TEC9;
        case 33: return SKILL_COUNTRY_RIFLE;
        case 34: return SKILL_SNIPER_RIFLE;
        case 35, 36, 37, 38: return SKILL_HEAVY_ORDNANCE;
        case 16, 17, 18, 39: return SKILL_THROWABLES;
        case 4, 8: return SKILL_MELEE_BLADED;
        case 6, 9: return SKILL_HEAVY_TOOLS;
    }
    return SKILL_MELEE_BLUNT;
}

// Phase 14: Конвертация устаревшего внутреннего ammo_count ствола в физическую пачку калибра в Слое 1
stock Weapons_MigrateLegacyAmmoInStorage(storage_slot)
{
    if (!Storage_IsValidSlot(storage_slot))
    {
        return 0;
    }

    new migratedTotal = 0;
    new itemSlot = Storage_GetFirstItemSlot(storage_slot);
    while (itemSlot != INVALID_STORAGE_ITEM_SLOT)
    {
        new const defId = Storage_GetItemDefId(itemSlot);
        new const legacyAmmo = Storage_GetItemAmmo(itemSlot);
        if (legacyAmmo > 0)
        {
            new const caliberDefId = Item_GetCaliberDefIdForWeapon(defId);
            if (caliberDefId > 0)
            {
                // Сначала обнуляем внутренний счетчик патронов на стволе, освобождая вес под пачку патронов
                Storage_UpdateWeaponState(itemSlot, 0, Storage_GetItemDurability(itemSlot), true);
                new dummyOut = INVALID_STORAGE_ITEM_SLOT;
                Storage_AddItem(storage_slot, caliberDefId, legacyAmmo, 0, 100.0, 0, 0, "", dummyOut);
                migratedTotal += legacyAmmo;
            }
        }
        itemSlot = Storage_GetNextItemSlot(itemSlot);
    }
    return migratedTotal;
}

// Phase 14: Подсчет общего количества патронов указанного калибра в Слое 1
stock Weapons_CountCaliberAmmo(playerid, caliber_def_id)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || caliber_def_id <= 0)
    {
        return 0;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        return 0;
    }

    new totalRounds = 0;
    new itemSlot = Storage_GetFirstItemSlot(layer1Slot);
    while (itemSlot != INVALID_STORAGE_ITEM_SLOT)
    {
        if (Storage_GetItemDefId(itemSlot) == caliber_def_id)
        {
            new const amt = Storage_GetItemAmount(itemSlot);
            if (amt > 0)
            {
                totalRounds += amt;
            }
        }
        itemSlot = Storage_GetNextItemSlot(itemSlot);
    }
    return totalRounds;
}

// Phase 14: Списание патронов физического калибра из Слоя 1 при выстреле
stock bool:Weapons_ConsumeCaliberAmmo(playerid, caliber_def_id, count = 1, &remaining_out = 0)
{
    remaining_out = 0;
    if (playerid < 0 || playerid >= MAX_PLAYERS || caliber_def_id <= 0 || count <= 0)
    {
        return false;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        return false;
    }

    new toRemove = count;
    new itemSlot = Storage_GetFirstItemSlot(layer1Slot);
    while (itemSlot != INVALID_STORAGE_ITEM_SLOT && toRemove > 0)
    {
        new const nextSlot = Storage_GetNextItemSlot(itemSlot);
        if (Storage_GetItemDefId(itemSlot) == caliber_def_id)
        {
            new const amt = Storage_GetItemAmount(itemSlot);
            if (amt > 0)
            {
                new const take = (amt > toRemove) ? toRemove : amt;
                if (Storage_RemoveItem(layer1Slot, itemSlot, take))
                {
                    toRemove -= take;
                }
            }
        }
        itemSlot = nextSlot;
    }

    remaining_out = Weapons_CountCaliberAmmo(playerid, caliber_def_id);
    return (toRemove == 0);
}

// Phase 14: Сопоставление item_def_id обвеса и битового флага E_WEAPON_MOD_FLAGS
stock E_WEAPON_MOD_FLAGS:Weapons_GetModFlagForDefId(mod_def_id)
{
    switch (mod_def_id)
    {
        case ITEM_ID_MOD_SUPPRESSOR:     return WEAPON_MOD_SUPPRESSOR;
        case ITEM_ID_MOD_OPTICAL_SCOPE:  return WEAPON_MOD_OPTICAL_SCOPE;
        case ITEM_ID_MOD_TACTICAL_STOCK: return WEAPON_MOD_TACTICAL_STOCK;
        case ITEM_ID_MOD_FOREGRIP:       return WEAPON_MOD_FOREGRIP;
        case ITEM_ID_MOD_EXTENDED_MAG:   return WEAPON_MOD_EXTENDED_MAG;
        case ITEM_ID_MOD_TACTICAL_SLING: return WEAPON_MOD_TACTICAL_SLING;
    }
    return WEAPON_MOD_NONE;
}

stock Weapons_GetDefIdForModFlag(E_WEAPON_MOD_FLAGS:flag)
{
    switch (flag)
    {
        case WEAPON_MOD_SUPPRESSOR:     return ITEM_ID_MOD_SUPPRESSOR;
        case WEAPON_MOD_OPTICAL_SCOPE:  return ITEM_ID_MOD_OPTICAL_SCOPE;
        case WEAPON_MOD_TACTICAL_STOCK: return ITEM_ID_MOD_TACTICAL_STOCK;
        case WEAPON_MOD_FOREGRIP:       return ITEM_ID_MOD_FOREGRIP;
        case WEAPON_MOD_EXTENDED_MAG:   return ITEM_ID_MOD_EXTENDED_MAG;
        case WEAPON_MOD_TACTICAL_SLING: return ITEM_ID_MOD_TACTICAL_SLING;
        default:                        return 0;
    }
    return 0;
}

// Phase 14: Проверка совместимости тактического обвеса с конкретным огнестрельным оружием
stock bool:Weapons_IsModCompatible(weapon_def_id, mod_def_id)
{
    if (Item_GetCategory(weapon_def_id) != ITEM_CAT_FIREARM)
    {
        return false;
    }

    new const E_WEAPON_MOD_FLAGS:flag = Weapons_GetModFlagForDefId(mod_def_id);
    if (flag == WEAPON_MOD_NONE)
    {
        return false;
    }

    switch (flag)
    {
        case WEAPON_MOD_SUPPRESSOR:
        {
            // Глушители (9mm / 5.45 / 5.56 / 7.62): пистолеты 9мм, ПП, автоматы и винтовки (кроме дробовиков и .50 AE)
            switch (weapon_def_id)
            {
                case 13, 19, 20, 21, 22, 23, 24, 25, ITEM_ID_WEAPON_AK74: return true;
            }
            return false;
        }
        case WEAPON_MOD_OPTICAL_SCOPE:
        {
            // Оптический прицел 4x ACOG / PSO-1: MP5, AK-47, AK-74, M4, Hunting Rifle, Sniper Rifle
            switch (weapon_def_id)
            {
                case 21, 22, 23, 24, 25, ITEM_ID_WEAPON_AK74: return true;
            }
            return false;
        }
        case WEAPON_MOD_TACTICAL_STOCK:
        {
            // Тактический приклад: дробовики, ПП, автоматы, винтовки
            switch (weapon_def_id)
            {
                case 16, 18, 19, 20, 21, 22, 23, 24, 25, ITEM_ID_WEAPON_AK74: return true;
            }
            return false;
        }
        case WEAPON_MOD_FOREGRIP:
        {
            // Вертикальная рукоятка: ПП, дробовики, автоматы
            switch (weapon_def_id)
            {
                case 16, 18, 21, 22, 23, ITEM_ID_WEAPON_AK74: return true;
            }
            return false;
        }
        case WEAPON_MOD_EXTENDED_MAG:
        {
            // Увеличенный магазин на 45 патронов: пистолеты 9мм, ПП, AK-47, AK-74, M4
            switch (weapon_def_id)
            {
                case 13, 14, 19, 20, 21, 22, 23, ITEM_ID_WEAPON_AK74: return true;
            }
            return false;
        }
        case WEAPON_MOD_TACTICAL_SLING:
        {
            // Тактический оружейный ремень: любое длинноствольное оружие и ПП
            switch (weapon_def_id)
            {
                case 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, ITEM_ID_WEAPON_AK74: return true;
            }
            return false;
        }
        default:
        {
            return false;
        }
    }
    return false;
}

stock bool:Weapons_ItemHasMod(item_slot, E_WEAPON_MOD_FLAGS:flag)
{
    if (!Storage_IsValidItemSlot(item_slot))
    {
        return false;
    }
    return ((Storage_GetItemMetaInt1(item_slot) & _:flag) != 0);
}

// Форматирование краткой строки установленных модификаций ствола (например: "[Supp|4xScope|Sling]")
stock Weapons_FormatModFlagsShort(meta_int1, output[], len = sizeof(output))
{
    output[0] = EOS;
    if (meta_int1 == 0)
    {
        format(output, len, "База");
        return 0;
    }

    new count = 0;
    if (meta_int1 & _:WEAPON_MOD_SUPPRESSOR)     { strcat(output, count ? "|Глуш"  : "Глуш",  len); count++; }
    if (meta_int1 & _:WEAPON_MOD_OPTICAL_SCOPE)  { strcat(output, count ? "|4xОпт" : "4xОпт", len); count++; }
    if (meta_int1 & _:WEAPON_MOD_TACTICAL_STOCK) { strcat(output, count ? "|Прикл" : "Прикл", len); count++; }
    if (meta_int1 & _:WEAPON_MOD_FOREGRIP)       { strcat(output, count ? "|Рук"   : "Рук",  len); count++; }
    if (meta_int1 & _:WEAPON_MOD_EXTENDED_MAG)   { strcat(output, count ? "|45Маг" : "45Маг", len); count++; }
    if (meta_int1 & _:WEAPON_MOD_TACTICAL_SLING) { strcat(output, count ? "|Рем"   : "Рем", len); count++; }
    return count;
}

// Определение эффективного GTA weapon ID с учетом глушителя и оптического прицела
stock Weapons_GetEffectiveGtaWeaponId(playerid, item_slot)
{
    if (!Storage_IsValidItemSlot(item_slot))
    {
        return 0;
    }
    new const defId = Storage_GetItemDefId(item_slot);
    new gtaWid = Item_GetGtaWeaponId(defId);
    new const meta1 = Storage_GetItemMetaInt1(item_slot);

    // 9mm Pistol (Colt 45, ID 22) с установленным глушителем превращается в Silenced 9mm (ID 23)
    if (defId == 13 && (meta1 & _:WEAPON_MOD_SUPPRESSOR) != 0)
    {
        gtaWid = 23;
    }

    // Если у игрока включен режим оптического зума (/scope) и на оружии установлен 4x Optical Scope,
    // выдается клиентская модель Sniper Rifle (ID 34) для прицельной сетки с зумом
    if (playerid >= 0 && playerid < MAX_PLAYERS &&
        sPlayerScopeZoomActive[playerid] &&
        (meta1 & _:WEAPON_MOD_OPTICAL_SCOPE) != 0)
    {
        gtaWid = 34;
    }
    return gtaWid;
}

// Поиск экземпляра оружия в Слое 1 с валидацией кэша и проверкой физического боезапаса калибра
static stock Internal_FindItemSlotForWeapon(playerid, WEAPON:weaponid, bool:requireAmmo)
{
    new const wid = _:weaponid;
    if (playerid < 0 || playerid >= MAX_PLAYERS || wid < 0 || wid >= WEAPON_SLOT_CACHE_SIZE)
    {
        return INVALID_STORAGE_ITEM_SLOT;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        return INVALID_STORAGE_ITEM_SLOT;
    }

    // 1. Если у игрока явно экипирован конкретный ствол и его эффективный GTA ID совпадает — возвращаем его
    new const equippedSlot = sPlayerEquippedFirearmSlot[playerid];
    if (Storage_IsValidItemSlot(equippedSlot) &&
        Storage_GetItemStorageSlot(equippedSlot) == layer1Slot)
    {
        new const eqDefId = Storage_GetItemDefId(equippedSlot);
        new const eqGtaId = Weapons_GetEffectiveGtaWeaponId(playerid, equippedSlot);
        if (eqGtaId == wid || Item_GetGtaWeaponId(eqDefId) == wid)
        {
            new const calDef = Item_GetCaliberDefIdForWeapon(eqDefId);
            new const availAmmo = (calDef > 0)
                ? Weapons_CountCaliberAmmo(playerid, calDef)
                : Storage_GetItemAmmo(equippedSlot);
            if (!requireAmmo || availAmmo > 0)
            {
                sWeaponItemSlot[playerid][wid] = equippedSlot;
                return equippedSlot;
            }
        }
    }

    // 2. Сканирование Слоя 1: ищем ствол с совпадающим эффективным или базовым GTA weapon ID
    new foundSlot = INVALID_STORAGE_ITEM_SLOT;
    new itemSlot = Storage_GetFirstItemSlot(layer1Slot);
    while (itemSlot != INVALID_STORAGE_ITEM_SLOT)
    {
        new const defId = Storage_GetItemDefId(itemSlot);
        new const effWid = Weapons_GetEffectiveGtaWeaponId(playerid, itemSlot);
        new const baseWid = Item_GetGtaWeaponId(defId);
        if (effWid == wid || baseWid == wid)
        {
            new const calDef = Item_GetCaliberDefIdForWeapon(defId);
            new const availAmmo = (calDef > 0)
                ? Weapons_CountCaliberAmmo(playerid, calDef)
                : Storage_GetItemAmmo(itemSlot);
            if (!requireAmmo || availAmmo > 0)
            {
                foundSlot = itemSlot;
            }
        }
        itemSlot = Storage_GetNextItemSlot(itemSlot);
    }

    sWeaponItemSlot[playerid][wid] = foundSlot;
    return foundSlot;
}

// Пространственная отыгровка /me для свидетелей
static stock Internal_SendProximityRoleplay(playerid, const action[], Float:radius = 12.0)
{
    new actorName[MAX_PLAYER_NAME + 1];
    GetPlayerName(playerid, actorName, sizeof(actorName));
    for (new idx = 0; actorName[idx] != EOS; idx++)
    {
        if (actorName[idx] == '_')
        {
            actorName[idx] = ' ';
        }
    }

    new Float:x = 0.0, Float:y = 0.0, Float:z = 0.0;
    GetPlayerPos(playerid, x, y, z);
    new const worldId = GetPlayerVirtualWorld(playerid);
    new const interiorId = GetPlayerInterior(playerid);

    new message[192];
    format(message, sizeof(message), "* %s %s", actorName, action);

    foreach (new targetid : Player)
    {
        if (!Character_IsLoaded(targetid))
        {
            continue;
        }
        if (Utils_IsPlayerNearPoint(targetid, radius, x, y, z, interiorId, worldId))
        {
            SendClientMessage(targetid, COLOR_UI_ROLEPLAY_ME, message);
        }
    }
}

// =============================================================================
//  4. ПУБЛИЧНЫЙ API ОРУЖЕЙНОЙ СИСТЕМЫ И ВЗРЫВЧАТКИ (Weapons_*)
// =============================================================================

stock Weapons_SyncPlayer(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0;
    }

    for (new slotIdx = 0; slotIdx < WEAPON_SLOT_CACHE_SIZE; slotIdx++)
    {
        sWeaponItemSlot[playerid][slotIdx] = INVALID_STORAGE_ITEM_SLOT;
    }

    if (!Character_IsLoaded(playerid))
    {
        return 0;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        return 0;
    }

    // Конвертируем возможные legacy ammo_count стволов в физические пачки патронов
    Weapons_MigrateLegacyAmmoInStorage(layer1Slot);

    if (sPlayerEquippedFirearmSlot[playerid] != INVALID_STORAGE_ITEM_SLOT)
    {
        if (!Storage_IsValidItemSlot(sPlayerEquippedFirearmSlot[playerid]) ||
            Storage_GetItemStorageSlot(sPlayerEquippedFirearmSlot[playerid]) != layer1Slot)
        {
            sPlayerEquippedFirearmSlot[playerid] = INVALID_STORAGE_ITEM_SLOT;
            sPlayerScopeZoomActive[playerid] = false;
        }
    }

    new itemSlot = Storage_GetFirstItemSlot(layer1Slot);
    while (itemSlot != INVALID_STORAGE_ITEM_SLOT)
    {
        new const gtaWeaponId = Weapons_GetEffectiveGtaWeaponId(playerid, itemSlot);
        if (gtaWeaponId > 0 && gtaWeaponId < WEAPON_SLOT_CACHE_SIZE)
        {
            sWeaponItemSlot[playerid][gtaWeaponId] = itemSlot;
        }
        itemSlot = Storage_GetNextItemSlot(itemSlot);
    }
    return 1;
}

stock Weapons_GetItemSlot(playerid, WEAPON:weaponid, bool:require_ammo = true)
{
    return Internal_FindItemSlotForWeapon(playerid, weaponid, require_ammo);
}

stock Weapons_GetEquippedFirearmSlot(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return INVALID_STORAGE_ITEM_SLOT;
    }
    return sPlayerEquippedFirearmSlot[playerid];
}

stock Weapons_SetEquippedFirearmSlot(playerid, item_slot)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0;
    }
    sPlayerEquippedFirearmSlot[playerid] = item_slot;
    if (item_slot == INVALID_STORAGE_ITEM_SLOT)
    {
        sPlayerScopeZoomActive[playerid] = false;
    }
    return 1;
}

forward Weapons_IsScopeZoomActive(playerid);
public Weapons_IsScopeZoomActive(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return false;
    }
    return sPlayerScopeZoomActive[playerid] ? 1 : 0;
}

// Проверка наличия глушителя на текущем оружии (для блокировки гильз в mod_forensics и уменьшения звука)
stock bool:Weapons_IsFirearmSuppressed(item_slot)
{
    if (!Storage_IsValidItemSlot(item_slot))
    {
        return false;
    }
    new const defId = Storage_GetItemDefId(item_slot);
    if (defId == 14) // Silenced 9mm Pistol имеет интегрированный глушитель
    {
        return true;
    }
    return ((Storage_GetItemMetaInt1(item_slot) & _:WEAPON_MOD_SUPPRESSOR) != 0);
}

// Снижение шанса выбить оружие при попадании в руку за счет Tactical Stock (-25%) и Vertical Foregrip (-30%)
stock Weapons_GetArmDropChancePercent(playerid)
{
    new chance = 100;
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return chance;
    }

    new const WEAPON:heldWeapon = GetPlayerWeapon(playerid);
    new const itemSlot = Internal_FindItemSlotForWeapon(playerid, heldWeapon, false);
    if (itemSlot != INVALID_STORAGE_ITEM_SLOT)
    {
        new const meta1 = Storage_GetItemMetaInt1(itemSlot);
        if (meta1 & _:WEAPON_MOD_TACTICAL_STOCK)
        {
            chance -= 25;
        }
        if (meta1 & _:WEAPON_MOD_FOREGRIP)
        {
            chance -= 30;
        }
    }
    if (chance < 20)
    {
        chance = 20;
    }
    return chance;
}

// Гарантирует наличие серийного номера ствола (meta_int2), если он не был спилен (meta_str == "FILED_SERIAL")
stock Weapons_EnsureWeaponSerial(item_slot)
{
    if (!Storage_IsValidItemSlot(item_slot))
    {
        return 0;
    }

    new metaStr[32];
    Storage_GetItemMetaStr(item_slot, metaStr, sizeof(metaStr));
    if (!strcmp(metaStr, "FILED_SERIAL", true))
    {
        return 0;
    }

    new serial = Storage_GetItemMetaInt2(item_slot);
    if (serial <= 0)
    {
        serial = Utils_GenerateWeaponSerial();
        Storage_SetItemMetaInt2(item_slot, serial);
    }
    return serial;
}

stock bool:Weapons_IsSerialFiledOff(item_slot)
{
    if (!Storage_IsValidItemSlot(item_slot))
    {
        return false;
    }
    new metaStr[32];
    Storage_GetItemMetaStr(item_slot, metaStr, sizeof(metaStr));
    return (!strcmp(metaStr, "FILED_SERIAL", true) || Storage_GetItemMetaInt2(item_slot) == 0);
}

stock bool:Weapons_IsJammed(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return false;
    }
    return (GetTickCount() < sWeaponJamUntil[playerid]);
}

stock Weapons_GetDurability(playerid, WEAPON:weaponid)
{
    new const itemSlot = Internal_FindItemSlotForWeapon(playerid, weaponid, false);
    if (itemSlot == INVALID_STORAGE_ITEM_SLOT)
    {
        return 0;
    }
    return floatround(Storage_GetItemDurability(itemSlot));
}

// =============================================================================
//  4.1. ОПЕРАЦИИ ИНТЕРАКТИВНОГО ОРУЖЕЙНОГО ПОДМЕНЮ (/inv -> Firearm Sub-Menu)
// =============================================================================

// 1. Equip / Holster Firearm
stock bool:Weapons_ToggleEquipFirearm(playerid, item_slot)
{
    if (!Character_IsLoaded(playerid) || !Storage_IsValidItemSlot(item_slot))
    {
        return false;
    }
    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (Storage_GetItemStorageSlot(item_slot) != layer1Slot)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Зброя]: Перемістіть вогнепальну зброю в Шар 1, перш ніж брати її в руки.");
        return false;
    }

    new const defId = Storage_GetItemDefId(item_slot);
    if (Item_GetCategory(defId) != ITEM_CAT_FIREARM && Item_GetCategory(defId) != ITEM_CAT_HEAVY_THROWABLE)
    {
        return false;
    }

    new itemName[ITEM_DISPLAY_NAME_LEN];
    Item_GetName(defId, itemName, sizeof(itemName));

    if (sPlayerEquippedFirearmSlot[playerid] == item_slot)
    {
        sPlayerEquippedFirearmSlot[playerid] = INVALID_STORAGE_ITEM_SLOT;
        sPlayerScopeZoomActive[playerid] = false;
        ResetPlayerWeapons(playerid);
        SendClientMessage(playerid, COLOR_UI_INFO, "[Зброя]: Ви прибрали вогнепальну зброю в кобуру.");
        return true;
    }

    sPlayerEquippedFirearmSlot[playerid] = item_slot;
    sPlayerScopeZoomActive[playerid] = false;
    Character_SyncLayer1Weapons(playerid);

    new const calDef = Item_GetCaliberDefIdForWeapon(defId);
    new const rounds = (calDef > 0) ? Weapons_CountCaliberAmmo(playerid, calDef) : Storage_GetItemAmmo(item_slot);
    new calName[ITEM_DISPLAY_NAME_LEN];
    if (calDef > 0)
    {
        Item_GetName(calDef, calName, sizeof(calName));
    }
    else
    {
        format(calName, sizeof(calName), "Вбудований");
    }

    new msg[192];
    if (rounds > 0)
    {
        format(msg, sizeof(msg),
            "[Зброя]: Взято \"%s\" (у Шарі 1 є %d наб. калібру %s).",
            itemName, rounds, calName);
        SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    }
    else
    {
        format(msg, sizeof(msg),
            "[Зброя]: Обрано \"%s\", але у вас 0 наб. %s у Шарі 1 (зброя залишається в кобурі).",
            itemName, calName);
        SendClientMessage(playerid, COLOR_UI_WARNING, msg);
    }
    return true;
}

// 2. Attach Modification (с защитой мьютексом хранилища Слоя 1)
stock bool:Weapons_AttachModification(playerid, weapon_item_slot, mod_item_slot)
{
    if (!Character_IsLoaded(playerid) ||
        !Storage_IsValidItemSlot(weapon_item_slot) ||
        !Storage_IsValidItemSlot(mod_item_slot))
    {
        return false;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot) ||
        Storage_GetItemStorageSlot(weapon_item_slot) != layer1Slot ||
        Storage_GetItemStorageSlot(mod_item_slot) != layer1Slot)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Зброя]: І вогнепальна зброя, і модифікація мають бути в Шарі 1.");
        return false;
    }

    new const weaponDefId = Storage_GetItemDefId(weapon_item_slot);
    new const modDefId = Storage_GetItemDefId(mod_item_slot);
    new const E_WEAPON_MOD_FLAGS:modFlag = Weapons_GetModFlagForDefId(modDefId);

    if (modFlag == WEAPON_MOD_NONE || !Weapons_IsModCompatible(weaponDefId, modDefId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Зброя]: Ця модифікація несумісна з обраною вогнепальною зброєю.");
        return false;
    }

    new const currentMeta1 = Storage_GetItemMetaInt1(weapon_item_slot);
    if ((currentMeta1 & _:modFlag) != 0)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Зброя]: Цей слот модифікації на зброї вже зайнятий.");
        return false;
    }

    if (!Storage_AcquireMutex(layer1Slot, playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Зброя]: Ваш інвентар зайнятий іншою операцією.");
        return false;
    }

    if (!Storage_RemoveItem(layer1Slot, mod_item_slot, 1))
    {
        Storage_ReleaseMutex(layer1Slot);
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Зброя]: Не вдалося використати модифікацію з Шару 1.");
        return false;
    }

    new const newMeta1 = (currentMeta1 | _:modFlag);
    Storage_SetItemMetaInt1(weapon_item_slot, newMeta1);
    Storage_ReleaseMutex(layer1Slot);

    Character_SyncLayer1Weapons(playerid);
    Survival_RecalculateEncumbrance(playerid);
    CallLocalFunction("OnPlayerHudNeedsUpdate", "d", playerid);

    new weaponName[ITEM_DISPLAY_NAME_LEN], modName[ITEM_DISPLAY_NAME_LEN];
    Item_GetName(weaponDefId, weaponName, sizeof(weaponName));
    Item_GetName(modDefId, modName, sizeof(modName));

    new msg[192];
    format(msg, sizeof(msg), "[Зброя]: Встановлено \"%s\" на \"%s\".", modName, weaponName);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    new details[192];
    format(details, sizeof(details), "Attached '%s' (def %d) to '%s' (new mask: %d)",
        modName, modDefId, weaponName, newMeta1);
    Audit_Log(Character_GetId(playerid), "WEAPON_MOD_ATTACH", "PLAYER_LAYER1", "FIREARM",
        weaponDefId, modDefId, details);
    return true;
}

// 3. Detach Modification (возвращает предмет модификации в Слой 1 с защитой мьютексом)
stock bool:Weapons_DetachModification(playerid, weapon_item_slot, E_WEAPON_MOD_FLAGS:modFlag)
{
    if (!Character_IsLoaded(playerid) || !Storage_IsValidItemSlot(weapon_item_slot) || modFlag == WEAPON_MOD_NONE)
    {
        return false;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot) || Storage_GetItemStorageSlot(weapon_item_slot) != layer1Slot)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Зброя]: Вогнепальна зброя має бути у вашому інвентарі (Шар 1).");
        return false;
    }

    new const currentMeta1 = Storage_GetItemMetaInt1(weapon_item_slot);
    if ((currentMeta1 & _:modFlag) == 0)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Зброя]: Ця модифікація не встановлена на цій зброї.");
        return false;
    }

    new const modDefId = Weapons_GetDefIdForModFlag(modFlag);
    if (modDefId <= 0)
    {
        return false;
    }

    if (!Storage_AcquireMutex(layer1Slot, playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Зброя]: Ваш інвентар зайнятий іншою операцією.");
        return false;
    }

    new outSlot = INVALID_STORAGE_ITEM_SLOT;
    new const E_STORAGE_RESULT:addRes = Storage_AddItem(layer1Slot, modDefId, 1, 0, 100.0, 0, 0, "", outSlot);
    if (addRes != STORAGE_RES_OK)
    {
        Storage_ReleaseMutex(layer1Slot);
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Зброя]: Недостатньо вільної ваги або об'єму в Шарі 1 для зняття модифікації.");
        return false;
    }

    new const newMeta1 = (currentMeta1 & ~(_:modFlag));
    Storage_SetItemMetaInt1(weapon_item_slot, newMeta1);
    if (modFlag == WEAPON_MOD_OPTICAL_SCOPE)
    {
        sPlayerScopeZoomActive[playerid] = false;
    }
    Storage_ReleaseMutex(layer1Slot);

    Character_SyncLayer1Weapons(playerid);
    Survival_RecalculateEncumbrance(playerid);
    CallLocalFunction("OnPlayerHudNeedsUpdate", "d", playerid);

    new weaponName[ITEM_DISPLAY_NAME_LEN], modName[ITEM_DISPLAY_NAME_LEN];
    new const weaponDefId = Storage_GetItemDefId(weapon_item_slot);
    Item_GetName(weaponDefId, weaponName, sizeof(weaponName));
    Item_GetName(modDefId, modName, sizeof(modName));

    new msg[192];
    format(msg, sizeof(msg), "[Зброя]: Знято \"%s\" з \"%s\" і переміщено до Шару 1.", modName, weaponName);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    new details[192];
    format(details, sizeof(details), "Detached '%s' (def %d) from '%s' (new mask: %d)",
        modName, modDefId, weaponName, newMeta1);
    Audit_Log(Character_GetId(playerid), "WEAPON_MOD_DETACH", "FIREARM", "PLAYER_LAYER1",
        weaponDefId, modDefId, details);
    return true;
}

// 4. Clean & Oil Weapon (расходует Weapon Oil или 10% износа Gunsmith Kit, восстанавливая прочность)
stock bool:Weapons_CleanAndOilFirearm(playerid, weapon_item_slot)
{
    if (!Character_IsLoaded(playerid) || !Storage_IsValidItemSlot(weapon_item_slot))
    {
        return false;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot) || Storage_GetItemStorageSlot(weapon_item_slot) != layer1Slot)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Зброя]: Для чищення та змащення зброя має бути в Шарі 1.");
        return false;
    }

    new const Float:curDura = Storage_GetItemDurability(weapon_item_slot);
    if (curDura >= 99.9 && !Weapons_IsJammed(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_INFO, "[Зброя]: Ця зброя вже в ідеальному стані (100%).");
        return false;
    }

    // Ищем Weapon Oil (ID 103) или Gunsmith Kit (ID 47) в Слое 1
    new oilSlot = INVALID_STORAGE_ITEM_SLOT;
    new kitSlot = INVALID_STORAGE_ITEM_SLOT;
    new iter = Storage_GetFirstItemSlot(layer1Slot);
    while (iter != INVALID_STORAGE_ITEM_SLOT)
    {
        new const dId = Storage_GetItemDefId(iter);
        if (dId == ITEM_ID_WEAPON_OIL && Storage_GetItemAmount(iter) > 0 && oilSlot == INVALID_STORAGE_ITEM_SLOT)
        {
            oilSlot = iter;
        }
        else if (dId == ITEM_ID_GUNSMITH_KIT && Storage_GetItemAmount(iter) > 0 && kitSlot == INVALID_STORAGE_ITEM_SLOT)
        {
            kitSlot = iter;
        }
        iter = Storage_GetNextItemSlot(iter);
    }

    if (oilSlot == INVALID_STORAGE_ITEM_SLOT && kitSlot == INVALID_STORAGE_ITEM_SLOT)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Зброя]: Для чищення та змащення потрібне збройове масло або набір зброяра в Шарі 1.");
        return false;
    }

    new const gunsmithSkill = Skills_Get(playerid, SKILL_GUNSMITHING);
    new Float:restoreGain = 35.0 + (float(gunsmithSkill) * 0.065);
    if (Roles_HasPerk(Character_GetRoleId(playerid), PERK_FIELD_GUNSMITH))
    {
        restoreGain = 100.0;
    }

    if (oilSlot != INVALID_STORAGE_ITEM_SLOT)
    {
        Storage_RemoveItem(layer1Slot, oilSlot, 1);
    }
    else
    {
        new Float:kitDura = Storage_GetItemDurability(kitSlot) - WEAPON_GUNSMITH_KIT_WEAR_CLEAN;
        if (kitDura <= 0.0)
        {
            Storage_RemoveItem(layer1Slot, kitSlot, 1);
            SendClientMessage(playerid, COLOR_UI_WARNING, "[Зброя]: Ваш набір зброяра повністю зносився.");
        }
        else
        {
            Storage_UpdateWeaponState(kitSlot, Storage_GetItemAmmo(kitSlot), kitDura, true);
        }
    }

    new Float:newDura = curDura + restoreGain;
    if (newDura > 100.0)
    {
        newDura = 100.0;
    }

    Storage_UpdateWeaponState(weapon_item_slot, Storage_GetItemAmmo(weapon_item_slot), newDura, true);
    sWeaponJamUntil[playerid] = 0;
    Skills_Add(playerid, SKILL_GUNSMITHING, 3);
    Survival_RecalculateEncumbrance(playerid);
    CallLocalFunction("OnPlayerHudNeedsUpdate", "d", playerid);

    Internal_SendProximityRoleplay(playerid, "чистить і змащує механізм вогнепальної зброї.");
    new msg[160];
    format(msg, sizeof(msg),
        "[Зброя]: Зброю почищено та змащено. Стан відновлено до %.0f%%, ризик заклинювання скинуто.",
        newDura);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    return true;
}

forward Weapons_UseOilFromInventory(playerid);
public Weapons_UseOilFromInventory(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0;
    }
    new const eqSlot = sPlayerEquippedFirearmSlot[playerid];
    if (Storage_IsValidItemSlot(eqSlot))
    {
        return Weapons_CleanAndOilFirearm(playerid, eqSlot) ? 1 : 0;
    }
    return 0;
}

// 5. Clear Jam (устранение перекоса патрона и клина затвора с проверкой навыка)
stock bool:Weapons_ClearFirearmJam(playerid, weapon_item_slot = INVALID_STORAGE_ITEM_SLOT)
{
    if (!Character_IsLoaded(playerid))
    {
        return false;
    }

    new const nowTick = GetTickCount();
    if (nowTick >= sWeaponJamUntil[playerid] && weapon_item_slot == INVALID_STORAGE_ITEM_SLOT)
    {
        SendClientMessage(playerid, COLOR_UI_INFO, "[Зброя]: Затвор вашої зброї зараз не заклинений.");
        return false;
    }

    new const gunsmithSkill = Skills_Get(playerid, SKILL_GUNSMITHING);
    new const successChance = 65 + (gunsmithSkill / 30);
    if (random(100) < successChance)
    {
        sWeaponJamUntil[playerid] = 0;
        Internal_SendProximityRoleplay(playerid, "пересмикує затвор і усуває перекіс набою.");
        SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Зброя]: Заклинювання усунено! Зброя готова до стрільби.");
        return true;
    }

    sWeaponJamUntil[playerid] = nowTick + 900;
    Internal_SendProximityRoleplay(playerid, "намагається витягти застряглу гільзу з вікна викиду.");
    SendClientMessage(playerid, COLOR_UI_WARNING, "[Зброя]: Стріляна гільза міцно застрягла! Спробуйте усунути заклинювання ще раз.");
    return false;
}

// 6. File Off Serial Number (требует GUNSMITHING >= 400 + Gunsmith Kit; обнуляет meta_int2, делая ствол нелегальным)
stock bool:Weapons_FileOffSerialNumber(playerid, weapon_item_slot)
{
    if (!Character_IsLoaded(playerid) || !Storage_IsValidItemSlot(weapon_item_slot))
    {
        return false;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot) || Storage_GetItemStorageSlot(weapon_item_slot) != layer1Slot)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Зброя]: Вогнепальна зброя має бути в Шарі 1.");
        return false;
    }

    new const defId = Storage_GetItemDefId(weapon_item_slot);
    if (Item_GetCategory(defId) != ITEM_CAT_FIREARM)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Зброя]: Заводський серійний номер має лише вогнепальна зброя.");
        return false;
    }

    if (Weapons_IsSerialFiledOff(weapon_item_slot))
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "[Зброя]: Серійний номер на цій зброї вже спиляно (КОНТРАБАНДА).");
        return false;
    }

    if (Skills_Get(playerid, SKILL_GUNSMITHING) < WEAPON_GUNSMITH_FILE_SERIAL_SKILL)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Зброя]: Для спилювання серійного номера потрібна навичка Зброярства 400+.");
        return false;
    }

    new kitSlot = INVALID_STORAGE_ITEM_SLOT;
    new iter = Storage_GetFirstItemSlot(layer1Slot);
    while (iter != INVALID_STORAGE_ITEM_SLOT)
    {
        if (Storage_GetItemDefId(iter) == ITEM_ID_GUNSMITH_KIT && Storage_GetItemAmount(iter) > 0)
        {
            kitSlot = iter;
            break;
        }
        iter = Storage_GetNextItemSlot(iter);
    }

    if (kitSlot == INVALID_STORAGE_ITEM_SLOT)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Зброя]: Для спилювання серійного номера потрібен набір зброяра в Шарі 1.");
        return false;
    }

    new const oldSerial = Storage_GetItemMetaInt2(weapon_item_slot);
    new Float:kitDura = Storage_GetItemDurability(kitSlot) - WEAPON_GUNSMITH_KIT_WEAR_SERIAL;
    if (kitDura <= 0.0)
    {
        Storage_RemoveItem(layer1Slot, kitSlot, 1);
    }
    else
    {
        Storage_UpdateWeaponState(kitSlot, Storage_GetItemAmmo(kitSlot), kitDura, true);
    }

    Storage_SetItemMetaInt2(weapon_item_slot, 0);
    Storage_SetItemMetaStr(weapon_item_slot, "FILED_SERIAL");
    Skills_Add(playerid, SKILL_GUNSMITHING, 6);

    Internal_SendProximityRoleplay(playerid, "спилює напилком серійний номер зі ствольної коробки зброї.");
    SendClientMessage(playerid, COLOR_UI_WARNING,
        "[Зброя]: Ви спиляли заводський серійний номер! Тепер це невідстежувана контрабанда.");

    new weaponName[ITEM_DISPLAY_NAME_LEN];
    Item_GetName(defId, weaponName, sizeof(weaponName));
    new details[192];
    format(details, sizeof(details), "Filed off serial number (was SN-%d) on '%s'", oldSerial, weaponName);
    Audit_Log(Character_GetId(playerid), "WEAPON_FILE_SERIAL", "PLAYER_LAYER1", "FIREARM",
        defId, 0, details);
    return true;
}

// 7. Disassemble for Parts (требует GUNSMITHING >= 500; разбирает ствол на Steel Sheet ID 82 и Springs ID 83)
stock bool:Weapons_DisassembleFirearm(playerid, weapon_item_slot)
{
    if (!Character_IsLoaded(playerid) || !Storage_IsValidItemSlot(weapon_item_slot))
    {
        return false;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot) || Storage_GetItemStorageSlot(weapon_item_slot) != layer1Slot)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Зброя]: Для розбирання зброя має бути в Шарі 1.");
        return false;
    }

    new const defId = Storage_GetItemDefId(weapon_item_slot);
    if (Item_GetCategory(defId) != ITEM_CAT_FIREARM)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Зброя]: На збройові деталі можна розібрати лише вогнепальну зброю.");
        return false;
    }

    if (Skills_Get(playerid, SKILL_GUNSMITHING) < WEAPON_GUNSMITH_DISASSEMBLE_SKILL)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Зброя]: Для розбирання зброї на деталі потрібна навичка Зброярства 500+.");
        return false;
    }

    new const meta1 = Storage_GetItemMetaInt1(weapon_item_slot);
    if (meta1 != 0)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "[Зброя]: Зніміть усі встановлені модифікації перед розбиранням зброї.");
        return false;
    }

    if (!Storage_AcquireMutex(layer1Slot, playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Зброя]: Інвентар зайнятий іншою операцією.");
        return false;
    }

    new weaponName[ITEM_DISPLAY_NAME_LEN];
    Item_GetName(defId, weaponName, sizeof(weaponName));

    // Определяем выход деталей (Zero-Faucet: не превышает затраты на сборку)
    new steelCount = 1;
    new springsCount = 1;
    if (Item_GetBaseWeight(defId) >= 3400)
    {
        steelCount = 2;
    }

    if (!Storage_RemoveItem(layer1Slot, weapon_item_slot, 1))
    {
        Storage_ReleaseMutex(layer1Slot);
        return false;
    }

    if (sPlayerEquippedFirearmSlot[playerid] == weapon_item_slot)
    {
        sPlayerEquippedFirearmSlot[playerid] = INVALID_STORAGE_ITEM_SLOT;
        sPlayerScopeZoomActive[playerid] = false;
    }

    new dummySlot = INVALID_STORAGE_ITEM_SLOT;
    Storage_AddItem(layer1Slot, 82, steelCount, 0, 100.0, 0, 0, "", dummySlot);   // Steel Sheet
    Storage_AddItem(layer1Slot, 83, springsCount, 0, 100.0, 0, 0, "", dummySlot); // Springs and Pins
    Storage_ReleaseMutex(layer1Slot);

    Character_SyncLayer1Weapons(playerid);
    Survival_RecalculateEncumbrance(playerid);
    Skills_Add(playerid, SKILL_GUNSMITHING, 8);
    CallLocalFunction("OnPlayerHudNeedsUpdate", "d", playerid);

    new msg[192];
    format(msg, sizeof(msg),
        "[Зброя]: Ви розібрали \"%s\" і отримали %dx Лист сталі та %dx Пружини й штифти.",
        weaponName, steelCount, springsCount);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    new details[192];
    format(details, sizeof(details), "Disassembled '%s' into %dx Steel Sheet + %dx Springs",
        weaponName, steelCount, springsCount);
    Audit_Log(Character_GetId(playerid), "WEAPON_DISASSEMBLE", "FIREARM", "PLAYER_LAYER1",
        defId, steelCount + springsCount, details);
    return true;
}

// =============================================================================
//  4.2. МАССШТАБИРУЕМАЯ ФИЗИКА ВЗРЫВНОЙ ВОЛНЫ И ОСКОЛКОВ (Phase 14.3)
// =============================================================================

/*
 * Weapons_DetonateExplosive:
 * Рассчитывает радиус ударной волны и разлета осколков (до 100м-300м) на основе массы ВВ в граммах:
 * - Осколочная граната (400 г): летальный радиус ~10 м, радиус осколков/контузии ~35 м.
 * - Заряд C4 / Satchel Charge (2 кг .. 50+ кг): летальный радиус до 100-150 м,
 *   осколочно-контузионный радиус до 250-300 м.
 */
static stock Internal_ClearPlantedExplosive(slot)
{
    if (slot < 0 || slot >= MAX_PLANTED_EXPLOSIVES)
    {
        return 0;
    }
    if (sPlantedExplosives[slot][E_PE_OBJECT_ID] != INVALID_OBJECT_ID)
    {
        DestroyObject(sPlantedExplosives[slot][E_PE_OBJECT_ID]);
        sPlantedExplosives[slot][E_PE_OBJECT_ID] = INVALID_OBJECT_ID;
    }
    if (sPlantedExplosives[slot][E_PE_LABEL] != Text3D:INVALID_3DTEXT_ID)
    {
        Delete3DTextLabel(sPlantedExplosives[slot][E_PE_LABEL]);
        sPlantedExplosives[slot][E_PE_LABEL] = Text3D:INVALID_3DTEXT_ID;
    }
    sPlantedExplosives[slot][E_PE_ACTIVE] = false;
    sPlantedExplosives[slot][E_PE_OWNER_CHAR_ID] = 0;
    sPlantedExplosives[slot][E_PE_OWNER_PLAYERID] = INVALID_PLAYER_ID;
    sPlantedExplosives[slot][E_PE_MASS_G] = 0;
    return 1;
}

static stock Internal_SpawnTempExplosionFx(model_id, Float:x, Float:y, Float:z)
{
    for (new i = 0; i < MAX_EXPLOSION_FX_OBJECTS; i++)
    {
        if (sExplosiveFxObjects[i] == INVALID_OBJECT_ID)
        {
            sExplosiveFxObjects[i] = CreateObject(model_id, x, y, z, 0.0, 0.0, 0.0, 250.0);
            SetTimerEx("OnExplosiveFxCleanup", 12000, false, "d", i);
            return 1;
        }
    }
    return 0;
}

public OnExplosiveFxCleanup(fx_slot)
{
    if (fx_slot < 0 || fx_slot >= MAX_EXPLOSION_FX_OBJECTS)
    {
        return 0;
    }
    if (sExplosiveFxObjects[fx_slot] != INVALID_OBJECT_ID)
    {
        DestroyObject(sExplosiveFxObjects[fx_slot]);
        sExplosiveFxObjects[fx_slot] = INVALID_OBJECT_ID;
    }
    return 1;
}

stock Weapons_CountClusterNear(Float:x, Float:y, Float:z, virtual_world, interior)
{
    new count = 0;
    for (new i = 0; i < MAX_PLANTED_EXPLOSIVES; i++)
    {
        if (!sPlantedExplosives[i][E_PE_ACTIVE])
        {
            continue;
        }
        if (sPlantedExplosives[i][E_PE_VW] != virtual_world ||
            sPlantedExplosives[i][E_PE_INTERIOR] != interior)
        {
            continue;
        }
        if (Utils_GetDistance3D(x, y, z, sPlantedExplosives[i][E_PE_X], sPlantedExplosives[i][E_PE_Y], sPlantedExplosives[i][E_PE_Z]) <= EXPLOSIVE_CLUSTER_RADIUS_M)
        {
            count++;
        }
    }
    return count;
}

stock Weapons_DetonateCluster(
    Float:x,
    Float:y,
    Float:z,
    virtual_world,
    interior,
    cluster_count,
    total_mass_g,
    attackerid = INVALID_PLAYER_ID)
{
    if (cluster_count < 1)
    {
        cluster_count = 1;
    }
    if (cluster_count > EXPLOSIVE_MAX_CLUSTER_COUNT)
    {
        cluster_count = EXPLOSIVE_MAX_CLUSTER_COUNT;
    }
    if (total_mass_g < 400)
    {
        total_mass_g = cluster_count * 3000;
    }

    // Integer blast math: 1 charge = 10m, 5 charges = 50m, 20 charges = 200m
    new const blastRadiusM = cluster_count * 10;
    new const lethalRadiusM = (blastRadiusM * 75) / 100;
    new const Float:blastRadiusF = float(blastRadiusM);
    new const Float:lethalRadiusF = float(lethalRadiusM);
    new const Float:soundRadiusF = float(blastRadiusM * 3);

    // Scaled visual cascade: center blast + radial rings (capped at 24 calls)
    new visualCalls = 0;
    CreateExplosion(x, y, z, 7, (blastRadiusF > 15.0) ? 15.0 : blastRadiusF);
    visualCalls++;

    if (cluster_count >= 2)
    {
        new const rings = (cluster_count >= 10) ? 3 : ((cluster_count >= 4) ? 2 : 1);
        for (new r = 1; r <= rings && visualCalls < EXPLOSIVE_MAX_VISUAL_CALLS; r++)
        {
            new const Float:ringDist = (blastRadiusF * float(r)) / float(rings + 1);
            new const points = (r == 1) ? 6 : 8;
            for (new p = 0; p < points && visualCalls < EXPLOSIVE_MAX_VISUAL_CALLS; p++)
            {
                new const Float:ang = (360.0 / float(points)) * float(p);
                new const Float:rx = x + (ringDist * floatcos(ang, degrees));
                new const Float:ry = y + (ringDist * floatsin(ang, degrees));
                CreateExplosion(rx, ry, z + 0.5, (r == 1) ? 7 : 6, 12.0);
                visualCalls++;
            }
        }
    }

    // Temporary smoke & fire objects for large clusters (>= 3 charges)
    if (cluster_count >= 3)
    {
        Internal_SpawnTempExplosionFx(18688, x, y, z - 0.5);
        Internal_SpawnTempExplosionFx(18726, x, y, z + 1.0);
        if (cluster_count >= 6)
        {
            Internal_SpawnTempExplosionFx(18688, x + 5.0, y - 4.0, z - 0.5);
            Internal_SpawnTempExplosionFx(18726, x - 5.0, y + 4.0, z + 1.0);
        }
    }

    // Player blast/trauma damage + long-range audio (3x blast_radius_m)
    new affectedPlayers = 0;
    foreach (new targetid : Player)
    {
        if (!Character_IsLoaded(targetid))
        {
            continue;
        }
        if (GetPlayerVirtualWorld(targetid) != virtual_world ||
            GetPlayerInterior(targetid) != interior)
        {
            continue;
        }

        new Float:tx = 0.0, Float:ty = 0.0, Float:tz = 0.0;
        GetPlayerPos(targetid, tx, ty, tz);
        new const Float:dist = Utils_GetDistance3D(x, y, z, tx, ty, tz);

        if (dist <= soundRadiusF)
        {
            PlayerPlaySound(targetid, 1159, x, y, z);
        }
        if (dist > blastRadiusF)
        {
            continue;
        }

        CallLocalFunction(
            "Medical_ApplyExplosionTrauma",
            "ddfffd",
            targetid,
            attackerid,
            dist,
            lethalRadiusF,
            blastRadiusF,
            total_mass_g);
        affectedPlayers++;
    }

    // Distance-attenuated vehicle damage in same virtual world
    for (new vid = 1; vid <= MAX_VEHICLES; vid++)
    {
        if (!IsValidVehicle(vid) || GetVehicleVirtualWorld(vid) != virtual_world)
        {
            continue;
        }
        new Float:vx = 0.0, Float:vy = 0.0, Float:vz = 0.0;
        GetVehiclePos(vid, vx, vy, vz);
        new const Float:vdist = Utils_GetDistance3D(x, y, z, vx, vy, vz);
        if (vdist > blastRadiusF)
        {
            continue;
        }
        new Float:vhp = 1000.0;
        GetVehicleHealth(vid, vhp);
        if (vdist <= lethalRadiusF)
        {
            SetVehicleHealth(vid, 240.0);
        }
        else
        {
            new const Float:ratio = 1.0 - (vdist / blastRadiusF);
            new Float:newHp = vhp - (750.0 * ratio);
            if (newHp < 245.0)
            {
                newHp = 245.0;
            }
            SetVehicleHealth(vid, newHp);
        }
    }

    new details[224];
    format(details, sizeof(details),
        "Cluster explosive detonation | cluster_count=%d | blast_radius_m=%d | lethal_m=%d | mass_g=%d | hit=%d | pos=(%.1f,%.1f,%.1f)",
        cluster_count, blastRadiusM, lethalRadiusM, total_mass_g, affectedPlayers, x, y, z);
    Audit_Log(
        (attackerid != INVALID_PLAYER_ID && Character_IsLoaded(attackerid)) ? Character_GetId(attackerid) : 0,
        "EXPLOSIVE_DETONATE",
        "WORLD",
        "BLAST_WAVE",
        cluster_count,
        blastRadiusM,
        details);
    return affectedPlayers;
}

stock Weapons_DetonateExplosive(
    Float:x,
    Float:y,
    Float:z,
    virtual_world,
    interior,
    explosive_mass_g,
    attackerid = INVALID_PLAYER_ID)
{
    if (explosive_mass_g < 100)
    {
        explosive_mass_g = 400;
    }

    // Atomically gather and remove any planted charges within 15.0 m to prevent double-trigger
    new clusterCount = 1;
    new totalMassG = explosive_mass_g;
    for (new i = 0; i < MAX_PLANTED_EXPLOSIVES; i++)
    {
        if (!sPlantedExplosives[i][E_PE_ACTIVE])
        {
            continue;
        }
        if (sPlantedExplosives[i][E_PE_VW] != virtual_world ||
            sPlantedExplosives[i][E_PE_INTERIOR] != interior)
        {
            continue;
        }
        if (Utils_GetDistance3D(x, y, z, sPlantedExplosives[i][E_PE_X], sPlantedExplosives[i][E_PE_Y], sPlantedExplosives[i][E_PE_Z]) <= EXPLOSIVE_CLUSTER_RADIUS_M)
        {
            clusterCount++;
            totalMassG += sPlantedExplosives[i][E_PE_MASS_G];
            Internal_ClearPlantedExplosive(i);
        }
    }

    return Weapons_DetonateCluster(x, y, z, virtual_world, interior, clusterCount, totalMassG, attackerid);
}

// =============================================================================
//  5. ХУКИ СИСТЕМНЫХ СОБЫТИЙ (y_hooks)
// =============================================================================

hook OnPlayerConnect(playerid)
{
    for (new slotIdx = 0; slotIdx < WEAPON_SLOT_CACHE_SIZE; slotIdx++)
    {
        sWeaponItemSlot[playerid][slotIdx] = INVALID_STORAGE_ITEM_SLOT;
    }
    sPlayerEquippedFirearmSlot[playerid] = INVALID_STORAGE_ITEM_SLOT;
    sPlayerScopeZoomActive[playerid] = false;
    sPlayerScopeBaseWeapon[playerid] = 0;
    sWeaponJamUntil[playerid] = 0;
    sLastJamNoticeTick[playerid] = 0;
    sLastWeaponCommandTick[playerid] = 0;
    return 1;
}

hook OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason
    for (new slotIdx = 0; slotIdx < WEAPON_SLOT_CACHE_SIZE; slotIdx++)
    {
        sWeaponItemSlot[playerid][slotIdx] = INVALID_STORAGE_ITEM_SLOT;
    }
    sPlayerEquippedFirearmSlot[playerid] = INVALID_STORAGE_ITEM_SLOT;
    sPlayerScopeZoomActive[playerid] = false;
    sPlayerScopeBaseWeapon[playerid] = 0;
    sWeaponJamUntil[playerid] = 0;
    sLastJamNoticeTick[playerid] = 0;
    sLastWeaponCommandTick[playerid] = 0;
    return 1;
}

hook OnPlayerSpawn(playerid)
{
    Weapons_SyncPlayer(playerid);
    return 1;
}

hook OnPlayerWeaponShot(playerid, WEAPON:weaponid, BULLET_HIT_TYPE:hittype, hitid, Float:fX, Float:fY, Float:fZ)
{
    #pragma unused hittype, hitid, fX, fY, fZ

    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }

    new const wid = _:weaponid;
    if (wid < 22 || wid > 38)
    {
        return 1;
    }

    new const nowTick = GetTickCount();

    // Затвор заклинен: сервер отклоняет выстрел до истечения таймера или /clearjam
    if (nowTick < sWeaponJamUntil[playerid])
    {
        if ((nowTick - sLastJamNoticeTick[playerid]) >= 800)
        {
            sLastJamNoticeTick[playerid] = nowTick;
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Зброя]: Затвор заклинило! Усуньте через /inv -> Усунути клин (/clearjam) або зачекайте.");
        }
        return 0;
    }

    new const itemSlot = Internal_FindItemSlotForWeapon(playerid, weaponid, true);
    if (itemSlot == INVALID_STORAGE_ITEM_SLOT)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Античит]: Цієї зброї або набоїв її калібру немає в Шарі 1. Постріл заблоковано.");
        SetPlayerAmmo(playerid, weaponid, 0);
        return 0;
    }

    new const defId = Storage_GetItemDefId(itemSlot);
    new const caliberDefId = Item_GetCaliberDefIdForWeapon(defId);
    new remainingAmmo = 0;

    if (caliberDefId > 0)
    {
        // Phase 14: Списываем 1 физический патрон соответствующего калибра из Слоя 1
        if (!Weapons_ConsumeCaliberAmmo(playerid, caliberDefId, 1, remainingAmmo))
        {
            SetPlayerAmmo(playerid, weaponid, 0);
            Character_SyncLayer1Weapons(playerid);
            SendClientMessage(playerid, COLOR_UI_WARNING,
                "[Зброя]: Закінчилися набої цього калібру в Шарі 1! Порожня зброя залишилася в інвентарі.");
            return 0;
        }
    }
    else
    {
        // Резервная ветка для спецсредств
        remainingAmmo = Storage_GetItemAmmo(itemSlot);
        if (remainingAmmo <= 0)
        {
            SetPlayerAmmo(playerid, weaponid, 0);
            return 0;
        }
        remainingAmmo--;
    }

    // Износ: 0.05% за выстрел, снижается навыком владения (до -50%) и перком Ветерана (-30%)
    new Float:durability = Storage_GetItemDurability(itemSlot);
    new const skillValue = Skills_Get(playerid, Internal_GetSkillForWeapon(weaponid));
    new Float:wear = WEAPON_DURABILITY_WEAR_PER_SHOT * (1.0 - (float(skillValue) / 2000.0));
    if (Roles_HasPerk(Character_GetRoleId(playerid), PERK_RIFLE_WEAR_MINUS_30))
    {
        wear *= 0.70;
    }
    durability -= wear;
    if (durability < 0.0)
    {
        durability = 0.0;
    }

    new const meta1 = Storage_GetItemMetaInt1(itemSlot);

    // Вероятность заклинивания при износе < 30.0% (Extended Mag снижает риск клина на 15%)
    new bool:jammed = false;
    if (durability < WEAPON_JAM_DURABILITY_THRESHOLD)
    {
        new jamChance = floatround((WEAPON_JAM_DURABILITY_THRESHOLD - durability) * WEAPON_JAM_CHANCE_PER_POINT);
        if (meta1 & _:WEAPON_MOD_EXTENDED_MAG)
        {
            jamChance = (jamChance * 85) / 100;
        }
        if (random(10000) < jamChance)
        {
            jammed = true;
        }
    }

    new const bool:persist = (remainingAmmo <= 0) || (jammed) || ((remainingAmmo % WEAPON_PERSIST_AMMO_STEP) == 0);
    Storage_UpdateWeaponState(itemSlot, 0, durability, persist);
    Weapons_EnsureWeaponSerial(itemSlot);

    // Если физические патроны калибра в Слое 1 закончились — убираем модель из рук, сохраняя пустой ствол в Слое 1
    if (remainingAmmo <= 0)
    {
        SetPlayerAmmo(playerid, weaponid, 0);
        Character_SyncLayer1Weapons(playerid);
        Survival_RecalculateEncumbrance(playerid);
        CallLocalFunction("OnPlayerHudNeedsUpdate", "d", playerid);
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "[Зброя]: Магазин порожній! Усі набої відповідного калібру в Шарі 1 витрачено.");
        return 1;
    }

    // Прокачка профильного навыка за результативные выстрелы
    if (random(100) < WEAPON_SKILL_GROW_CHANCE_PERCENT)
    {
        Skills_Add(playerid, Internal_GetSkillForWeapon(weaponid), 1);
    }

    // Пересчет массы (каждый отстрелянный патрон облегчает инвентарь на массу патрона)
    if ((remainingAmmo % WEAPON_HUD_REFRESH_AMMO_STEP) == 0)
    {
        Survival_RecalculateEncumbrance(playerid);
        CallLocalFunction("OnPlayerHudNeedsUpdate", "d", playerid);
    }

    if (jammed)
    {
        sWeaponJamUntil[playerid] = nowTick + WEAPON_JAM_BLOCK_MS;
        sLastJamNoticeTick[playerid] = nowTick;

        Internal_SendProximityRoleplay(playerid, "пересмикує затвор заклиненої зброї.");
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Зброя]: Затримка подачі набою! Затвор заклинило на 1.5 с (/clearjam або почистіть зброю маслом).");
        return 0;
    }

    return 1;
}

// =============================================================================
//  6. КОМАНДЫ МОДУЛЯ ОРУЖИЯ (/scope, /clearjam, /unload, /combine, /detonate)
// =============================================================================

CMD:scope(playerid, params[])
{
    #pragma unused params

    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Зброя]: Ваш персонаж ще не завантажений.");
        return 1;
    }

    new const nowTick = GetTickCount();
    if ((nowTick - sLastWeaponCommandTick[playerid]) < WEAPON_COMMAND_COOLDOWN_MS)
    {
        return 1;
    }
    sLastWeaponCommandTick[playerid] = nowTick;

    new itemSlot = sPlayerEquippedFirearmSlot[playerid];
    if (!Storage_IsValidItemSlot(itemSlot))
    {
        new const WEAPON:heldWeapon = GetPlayerWeapon(playerid);
        itemSlot = Internal_FindItemSlotForWeapon(playerid, heldWeapon, false);
    }

    if (!Storage_IsValidItemSlot(itemSlot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Зброя]: Спочатку візьміть зброю зі встановленим оптичним прицілом 4x ACOG / ПСО-1.");
        return 1;
    }

    if (!Weapons_ItemHasMod(itemSlot, WEAPON_MOD_OPTICAL_SCOPE))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Зброя]: На цій зброї не встановлено оптичний приціл 4x ACOG / ПСО-1.");
        return 1;
    }

    sPlayerEquippedFirearmSlot[playerid] = itemSlot;
    sPlayerScopeZoomActive[playerid] = !sPlayerScopeZoomActive[playerid];
    Character_SyncLayer1Weapons(playerid);

    if (sPlayerScopeZoomActive[playerid])
    {
        SendClientMessage(playerid, COLOR_UI_SUCCESS,
            "[Зброя]: Режим 4x оптики УВІМКНЕНО (прицільтеся для збільшення; ефективна дальність +35%).");
    }
    else
    {
        SendClientMessage(playerid, COLOR_UI_INFO,
            "[Зброя]: Режим 4x оптики ВИМКНЕНО (механічний приціл / стандартне прицілювання).");
    }
    return 1;
}
alias:scope("optic", "zoom");

CMD:clearjam(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    Weapons_ClearFirearmJam(playerid);
    return 1;
}
alias:clearjam("unjam");

CMD:unload(playerid, params[])
{
    #pragma unused params

    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Зброя]: Ваш персонаж ще не завантажений.");
        return 1;
    }

    new const nowTick = GetTickCount();
    if ((nowTick - sLastWeaponCommandTick[playerid]) < WEAPON_COMMAND_COOLDOWN_MS)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Зброя]: Не так швидко. Зачекайте мить.");
        return 1;
    }
    sLastWeaponCommandTick[playerid] = nowTick;

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        return 1;
    }

    new const migrated = Weapons_MigrateLegacyAmmoInStorage(layer1Slot);
    if (migrated > 0)
    {
        Character_SyncLayer1Weapons(playerid);
        Survival_RecalculateEncumbrance(playerid);
        CallLocalFunction("OnPlayerHudNeedsUpdate", "d", playerid);

        new msg[160];
        format(msg, sizeof(msg),
            "[Зброя]: Вивантажено %d наб. у фізичні пачки калібру в Шарі 1.",
            migrated);
        SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
        return 1;
    }

    SendClientMessage(playerid, COLOR_UI_INFO,
        "[Зброя]: Усі набої вже зберігаються в Шарі 1. Використовуйте /inv, щоб розділити або скинути їх.");
    return 1;
}

CMD:combine(playerid, params[])
{
    #pragma unused params

    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Зброя]: Ваш персонаж ще не завантажений.");
        return 1;
    }

    new const nowTick = GetTickCount();
    if ((nowTick - sLastWeaponCommandTick[playerid]) < WEAPON_COMMAND_COOLDOWN_MS)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Зброя]: Не так швидко. Зачекайте мить.");
        return 1;
    }
    sLastWeaponCommandTick[playerid] = nowTick;

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        return 1;
    }

    Weapons_MigrateLegacyAmmoInStorage(layer1Slot);
    Character_SyncLayer1Weapons(playerid);
    Survival_RecalculateEncumbrance(playerid);
    CallLocalFunction("OnPlayerHudNeedsUpdate", "d", playerid);

    SendClientMessage(playerid, COLOR_UI_SUCCESS,
        "[Зброя]: Запаси набоїв у Шарі 1 синхронізовано з вашою зброєю.");
    return 1;
}

CMD:plant(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (IsPlayerInAnyVehicle(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Вибухівка]: Вийдіть із транспорту, щоб закласти заряд.");
        return 1;
    }
    new const nowTick = GetTickCount();
    if ((nowTick - sLastExplosiveTriggerTick[playerid]) < EXPLOSIVE_TRIGGER_COOLDOWN_MS)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Вибухівка]: Зачекайте мить перед наступною дією.");
        return 1;
    }
    sLastExplosiveTriggerTick[playerid] = nowTick;

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        return 1;
    }

    new satchelItemSlot = INVALID_STORAGE_ITEM_SLOT;
    new curItem = Storage_GetFirstItemSlot(layer1Slot);
    while (curItem != INVALID_STORAGE_ITEM_SLOT)
    {
        if (Storage_GetItemDefId(curItem) == ITEM_ID_SATCHEL_CHARGE && Storage_GetItemAmount(curItem) > 0)
        {
            satchelItemSlot = curItem;
            break;
        }
        curItem = Storage_GetNextItemSlot(curItem);
    }
    if (satchelItemSlot == INVALID_STORAGE_ITEM_SLOT)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Вибухівка]: У вас у Шарі 1 немає заряду вибухівки (C4 / Satchel).");
        return 1;
    }

    new freeSlot = -1;
    for (new i = 0; i < MAX_PLANTED_EXPLOSIVES; i++)
    {
        if (!sPlantedExplosives[i][E_PE_ACTIVE])
        {
            freeSlot = i;
            break;
        }
    }
    if (freeSlot == -1)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Вибухівка]: Досягнуто ліміт активних зарядів на сервері.");
        return 1;
    }

    if (!Storage_RemoveItem(layer1Slot, satchelItemSlot, 1))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Вибухівка]: Не вдалося використати заряд із інвентарю.");
        return 1;
    }

    new Float:px = 0.0, Float:py = 0.0, Float:pz = 0.0;
    GetPlayerPos(playerid, px, py, pz);
    new const vw = GetPlayerVirtualWorld(playerid);
    new const interior = GetPlayerInterior(playerid);

    sPlantedExplosives[freeSlot][E_PE_ACTIVE] = true;
    sPlantedExplosives[freeSlot][E_PE_OWNER_CHAR_ID] = Character_GetId(playerid);
    sPlantedExplosives[freeSlot][E_PE_OWNER_PLAYERID] = playerid;
    sPlantedExplosives[freeSlot][E_PE_X] = px;
    sPlantedExplosives[freeSlot][E_PE_Y] = py;
    sPlantedExplosives[freeSlot][E_PE_Z] = pz - 0.85;
    sPlantedExplosives[freeSlot][E_PE_VW] = vw;
    sPlantedExplosives[freeSlot][E_PE_INTERIOR] = interior;
    sPlantedExplosives[freeSlot][E_PE_MASS_G] = 3000;
    sPlantedExplosives[freeSlot][E_PE_OBJECT_ID] = CreateObject(1252, px, py, pz - 0.85, 0.0, 0.0, 0.0, 120.0);
    sPlantedExplosives[freeSlot][E_PE_LABEL] = Create3DTextLabel(
        "{FF4444}[ЗАРЯД C4]{FFFFFF}\nВикористовуйте /detonate",
        0xFF4444FF, px, py, pz - 0.45, 12.0, vw, true);
    sPlantedExplosives[freeSlot][E_PE_PLANTED_TICK] = nowTick;

    Character_SyncLayer1Weapons(playerid);
    Survival_RecalculateEncumbrance(playerid);

    new const clusterCount = Weapons_CountClusterNear(px, py, pz - 0.85, vw, interior);
    new const clampedCount = (clusterCount > EXPLOSIVE_MAX_CLUSTER_COUNT) ? EXPLOSIVE_MAX_CLUSTER_COUNT : clusterCount;
    new msg[160];
    format(msg, sizeof(msg),
        "[Вибухівка]: Заряд закладено! У кластері (<= 15 м): %d шт. Очікуваний радіус ураження: %d м. Введіть /detonate.",
        clusterCount, clampedCount * 10);
    SendClientMessage(playerid, COLOR_UI_WARNING, msg);

    Audit_Log(Character_GetId(playerid), "EXPLOSIVE_PLANT", "WORLD", "SATCHEL_C4", clusterCount, clampedCount * 10, "Planted satchel explosive charge");
    return 1;
}
alias:plant("plantc4", "c4");

CMD:detonate(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    new const nowTick = GetTickCount();
    if ((nowTick - sLastExplosiveTriggerTick[playerid]) < EXPLOSIVE_TRIGGER_COOLDOWN_MS)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Вибухівка]: Зачекайте мить перед активацією детонатора.");
        return 1;
    }
    sLastExplosiveTriggerTick[playerid] = nowTick;

    new const charId = Character_GetId(playerid);
    new anchorSlot = -1;
    for (new i = 0; i < MAX_PLANTED_EXPLOSIVES; i++)
    {
        if (sPlantedExplosives[i][E_PE_ACTIVE] && sPlantedExplosives[i][E_PE_OWNER_CHAR_ID] == charId)
        {
            anchorSlot = i;
            break;
        }
    }
    if (anchorSlot == -1)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Вибухівка]: У вас немає закладених зарядів. Використайте /plant.");
        return 1;
    }

    new const Float:ax = sPlantedExplosives[anchorSlot][E_PE_X];
    new const Float:ay = sPlantedExplosives[anchorSlot][E_PE_Y];
    new const Float:az = sPlantedExplosives[anchorSlot][E_PE_Z];
    new const avw = sPlantedExplosives[anchorSlot][E_PE_VW];
    new const aint = sPlantedExplosives[anchorSlot][E_PE_INTERIOR];

    // Atomically collect & clear ALL charges within 15.0 m (same interior & VW) before detonation
    new clusterCount = 0;
    new totalMassG = 0;
    for (new i = 0; i < MAX_PLANTED_EXPLOSIVES; i++)
    {
        if (!sPlantedExplosives[i][E_PE_ACTIVE])
        {
            continue;
        }
        if (sPlantedExplosives[i][E_PE_VW] != avw || sPlantedExplosives[i][E_PE_INTERIOR] != aint)
        {
            continue;
        }
        if (Utils_GetDistance3D(ax, ay, az, sPlantedExplosives[i][E_PE_X], sPlantedExplosives[i][E_PE_Y], sPlantedExplosives[i][E_PE_Z]) <= EXPLOSIVE_CLUSTER_RADIUS_M)
        {
            clusterCount++;
            totalMassG += sPlantedExplosives[i][E_PE_MASS_G];
            Internal_ClearPlantedExplosive(i);
        }
    }

    if (clusterCount <= 0)
    {
        return 1;
    }

    new const clampedCount = (clusterCount > EXPLOSIVE_MAX_CLUSTER_COUNT) ? EXPLOSIVE_MAX_CLUSTER_COUNT : clusterCount;
    Weapons_DetonateCluster(ax, ay, az, avw, aint, clampedCount, totalMassG, playerid);

    new msg[160];
    format(msg, sizeof(msg),
        "[Вибухівка]: Детонація кластера (%d зарядів)! Радіус ураження: %d м (летальна зона: %d м).",
        clampedCount, clampedCount * 10, (clampedCount * 10 * 75) / 100);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    return 1;
}
alias:detonate("det", "boom");

// =============================================================================
//  7. ИНИЦИАЛИЗАЦИЯ И САМОПРОВЕРКА (hook OnGameModeInit)
// =============================================================================

hook OnGameModeInit()
{
    for (new playerid = 0; playerid < MAX_PLAYERS; playerid++)
    {
        for (new slotIdx = 0; slotIdx < WEAPON_SLOT_CACHE_SIZE; slotIdx++)
        {
            sWeaponItemSlot[playerid][slotIdx] = INVALID_STORAGE_ITEM_SLOT;
        }
        sPlayerEquippedFirearmSlot[playerid] = INVALID_STORAGE_ITEM_SLOT;
        sPlayerScopeZoomActive[playerid] = false;
        sPlayerScopeBaseWeapon[playerid] = 0;
        sWeaponJamUntil[playerid] = 0;
        sLastJamNoticeTick[playerid] = 0;
        sLastWeaponCommandTick[playerid] = 0;
        sLastExplosiveTriggerTick[playerid] = 0;
    }
    for (new i = 0; i < MAX_PLANTED_EXPLOSIVES; i++)
    {
        sPlantedExplosives[i][E_PE_ACTIVE] = false;
        sPlantedExplosives[i][E_PE_OBJECT_ID] = INVALID_OBJECT_ID;
        sPlantedExplosives[i][E_PE_LABEL] = Text3D:INVALID_3DTEXT_ID;
    }
    for (new i = 0; i < MAX_EXPLOSION_FX_OBJECTS; i++)
    {
        sExplosiveFxObjects[i] = INVALID_OBJECT_ID;
    }

    // Контрольная формула DoD 5.1 & Phase 14: 200 патронов 5.56x45mm NATO (ID 97, 12 г) = 2400 г (2.4 кг)
    new const m4AmmoWeight = Item_GetBaseWeight(ITEM_ID_AMMO_556X45) * 200;
    new const ak74AmmoWeight = Item_GetBaseWeight(ITEM_ID_AMMO_545X39) * 180;
    printf("%s [Systems/Weapons] Phase 14 caliber weapon physics initialized (200x 5.56 NATO = %d g, 180x 5.45 Soviet = %d g: %s).",
        SERVER_LOG_PREFIX,
        m4AmmoWeight,
        ak74AmmoWeight,
        (m4AmmoWeight == 2400 && ak74AmmoWeight == 1980) ? ("SUCCESS") : ("ERROR"));
    return 1;
}
