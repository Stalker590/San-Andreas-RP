/*
 * =============================================================================
 *  SAN ANDREAS RP — Медицина: зональные травмы, кровотечения, PK и CK
 *  Файл:      gamemodes/modules/systems/mod_medical.pwn
 *  Пункты:    ROADMAP [5.2, 5.3] — Медицина PK/CK (systems/mod_medical.pwn)
 *  Кодировка: Windows-1251 (CP1251) без BOM
 * =============================================================================
 */

#if defined _mod_medical_included
    #endinput
#endif
#define _mod_medical_included

#include <YSI_Coding\y_hooks>

// Публичные точки интеграции с mod_survival и mod_weapons (вызываются через CallLocalFunction)
forward Medical_CanUseMedicalItem(playerid, def_id);
forward Medical_OnItemUsed(playerid, def_id);
forward Medical_EquipBodyArmor(playerid, armor_class, Float:durability);
forward Medical_EquipBallisticHelmet(playerid, Float:durability);
forward Medical_ApplyExplosionTrauma(playerid, attackerid, Float:distance_m, Float:lethal_radius_m, Float:shrapnel_radius_m, explosive_mass_g);

// =============================================================================
//  1. КОНСТАНТЫ МЕДИЦИНЫ, ИДЕНТИФИКАТОРЫ ДИАЛОГОВ И ПРЕДМЕТОВ
// =============================================================================

#define DIALOG_MEDICAL_TRIAGE                   (1200)
#define DIALOG_MEDICAL_CK_CONFIRM               (1201)

#define MED_HEAD_MULTIPLIER                     (3.5)
#define MED_ARMOUR_ABSORB_PERCENT               (0.65)
#define MED_FRACTURE_HP_THRESHOLD               (30)
#define MED_RIBS_HP_THRESHOLD                   (25)
#define MED_VENOUS_DAMAGE                       (1.0)
#define MED_VENOUS_INTERVAL_SEC                 (5)
#define MED_ARTERIAL_DAMAGE                     (3.0)
#define MED_ARTERIAL_INTERVAL_SEC               (2)
#define MED_ARTERIAL_DEATH_SECONDS              (90)
#define MED_ARTERIAL_WARNING_SECONDS            (30)
#define MED_BLEEDING_DAMAGE_THRESHOLD_VENOUS    (25.0)
#define MED_BLEEDING_DAMAGE_THRESHOLD_ARTERIAL  (55.0)
#define MED_PAIN_SHOCK_THRESHOLD                (35.0)
#define MED_FRACTURE_NOTIFY_COOLDOWN_MS         (4000)
#define MED_SURGERY_SKILL_REQUIRED              (300)
#define MED_INJURY_SAVE_INTERVAL_SEC            (5)

#define HOSPITAL_LS_X                           (1177.3)
#define HOSPITAL_LS_Y                           (-1323.9)
#define HOSPITAL_LS_Z                           (14.1)
#define HOSPITAL_LS_A                           (270.0)

#if !defined ITEM_ID_FIRST_AID_KIT
    #define ITEM_ID_FIRST_AID_KIT               (56)
#endif
#if !defined ITEM_ID_SURGICAL_KIT
    #define ITEM_ID_SURGICAL_KIT                (57)
#endif
#if !defined ITEM_ID_BANDAGE
    #define ITEM_ID_BANDAGE                     (58)
#endif
#if !defined ITEM_ID_TOURNIQUET
    #define ITEM_ID_TOURNIQUET                  (59)
#endif
#if !defined ITEM_ID_MORPHINE_SYRINGE
    #define ITEM_ID_MORPHINE_SYRINGE            (60)
#endif
#if !defined ITEM_ID_HARD_DRUG_METH
    #define ITEM_ID_HARD_DRUG_METH              (66)
#endif
#if !defined ITEM_ID_WEED_PACK
    #define ITEM_ID_WEED_PACK                   (67)
#endif
#if !defined ITEM_ID_WEAPON_LICENSE
    #define ITEM_ID_WEAPON_LICENSE              (69)
#endif
#if !defined ITEM_ID_BANK_CARD
    #define ITEM_ID_BANK_CARD                   (71)
#endif

// =============================================================================
//  2. СТРУКТУРА ТРАВМ И ИНКАПСУЛИРОВАННОЕ СОСТОЯНИЕ (static stock)
// =============================================================================

enum E_INJURY_DATA
{
    bool:E_INJ_LOADED,
    bool:E_INJ_LOADING,
    E_INJ_CHAR_DB_ID,
    E_INJ_HEAD_HP,
    E_INJ_TORSO_HP,
    E_INJ_LEFT_ARM_HP,
    E_INJ_RIGHT_ARM_HP,
    E_INJ_LEFT_LEG_HP,
    E_INJ_RIGHT_LEG_HP,
    E_BLEEDING_TYPE:E_INJ_BLEEDING,
    E_INJ_ARTERIAL_TIMER,
    bool:E_INJ_PAIN_SHOCK,
    bool:E_INJ_TOURNIQUET,
    E_INJ_FRACTURES
};

static stock sInjuries[MAX_PLAYERS][E_INJURY_DATA];
static stock sBleedTick[MAX_PLAYERS];
static stock sInjurySaveTick[MAX_PLAYERS];
static stock bool:sPainShockApplied[MAX_PLAYERS];
static stock bool:sDeathHandled[MAX_PLAYERS];
static stock sLastFractureNoticeTick[MAX_PLAYERS];
static stock sMedicalSqlBuffer[1024];
static stock sLastMedicalCommandTick[MAX_PLAYERS];
static stock E_ARMOR_CLASS:sPlayerArmorClass[MAX_PLAYERS];
static stock Float:sPlayerHelmetDurability[MAX_PLAYERS];

// =============================================================================
//  3. ВНУТРЕННИЕ ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ (static stock)
// =============================================================================

static stock Internal_BleedingTypeToString(E_BLEEDING_TYPE:type, output[], len = sizeof(output))
{
    switch (type)
    {
        case BLEEDING_VENOUS:   format(output, len, "VENOUS");
        case BLEEDING_ARTERIAL: format(output, len, "ARTERIAL");
        default:                format(output, len, "NONE");
    }
    return 1;
}

static stock E_BLEEDING_TYPE:Internal_ParseBleedingType(const typeStr[])
{
    if (!strcmp(typeStr, "VENOUS", true))   return BLEEDING_VENOUS;
    if (!strcmp(typeStr, "ARTERIAL", true)) return BLEEDING_ARTERIAL;
    return BLEEDING_NONE;
}

static stock Internal_GetBleedingNameRu(E_BLEEDING_TYPE:type, output[], len = sizeof(output))
{
    switch (type)
    {
        case BLEEDING_VENOUS:   format(output, len, "венозна");
        case BLEEDING_ARTERIAL: format(output, len, "артеріальна");
        default:                format(output, len, "відсутня");
    }
    return 1;
}

static stock Internal_BuildFractureText(fractureFlags, output[], len = sizeof(output))
{
    output[0] = EOS;
    if (fractureFlags == 0)
    {
        format(output, len, "Немає");
        return 1;
    }

    if (fractureFlags & _:FRACTURE_LEFT_ARM)  strcat(output, "ліва рука;", len);
    if (fractureFlags & _:FRACTURE_RIGHT_ARM) strcat(output, "права рука;", len);
    if (fractureFlags & _:FRACTURE_LEFT_LEG)  strcat(output, "ліва нога;", len);
    if (fractureFlags & _:FRACTURE_RIGHT_LEG) strcat(output, "права нога;", len);
    if (fractureFlags & _:FRACTURE_RIBS)      strcat(output, "ребра;", len);

    if (output[0] == EOS)
    {
        format(output, len, "Немає");
    }
    return 1;
}

static stock Internal_ResetInjuries(playerid)
{
    sInjuries[playerid][E_INJ_HEAD_HP] = 100;
    sInjuries[playerid][E_INJ_TORSO_HP] = 100;
    sInjuries[playerid][E_INJ_LEFT_ARM_HP] = 100;
    sInjuries[playerid][E_INJ_RIGHT_ARM_HP] = 100;
    sInjuries[playerid][E_INJ_LEFT_LEG_HP] = 100;
    sInjuries[playerid][E_INJ_RIGHT_LEG_HP] = 100;
    sInjuries[playerid][E_INJ_BLEEDING] = BLEEDING_NONE;
    sInjuries[playerid][E_INJ_ARTERIAL_TIMER] = 0;
    sInjuries[playerid][E_INJ_PAIN_SHOCK] = false;
    sInjuries[playerid][E_INJ_TOURNIQUET] = false;
    sInjuries[playerid][E_INJ_FRACTURES] = 0;
    sBleedTick[playerid] = 0;
    sInjurySaveTick[playerid] = 0;
}

static stock Internal_ResetRuntime(playerid)
{
    sInjuries[playerid][E_INJ_LOADED] = false;
    sInjuries[playerid][E_INJ_LOADING] = false;
    sInjuries[playerid][E_INJ_CHAR_DB_ID] = 0;
    Internal_ResetInjuries(playerid);
    sPainShockApplied[playerid] = false;
    sDeathHandled[playerid] = false;
    sLastFractureNoticeTick[playerid] = 0;
    sLastMedicalCommandTick[playerid] = 0;
    sPlayerArmorClass[playerid] = ARMOR_CLASS_NONE;
    sPlayerHelmetDurability[playerid] = 0.0;
}

static stock Internal_SaveInjuries(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0;
    }
    if (!sInjuries[playerid][E_INJ_LOADED])
    {
        return 0;
    }

    new const charDbId = sInjuries[playerid][E_INJ_CHAR_DB_ID];
    if (charDbId <= 0 || !DB_IsConnected())
    {
        return 0;
    }

    new bleedingStr[16];
    Internal_BleedingTypeToString(sInjuries[playerid][E_INJ_BLEEDING], bleedingStr, sizeof(bleedingStr));

    format(sMedicalSqlBuffer, sizeof(sMedicalSqlBuffer),
        "{\"char_id\":%d,\"head_hp\":%d,\"torso_hp\":%d,\"left_arm_hp\":%d,\"right_arm_hp\":%d,\"left_leg_hp\":%d,\"right_leg_hp\":%d,\"bleeding_type\":\"%s\",\"arterial_timer_sec\":%d,\"pain_shock\":%s,\"fracture_flags\":%d}",
        charDbId,
        sInjuries[playerid][E_INJ_HEAD_HP],
        sInjuries[playerid][E_INJ_TORSO_HP],
        sInjuries[playerid][E_INJ_LEFT_ARM_HP],
        sInjuries[playerid][E_INJ_RIGHT_ARM_HP],
        sInjuries[playerid][E_INJ_LEFT_LEG_HP],
        sInjuries[playerid][E_INJ_RIGHT_LEG_HP],
        bleedingStr,
        sInjuries[playerid][E_INJ_ARTERIAL_TIMER],
        sInjuries[playerid][E_INJ_PAIN_SHOCK] ? ("true") : ("false"),
        sInjuries[playerid][E_INJ_FRACTURES]);

    DB_EnqueueDirtyQuery(DIRTY_ENTITY_INJURY, charDbId, sMedicalSqlBuffer);
    return 1;
}

static stock Internal_NotifyHud(playerid)
{
    CallLocalFunction("OnPlayerHudNeedsUpdate", "d", playerid);
}

static stock Internal_HealPlayer(playerid, Float:amount)
{
    if (!IsPlayerConnected(playerid) || amount <= 0.0)
    {
        return 0;
    }

    new const roleId = Character_GetRoleId(playerid);
    new Float:maxHp = 100.0;
    if (Roles_HasPerk(roleId, PERK_DRUG_BOOST_25X))
    {
        maxHp = 135.0;
    }
    else if (Roles_HasPerk(roleId, PERK_SILENT_PICKPOCKET))
    {
        maxHp = 85.0;
    }

    new Float:hp = 100.0;
    GetPlayerHealth(playerid, hp);
    hp += amount;
    if (hp > maxHp)
    {
        hp = maxHp;
    }
    SetPlayerHealth(playerid, hp);
    return 1;
}

static stock bool:Internal_HasItemInLayer1(playerid, def_id)
{
    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        return false;
    }

    new itemSlot = Storage_GetFirstItemSlot(layer1Slot);
    while (itemSlot != INVALID_STORAGE_ITEM_SLOT)
    {
        if (Storage_GetItemDefId(itemSlot) == def_id && Storage_GetItemAmount(itemSlot) > 0)
        {
            return true;
        }
        itemSlot = Storage_GetNextItemSlot(itemSlot);
    }
    return false;
}

static stock bool:Internal_ConsumeItem(playerid, def_id)
{
    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        return false;
    }

    new itemSlot = Storage_GetFirstItemSlot(layer1Slot);
    while (itemSlot != INVALID_STORAGE_ITEM_SLOT)
    {
        if (Storage_GetItemDefId(itemSlot) == def_id && Storage_GetItemAmount(itemSlot) > 0)
        {
            if (Storage_RemoveItem(layer1Slot, itemSlot, 1))
            {
                Survival_RecalculateEncumbrance(playerid);
                Internal_NotifyHud(playerid);
                return true;
            }
            return false;
        }
        itemSlot = Storage_GetNextItemSlot(itemSlot);
    }
    return false;
}

static stock Internal_RemoveAllItemsByDef(playerid, def_id)
{
    new storages[2];
    storages[0] = Character_GetLayer1Slot(playerid);
    storages[1] = Character_GetLayer2Slot(playerid);

    for (new stIdx = 0; stIdx < 2; stIdx++)
    {
        if (!Storage_IsValidSlot(storages[stIdx]))
        {
            continue;
        }
        new itemSlot = Storage_GetFirstItemSlot(storages[stIdx]);
        while (itemSlot != INVALID_STORAGE_ITEM_SLOT)
        {
            new const nextSlot = Storage_GetNextItemSlot(itemSlot);
            if (Storage_GetItemDefId(itemSlot) == def_id)
            {
                Storage_RemoveItem(storages[stIdx], itemSlot, Storage_GetItemAmount(itemSlot));
            }
            itemSlot = nextSlot;
        }
    }
}

static stock Internal_StartBleeding(playerid, E_BLEEDING_TYPE:type)
{
    if (type == BLEEDING_NONE || sInjuries[playerid][E_INJ_BLEEDING] == BLEEDING_ARTERIAL)
    {
        return 0;
    }
    if (sInjuries[playerid][E_INJ_BLEEDING] == type)
    {
        return 0;
    }

    sInjuries[playerid][E_INJ_BLEEDING] = type;
    sInjuries[playerid][E_INJ_TOURNIQUET] = false;
    sBleedTick[playerid] = 0;

    if (type == BLEEDING_ARTERIAL)
    {
        sInjuries[playerid][E_INJ_ARTERIAL_TIMER] = MED_ARTERIAL_DEATH_SECONDS;
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Медицина]: Артеріальна кровотеча! У вас 90 секунд, щоб накласти турнікет, інакше ви помрете.");
    }
    else
    {
        sInjuries[playerid][E_INJ_ARTERIAL_TIMER] = 0;
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "[Медицина]: Відкрилася венозна кровотеча. Перев'яжіть рану бинтом або аптечкою.");
    }

    Internal_SaveInjuries(playerid);
    Internal_NotifyHud(playerid);
    return 1;
}

static stock Internal_StopBleeding(playerid, bool:tourniquetApplied)
{
    sInjuries[playerid][E_INJ_BLEEDING] = BLEEDING_NONE;
    sInjuries[playerid][E_INJ_ARTERIAL_TIMER] = 0;
    sInjuries[playerid][E_INJ_TOURNIQUET] = tourniquetApplied;
    sBleedTick[playerid] = 0;
    Internal_SaveInjuries(playerid);
    Internal_NotifyHud(playerid);
    return 1;
}

static stock Internal_NotifyFracture(playerid, const bodyName[])
{
    new const nowTick = GetTickCount();
    if ((nowTick - sLastFractureNoticeTick[playerid]) < MED_FRACTURE_NOTIFY_COOLDOWN_MS)
    {
        return 0;
    }
    sLastFractureNoticeTick[playerid] = nowTick;

    new message[160];
    format(message, sizeof(message),
        "[Медицина]: У вас перелом (%s). Потрібна допомога хірурга (навичка Польової хірургії від 300).",
        bodyName);
    SendClientMessage(playerid, COLOR_UI_ERROR, message);
    return 1;
}

static stock Internal_DropHeldWeapon(playerid)
{
    // Phase 14: Tactical Stock (-25%) и Vertical Foregrip (-30%) снижают шанс выронить оружие при ранении руки
    if (random(100) >= Weapons_GetArmDropChancePercent(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "[Медицина]: Поранена рука тремтить, але тактичний приклад/руків'я допомогли втримати зброю!");
        return 0;
    }

    new const WEAPON:heldWeapon = GetPlayerWeapon(playerid);
    if (!Weapons_IsTrackedFirearm(_:heldWeapon))
    {
        return 0;
    }

    new const itemSlot = Weapons_GetItemSlot(playerid, heldWeapon, false);
    if (itemSlot == INVALID_STORAGE_ITEM_SLOT)
    {
        return 0;
    }

    new const srcStorage = Storage_GetItemStorageSlot(itemSlot);
    if (!Storage_IsValidSlot(srcStorage))
    {
        return 0;
    }

    new Float:x = 0.0, Float:y = 0.0, Float:z = 0.0;
    GetPlayerPos(playerid, x, y, z);

    new const dropSlot = Storage_CreateWorldDrop(
        x, y, z,
        GetPlayerInterior(playerid),
        GetPlayerVirtualWorld(playerid),
        Storage_GetItemDefId(itemSlot));
    if (!Storage_IsValidSlot(dropSlot))
    {
        return 0;
    }

    new const amount = Storage_GetItemAmount(itemSlot);
    if (Storage_TransferItem(playerid, srcStorage, itemSlot, dropSlot, amount, Character_GetId(playerid)) != STORAGE_RES_OK)
    {
        Storage_DestroyExpiredOrEmpty(dropSlot);
        return 0;
    }

    Character_SyncLayer1Weapons(playerid);
    Survival_RecalculateEncumbrance(playerid);

    SendClientMessage(playerid, COLOR_UI_ERROR,
        "[Медицина]: Від больового шоку та перелому руки ви впустили зброю на землю.");
    Internal_NotifyHud(playerid);
    return 1;
}

static stock Internal_ApplyBodyPartDamage(playerid, bodypart, Float:damage)
{
    new damageInt = floatround(damage);
    if (damageInt < 1)
    {
        damageInt = 1;
    }

    switch (bodypart)
    {
        case (_:BODY_PART_HEAD):
        {
            new zoneHp = sInjuries[playerid][E_INJ_HEAD_HP] - damageInt;
            if (zoneHp < 0) zoneHp = 0;
            sInjuries[playerid][E_INJ_HEAD_HP] = zoneHp;
        }
        case (_:BODY_PART_LEFT_ARM):
        {
            new zoneHp = sInjuries[playerid][E_INJ_LEFT_ARM_HP] - damageInt;
            if (zoneHp < 0) zoneHp = 0;
            sInjuries[playerid][E_INJ_LEFT_ARM_HP] = zoneHp;

            if (zoneHp < MED_FRACTURE_HP_THRESHOLD &&
                (sInjuries[playerid][E_INJ_FRACTURES] & _:FRACTURE_LEFT_ARM) == 0)
            {
                sInjuries[playerid][E_INJ_FRACTURES] |= _:FRACTURE_LEFT_ARM;
                Internal_NotifyFracture(playerid, "ліва рука");
                Internal_DropHeldWeapon(playerid);
            }
        }
        case (_:BODY_PART_RIGHT_ARM):
        {
            new zoneHp = sInjuries[playerid][E_INJ_RIGHT_ARM_HP] - damageInt;
            if (zoneHp < 0) zoneHp = 0;
            sInjuries[playerid][E_INJ_RIGHT_ARM_HP] = zoneHp;

            if (zoneHp < MED_FRACTURE_HP_THRESHOLD &&
                (sInjuries[playerid][E_INJ_FRACTURES] & _:FRACTURE_RIGHT_ARM) == 0)
            {
                sInjuries[playerid][E_INJ_FRACTURES] |= _:FRACTURE_RIGHT_ARM;
                Internal_NotifyFracture(playerid, "права рука");
                Internal_DropHeldWeapon(playerid);
            }
        }
        case (_:BODY_PART_LEFT_LEG):
        {
            new zoneHp = sInjuries[playerid][E_INJ_LEFT_LEG_HP] - damageInt;
            if (zoneHp < 0) zoneHp = 0;
            sInjuries[playerid][E_INJ_LEFT_LEG_HP] = zoneHp;

            if (zoneHp < MED_FRACTURE_HP_THRESHOLD &&
                (sInjuries[playerid][E_INJ_FRACTURES] & _:FRACTURE_LEFT_LEG) == 0)
            {
                sInjuries[playerid][E_INJ_FRACTURES] |= _:FRACTURE_LEFT_LEG;
                Internal_NotifyFracture(playerid, "ліва нога");
            }
        }
        case (_:BODY_PART_RIGHT_LEG):
        {
            new zoneHp = sInjuries[playerid][E_INJ_RIGHT_LEG_HP] - damageInt;
            if (zoneHp < 0) zoneHp = 0;
            sInjuries[playerid][E_INJ_RIGHT_LEG_HP] = zoneHp;

            if (zoneHp < MED_FRACTURE_HP_THRESHOLD &&
                (sInjuries[playerid][E_INJ_FRACTURES] & _:FRACTURE_RIGHT_LEG) == 0)
            {
                sInjuries[playerid][E_INJ_FRACTURES] |= _:FRACTURE_RIGHT_LEG;
                Internal_NotifyFracture(playerid, "права нога");
            }
        }
        default:
        {
            new zoneHp = sInjuries[playerid][E_INJ_TORSO_HP] - damageInt;
            if (zoneHp < 0) zoneHp = 0;
            sInjuries[playerid][E_INJ_TORSO_HP] = zoneHp;

            if (zoneHp < MED_RIBS_HP_THRESHOLD &&
                (sInjuries[playerid][E_INJ_FRACTURES] & _:FRACTURE_RIBS) == 0)
            {
                sInjuries[playerid][E_INJ_FRACTURES] |= _:FRACTURE_RIBS;
                Internal_NotifyFracture(playerid, "ребра");
            }
        }
    }

    Internal_SaveInjuries(playerid);
}

// =============================================================================
//  4. ПУБЛИЧНЫЙ API МЕДИЦИНЫ (Medical_*)
// =============================================================================

stock Medical_EnsureInjuriesLoaded(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !IsPlayerConnected(playerid))
    {
        return 0;
    }
    if (sInjuries[playerid][E_INJ_LOADED] || sInjuries[playerid][E_INJ_LOADING])
    {
        return 1;
    }
    if (!Character_IsLoaded(playerid))
    {
        return 0;
    }

    new const charDbId = Character_GetId(playerid);
    if (charDbId <= 0)
    {
        return 0;
    }

    Internal_ResetInjuries(playerid);
    sInjuries[playerid][E_INJ_CHAR_DB_ID] = charDbId;

    if (!DB_IsConnected())
    {
        sInjuries[playerid][E_INJ_LOADED] = true;
        return 1;
    }

    sInjuries[playerid][E_INJ_LOADING] = true;
    new endpoint[64];
    format(endpoint, sizeof(endpoint), "/characters/injuries?char_id=%d", charDbId);
    Engine_RequestAsync(
        playerid,
        Config_GetPlayerSessionToken(playerid),
        "GET",
        endpoint,
        "{}",
        "OnMedicalInjuriesLoaded",
        "dd",
        playerid,
        Config_GetPlayerSessionToken(playerid));
    return 1;
}

stock bool:Medical_IsBleeding(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return false;
    }
    return (sInjuries[playerid][E_INJ_BLEEDING] != BLEEDING_NONE);
}

stock E_BLEEDING_TYPE:Medical_GetBleedingType(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return BLEEDING_NONE;
    }
    return sInjuries[playerid][E_INJ_BLEEDING];
}

stock Medical_GetArterialSeconds(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0;
    }
    return sInjuries[playerid][E_INJ_ARTERIAL_TIMER];
}

stock Medical_GetFractureFlags(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0;
    }
    return sInjuries[playerid][E_INJ_FRACTURES];
}

stock bool:Medical_HasFracture(playerid, E_FRACTURE_FLAGS:flag)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return false;
    }
    return ((sInjuries[playerid][E_INJ_FRACTURES] & _:flag) != 0);
}

stock bool:Medical_IsPainShock(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return false;
    }
    return sInjuries[playerid][E_INJ_PAIN_SHOCK];
}

stock Medical_GetZoneHp(playerid, bodypart)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0;
    }
    switch (bodypart)
    {
        case (_:BODY_PART_HEAD):      return sInjuries[playerid][E_INJ_HEAD_HP];
        case (_:BODY_PART_LEFT_ARM):  return sInjuries[playerid][E_INJ_LEFT_ARM_HP];
        case (_:BODY_PART_RIGHT_ARM): return sInjuries[playerid][E_INJ_RIGHT_ARM_HP];
        case (_:BODY_PART_LEFT_LEG):  return sInjuries[playerid][E_INJ_LEFT_LEG_HP];
        case (_:BODY_PART_RIGHT_LEG): return sInjuries[playerid][E_INJ_RIGHT_LEG_HP];
    }
    return sInjuries[playerid][E_INJ_TORSO_HP];
}

// Вызывается из mod_survival перед списанием медицинского предмета
public Medical_CanUseMedicalItem(playerid, def_id)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 1;
    }
    if (!sInjuries[playerid][E_INJ_LOADED])
    {
        return 1;
    }

    if (sInjuries[playerid][E_INJ_BLEEDING] == BLEEDING_ARTERIAL)
    {
        if (def_id == ITEM_ID_BANDAGE || def_id == ITEM_ID_FIRST_AID_KIT)
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Медицина]: Бинт або аптечка не зупинять артеріальну кровотечу. Накладіть кровоспинний турнікет!");
            return 0;
        }
        if (def_id == ITEM_ID_SURGICAL_KIT && !sInjuries[playerid][E_INJ_TOURNIQUET])
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Медицина]: Перед хірургічною стабілізацією спершу накладіть турнікет!");
            return 0;
        }
    }
    return 1;
}

// Вызывается из mod_survival после успешного применения медицинского предмета
public Medical_OnItemUsed(playerid, def_id)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !sInjuries[playerid][E_INJ_LOADED])
    {
        return 0;
    }

    switch (def_id)
    {
        case ITEM_ID_BANDAGE:
        {
            if (sInjuries[playerid][E_INJ_BLEEDING] == BLEEDING_VENOUS)
            {
                Internal_StopBleeding(playerid, false);
                SendClientMessage(playerid, COLOR_UI_SUCCESS,
                    "[Медицина]: Ви зупинили венозну кровотечу стерильним бинтом.");
            }
        }
        case ITEM_ID_TOURNIQUET:
        {
            if (sInjuries[playerid][E_INJ_BLEEDING] != BLEEDING_NONE)
            {
                new const bool:wasArterial = (sInjuries[playerid][E_INJ_BLEEDING] == BLEEDING_ARTERIAL);
                Internal_StopBleeding(playerid, wasArterial);
                if (wasArterial)
                {
                    SendClientMessage(playerid, COLOR_UI_WARNING,
                        "[Медицина]: Турнікет накладено, кровотечу зупинено. Потрібна хірургічна стабілізація (Польова хірургія 300+).");
                }
                else
                {
                    SendClientMessage(playerid, COLOR_UI_SUCCESS,
                        "[Медицина]: Ви наклали турнікет і зупинили кровотечу.");
                }
            }
        }
        case ITEM_ID_FIRST_AID_KIT:
        {
            if (sInjuries[playerid][E_INJ_BLEEDING] == BLEEDING_VENOUS)
            {
                Internal_StopBleeding(playerid, false);
                SendClientMessage(playerid, COLOR_UI_SUCCESS,
                    "[Медицина]: Ви зупинили кровотечу та обробили рану аптечкою.");
            }
        }
        case ITEM_ID_SURGICAL_KIT:
        {
            if (Skills_Get(playerid, SKILL_SURGERY) >= MED_SURGERY_SKILL_REQUIRED)
            {
                Internal_StopBleeding(playerid, false);
                sInjuries[playerid][E_INJ_FRACTURES] = 0;
                Internal_SaveInjuries(playerid);
                SendClientMessage(playerid, COLOR_UI_SUCCESS,
                    "[Медицина]: Ви провели польову операцію: кровотечу зупинено, переломи зафіксовано.");
            }
            else
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Медицина]: Для хірургічної стабілізації потрібна навичка Польової хірургії не нижче 300.");
            }
        }
        case ITEM_ID_MORPHINE_SYRINGE, ITEM_ID_HARD_DRUG_METH, ITEM_ID_WEED_PACK:
        {
            if (sInjuries[playerid][E_INJ_PAIN_SHOCK])
            {
                sInjuries[playerid][E_INJ_PAIN_SHOCK] = false;
                sPainShockApplied[playerid] = false;
                SetPlayerDrunkLevel(playerid, 0);
                Internal_SaveInjuries(playerid);
                SendClientMessage(playerid, COLOR_UI_SUCCESS,
                    "[Медицина]: Больовий шок знято. Дія препарату тимчасова.");
            }
        }
    }

    Internal_NotifyHud(playerid);
    return 1;
}

stock E_ARMOR_CLASS:Medical_GetArmorClass(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return ARMOR_CLASS_NONE;
    }
    return sPlayerArmorClass[playerid];
}

stock Float:Medical_GetHelmetDurability(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0.0;
    }
    return sPlayerHelmetDurability[playerid];
}

public Medical_EquipBodyArmor(playerid, armor_class, Float:durability)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !Character_IsLoaded(playerid))
    {
        return 0;
    }
    if (durability <= 0.0)
    {
        durability = 100.0;
    }

    new const roleId = Character_GetRoleId(playerid);
    new Float:maxPool = 100.0;
    switch (E_ARMOR_CLASS:armor_class)
    {
        case ARMOR_CLASS_II:   maxPool = 65.0;
        case ARMOR_CLASS_IIIA: maxPool = 100.0;
        case ARMOR_CLASS_IV:   maxPool = 150.0;
        default:               maxPool = 100.0;
    }

    new Float:targetArmour = (durability / 100.0) * maxPool;
    if (Roles_HasPerk(roleId, PERK_ARMOR_BONUS_20))
    {
        targetArmour *= 1.20;
    }

    sPlayerArmorClass[playerid] = E_ARMOR_CLASS:armor_class;
    SetPlayerArmour(playerid, (targetArmour > 100.0) ? 100.0 : targetArmour);

    switch (E_ARMOR_CLASS:armor_class)
    {
        case ARMOR_CLASS_II:
        {
            SendClientMessage(playerid, COLOR_UI_SUCCESS,
                "[Броня]: Одягнено прихований кевларовий жилет (Клас II, тримає 9x19 мм / картеч; під одягом).");
        }
        case ARMOR_CLASS_IV:
        {
            SendClientMessage(playerid, COLOR_UI_SUCCESS,
                "[Броня]: Одягнено важку керамічну броню (Клас IV, тримає 5.45 / 5.56 / 7.62x39).");
        }
        default:
        {
            SendClientMessage(playerid, COLOR_UI_SUCCESS,
                "[Броня]: Одягнено тактичний плитник (Клас IIIA, високий захист від пістолетів/ПП, гасить гвинтівкові).");
        }
    }
    Internal_NotifyHud(playerid);
    return 1;
}

public Medical_EquipBallisticHelmet(playerid, Float:durability)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !Character_IsLoaded(playerid))
    {
        return 0;
    }
    if (durability < 10.0)
    {
        durability = 100.0;
    }
    sPlayerHelmetDurability[playerid] = durability;
    SendClientMessage(playerid, COLOR_UI_SUCCESS,
        "[Броня]: Одягнено балістичний шолом (захищає голову від пістолетних куль та уламків).");
    Internal_NotifyHud(playerid);
    return 1;
}

public Medical_ApplyExplosionTrauma(
    playerid,
    attackerid,
    Float:distance_m,
    Float:lethal_radius_m,
    Float:shrapnel_radius_m,
    explosive_mass_g)
{
    #pragma unused attackerid
    if (playerid < 0 || playerid >= MAX_PLAYERS || !Character_IsLoaded(playerid))
    {
        return 0;
    }
    if (distance_m > shrapnel_radius_m || shrapnel_radius_m <= 0.1)
    {
        return 0;
    }

    Medical_EnsureInjuriesLoaded(playerid);

    new Float:blastDamage = 0.0;
    if (distance_m <= lethal_radius_m)
    {
        // Эпицентр ударной волны: мгновенная летальная баротравма (125..220 HP)
        blastDamage = 135.0 + (float(explosive_mass_g) / 250.0);
    }
    else
    {
        // Зона разлета осколков и ударной волны (до 300 м): квадратично-линейное затухание
        new const Float:span = (shrapnel_radius_m - lethal_radius_m);
        new Float:ratio = 1.0 - ((distance_m - lethal_radius_m) / ((span > 1.0) ? span : 1.0));
        if (ratio < 0.05)
        {
            ratio = 0.05;
        }
        blastDamage = 95.0 * ratio;
    }

    // Бронежилет и шлем поглощают часть осколков
    new Float:armour = 0.0;
    GetPlayerArmour(playerid, armour);
    if (armour > 0.0 && distance_m > (lethal_radius_m * 0.6))
    {
        new Float:absorbRatio = 0.45;
        if (sPlayerArmorClass[playerid] == ARMOR_CLASS_IV)
        {
            absorbRatio = 0.65;
        }
        else if (sPlayerArmorClass[playerid] == ARMOR_CLASS_II)
        {
            absorbRatio = 0.30;
        }
        new Float:absorbed = blastDamage * absorbRatio;
        if (absorbed > armour)
        {
            absorbed = armour;
        }
        armour -= absorbed;
        blastDamage -= absorbed;
        SetPlayerArmour(playerid, armour);
        if (armour <= 0.1)
        {
            sPlayerArmorClass[playerid] = ARMOR_CLASS_NONE;
        }
    }

    if (sPlayerHelmetDurability[playerid] > 0.0)
    {
        sPlayerHelmetDurability[playerid] -= 25.0;
        if (sPlayerHelmetDurability[playerid] < 0.0)
        {
            sPlayerHelmetDurability[playerid] = 0.0;
        }
        blastDamage *= 0.85;
    }

    new Float:hp = 100.0;
    GetPlayerHealth(playerid, hp);
    new Float:newHp = hp - blastDamage;
    if (newHp < 0.0)
    {
        newHp = 0.0;
    }

    Internal_ApplyBodyPartDamage(playerid, _:BODY_PART_TORSO, blastDamage);
    if (blastDamage > 40.0)
    {
        Internal_StartBleeding(playerid, BLEEDING_ARTERIAL);
    }
    else if (blastDamage > 18.0)
    {
        Internal_StartBleeding(playerid, BLEEDING_VENOUS);
    }

    // Контузия и звон в ушах от ударной волны (у Ветерана длится вдвое дольше)
    new const roleId = Character_GetRoleId(playerid);
    if (!Roles_HasPerk(roleId, PERK_SHOCK_IMMUNE))
    {
        sInjuries[playerid][E_INJ_PAIN_SHOCK] = true;
        new const drunkLevel = Roles_HasPerk(roleId, PERK_RIFLE_WEAR_MINUS_30) ? 7000 : 4000;
        SetPlayerDrunkLevel(playerid, drunkLevel);
    }

    SetPlayerHealth(playerid, newHp);
    Internal_SaveInjuries(playerid);
    Internal_NotifyHud(playerid);

    new msg[192];
    format(msg, sizeof(msg),
        "[Вибух]: Ураження вибуховою хвилею та уламками на %.1f м (заряд: %.1f кг, шкода: %.0f HP)!",
        distance_m, float(explosive_mass_g) / 1000.0, blastDamage);
    SendClientMessage(playerid, COLOR_UI_ERROR, msg);
    return 1;
}

stock Medical_ShowTriageDialog(viewerid, targetid)
{
    if (viewerid < 0 || viewerid >= MAX_PLAYERS || targetid < 0 || targetid >= MAX_PLAYERS)
    {
        return 0;
    }
    Medical_EnsureInjuriesLoaded(targetid);
    if (!sInjuries[targetid][E_INJ_LOADED])
    {
        SendClientMessage(viewerid, COLOR_UI_WARNING,
            "[Медицина]: Медкарта пацієнта ще завантажується. Повторіть команду за мить.");
        return 0;
    }

    new targetName[MAX_PLAYER_NAME + 1];
    Character_GetRpName(targetid, targetName, sizeof(targetName));

    new bleedingName[32];
    Internal_GetBleedingNameRu(sInjuries[targetid][E_INJ_BLEEDING], bleedingName, sizeof(bleedingName));

    new fractureText[96];
    Internal_BuildFractureText(sInjuries[targetid][E_INJ_FRACTURES], fractureText, sizeof(fractureText));

    new title[144];
    format(title, sizeof(title), "Медичний огляд: %s", targetName);

    new body[1400];
    format(body, sizeof(body),
        "{FFC800}Зональні ушкодження:{FFFFFF}\n" \
        "- Голова: %d%%\n" \
        "- Торс: %d%%\n" \
        "- Ліва рука: %d%%\n" \
        "- Права рука: %d%%\n" \
        "- Ліва нога: %d%%\n" \
        "- Права нога: %d%%\n\n" \
        "{FFC800}Клінічна картина:{FFFFFF}\n" \
        "- Кровотеча: %s\n" \
        "- До смерті: %d сек.\n" \
        "- Турнікет накладено: %s\n" \
        "- Больовий шок: %s\n" \
        "- Переломи: %s\n\n" \
        "{90A4AE}Лікування: /treat [id]. При артеріальній кровотечі потрібен турнікет, потім хірургічний набір.{FFFFFF}",
        sInjuries[targetid][E_INJ_HEAD_HP],
        sInjuries[targetid][E_INJ_TORSO_HP],
        sInjuries[targetid][E_INJ_LEFT_ARM_HP],
        sInjuries[targetid][E_INJ_RIGHT_ARM_HP],
        sInjuries[targetid][E_INJ_LEFT_LEG_HP],
        sInjuries[targetid][E_INJ_RIGHT_LEG_HP],
        bleedingName,
        sInjuries[targetid][E_INJ_ARTERIAL_TIMER],
        sInjuries[targetid][E_INJ_TOURNIQUET] ? ("Так") : ("Ні"),
        sInjuries[targetid][E_INJ_PAIN_SHOCK] ? ("Так") : ("Ні"),
        fractureText);

    ShowPlayerDialog(viewerid, DIALOG_MEDICAL_TRIAGE, DIALOG_STYLE_MSGBOX, title, body, "Зрозуміло", "");
    return 1;
}

stock Medical_ApplyCharacterKill(playerid, actor_char_id, const reason[])
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !Character_IsLoaded(playerid))
    {
        return 0;
    }

    new const charDbId = Character_GetId(playerid);
    if (charDbId <= 0)
    {
        return 0;
    }

    new victimName[MAX_PLAYER_NAME + 1];
    Character_GetRpName(playerid, victimName, sizeof(victimName));

    Internal_RemoveAllItemsByDef(playerid, ITEM_ID_WEAPON_LICENSE);
    Internal_RemoveAllItemsByDef(playerid, ITEM_ID_BANK_CARD);

    if (DB_IsConnected())
    {
        new escReason[192];
        Bridge_EscapeJson(reason, escReason, sizeof(escReason));
        format(sMedicalSqlBuffer, sizeof(sMedicalSqlBuffer),
            "{\"target_char_id\":%d,\"actor_char_id\":%d,\"admin_account_id\":0,\"reason\":\"%s\"}",
            charDbId,
            (actor_char_id > 0) ? actor_char_id : charDbId,
            escReason);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/characters/ck", sMedicalSqlBuffer);
    }

    new details[255];
    format(details, sizeof(details),
        "Permanent death of the character %s (ID %d). Reason: %s. Bank accounts and licenses were cancelled.",
        victimName, charDbId, reason);
    Audit_Log((actor_char_id > 0) ? actor_char_id : charDbId, "CHARACTER_KILL", "CHARACTER", "CHARACTER",
        0, 1, details);

    SendClientMessage(playerid, COLOR_UI_ERROR,
        "[Остаточна смерть]: Ваш персонаж загинув назавжди. Банківські рахунки та ліцензії анульовано.");

    defer Medical_CkKickTimer(playerid, Config_GetPlayerSessionToken(playerid));
    return 1;
}

// =============================================================================
//  5. АСИНХРОННЫЕ КОЛБЕКИ МЕДИЦИНЫ (forward / public)
// =============================================================================

forward OnMedicalInjuriesLoaded(playerid, sessionToken);
public OnMedicalInjuriesLoaded(playerid, sessionToken)
{
    if (!Config_ValidatePlayerToken(playerid, sessionToken))
    {
        return 0;
    }

    sInjuries[playerid][E_INJ_LOADING] = false;

    // Игрок погиб до завершения загрузки: запоздавший ответ БД не должен
    // вернуть сброшенные травмы и запустить кровотечение у трупа.
    if (sDeathHandled[playerid])
    {
        sInjuries[playerid][E_INJ_LOADED] = true;
        return 1;
    }

    new const rows = Bridge_RespArraySize("rows");
    if (!Bridge_RespOk() || rows <= 0)
    {
        sInjuries[playerid][E_INJ_LOADED] = true;
        Internal_SaveInjuries(playerid);
        return 1;
    }

    new bleedingStr[16];
    sInjuries[playerid][E_INJ_HEAD_HP] = Bridge_RespArrayGetInt("rows", 0, "head_hp", 100);
    sInjuries[playerid][E_INJ_TORSO_HP] = Bridge_RespArrayGetInt("rows", 0, "torso_hp", 100);
    sInjuries[playerid][E_INJ_LEFT_ARM_HP] = Bridge_RespArrayGetInt("rows", 0, "left_arm_hp", 100);
    sInjuries[playerid][E_INJ_RIGHT_ARM_HP] = Bridge_RespArrayGetInt("rows", 0, "right_arm_hp", 100);
    sInjuries[playerid][E_INJ_LEFT_LEG_HP] = Bridge_RespArrayGetInt("rows", 0, "left_leg_hp", 100);
    sInjuries[playerid][E_INJ_RIGHT_LEG_HP] = Bridge_RespArrayGetInt("rows", 0, "right_leg_hp", 100);
    Bridge_RespArrayGetString("rows", 0, "bleeding_type", bleedingStr, sizeof(bleedingStr));
    sInjuries[playerid][E_INJ_ARTERIAL_TIMER] = Bridge_RespArrayGetInt("rows", 0, "arterial_timer_sec", 0);
    new const painShockInt = Bridge_RespArrayGetInt("rows", 0, "pain_shock", 0);
    sInjuries[playerid][E_INJ_FRACTURES] = Bridge_RespArrayGetInt("rows", 0, "fracture_flags", 0);

    sInjuries[playerid][E_INJ_BLEEDING] = Internal_ParseBleedingType(bleedingStr);
    sInjuries[playerid][E_INJ_PAIN_SHOCK] = (painShockInt != 0);
    sInjuries[playerid][E_INJ_LOADED] = true;

    if (sInjuries[playerid][E_INJ_BLEEDING] == BLEEDING_ARTERIAL)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Медицина]: Вашу медкарту завантажено. У вас активна артеріальна кровотеча!");
        if (sInjuries[playerid][E_INJ_ARTERIAL_TIMER] <= 0)
        {
            sInjuries[playerid][E_INJ_ARTERIAL_TIMER] = MED_ARTERIAL_DEATH_SECONDS;
        }
    }
    return 1;
}

// =============================================================================
//  6. ХУКИ СИСТЕМНЫХ СОБЫТИЙ (y_hooks)
// =============================================================================

hook OnPlayerConnect(playerid)
{
    Internal_ResetRuntime(playerid);
    return 1;
}

hook OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason
    Internal_SaveInjuries(playerid);
    Internal_ResetRuntime(playerid);
    return 1;
}

hook OnPlayerSpawn(playerid)
{
    sDeathHandled[playerid] = false;
    sPainShockApplied[playerid] = false;
    sLastFractureNoticeTick[playerid] = 0;
    Medical_EnsureInjuriesLoaded(playerid);
    return 1;
}

// Phase 14: Серверная калибровая баллистика, классы бронежилетов (II / IIIA / IV), баллистический шлем и взрывчатка
hook OnPlayerTakeDamage(playerid, issuerid, Float:amount, WEAPON:weaponid, bodypart)
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (amount <= 0.0)
    {
        return 1;
    }

    // Захист ув'язнених у СІЗО/в'язниці від летальної шкоди при провалі крізь підлогу інтер'єру
    if ((_:weaponid == 54 || issuerid == INVALID_PLAYER_ID) &&
        Character_GetJailSecondsLeft(playerid) > 0 &&
        CallLocalFunction("Justice_GuardJailedVoidOrFall", "d", playerid) != 0)
    {
        return ~0;
    }

    Medical_EnsureInjuriesLoaded(playerid);

    new const wid = _:weaponid;
    new const roleId = Character_GetRoleId(playerid);

    // 1. Взрывчатка и гранаты (Frag Grenade ID 16, Satchel/Explosion ID 39/51, RPG ID 35, HS Rocket ID 36):
    // Масштабируем радиус ударной волны и осколков по массе ВВ (Phase 14.3)
    if (wid == 16 || wid == 35 || wid == 36 || wid == 39 || wid == 51)
    {
        new explosiveMassG = 400; // Frag Grenade 0.4 kg -> 35m
        if (wid == 35)      explosiveMassG = 2200; // PG-7V Rocket 2.2 kg
        else if (wid == 36) explosiveMassG = 3000; // FIM-92 Missile 3.0 kg
        else if (wid == 39 || wid == 51) explosiveMassG = 3000; // Satchel Charge 3.0 kg

        new Float:px = 0.0, Float:py = 0.0, Float:pz = 0.0;
        GetPlayerPos(playerid, px, py, pz);
        Medical_ApplyExplosionTrauma(
            playerid,
            issuerid,
            2.5,
            (explosiveMassG <= 500) ? 9.0 : 25.0,
            (explosiveMassG <= 500) ? 35.0 : 90.0,
            explosiveMassG);
        return ~0;
    }

    // 2. Определение калибра, дистанции и установленных модификаций оружия стрелка
    new caliberDefId = 0;
    new shooterWeaponDefId = 0;
    new shooterModMask = 0;
    new Float:shotDistanceM = 10.0;

    if (issuerid != INVALID_PLAYER_ID && IsPlayerConnected(issuerid) && Character_IsLoaded(issuerid))
    {
        shotDistanceM = Utils_GetDistanceBetweenPlayers(issuerid, playerid);
        new const shooterItemSlot = Weapons_GetItemSlot(issuerid, weaponid, false);
        if (Storage_IsValidItemSlot(shooterItemSlot))
        {
            shooterWeaponDefId = Storage_GetItemDefId(shooterItemSlot);
            shooterModMask = Storage_GetItemMetaInt1(shooterItemSlot);
            caliberDefId = Item_GetCaliberDefIdForWeapon(shooterWeaponDefId);
        }
    }

    if (caliberDefId == 0)
    {
        switch (wid)
        {
            case 22, 23, 28, 29, 32: caliberDefId = ITEM_ID_AMMO_9X19;
            case 24:                 caliberDefId = ITEM_ID_AMMO_50AE;
            case 25, 26, 27:         caliberDefId = ITEM_ID_AMMO_12GAUGE;
            case 30:                 caliberDefId = (shooterWeaponDefId == ITEM_ID_WEAPON_AK74) ? ITEM_ID_AMMO_545X39 : ITEM_ID_AMMO_762X39;
            case 31, 38:             caliberDefId = ITEM_ID_AMMO_556X45;
            case 33, 34:             caliberDefId = ITEM_ID_AMMO_762X51;
        }
    }

    // 3. Расчет базового урона по калибру (Phase 14.3)
    new Float:baseDamage = amount;
    new bool:isHighVelocityRifle = false;
    new bool:isArmorPiercingSniper = false;
    new bool:highArterialChance = false;
    new bool:highLimbFracture = false;

    switch (caliberDefId)
    {
        case ITEM_ID_AMMO_9X19:
        {
            baseDamage = 24.0;
        }
        case ITEM_ID_AMMO_50AE:
        {
            baseDamage = 48.0;
            highLimbFracture = true;
        }
        case ITEM_ID_AMMO_12GAUGE:
        {
            // 12 Gauge Buckshot: 8 картечин x 14 HP = 112 HP вблизи, резкое падение > 35м
            if (shotDistanceM <= 8.0)
            {
                baseDamage = 112.0;
            }
            else if (shotDistanceM <= 20.0)
            {
                baseDamage = 72.0;
            }
            else if (shotDistanceM <= 35.0)
            {
                baseDamage = 38.0;
            }
            else
            {
                baseDamage = 12.0;
            }
            highLimbFracture = true;
        }
        case ITEM_ID_AMMO_545X39:
        {
            baseDamage = 42.0;
            isHighVelocityRifle = true;
            highArterialChance = true;
        }
        case ITEM_ID_AMMO_556X45:
        {
            baseDamage = 48.0;
            isHighVelocityRifle = true;
            highArterialChance = true;
        }
        case ITEM_ID_AMMO_762X39:
        {
            baseDamage = 55.0;
            isHighVelocityRifle = true;
            highLimbFracture = true;
        }
        case ITEM_ID_AMMO_762X51:
        {
            baseDamage = 90.0;
            isHighVelocityRifle = true;
            isArmorPiercingSniper = true;
            highArterialChance = true;
            highLimbFracture = true;
        }
    }

    // Эффективная дальность: 4x Optical Scope увеличивает дистанцию без падения урона на 35%
    new Float:effectiveRangeM = 45.0;
    if (isHighVelocityRifle)
    {
        effectiveRangeM = 85.0;
    }
    if (isArmorPiercingSniper)
    {
        effectiveRangeM = 160.0;
    }
    if (shooterModMask & _:WEAPON_MOD_OPTICAL_SCOPE)
    {
        effectiveRangeM *= 1.35;
    }
    if (caliberDefId != 0 && caliberDefId != ITEM_ID_AMMO_12GAUGE && shotDistanceM > effectiveRangeM)
    {
        baseDamage *= 0.78;
    }

    // Перк «Сектант»: -50% урона от огня (огнемет и коктейль Молотова)
    if (Roles_HasPerk(roleId, PERK_FIRE_RESIST_50) && (wid == 18 || wid == 37))
    {
        baseDamage *= 0.50;
    }

    new Float:finalDamage = baseDamage;
    new Float:injuryDamage = baseDamage;

    // 4. Попадание в голову (Head = 9) и механика Ballistic Helmet (ID 113)
    if (bodypart == (_:BODY_PART_HEAD))
    {
        if (sPlayerHelmetDurability[playerid] > 0.0)
        {
            // Высокоскоростные винтовочные калибры (5.45, 5.56, 7.62) пробивают шлем на близкой дистанции (< 45м), а 7.62x51 — всегда
            new const bool:riflePenetratesHelmet = isArmorPiercingSniper || (isHighVelocityRifle && shotDistanceM <= 45.0);
            if (!riflePenetratesHelmet)
            {
                // Шлем останавливает пистолетную пулю / картечь / винтовочную пулю на излете: контузия вместо смерти
                sPlayerHelmetDurability[playerid] -= 45.0;
                if (sPlayerHelmetDurability[playerid] <= 0.0)
                {
                    sPlayerHelmetDurability[playerid] = 0.0;
                    SendClientMessage(playerid, COLOR_UI_ERROR,
                        "[Шолом]: Балістичний шолом врятував вас від влучання в голову, але розлетівся від удару!");
                }
                else
                {
                    SendClientMessage(playerid, COLOR_UI_WARNING,
                        "[Шолом]: Балістичний шолом відбив влучання в голову! Ви отримали сильний струс мозку.");
                }
                finalDamage = 18.0;
                injuryDamage = 22.0;
                if (!Roles_HasPerk(roleId, PERK_SHOCK_IMMUNE))
                {
                    sInjuries[playerid][E_INJ_PAIN_SHOCK] = true;
                    SetPlayerDrunkLevel(playerid, 4500);
                }
            }
            else
            {
                sPlayerHelmetDurability[playerid] = 0.0;
                finalDamage = 200.0;
                injuryDamage = 100.0;
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Шолом]: Високошвидкісна гвинтівкова куля пробила ваш балістичний шолом!");
            }
        }
        else if (caliberDefId > 0)
        {
            // Незащищенная голова при попадании пули — мгновенный летальный исход
            finalDamage = 200.0;
            injuryDamage = 100.0;
        }
        else
        {
            finalDamage *= MED_HEAD_MULTIPLIER;
            injuryDamage *= MED_HEAD_MULTIPLIER;
        }
    }
    else
    {
        // Зональные множители для торса и конечностей
        if (bodypart >= (_:BODY_PART_LEFT_ARM) && bodypart <= (_:BODY_PART_RIGHT_LEG))
        {
            finalDamage *= 0.65;
            if (highLimbFracture)
            {
                injuryDamage *= 1.45;
            }
        }

        // 5. Многоклассовая баллистическая защита торса (Class II, Class IIIA, Class IV)
        new Float:armour = 0.0;
        GetPlayerArmour(playerid, armour);
        if (armour > 0.0 && (bodypart == (_:BODY_PART_TORSO) || bodypart == (_:BODY_PART_GROIN)))
        {
            if (sPlayerArmorClass[playerid] == ARMOR_CLASS_NONE)
            {
                sPlayerArmorClass[playerid] = ARMOR_CLASS_IIIA;
            }

            new Float:absorbRatio = 0.65;
            new Float:armorWearMult = 1.0;

            switch (sPlayerArmorClass[playerid])
            {
                case ARMOR_CLASS_II:
                {
                    // Class II (Concealed Kevlar): держит 9x19 и дробь (75%), слабо держит винтовки (25%)
                    if (isArmorPiercingSniper)      { absorbRatio = 0.10; armorWearMult = 1.8; }
                    else if (isHighVelocityRifle)   { absorbRatio = 0.25; armorWearMult = 1.4; }
                    else                            { absorbRatio = 0.75; armorWearMult = 0.9; }
                }
                case ARMOR_CLASS_IIIA:
                {
                    // Class IIIA (Tactical Plate Carrier): отлично держит пистолеты/.50 AE (85%), средне винтовки (55%)
                    if (isArmorPiercingSniper)      { absorbRatio = 0.25; armorWearMult = 1.5; }
                    else if (isHighVelocityRifle)   { absorbRatio = 0.55; armorWearMult = 1.1; }
                    else                            { absorbRatio = 0.85; armorWearMult = 0.75; }
                }
                case ARMOR_CLASS_IV:
                {
                    // Class IV (Heavy Ceramic Armor): держит 5.45/5.56/7.62x39 (90%), пробивается 7.62x51 NATO (45%)
                    if (isArmorPiercingSniper)      { absorbRatio = 0.45; armorWearMult = 1.35; }
                    else if (isHighVelocityRifle)   { absorbRatio = 0.88; armorWearMult = 0.80; }
                    else                            { absorbRatio = 0.95; armorWearMult = 0.50; }
                }
                default:
                {
                    absorbRatio = 0.65;
                    armorWearMult = 1.0;
                }
            }

            new Float:absorbed = finalDamage * absorbRatio;
            new Float:armorLoss = absorbed * armorWearMult;
            if (armorLoss > armour)
            {
                absorbed = armour / armorWearMult;
                armour = 0.0;
                sPlayerArmorClass[playerid] = ARMOR_CLASS_NONE;
            }
            else
            {
                armour -= armorLoss;
            }

            finalDamage -= absorbed;
            injuryDamage -= (absorbed * 0.80);
            SetPlayerArmour(playerid, armour);
        }
    }

    if (finalDamage < 0.0)
    {
        finalDamage = 0.0;
    }
    if (injuryDamage < 1.0)
    {
        injuryDamage = 1.0;
    }

    new Float:hp = 100.0;
    GetPlayerHealth(playerid, hp);
    new Float:newHp = hp - finalDamage;

    // Выстрел в голову без шлема — гарантированная мгновенная смерть
    if (bodypart == (_:BODY_PART_HEAD) && caliberDefId > 0 && finalDamage >= 100.0)
    {
        newHp = 0.0;
    }

    Internal_ApplyBodyPartDamage(playerid, bodypart, injuryDamage);

    // 6. Кровотечения: 5.56x45mm / 5.45x39mm / 7.62x51mm имеют повышенный шанс артериального кровотечения
    new Float:arterialThreshold = MED_BLEEDING_DAMAGE_THRESHOLD_ARTERIAL;
    if (highArterialChance)
    {
        arterialThreshold = 34.0;
    }

    if (finalDamage > arterialThreshold)
    {
        Internal_StartBleeding(playerid, BLEEDING_ARTERIAL);
    }
    else if (finalDamage > MED_BLEEDING_DAMAGE_THRESHOLD_VENOUS || (highArterialChance && finalDamage >= 18.0))
    {
        Internal_StartBleeding(playerid, BLEEDING_VENOUS);
    }

    // Болевой шок (кроме роли с иммунитетом)
    if (!Roles_HasPerk(roleId, PERK_SHOCK_IMMUNE) &&
        (finalDamage >= MED_PAIN_SHOCK_THRESHOLD || bodypart == (_:BODY_PART_HEAD)))
    {
        sInjuries[playerid][E_INJ_PAIN_SHOCK] = true;
    }

    // Роль «Качок-Вышибала»: сбивает с ног ударом кулака
    if (issuerid != INVALID_PLAYER_ID && Character_IsLoaded(issuerid) &&
        wid == 0 && Roles_HasPerk(Character_GetRoleId(issuerid), PERK_HIGH_METABOLISM))
    {
        ApplyAnimation(playerid, "PED", "FALL_back", 4.1, false, true, true, false, 1200, SYNC_ALL);
    }

    if (newHp < 0.0)
    {
        newHp = 0.0;
    }
    SetPlayerHealth(playerid, newHp);

    Internal_SaveInjuries(playerid);
    Internal_NotifyHud(playerid);

    // Полностью блокируем нативный урон и дальнейшие хуки: HP рассчитан сервером
    return ~0;
}

// Обробка смерті гравця (PK): створення CORPSE_LOOT, перенесення 100% PLAYER_LAYER1 та примусовий спавн у лікарні All Saints
stock Medical_HandlePlayerKill(playerid, killerid = INVALID_PLAYER_ID, reason = 0)
{
    #pragma unused killerid

    if (playerid < 0 || playerid >= MAX_PLAYERS || !Character_IsLoaded(playerid))
    {
        return 0;
    }
    if (sDeathHandled[playerid])
    {
        return 0;
    }

    new Float:x = 0.0, Float:y = 0.0, Float:z = 0.0;
    GetPlayerPos(playerid, x, y, z);

    // Якщо ув'язнений провалився крізь підлогу камери (Z < -15.0 або нижче камери) — повертаємо в камеру без PK/CK
    if (Character_GetJailSecondsLeft(playerid) > 0 &&
        (reason == 54 || z < -15.0 || (z > 100.0 && z < 980.0)))
    {
        Internal_ResetInjuries(playerid);
        sInjuries[playerid][E_INJ_LOADED] = true;
        Internal_SaveInjuries(playerid);
        sPainShockApplied[playerid] = false;
        SetPlayerDrunkLevel(playerid, 0);
        defer Medical_HospitalRespawn(playerid, Config_GetPlayerSessionToken(playerid));
        return 1;
    }

    sDeathHandled[playerid] = true;
    Medical_EnsureInjuriesLoaded(playerid);

    new victimName[MAX_PLAYER_NAME + 1];
    Character_GetRpName(playerid, victimName, sizeof(victimName));

    new const corpseSlot = Storage_CreateCorpseLoot(
        Character_GetId(playerid),
        victimName,
        x, y, z,
        GetPlayerInterior(playerid),
        GetPlayerVirtualWorld(playerid),
        TTL_CORPSE_LOOT_SECONDS);

    new movedItems = 0;
    if (Storage_IsValidSlot(corpseSlot))
    {
        new const layer1Slot = Character_GetLayer1Slot(playerid);
        if (Storage_IsValidSlot(layer1Slot))
        {
            movedItems = Storage_TransferAllItems(layer1Slot, corpseSlot, Character_GetId(playerid));
            if (movedItems <= 0)
            {
                SendClientMessage(playerid, COLOR_UI_WARNING,
                    "[Смерть]: Зовнішній шар вашого інвентарю був порожнім.");
            }
        }
    }
    else
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Смерть]: Не вдалося створити контейнер трупа. Зверніться до адміністрації.");
    }

    Character_SyncLayer1Weapons(playerid);

    Internal_ResetInjuries(playerid);
    sInjuries[playerid][E_INJ_LOADED] = true;
    Internal_SaveInjuries(playerid);
    sPainShockApplied[playerid] = false;
    sPlayerArmorClass[playerid] = ARMOR_CLASS_NONE;
    sPlayerHelmetDurability[playerid] = 0.0;
    SetPlayerDrunkLevel(playerid, 0);

    // Гарантуємо спавн у лікарні All Saints (1177.3, -1323.9, 14.1, interior=0, vw=0) у hook OnPlayerSpawn
    Character_SetRespawnAtHospital(playerid, true);

    new pkDetails[192];
    format(pkDetails, sizeof(pkDetails),
        "Player Kill (PK): moved %d items from PLAYER_LAYER1 to CORPSE_LOOT; respawn set to All Saints Hospital",
        movedItems);
    Audit_Log(Character_GetId(playerid), "PLAYER_KILL", "PLAYER_LAYER1", "CORPSE_LOOT",
        0, movedItems, pkDetails);

    SendClientMessage(playerid, COLOR_UI_ERROR,
        "[Смерть]: Ви загинули (PK). Усі предмети зовнішнього шару залишаться в тілі на 20 хвилин.");
    SendClientMessage(playerid, COLOR_UI_INFO,
        "[Смерть]: Документи, телефон, банківська картка та одяг у Шарі 2 збережені. Ви опритомнієте біля лікарні All Saints.");

    defer Medical_HospitalRespawn(playerid, Config_GetPlayerSessionToken(playerid));
    return 1;
}

hook OnPlayerDeath(playerid, killerid, reason)
{
    Medical_HandlePlayerKill(playerid, killerid, reason);
    return 1;
}

// =============================================================================
//  7. ТАЙМЕРЫ КРОВОТЕЧЕНИЙ, БОЛИ И РЕСПАВНА (y_timers)
// =============================================================================

timer Medical_CkKickTimer[2000](playerid, expectedToken)
{
    if (!Config_ValidatePlayerToken(playerid, expectedToken))
    {
        return;
    }
    Kick(playerid);
}

timer Medical_HospitalRespawn[3500](playerid, expectedToken)
{
    if (!Config_ValidatePlayerToken(playerid, expectedToken))
    {
        return;
    }
    if (!Character_IsLoaded(playerid))
    {
        return;
    }
    if (GetPlayerState(playerid) == PLAYER_STATE_WASTED)
    {
        SpawnPlayer(playerid);
    }
    Internal_NotifyHud(playerid);
}

task Medical_SecondTask[1000]()
{
    if (Main_IsServerShuttingDown())
    {
        return;
    }

    foreach (new playerid : Player)
    {
        if (!Character_IsLoaded(playerid) || !sInjuries[playerid][E_INJ_LOADED])
        {
            continue;
        }

        new const PLAYER_STATE:playerState = GetPlayerState(playerid);
        if (playerState == PLAYER_STATE_NONE || playerState == PLAYER_STATE_WASTED ||
            playerState == PLAYER_STATE_SPECTATING)
        {
            continue;
        }

        new Float:hp = 100.0;
        GetPlayerHealth(playerid, hp);
        if (hp <= 0.0)
        {
            continue;
        }

        new Float:damage = 0.0;

        if (sInjuries[playerid][E_INJ_BLEEDING] == BLEEDING_VENOUS)
        {
            sBleedTick[playerid]++;
            if ((sBleedTick[playerid] % MED_VENOUS_INTERVAL_SEC) == 0)
            {
                damage += MED_VENOUS_DAMAGE;
            }
        }
        else if (sInjuries[playerid][E_INJ_BLEEDING] == BLEEDING_ARTERIAL)
        {
            sBleedTick[playerid]++;
            if ((sBleedTick[playerid] % MED_ARTERIAL_INTERVAL_SEC) == 0)
            {
                damage += MED_ARTERIAL_DAMAGE;
            }

            if (sInjuries[playerid][E_INJ_ARTERIAL_TIMER] > 0)
            {
                sInjuries[playerid][E_INJ_ARTERIAL_TIMER]--;

                if (sInjuries[playerid][E_INJ_ARTERIAL_TIMER] == MED_ARTERIAL_WARNING_SECONDS)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR,
                        "[Медицина]: До смерті від артеріальної кровотечі залишилося 30 секунд! Негайно накладіть турнікет!");
                }

                if (sInjuries[playerid][E_INJ_ARTERIAL_TIMER] <= 0)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR,
                        "[Медицина]: Артеріальна кровотеча виявилася смертельною. Ви стекли кров'ю.");
                    SetPlayerHealth(playerid, 0.0);
                    continue;
                }
            }
        }

        if (damage > 0.0)
        {
            new Float:newHp = hp - damage;
            if (newHp < 0.0)
            {
                newHp = 0.0;
            }
            SetPlayerHealth(playerid, newHp);
        }

        if (sInjuries[playerid][E_INJ_PAIN_SHOCK] && !sPainShockApplied[playerid])
        {
            sPainShockApplied[playerid] = true;
            SetPlayerDrunkLevel(playerid, 3500);
            SendClientMessage(playerid, COLOR_UI_WARNING,
                "[Медицина]: Больовий шок. Руки тремтять, зображення пливе. Використайте шприц-тюбик морфіну.");
        }

        sInjurySaveTick[playerid]++;
        if ((sInjurySaveTick[playerid] % MED_INJURY_SAVE_INTERVAL_SEC) == 0)
        {
            Internal_SaveInjuries(playerid);
        }

        if ((sBleedTick[playerid] % 10) == 0)
        {
            Internal_NotifyHud(playerid);
        }
    }
}

// =============================================================================
//  8. БЛОКИРОВКА БЕГА И ПРЫЖКОВ ПРИ ПЕРЕЛОМЕ НОГ
// =============================================================================

timer Medical_LegFractureJumpBlock[250](playerid, expectedToken)
{
    if (!Config_ValidatePlayerToken(playerid, expectedToken))
    {
        return;
    }
    if (Character_IsLoaded(playerid))
    {
        TogglePlayerControllable(playerid, true);
    }
}

hook OnPlayerKeyStateChange(playerid, KEY:newkeys, KEY:oldkeys)
{
    #pragma unused oldkeys

    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }

    new const fractureFlags = sInjuries[playerid][E_INJ_FRACTURES];
    if ((fractureFlags & (_:FRACTURE_LEFT_LEG | _:FRACTURE_RIGHT_LEG)) == 0)
    {
        return 1;
    }

    if ((newkeys & KEY_SPRINT) && GetPlayerState(playerid) == PLAYER_STATE_ONFOOT)
    {
        ApplyAnimation(playerid, "PED", "WALK_player", 4.1, false, true, true, false, 600, SYNC_ALL);
        Internal_NotifyFracture(playerid, "нога");
    }

    if ((newkeys & KEY_JUMP) && GetPlayerState(playerid) == PLAYER_STATE_ONFOOT)
    {
        TogglePlayerControllable(playerid, false);
        defer Medical_LegFractureJumpBlock(playerid, Config_GetPlayerSessionToken(playerid));
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Медицина]: Зламана нога не дозволяє стрибати. Дочекайтеся допомоги хірурга.");
    }
    return 1;
}

// =============================================================================
//  9. КОМАНДЫ МЕДИЦИНСКОГО ОСМОТРА, ЛЕЧЕНИЯ И ДОБРОВОЛЬНОГО CK
// =============================================================================

static stock Internal_ParseTarget(playerid, const params[], &targetid)
{
    targetid = playerid;
    if (params[0] == EOS)
    {
        return 1;
    }

    new const parsedId = strval(params);
    if (parsedId < 0 || parsedId >= MAX_PLAYERS || !IsPlayerConnected(parsedId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Медицина]: Вказаного гравця не знайдено на сервері.");
        return 0;
    }
    targetid = parsedId;
    return 1;
}

static stock bool:Internal_CheckMedicalCommandCooldown(playerid)
{
    new const nowTick = GetTickCount();
    if ((nowTick - sLastMedicalCommandTick[playerid]) < 400)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Медицина]: Не так швидко. Зачекайте мить.");
        return false;
    }
    sLastMedicalCommandTick[playerid] = nowTick;
    return true;
}

CMD:triage(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Медицина]: Ваш персонаж ще не завантажений.");
        return 1;
    }
    if (!Internal_CheckMedicalCommandCooldown(playerid))
    {
        return 1;
    }

    new targetid = playerid;
    if (!Internal_ParseTarget(playerid, params, targetid))
    {
        return 1;
    }
    if (!Character_IsLoaded(targetid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Медицина]: Персонаж вказаного гравця ще не завантажений.");
        return 1;
    }
    if (targetid != playerid && Utils_GetDistanceBetweenPlayers(playerid, targetid) > STORAGE_INTERACT_DISTANCE)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Медицина]: Пацієнт занадто далеко (максимум 3.5 метра).");
        return 1;
    }

    Medical_ShowTriageDialog(playerid, targetid);
    return 1;
}

CMD:treat(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Медицина]: Ваш персонаж ще не завантажений.");
        return 1;
    }
    if (!Internal_CheckMedicalCommandCooldown(playerid))
    {
        return 1;
    }

    new targetid = playerid;
    if (!Internal_ParseTarget(playerid, params, targetid))
    {
        return 1;
    }
    if (!Character_IsLoaded(targetid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Медицина]: Персонаж вказаного гравця ще не завантажений.");
        return 1;
    }
    if (targetid != playerid && Utils_GetDistanceBetweenPlayers(playerid, targetid) > STORAGE_INTERACT_DISTANCE)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Медицина]: Пацієнт занадто далеко (максимум 3.5 метра).");
        return 1;
    }

    // Лечение другого человека требует базового навыка первой помощи
    // либо наличия профессиональной аптечки в Слое 1.
    if (targetid != playerid &&
        Skills_Get(playerid, SKILL_FIRST_AID) < 100 &&
        !Internal_HasItemInLayer1(playerid, ITEM_ID_FIRST_AID_KIT))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Медицина]: Для лікування інших потрібна навичка Першої допомоги 100+ або аптечка.");
        return 1;
    }

    Medical_EnsureInjuriesLoaded(targetid);
    if (!sInjuries[targetid][E_INJ_LOADED])
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Медицина]: Медкарта пацієнта ще завантажується.");
        return 1;
    }

    new Float:targetHp = 100.0;
    GetPlayerHealth(targetid, targetHp);
    if (targetHp <= 0.0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Медицина]: Пацієнт мертвий. Звичайні ліки йому вже не допоможуть.");
        return 1;
    }

    new bool:treatmentApplied = false;
    new bool:surgeryApplied = false;
    new const doctorCharId = Character_GetId(playerid);

    // 1. Артериальное кровотечение: сначала жгут, затем хирургическая стабилизация
    if (sInjuries[targetid][E_INJ_BLEEDING] == BLEEDING_ARTERIAL)
    {
        if (!sInjuries[targetid][E_INJ_TOURNIQUET])
        {
            if (Internal_ConsumeItem(playerid, ITEM_ID_TOURNIQUET))
            {
                Internal_StopBleeding(targetid, true);
                treatmentApplied = true;
                SendClientMessage(playerid, COLOR_UI_SUCCESS,
                    "[Медицина]: Ви наклали турнікет. Кровотечу зупинено.");
                if (targetid != playerid)
                {
                    SendClientMessage(targetid, COLOR_UI_INFO,
                        "[Медицина]: Вам наклали турнікет. Потрібна хірургічна стабілізація.");
                }
            }
            else
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Медицина]: Для зупинки артеріальної кровотечі потрібен турнікет!");
            }
        }

        if (sInjuries[targetid][E_INJ_TOURNIQUET])
        {
            if (Skills_Get(playerid, SKILL_SURGERY) < MED_SURGERY_SKILL_REQUIRED)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Медицина]: Для хірургічної стабілізації потрібна навичка Польової хірургії не нижче 300.");
            }
            else if (Internal_ConsumeItem(playerid, ITEM_ID_SURGICAL_KIT))
            {
                Internal_StopBleeding(targetid, false);
                sInjuries[targetid][E_INJ_FRACTURES] = 0;
                Internal_SaveInjuries(targetid);
                Internal_HealPlayer(targetid, 50.0);
                treatmentApplied = true;
                surgeryApplied = true;
                Skills_Add(playerid, SKILL_SURGERY, 8);
                SendClientMessage(playerid, COLOR_UI_SUCCESS,
                    "[Медицина]: Ви стабілізували пацієнта хірургічним набором. Судинну кровотечу повністю зупинено.");
                if (targetid != playerid)
                {
                    SendClientMessage(targetid, COLOR_UI_SUCCESS,
                        "[Медицина]: Хірург стабілізував ваш стан і відновив здоров'я.");
                }
            }
            else
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Медицина]: Для стабілізації потрібен польовий хірургічний набір.");
            }
        }
    }
    // 2. Венозное кровотечение: бинт или аптечка
    else if (sInjuries[targetid][E_INJ_BLEEDING] == BLEEDING_VENOUS)
    {
        if (Internal_ConsumeItem(playerid, ITEM_ID_BANDAGE))
        {
            Internal_StopBleeding(targetid, false);
            Internal_HealPlayer(targetid, 15.0);
            treatmentApplied = true;
            SendClientMessage(playerid, COLOR_UI_SUCCESS,
                "[Медицина]: Ви перев'язали венозну кровотечу стерильним бинтом.");
        }
        else if (Internal_ConsumeItem(playerid, ITEM_ID_FIRST_AID_KIT))
        {
            Internal_StopBleeding(targetid, false);
            Internal_HealPlayer(targetid, 45.0);
            treatmentApplied = true;
            SendClientMessage(playerid, COLOR_UI_SUCCESS,
                "[Медицина]: Ви зупинили кровотечу та обробили рану аптечкою.");
        }
        else
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Медицина]: Щоб зупинити венозну кровотечу, потрібен бинт або аптечка.");
        }
    }

    // 3. Болевой шок: шприц с морфином
    if (sInjuries[targetid][E_INJ_PAIN_SHOCK])
    {
        if (Internal_ConsumeItem(playerid, ITEM_ID_MORPHINE_SYRINGE))
        {
            sInjuries[targetid][E_INJ_PAIN_SHOCK] = false;
            sPainShockApplied[targetid] = false;
            SetPlayerDrunkLevel(targetid, 0);
            Internal_SaveInjuries(targetid);
            treatmentApplied = true;
            SendClientMessage(playerid, COLOR_UI_SUCCESS,
                "[Медицина]: Ви зняли больовий шок пацієнта шприц-тюбиком морфіну.");
        }
    }

    // 4. Переломы: хирургический набор и навык SURGERY >= 300
    if (sInjuries[targetid][E_INJ_FRACTURES] != 0 && !surgeryApplied)
    {
        if (Skills_Get(playerid, SKILL_SURGERY) < MED_SURGERY_SKILL_REQUIRED)
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Медицина]: Переломи може лікувати лише хірург із навичкою Польової хірургії 300+.");
        }
        else if (Internal_ConsumeItem(playerid, ITEM_ID_SURGICAL_KIT))
        {
            sInjuries[targetid][E_INJ_FRACTURES] = 0;
            Internal_SaveInjuries(targetid);
            Internal_HealPlayer(targetid, 30.0);
            treatmentApplied = true;
            surgeryApplied = true;
            Skills_Add(playerid, SKILL_SURGERY, 8);
            SendClientMessage(playerid, COLOR_UI_SUCCESS,
                "[Медицина]: Ви виконали хірургічну фіксацію переломів. Пацієнт може нормально рухатися.");
        }
        else
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Медицина]: Для фіксації переломів потрібен польовий хірургічний набір.");
        }
    }

    if (!treatmentApplied)
    {
        if (sInjuries[targetid][E_INJ_BLEEDING] == BLEEDING_NONE &&
            sInjuries[targetid][E_INJ_FRACTURES] == 0 &&
            !sInjuries[targetid][E_INJ_PAIN_SHOCK])
        {
            SendClientMessage(playerid, COLOR_UI_INFO,
                "[Медицина]: У пацієнта немає травм, що потребують негайного лікування.");
        }
        else
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Медицина]: У вашому інвентарі немає відповідних медикаментів для лікування цих травм.");
        }
        return 1;
    }

    Skills_Add(playerid, SKILL_FIRST_AID, 3);

    new details[255];
    new targetName[MAX_PLAYER_NAME + 1];
    Character_GetRpName(targetid, targetName, sizeof(targetName));
    format(details, sizeof(details),
        "Medical care for patient %s (ID %d). Surgery: %s.",
        targetName, Character_GetId(targetid), surgeryApplied ? ("Yes") : ("No"));
    Audit_Log(doctorCharId, "MEDICAL_TREAT", "CHARACTER", "CHARACTER", 0, 0, details);

    Internal_NotifyHud(targetid);
    return 1;
}

CMD:ck(playerid, params[])
{
    #pragma unused params

    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Остаточна смерть]: Ваш персонаж ще не завантажений.");
        return 1;
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_MEDICAL_CK_CONFIRM,
        DIALOG_STYLE_INPUT,
        "{FF4444}Остаточна смерть персонажа (CK)",
        "УВАГА! Ця дія незворотна.\n\n" \
        "Персонажа буде видалено назавжди: банківські рахунки та ліцензії буде анульовано,\n" \
        "і зайти за цього персонажа більше не вийде.\n\n" \
        "Для підтвердження введіть слово: CONFIRM",
        "Померти назавжди",
        "Скасувати");
    return 1;
}

hook OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    #pragma unused listitem

    switch (dialogid)
    {
        case DIALOG_MEDICAL_TRIAGE:
        {
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_MEDICAL_CK_CONFIRM:
        {
            if (!response)
            {
                SendClientMessage(playerid, COLOR_UI_INFO,
                    "[Остаточна смерть]: Ви відмовилися від процедури CK. Персонажа збережено.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (strcmp(inputtext, "CONFIRM", true) != 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Остаточна смерть]: Невірне підтвердження. Введіть слово CONFIRM великими літерами.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            Medical_ApplyCharacterKill(playerid, 0, "Voluntary permanent death by command /ck");
            return Y_HOOKS_BREAK_RETURN_1;
        }
    }
    return Y_HOOKS_CONTINUE_RETURN_0;
}

// =============================================================================
//  10. ИНИЦИАЛИЗАЦИЯ И САМОПРОВЕРКА (hook OnGameModeInit)
// =============================================================================

hook OnGameModeInit()
{
    for (new playerid = 0; playerid < MAX_PLAYERS; playerid++)
    {
        Internal_ResetRuntime(playerid);
    }

    printf("%s [Systems/Medical] Zone Trauma, PK/CK and Bleeding Module initialized (Arterial Bleeding Threshold: %d sec).",
        SERVER_LOG_PREFIX, MED_ARTERIAL_DEATH_SECONDS);
    return 1;
}
