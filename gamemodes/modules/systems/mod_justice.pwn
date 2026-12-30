/*
 * =============================================================================
 *  SAN ANDREAS RP — 100-рівневий розшук, СІЗО, судові вироки та Warrant Decay
 *  Файл:      gamemodes/modules/systems/mod_justice.pwn
 *  Пункт:     ROADMAP [7.3, 17.2] — Двоетапний арешт (СІЗО -> Суд) і Void Guard
 *  Кодування: Windows-1251 (CP1251) без BOM
 * =============================================================================
 */

#if defined _mod_justice_included
    #endinput
#endif
#define _mod_justice_included

#include <YSI_Coding\y_hooks>

forward bool:Admin_HasJailOverride(playerid);

// =============================================================================
//  1. КОНСТАНТИ ПРАВОСУДДЯ, СІЗО, СУДОВИХ СТРОКІВ ТА VOID GUARD
// =============================================================================

#define JUSTICE_MAX_WANTED_LEVEL                (100)
#define JUSTICE_SENTENCE_SECONDS_PER_LEVEL      (3600)
#define JUSTICE_DECAY_ACTIVE_SECONDS            (3600)
#define JUSTICE_AFK_THRESHOLD_MS                (15000)
#define JUSTICE_COMMAND_COOLDOWN_MS             (500)
#define JUSTICE_ARREST_COOLDOWN_MS              (1500)
#define JUSTICE_LABOR_COOLDOWN_MS               (60000)
#define JUSTICE_LABOR_REDUCTION_SECONDS         (180)
#define JUSTICE_ARREST_DISTANCE                 (4.0)
#define JUSTICE_KPZ_BOOKING_RADIUS              (12.0)
#define JUSTICE_KPZ_MIN_SECONDS                 (300)
#define JUSTICE_KPZ_MAX_SECONDS                 (3600)
#define JUSTICE_KPZ_SECONDS_PER_WANTED          (180)
#define JUSTICE_STATE_PRISON_MIN_MINUTES        (15)
#define JUSTICE_STATE_PRISON_MAX_MINUTES        (240)
#define JUSTICE_SUPERMAX_MIN_MINUTES            (60)
#define JUSTICE_SUPERMAX_MAX_MINUTES            (480)
#define JUSTICE_CELL_FREEZE_MS                  (1500)
#define JUSTICE_VOID_FALL_Z                     (-15.0)
#define JUSTICE_DAILY_JOB_SKILL_GAIN            (1)
#define ROLE_ID_GUNRUNNER                       (16)
#define ROLE_ID_DEPUTY_SON                      (25)

#define TOTAL_KPZ_BOOKING_ZONES                 (12)
#define DIALOG_JUSTICE_INFO                     (1600)

// =============================================================================
//  2. СТРУКТУРИ СТАНУ, ЗОН СІЗО ТА КООРДИНАТИ КАМЕР (static stock)
// =============================================================================

enum E_KPZ_BOOKING_ZONE
{
    E_KBZ_FACILITY_ID,
    E_KBZ_TITLE[40],
    Float:E_KBZ_X,
    Float:E_KBZ_Y,
    Float:E_KBZ_Z,
    E_KBZ_INTERIOR,
    E_KBZ_VW,
    bool:E_KBZ_CREATE_LABEL
};

static stock sJusticeLastCommandTick[MAX_PLAYERS];
static stock sJusticeLastLaborTick[MAX_PLAYERS];
static stock sJusticeLastArrestTick[MAX_PLAYERS];
static stock sJusticeLastVoidReseatTick[MAX_PLAYERS];
static stock bool:sJusticeCellFreezeActive[MAX_PLAYERS];

static stock STREAMER_TAG_AREA:sKpzBookingAreas[TOTAL_KPZ_BOOKING_ZONES];
static stock STREAMER_TAG_3D_TEXT_LABEL:sKpzBookingLabels[TOTAL_KPZ_BOOKING_ZONES];

// Реальні координати всередині колізійних камер інтер'єрів GTA SA (без провалу в порожнечу):
// [0] СІЗО (LSPD Interior 6, камера №1)
// [1] В'язниця штату (LVPD Interior 3, тюремний блок)
// [2] Федеральна в'язниця суворого режиму (SFPD Interior 10, нижній блок камер)
static stock const Float:sJailPositions[3][3] =
{
    { 264.63,  77.57, 1001.04 },
    { 197.66, 174.46, 1003.03 },
    { 219.50, 110.59,  999.02 }
};

static stock const sJailInteriorIds[3] = { 6, 3, 10 };
static stock const sJailVirtualWorlds[3] = { 0, 0, 0 };

static stock const Float:sReleasePositions[3][3] =
{
    { 1544.7, -1667.9, 13.6 },
    { 2290.2,  2429.5, 10.8 },
    { -1605.5,  716.2, 12.9 }
};

static stock const sKpzBookingZones[TOTAL_KPZ_BOOKING_ZONES][E_KPZ_BOOKING_ZONE] =
{
    // Інтер'єрні зони камер СІЗО та чергових стійок (vw = -1 підтримує vw=0 та ORG_HQ 10000+prop_id)
    { 1, "Відділок LSPD (камери СІЗО)",     264.50,    77.50, 1001.04,  6, -1, true  },
    { 1, "Відділок LSPD (чергова частина)", 246.78,    63.90, 1003.64,  6, -1, true  },
    { 2, "Відділок SFPD (камери СІЗО)",     219.50,   114.00,  999.02, 10, -1, true  },
    { 2, "Відділок SFPD (чергова частина)", 246.37,   109.24, 1003.21, 10, -1, true  },
    { 3, "Відділок LVPD (камери СІЗО)",     197.66,   170.20, 1003.03,  3, -1, true  },
    { 3, "Відділок LVPD (чергова частина)", 288.74,   169.35, 1007.17,  3, -1, true  },
    { 5, "Командний центр FBI (СІЗО)",      384.80,   173.80, 1008.38,  3, -1, true  },

    // Зовнішні приймальні шлюзи та чергові частини поліцейських відділків (interior = 0, vw = 0)
    { 1, "Відділок LSPD (приймальня СІЗО)", 1554.90, -1675.60,  16.20,  0,  0, true  },
    { 1, "Гаражний шлюз СІЗО LSPD",         1568.60, -1690.50,   5.90,  0,  0, true  },
    { 2, "Відділок SFPD (приймальня СІЗО)",-1605.50,   710.80,  13.90,  0,  0, true  },
    { 3, "Відділок LVPD (приймальня СІЗО)", 2287.00,  2431.80,  10.80,  0,  0, true  },
    { 4, "Штаб шерифа SASD (СІЗО)",          627.60,  -571.80,  17.90,  0,  0, true  }
};

// =============================================================================
//  3. ВНУТРІШНІ ДОПОМІЖНІ ФУНКЦІЇ (static stock)
// =============================================================================

static stock Internal_GetJailIndex(E_JAIL_TYPE:jail_type)
{
    switch (jail_type)
    {
        case JAIL_TYPE_NONE:             return -1;
        case JAIL_TYPE_KPZ:              return 0;
        case JAIL_TYPE_STATE_PRISON:     return 1;
        case JAIL_TYPE_FEDERAL_SUPERMAX: return 2;
    }
    return -1;
}

static stock Internal_GetJailTitleRu(E_JAIL_TYPE:jail_type, output[], len = sizeof(output))
{
    switch (jail_type)
    {
        case JAIL_TYPE_KPZ:              format(output, len, "СІЗО поліцейського відділку");
        case JAIL_TYPE_STATE_PRISON:     format(output, len, "В'язниця штату");
        case JAIL_TYPE_FEDERAL_SUPERMAX: format(output, len, "Федеральна в'язниця суворого режиму");
        default:                         format(output, len, "Виправна установа");
    }
    return 1;
}

static stock Internal_FormatSentence(seconds, output[], len = sizeof(output))
{
    if (seconds <= 0)
    {
        format(output, len, "0 хв.");
        return 1;
    }
    new const hours = seconds / 3600;
    new const minutes = (seconds % 3600) / 60;
    new const remSec = seconds % 60;
    if (hours > 0 && minutes > 0)
    {
        format(output, len, "%d год. %d хв.", hours, minutes);
    }
    else if (hours > 0)
    {
        format(output, len, "%d год.", hours);
    }
    else if (minutes > 0)
    {
        format(output, len, "%d хв. %d сек.", minutes, remSec);
    }
    else
    {
        format(output, len, "%d сек.", remSec);
    }
    return 1;
}

static stock bool:Internal_ParseNonNegativeInt(const input[], &outValue)
{
    outValue = 0;
    new i = 0;
    new const len = strlen(input);
    while (i < len && (input[i] == ' ' || input[i] == '\t'))
    {
        i++;
    }
    if (i >= len)
    {
        return false;
    }
    new digits = 0;
    while (i < len && input[i] >= '0' && input[i] <= '9')
    {
        if (outValue > 200000000)
        {
            return false;
        }
        outValue = (outValue * 10) + (input[i] - '0');
        i++;
        digits++;
    }
    while (i < len && (input[i] == ' ' || input[i] == '\t'))
    {
        i++;
    }
    return (digits > 0 && i == len);
}

static stock bool:Internal_NextSpaceToken(const src[], &idx, dest[], destLen = sizeof(dest))
{
    dest[0] = EOS;
    new const totalLen = strlen(src);
    while (idx < totalLen && (src[idx] == ' ' || src[idx] == '\t'))
    {
        idx++;
    }
    if (idx >= totalLen)
    {
        return false;
    }
    new outPos = 0;
    while (idx < totalLen && src[idx] != ' ' && src[idx] != '\t' && outPos < (destLen - 1))
    {
        dest[outPos++] = src[idx++];
    }
    dest[outPos] = EOS;
    while (idx < totalLen && src[idx] != ' ' && src[idx] != '\t')
    {
        idx++;
    }
    return (outPos > 0);
}

static stock Internal_ParseWarrantParams(const params[], &targetid, &levels, reason[], reasonLen)
{
    targetid = -1;
    levels = 0;
    reason[0] = EOS;

    new idx = 0;
    new tokTarget[24], tokLevels[24];
    if (!Internal_NextSpaceToken(params, idx, tokTarget, sizeof(tokTarget)) ||
        !Internal_ParseNonNegativeInt(tokTarget, targetid))
    {
        targetid = -1;
        return 0;
    }
    if (!Internal_NextSpaceToken(params, idx, tokLevels, sizeof(tokLevels)) ||
        !Internal_ParseNonNegativeInt(tokLevels, levels))
    {
        return 0;
    }

    new const len = strlen(params);
    while (idx < len && (params[idx] == ' ' || params[idx] == '\t'))
    {
        idx++;
    }
    if (idx < len)
    {
        format(reason, reasonLen, "%s", params[idx]);
    }
    else
    {
        format(reason, reasonLen, "Рішення співробітника правоохоронних органів");
    }
    return 1;
}

// Перевірка повноважень співробітника LSPD (2), SFPD (3), LVPD (4), SASD (5) або FBI (9) на службі
static stock bool:Internal_IsOnDutyPoliceOrFbi(playerid)
{
    if (!Character_IsLoaded(playerid) || !Character_IsAlive(playerid))
    {
        return false;
    }
    if (Survival_IsCuffed(playerid) || Character_GetJailSecondsLeft(playerid) > 0)
    {
        return false;
    }
    new const orgId = Character_GetOrgId(playerid);
    if (orgId != 2 && orgId != 3 && orgId != 4 && orgId != 5 && orgId != 9)
    {
        return false;
    }
    return (Organizations_GetPlayerRankOrder(playerid) >= 1 && Organizations_CanActInLegalField(orgId));
}

static stock bool:Internal_IsLawEnforcementActor(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        return false;
    }
    new const orgId = Character_GetOrgId(playerid);
    if (orgId <= 0)
    {
        return false;
    }
    if (Organizations_GetPlayerRankOrder(playerid) < 2)
    {
        return false;
    }
    return Organizations_CanActInLegalField(orgId);
}

// Судові повноваження: суддя Уряду штату (ORG_GOVERNMENT, ранг >= 3 + FLAG_ISSUE_WARRANTS) або ADMIN_PERM_PLAYER_JAIL
static stock bool:Internal_HasJudicialAuthority(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        return false;
    }
    if (Admin_HasJailOverride(playerid))
    {
        return true;
    }
    new const orgId = Character_GetOrgId(playerid);
    if (orgId == ORG_GOVERNMENT_DB_ID &&
        Organizations_GetPlayerRankOrder(playerid) >= 3 &&
        Organizations_CanActInLegalField(ORG_GOVERNMENT_DB_ID))
    {
        return true;
    }
    return false;
}

static stock bool:Internal_IsPlayerInsideKpzZoneIndex(playerid, zoneIndex)
{
    if (zoneIndex < 0 || zoneIndex >= TOTAL_KPZ_BOOKING_ZONES)
    {
        return false;
    }
    new const pInt = GetPlayerInterior(playerid);
    new const pVw = GetPlayerVirtualWorld(playerid);
    if (pInt != sKpzBookingZones[zoneIndex][E_KBZ_INTERIOR])
    {
        return false;
    }
    if (sKpzBookingZones[zoneIndex][E_KBZ_VW] != -1 && pVw != sKpzBookingZones[zoneIndex][E_KBZ_VW])
    {
        return false;
    }
    if (sKpzBookingAreas[zoneIndex] != STREAMER_TAG_AREA:0 &&
        IsPlayerInDynamicArea(playerid, sKpzBookingAreas[zoneIndex]))
    {
        return true;
    }
    new Float:px = 0.0, Float:py = 0.0, Float:pz = 0.0;
    GetPlayerPos(playerid, px, py, pz);
    return (Utils_GetDistance3D(
        px, py, pz,
        sKpzBookingZones[zoneIndex][E_KBZ_X],
        sKpzBookingZones[zoneIndex][E_KBZ_Y],
        sKpzBookingZones[zoneIndex][E_KBZ_Z]) <= JUSTICE_KPZ_BOOKING_RADIUS);
}

static stock Internal_FindSharedKpzFacility(actorid, targetid)
{
    if (GetPlayerInterior(actorid) != GetPlayerInterior(targetid) ||
        GetPlayerVirtualWorld(actorid) != GetPlayerVirtualWorld(targetid))
    {
        return 0;
    }
    for (new i = 0; i < TOTAL_KPZ_BOOKING_ZONES; i++)
    {
        if (Internal_IsPlayerInsideKpzZoneIndex(actorid, i) &&
            Internal_IsPlayerInsideKpzZoneIndex(targetid, i))
        {
            return sKpzBookingZones[i][E_KBZ_FACILITY_ID];
        }
    }
    // Додаткова підтримка польового офісу FBI (-2442.2, 502.3, 30.1) у зовнішньому світі
    if (GetPlayerInterior(actorid) == 0 && GetPlayerVirtualWorld(actorid) == 0)
    {
        new Float:ax, Float:ay, Float:az, Float:tx, Float:ty, Float:tz;
        GetPlayerPos(actorid, ax, ay, az);
        GetPlayerPos(targetid, tx, ty, tz);
        if (Utils_GetDistance3D(ax, ay, az, -2442.2, 502.3, 30.1) <= JUSTICE_KPZ_BOOKING_RADIUS &&
            Utils_GetDistance3D(tx, ty, tz, -2442.2, 502.3, 30.1) <= JUSTICE_KPZ_BOOKING_RADIUS)
        {
            return 5;
        }
    }
    return 0;
}

static stock Internal_CreateKpzBookingAreas()
{
    new labelText[192];
    for (new i = 0; i < TOTAL_KPZ_BOOKING_ZONES; i++)
    {
        sKpzBookingAreas[i] = CreateDynamicSphere(
            sKpzBookingZones[i][E_KBZ_X],
            sKpzBookingZones[i][E_KBZ_Y],
            sKpzBookingZones[i][E_KBZ_Z],
            JUSTICE_KPZ_BOOKING_RADIUS,
            sKpzBookingZones[i][E_KBZ_VW],
            sKpzBookingZones[i][E_KBZ_INTERIOR]);

        if (sKpzBookingZones[i][E_KBZ_CREATE_LABEL])
        {
            format(labelText, sizeof(labelText),
                "{FFC800}%s{FFFFFF}\nПоміщення затриманого в СІЗО: {88CCFF}/arrest [id]{FFFFFF}\nСудовий вирок: {88CCFF}/sentence",
                sKpzBookingZones[i][E_KBZ_TITLE]);
            sKpzBookingLabels[i] = CreateDynamic3DTextLabel(
                labelText,
                COLOR_UI_INFO,
                sKpzBookingZones[i][E_KBZ_X],
                sKpzBookingZones[i][E_KBZ_Y],
                sKpzBookingZones[i][E_KBZ_Z] + 1.15,
                18.0,
                INVALID_PLAYER_ID,
                INVALID_VEHICLE_ID,
                1,
                sKpzBookingZones[i][E_KBZ_VW],
                sKpzBookingZones[i][E_KBZ_INTERIOR],
                -1,
                45.0);
        }
    }
}

static stock Internal_NotifyOnlineJudges(const detaineeName[], detaineeId, wantedLevel, kpzMinutes)
{
    new msg[224];
    format(msg, sizeof(msg),
        "[Судовий реєстр]: Затриманого %s [ID %d] поміщено до СІЗО (розшук: %d, тримання: %d хв). Очікується вирок /sentence.",
        detaineeName, detaineeId, wantedLevel, kpzMinutes);

    foreach (new p : Player)
    {
        if (!Character_IsLoaded(p))
        {
            continue;
        }
        if (Internal_HasJudicialAuthority(p))
        {
            SendClientMessage(p, COLOR_UI_INFO, msg);
        }
    }
}

// =============================================================================
//  4. ПУБЛІЧНИЙ API ПРАВОСУДДЯ ТА ЗАХИСТУ ВІД ПРОВАЛУ В КАМЕРАХ (Justice_*)
// =============================================================================

timer Justice_CellStreamFreezeTimer[JUSTICE_CELL_FREEZE_MS](playerid, expectedToken)
{
    if (!Config_ValidatePlayerToken(playerid, expectedToken))
    {
        return;
    }
    sJusticeCellFreezeActive[playerid] = false;
    if (!Character_IsLoaded(playerid))
    {
        return;
    }
    SetPlayerVelocity(playerid, 0.0, 0.0, 0.0);
    TogglePlayerControllable(playerid, true);
}

// Впорядкована телепортація в камеру: VirtualWorld -> Interior -> Pos + 1500 мс заморозки колізій
stock Justice_TeleportToCell(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !IsPlayerConnected(playerid) || !Character_IsLoaded(playerid))
    {
        return 0;
    }
    new const E_JAIL_TYPE:jailType = Character_GetJailType(playerid);
    new const jailIndex = Internal_GetJailIndex(jailType);
    if (jailIndex < 0)
    {
        return 0;
    }

    if (IsPlayerInAnyVehicle(playerid))
    {
        RemovePlayerFromVehicle(playerid);
    }

    sJusticeLastVoidReseatTick[playerid] = GetTickCount();
    sJusticeCellFreezeActive[playerid] = true;

    SetPlayerVirtualWorld(playerid, sJailVirtualWorlds[jailIndex]);
    SetPlayerInterior(playerid, sJailInteriorIds[jailIndex]);
    Utils_SetPlayerPos(
        playerid,
        sJailPositions[jailIndex][0],
        sJailPositions[jailIndex][1],
        sJailPositions[jailIndex][2] + 0.15);
    SetPlayerVelocity(playerid, 0.0, 0.0, 0.0);
    SetCameraBehindPlayer(playerid);
    SetPlayerSpecialAction(playerid, SPECIAL_ACTION_NONE);
    TogglePlayerControllable(playerid, false);

    defer Justice_CellStreamFreezeTimer(playerid, Config_GetPlayerSessionToken(playerid));
    return 1;
}

static stock Internal_TeleportToJail(playerid)
{
    return Justice_TeleportToCell(playerid);
}

// Викликається кожні 250 мс із Tick_Fast (main.pwn): миттєве повернення в камеру при провалі текстур без PK/CK
stock Justice_TickFast()
{
    new const nowTick = GetTickCount();

    foreach (new playerid : Player)
    {
        if (!Character_IsLoaded(playerid))
        {
            continue;
        }
        new const E_JAIL_TYPE:jailType = Character_GetJailType(playerid);
        new const jailIndex = Internal_GetJailIndex(jailType);
        if (jailIndex < 0 || Character_GetJailSecondsLeft(playerid) <= 0)
        {
            continue;
        }

        new const PLAYER_STATE:pState = GetPlayerState(playerid);
        if (pState == PLAYER_STATE_NONE || pState == PLAYER_STATE_WASTED || pState == PLAYER_STATE_SPECTATING)
        {
            continue;
        }

        new Float:px = 0.0, Float:py = 0.0, Float:pz = 0.0;
        GetPlayerPos(playerid, px, py, pz);

        new const Float:cellZ = sJailPositions[jailIndex][2];
        new const bool:fellThroughVoid = (pz < JUSTICE_VOID_FALL_Z) ||
            (cellZ > 900.0 && pz < (cellZ - 18.0));
        new const bool:wrongWorldOrInt = (GetPlayerInterior(playerid) != sJailInteriorIds[jailIndex]) ||
            (GetPlayerVirtualWorld(playerid) != sJailVirtualWorlds[jailIndex]);

        if (fellThroughVoid || wrongWorldOrInt)
        {
            if ((nowTick - sJusticeLastVoidReseatTick[playerid]) < 750 && !fellThroughVoid)
            {
                continue;
            }
            new Float:hp = 100.0;
            GetPlayerHealth(playerid, hp);
            if (hp < 25.0)
            {
                SetPlayerHealth(playerid, 100.0);
            }
            Justice_TeleportToCell(playerid);
        }
    }
    return 1;
}

stock bool:Justice_GuardJailedVoidOrFall(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !Character_IsLoaded(playerid))
    {
        return false;
    }
    new const E_JAIL_TYPE:jailType = Character_GetJailType(playerid);
    new const jailIndex = Internal_GetJailIndex(jailType);
    if (jailIndex < 0 || Character_GetJailSecondsLeft(playerid) <= 0)
    {
        return false;
    }

    new Float:px = 0.0, Float:py = 0.0, Float:pz = 0.0;
    GetPlayerPos(playerid, px, py, pz);
    new const Float:cellZ = sJailPositions[jailIndex][2];
    if (sJusticeCellFreezeActive[playerid] ||
        pz < JUSTICE_VOID_FALL_Z ||
        (cellZ > 900.0 && pz < (cellZ - 5.0)) ||
        GetPlayerInterior(playerid) != sJailInteriorIds[jailIndex] ||
        GetPlayerVirtualWorld(playerid) != sJailVirtualWorlds[jailIndex])
    {
        SetPlayerHealth(playerid, 100.0);
        Justice_TeleportToCell(playerid);
        return true;
    }
    return false;
}

stock Justice_GetWantedLevel(playerid)
{
    return Character_GetWantedLevel(playerid);
}

stock Justice_GetJailSeconds(playerid)
{
    return Character_GetJailSecondsLeft(playerid);
}

stock bool:Justice_IsJailed(playerid)
{
    return (Character_GetJailSecondsLeft(playerid) > 0);
}

stock Justice_GetJailTypeByWantedLevel(wanted_level)
{
    if (wanted_level <= 5)  return _:JAIL_TYPE_KPZ;
    if (wanted_level <= 25) return _:JAIL_TYPE_STATE_PRISON;
    return _:JAIL_TYPE_FEDERAL_SUPERMAX;
}

stock Justice_GetSentenceSeconds(role_id, wanted_level)
{
    new seconds = wanted_level * JUSTICE_SENTENCE_SECONDS_PER_LEVEL;
    if (role_id == ROLE_ID_GUNRUNNER)
    {
        seconds *= 2;
    }
    return seconds;
}

stock Justice_AddWantedLevel(playerid, delta, const reason[], actor_char_id = 0)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !Character_IsLoaded(playerid) || delta == 0)
    {
        return 0;
    }

    new current = Character_GetWantedLevel(playerid);
    new appliedDelta = delta;

    if (delta > 0 &&
        Character_GetRoleId(playerid) == ROLE_ID_DEPUTY_SON &&
        (current + delta) <= 10)
    {
        appliedDelta = (delta + 1) / 2;
    }

    new newLevel = current + appliedDelta;
    if (newLevel < 0) newLevel = 0;
    if (newLevel > JUSTICE_MAX_WANTED_LEVEL) newLevel = JUSTICE_MAX_WANTED_LEVEL;

    if (newLevel == current)
    {
        return 0;
    }

    Character_SetWantedLevel(playerid, newLevel);
    Character_ResetActivePlaySeconds(playerid);

    new msg[256];
    if (newLevel > current)
    {
        format(msg, sizeof(msg),
            "Рівень розшуку підвищено: %d / 100. Причина: %s",
            newLevel, reason);
        SendClientMessage(playerid, COLOR_UI_WARNING, msg);
    }
    else
    {
        format(msg, sizeof(msg),
            "Рівень розшуку знижено: %d / 100. Причина: %s",
            newLevel, reason);
        SendClientMessage(playerid, COLOR_UI_INFO, msg);
    }

    new const actualActor = (actor_char_id > 0) ? actor_char_id : Character_GetId(playerid);
    Audit_Log(actualActor, "WANTED_CHANGE", "JUSTICE", "CHARACTER",
        0, newLevel - current, reason);
    return 1;
}

stock Justice_SetWantedLevel(playerid, wanted_level, const reason[], actor_char_id = 0)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !Character_IsLoaded(playerid))
    {
        return 0;
    }
    if (wanted_level < 0) wanted_level = 0;
    if (wanted_level > JUSTICE_MAX_WANTED_LEVEL) wanted_level = JUSTICE_MAX_WANTED_LEVEL;

    new const oldLevel = Character_GetWantedLevel(playerid);
    Character_SetWantedLevel(playerid, wanted_level);
    Character_ResetActivePlaySeconds(playerid);

    new const actualActor = (actor_char_id > 0) ? actor_char_id : Character_GetId(playerid);
    Audit_Log(actualActor, "WANTED_SET", "JUSTICE", "CHARACTER",
        0, wanted_level - oldLevel, reason);
    return 1;
}

stock Justice_ReleasePlayer(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !Character_IsLoaded(playerid))
    {
        return 0;
    }

    new const E_JAIL_TYPE:jailType = Character_GetJailType(playerid);
    new const jailIndex = Internal_GetJailIndex(jailType);
    Character_SetKpzBookingState(playerid, 0, 0, false, false);
    Character_SetJailState(playerid, 0, JAIL_TYPE_NONE, true);
    Character_SetWantedLevel(playerid, 0);
    Character_ResetActivePlaySeconds(playerid);
    Survival_SetCuffed(playerid, false);
    sJusticeCellFreezeActive[playerid] = false;
    TogglePlayerControllable(playerid, true);

    new const releaseIndex = (jailIndex >= 0) ? jailIndex : 0;
    SetPlayerVirtualWorld(playerid, 0);
    SetPlayerInterior(playerid, 0);
    Utils_SetPlayerPos(
        playerid,
        sReleasePositions[releaseIndex][0],
        sReleasePositions[releaseIndex][1],
        sReleasePositions[releaseIndex][2]);
    SetCameraBehindPlayer(playerid);

    SendClientMessage(playerid, COLOR_UI_SUCCESS,
        "Термін тримання під вартою сплив. Ви на волі й можете повернутися до звичайного життя.");
    Audit_Log(Character_GetId(playerid), "JAIL_RELEASE", "JUSTICE", "CHARACTER", 0, 0,
        "Release after serving detention/prison time");
    return 1;
}

// Адміністративна відправка в деморган (Фаза 10). Перевірка RBAC виконується в mod_admin.
stock Justice_AdminJail(playerid, seconds, const reason[])
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !Character_IsLoaded(playerid) || seconds <= 0)
    {
        return 0;
    }

    Character_SetKpzBookingState(playerid, seconds, 1, false, false);
    Character_SetJailState(playerid, seconds, JAIL_TYPE_KPZ, true);
    Survival_SetCuffed(playerid, false);
    CallLocalFunction("Commands_ClearPursuitCuffs", "d", playerid);
    Justice_TeleportToCell(playerid);

    new msg[192];
    format(msg, sizeof(msg),
        "Адміністратор відправив вас до ізолятора на %d хв. Причина: %s", (seconds + 59) / 60, reason);
    SendClientMessage(playerid, COLOR_UI_ERROR, msg);
    Audit_Log(Character_GetId(playerid), "ADMIN_JAIL", "JUSTICE", "CHARACTER", 0, seconds, reason);
    return 1;
}

// Двоетапний арешт (Фаза 17.2): етап 1 — поміщення затриманого в кайданках до СІЗО у відділку поліції
stock bool:Justice_ArrestPlayer(actorid, targetid)
{
    if (actorid < 0 || actorid >= MAX_PLAYERS || targetid < 0 || targetid >= MAX_PLAYERS)
    {
        return false;
    }
    if (!Character_IsLoaded(actorid) || !Character_IsLoaded(targetid))
    {
        return false;
    }
    if (actorid == targetid)
    {
        SendClientMessage(actorid, COLOR_UI_ERROR, "Ви не можете заарештувати самого себе.");
        return false;
    }
    if (!Internal_IsOnDutyPoliceOrFbi(actorid))
    {
        SendClientMessage(actorid, COLOR_UI_ERROR,
            "Арешт та оформлення в СІЗО доступні лише співробітникам LSPD, SFPD, LVPD, SASD та FBI на службі.");
        return false;
    }
    if (Character_GetJailSecondsLeft(targetid) > 0)
    {
        SendClientMessage(actorid, COLOR_UI_ERROR, "Цей громадянин уже перебуває під вартою.");
        return false;
    }
    if (GetPlayerInterior(actorid) != GetPlayerInterior(targetid) ||
        GetPlayerVirtualWorld(actorid) != GetPlayerVirtualWorld(targetid) ||
        Utils_GetDistanceBetweenPlayers(actorid, targetid) > JUSTICE_ARREST_DISTANCE)
    {
        SendClientMessage(actorid, COLOR_UI_ERROR,
            "Затриманий має перебувати поруч із вами (не далі 4.0 м у тому самому приміщенні).");
        return false;
    }
    if (!Survival_IsCuffed(targetid))
    {
        SendClientMessage(actorid, COLOR_UI_ERROR,
            "Для поміщення в СІЗО затриманий обов'язково має бути в сталевих кайданках (/cuff).");
        return false;
    }

    new const kpzFacilityId = Internal_FindSharedKpzFacility(actorid, targetid);
    if (kpzFacilityId <= 0)
    {
        SendClientMessage(actorid, COLOR_UI_ERROR,
            "Арешт та поміщення в СІЗО можливі лише біля камер СІЗО у поліцейському відділку.");

        new denyDetails[160];
        format(denyDetails, sizeof(denyDetails),
            "Arrest denied outside precinct KPZ zone (officer_char=%d, target_char=%d)",
            Character_GetId(actorid),
            Character_GetId(targetid));
        Audit_Log(Character_GetId(actorid), "ARREST_DENIED_ZONE", "JUSTICE", "KPZ_ZONE",
            0, Character_GetId(targetid), denyDetails);
        return false;
    }

    new const wantedLevel = Character_GetWantedLevel(targetid);
    new kpzSeconds = wantedLevel * JUSTICE_KPZ_SECONDS_PER_WANTED;
    if (kpzSeconds < JUSTICE_KPZ_MIN_SECONDS) kpzSeconds = JUSTICE_KPZ_MIN_SECONDS;
    if (kpzSeconds > JUSTICE_KPZ_MAX_SECONDS) kpzSeconds = JUSTICE_KPZ_MAX_SECONDS;

    // Знімаємо активний таймер кайданок переслідування та переводимо в камеру СІЗО до вироку суду
    CallLocalFunction("Commands_ClearPursuitCuffs", "d", targetid);
    Survival_SetCuffed(targetid, false);
    Character_ResetActivePlaySeconds(targetid);
    Character_SetJailState(targetid, kpzSeconds, JAIL_TYPE_KPZ, false);
    Character_SetKpzBookingState(targetid, kpzSeconds, kpzFacilityId, true, true);
    Justice_TeleportToCell(targetid);

    if (DB_IsConnected())
    {
        new payload[224];
        format(payload, sizeof(payload),
            "{\"officer_char_id\":%d,\"suspect_char_id\":%d,\"kpz_facility_id\":%d,\"wanted_level\":%d}",
            Character_GetId(actorid),
            Character_GetId(targetid),
            kpzFacilityId,
            wantedLevel);
        Engine_RequestAsync(
            actorid,
            Config_GetPlayerSessionToken(actorid),
            "POST",
            "/justice/kpz-arrest",
            payload,
            "OnJusticeKpzArrestResponse",
            "dd",
            actorid,
            Config_GetPlayerSessionToken(actorid));
    }
    else
    {
        new details[192];
        format(details, sizeof(details),
            "Booked into KPZ facility #%d (wanted=%d, kpz_seconds=%d)",
            kpzFacilityId, wantedLevel, kpzSeconds);
        Audit_Log(Character_GetId(actorid), "ARREST_KPZ", "JUSTICE", "CHARACTER",
            0, kpzSeconds, details);
    }

    new officerName[MAX_PLAYER_NAME + 1], targetName[MAX_PLAYER_NAME + 1];
    new sentenceText[48], msg[288];
    Character_GetRpName(actorid, officerName, sizeof(officerName));
    Character_GetRpName(targetid, targetName, sizeof(targetName));
    Internal_FormatSentence(kpzSeconds, sentenceText, sizeof(sentenceText));

    format(msg, sizeof(msg),
        "[СІЗО]: Офіцер %s помістив вас до камери СІЗО на %s до розгляду справи судом.",
        officerName, sentenceText);
    SendClientMessage(targetid, COLOR_UI_ERROR, msg);
    SendClientMessage(targetid, COLOR_UI_INFO,
        "[СІЗО]: Суддя може винести вирок (/sentence) для етапування у в'язницю штату або федеральну тюрму.");

    format(msg, sizeof(msg),
        "[Поліція]: Затриманого %s [ID %d] оформлено в СІЗО на %s. Справу передано до суду.",
        targetName, targetid, sentenceText);
    SendClientMessage(actorid, COLOR_UI_SUCCESS, msg);

    Internal_NotifyOnlineJudges(targetName, targetid, wantedLevel, kpzSeconds / 60);
    return true;
}

// Двоетапний арешт (Фаза 17.2): етап 2 — судовий вирок із переведенням із СІЗО до в'язниці
stock bool:Justice_SentenceDetainee(actorid, targetid, E_JAIL_TYPE:facilityType, minutes, const reason[])
{
    if (actorid < 0 || actorid >= MAX_PLAYERS || !Character_IsLoaded(actorid))
    {
        return false;
    }
    if (!Internal_HasJudicialAuthority(actorid))
    {
        SendClientMessage(actorid, COLOR_UI_ERROR,
            "[Суд]: Виносити судові вироки можуть лише федеральні судді Уряду штату або уповноважена адміністрація.");
        return false;
    }
    if (targetid < 0 || targetid >= MAX_PLAYERS || !IsPlayerConnected(targetid) || !Character_IsLoaded(targetid))
    {
        SendClientMessage(actorid, COLOR_UI_ERROR, "[Суд]: Вказаного підсудного немає в мережі.");
        return false;
    }
    if (Character_GetJailType(targetid) != JAIL_TYPE_KPZ && !Character_IsCourtPending(targetid))
    {
        SendClientMessage(actorid, COLOR_UI_ERROR,
            "[Суд]: Підсудний має перебувати в камері СІЗО в статусі очікування судового вироку.");
        return false;
    }

    if (facilityType == JAIL_TYPE_STATE_PRISON)
    {
        if (minutes < JUSTICE_STATE_PRISON_MIN_MINUTES || minutes > JUSTICE_STATE_PRISON_MAX_MINUTES)
        {
            SendClientMessage(actorid, COLOR_UI_ERROR,
                "[Суд]: Строк для в'язниці штату (state) має становити від 15 до 240 хвилин.");
            return false;
        }
    }
    else if (facilityType == JAIL_TYPE_FEDERAL_SUPERMAX)
    {
        if (minutes < JUSTICE_SUPERMAX_MIN_MINUTES || minutes > JUSTICE_SUPERMAX_MAX_MINUTES)
        {
            SendClientMessage(actorid, COLOR_UI_ERROR,
                "[Суд]: Строк для федеральної в'язниці суворого режиму (supermax) має становити від 60 до 480 хвилин.");
            return false;
        }
    }
    else
    {
        SendClientMessage(actorid, COLOR_UI_ERROR,
            "[Суд]: Невідомий тип установи. Вкажіть state (в'язниця штату) або supermax (суворий режим).");
        return false;
    }

    new const sentenceSeconds = minutes * 60;
    new const facilityCode[24] = "STATE_PRISON";
    new facilityJson[24];
    if (facilityType == JAIL_TYPE_FEDERAL_SUPERMAX)
    {
        format(facilityJson, sizeof(facilityJson), "FEDERAL_SUPERMAX");
    }
    else
    {
        format(facilityJson, sizeof(facilityJson), "%s", facilityCode);
    }

    Character_SetKpzBookingState(targetid, 0, 0, false, false);
    Character_SetWantedLevel(targetid, 0);
    Character_ResetActivePlaySeconds(targetid);
    Character_SetJailState(targetid, sentenceSeconds, facilityType, true);
    Survival_SetCuffed(targetid, false);
    Justice_TeleportToCell(targetid);

    new cleanReason[128];
    if (reason[0] != EOS)
    {
        format(cleanReason, sizeof(cleanReason), "%s", reason);
    }
    else
    {
        format(cleanReason, sizeof(cleanReason), "Вирок суду штату Сан-Андреас");
    }

    if (DB_IsConnected())
    {
        new escReason[192], payload[384];
        Bridge_EscapeJson(cleanReason, escReason, sizeof(escReason));
        new const adminAccId = (Admin_HasJailOverride(actorid) && Account_IsLogged(actorid))
            ? Account_GetId(actorid)
            : 0;
        format(payload, sizeof(payload),
            "{\"judge_char_id\":%d,\"admin_account_id\":%d,\"target_char_id\":%d,\"facility\":\"%s\",\"minutes\":%d,\"reason\":\"%s\"}",
            Character_GetId(actorid),
            adminAccId,
            Character_GetId(targetid),
            facilityJson,
            minutes,
            escReason);
        Engine_RequestAsync(
            actorid,
            Config_GetPlayerSessionToken(actorid),
            "POST",
            "/justice/sentence",
            payload,
            "OnJusticeSentenceResponse",
            "dd",
            actorid,
            Config_GetPlayerSessionToken(actorid));
    }
    else
    {
        new auditDetails[192];
        format(auditDetails, sizeof(auditDetails),
            "Sentenced detainee char=%d to %s for %d min: %s",
            Character_GetId(targetid), facilityJson, minutes, cleanReason);
        Audit_Log(Character_GetId(actorid), "COURT_SENTENCE", "JUSTICE", "CHARACTER",
            0, sentenceSeconds, auditDetails);
    }

    new judgeName[MAX_PLAYER_NAME + 1], targetName[MAX_PLAYER_NAME + 1];
    new jailTitle[64], sentenceText[48], msg[288];
    Character_GetRpName(actorid, judgeName, sizeof(judgeName));
    Character_GetRpName(targetid, targetName, sizeof(targetName));
    Internal_GetJailTitleRu(facilityType, jailTitle, sizeof(jailTitle));
    Internal_FormatSentence(sentenceSeconds, sentenceText, sizeof(sentenceText));

    format(msg, sizeof(msg),
        "[Судовий вирок]: Суддя %s засудив вас до %s в установі \"%s\". Причина: %s",
        judgeName, sentenceText, jailTitle, cleanReason);
    SendClientMessage(targetid, COLOR_UI_ERROR, msg);
    SendClientMessage(targetid, COLOR_UI_INFO,
        "[Виконання вироку]: Вас етаповано із СІЗО до виправної колонії. Виправні роботи: /labor.");

    format(msg, sizeof(msg),
        "[Суд]: Вирок виконано. %s [ID %d] етапований із СІЗО до \"%s\" на %s.",
        targetName, targetid, jailTitle, sentenceText);
    SendClientMessage(actorid, COLOR_UI_SUCCESS, msg);
    return true;
}

stock Char_ModifyWantedLevel(playerid, delta, const reason[])
{
    return Justice_AddWantedLevel(playerid, delta, reason, 0);
}

// =============================================================================
//  5. АСИНХРОННІ КОЛБЕКИ МОСТУ sarpEngine (forward / public)
// =============================================================================

forward OnJusticeKpzArrestResponse(playerid, sessionToken);
public OnJusticeKpzArrestResponse(playerid, sessionToken)
{
    if (!IsPlayerConnected(playerid) || gPlayerSessionToken[playerid] != sessionToken)
    {
        return 0;
    }
    return 1;
}

forward OnJusticeSentenceResponse(playerid, sessionToken);
public OnJusticeSentenceResponse(playerid, sessionToken)
{
    if (!IsPlayerConnected(playerid) || gPlayerSessionToken[playerid] != sessionToken)
    {
        return 0;
    }
    return 1;
}

// =============================================================================
//  6. ХУКИ СИСТЕМНИХ КОЛБЕКІВ (y_hooks)
// =============================================================================

hook OnGameModeInit()
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        sJusticeLastCommandTick[i] = 0;
        sJusticeLastLaborTick[i] = 0;
        sJusticeLastArrestTick[i] = 0;
        sJusticeLastVoidReseatTick[i] = 0;
        sJusticeCellFreezeActive[i] = false;
    }

    Internal_CreateKpzBookingAreas();

    printf("%s [Systems/Justice] Two-stage KPZ booking zones (%d), court sentencing & Prison Void Guard initialized.",
        SERVER_LOG_PREFIX, TOTAL_KPZ_BOOKING_ZONES);
    return 1;
}

hook OnPlayerConnect(playerid)
{
    sJusticeLastCommandTick[playerid] = 0;
    sJusticeLastLaborTick[playerid] = 0;
    sJusticeLastArrestTick[playerid] = 0;
    sJusticeLastVoidReseatTick[playerid] = 0;
    sJusticeCellFreezeActive[playerid] = false;
    return 1;
}

hook OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason
    sJusticeLastCommandTick[playerid] = 0;
    sJusticeLastLaborTick[playerid] = 0;
    sJusticeLastArrestTick[playerid] = 0;
    sJusticeLastVoidReseatTick[playerid] = 0;
    sJusticeCellFreezeActive[playerid] = false;
    return 1;
}

hook OnPlayerSpawn(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (Character_GetJailSecondsLeft(playerid) > 0)
    {
        Survival_SetCuffed(playerid, false);
        Justice_TeleportToCell(playerid);
        if (Character_GetJailType(playerid) == JAIL_TYPE_KPZ)
        {
            SendClientMessage(playerid, COLOR_UI_WARNING,
                "[СІЗО]: Ви перебуваєте під вартою в камері СІЗО в очікуванні вироку суду (/sentence).");
        }
        else
        {
            SendClientMessage(playerid, COLOR_UI_WARNING,
                "[В'язниця]: Ви відбуваєте вирок суду. Термін іде за активної гри, виправні роботи: /labor.");
        }
    }
    return 1;
}

// =============================================================================
//  7. ЩОСЕКУНДНИЙ ТАЙМЕР: СТРОК СІЗО/В'ЯЗНИЦІ ТА WARRANT DECAY
// =============================================================================

task Tick_JusticeSecond[1000]()
{
    if (Main_IsServerShuttingDown())
    {
        return;
    }

    new const nowTick = GetTickCount();

    foreach (new playerid : Player)
    {
        if (!Character_IsLoaded(playerid))
        {
            continue;
        }

        if ((nowTick - gLastPlayerPacketTick[playerid]) > JUSTICE_AFK_THRESHOLD_MS)
        {
            continue;
        }

        new const jailSeconds = Character_GetJailSecondsLeft(playerid);
        if (jailSeconds > 0)
        {
            new const newSeconds = jailSeconds - 1;
            if (newSeconds <= 0)
            {
                Justice_ReleasePlayer(playerid);
            }
            else
            {
                new const E_JAIL_TYPE:jailType = Character_GetJailType(playerid);
                new const bool:persist = ((newSeconds % 60) == 0);
                Character_SetJailState(playerid, newSeconds, jailType, persist);

                if ((newSeconds % 300) == 0)
                {
                    new sentenceText[48], msg[192];
                    Internal_FormatSentence(newSeconds, sentenceText, sizeof(sentenceText));
                    format(msg, sizeof(msg),
                        "До завершення терміну тримання залишилося: %s. Виправні роботи: /labor.",
                        sentenceText);
                    SendClientMessage(playerid, COLOR_UI_INFO, msg);
                }
            }
            continue;
        }

        if (Character_GetJailType(playerid) != JAIL_TYPE_NONE)
        {
            Character_SetJailState(playerid, 0, JAIL_TYPE_NONE, true);
        }

        if (Character_GetWantedLevel(playerid) > 0)
        {
            new const activeSeconds = Character_AddActivePlaySeconds(playerid, 1);
            if (activeSeconds >= JUSTICE_DECAY_ACTIVE_SECONDS)
            {
                Character_ResetActivePlaySeconds(playerid);
                Character_SetWantedLevel(playerid, Character_GetWantedLevel(playerid) - 1);

                new msg[192];
                format(msg, sizeof(msg),
                    "Через давність правопорушення рівень розшуку знижено до %d / 100.",
                    Character_GetWantedLevel(playerid));
                SendClientMessage(playerid, COLOR_UI_INFO, msg);
                Audit_Log(Character_GetId(playerid), "WARRANT_DECAY", "JUSTICE", "CHARACTER",
                    0, 1, "Natural reduction in wanted level for active play");
            }
        }
    }
}

// =============================================================================
//  8. КОМАНДИ ПРАВОСУДДЯ (Pawn.CMD)
// =============================================================================

static stock Internal_ShowDetentionInfoDialog(playerid)
{
    new const jailSeconds = Character_GetJailSecondsLeft(playerid);
    if (jailSeconds <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_INFO, "Ви не перебуваєте під вартою.");
        return 1;
    }

    new const E_JAIL_TYPE:jailType = Character_GetJailType(playerid);
    new jailName[64], sentenceText[48], statusLine[64], body[576];
    Internal_GetJailTitleRu(jailType, jailName, sizeof(jailName));
    Internal_FormatSentence(jailSeconds, sentenceText, sizeof(sentenceText));

    if (jailType == JAIL_TYPE_KPZ || Character_IsCourtPending(playerid))
    {
        format(statusLine, sizeof(statusLine), "Досудове тримання в СІЗО (очікує вироку суду)");
    }
    else
    {
        format(statusLine, sizeof(statusLine), "Відбування судового вироку");
    }

    format(body, sizeof(body),
        "{FFC800}Установа:{FFFFFF} %s\n" \
        "{FFC800}Процесуальний статус:{FFFFFF} %s\n" \
        "{FFC800}Залишок терміну:{FFFFFF} %s\n" \
        "{FFC800}Виправні роботи:{FFFFFF} /labor скорочує строк на %d хв.\n\n" \
        "Термін зараховується лише під час активної гри без простою (AFK).",
        jailName,
        statusLine,
        sentenceText,
        JUSTICE_LABOR_REDUCTION_SECONDS / 60);

    ShowPlayerDialog(
        playerid,
        DIALOG_JUSTICE_INFO,
        DIALOG_STYLE_MSGBOX,
        "{FFC800}Картка тримання під вартою",
        body,
        "Зрозуміло",
        "Закрити");
    return 1;
}

CMD:arrest(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    new const nowTick = GetTickCount();
    if ((nowTick - sJusticeLastArrestTick[playerid]) < JUSTICE_ARREST_COOLDOWN_MS)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "Не так швидко: зачекайте 1.5 секунди перед повторною спробою оформлення арешту.");
        return 1;
    }

    new targetid = -1;
    if (!Internal_ParseNonNegativeInt(params, targetid))
    {
        SendClientMessage(playerid, COLOR_UI_INFO, "Використання: /arrest [ID гравця]");
        return 1;
    }
    if (targetid < 0 || targetid >= MAX_PLAYERS || !IsPlayerConnected(targetid) || !Character_IsLoaded(targetid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Гравця не знайдено в мережі.");
        return 1;
    }

    sJusticeLastCommandTick[playerid] = nowTick;
    sJusticeLastArrestTick[playerid] = nowTick;
    Justice_ArrestPlayer(playerid, targetid);
    return 1;
}

CMD:sentence(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }

    new idx = 0;
    new tokTarget[24];
    if (!Internal_NextSpaceToken(params, idx, tokTarget, sizeof(tokTarget)))
    {
        if (Character_GetJailSecondsLeft(playerid) > 0)
        {
            return Internal_ShowDetentionInfoDialog(playerid);
        }
        SendClientMessage(playerid, COLOR_UI_INFO,
            "Використання: /sentence [ID гравця] [state|supermax] [хвилини] (необов'язково: причина)");
        return 1;
    }

    new const nowTick = GetTickCount();
    if ((nowTick - sJusticeLastCommandTick[playerid]) < JUSTICE_COMMAND_COOLDOWN_MS)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "Не так швидко: дочекайтеся завершення попередньої дії.");
        return 1;
    }
    sJusticeLastCommandTick[playerid] = nowTick;

    new tokFacility[32], tokMinutes[24];
    new targetid = -1, minutes = 0;
    if (!Internal_ParseNonNegativeInt(tokTarget, targetid) ||
        !Internal_NextSpaceToken(params, idx, tokFacility, sizeof(tokFacility)) ||
        !Internal_NextSpaceToken(params, idx, tokMinutes, sizeof(tokMinutes)) ||
        !Internal_ParseNonNegativeInt(tokMinutes, minutes))
    {
        SendClientMessage(playerid, COLOR_UI_INFO,
            "Використання: /sentence [ID гравця] [state|supermax] [хвилини] (15..240 state | 60..480 supermax)");
        return 1;
    }

    new E_JAIL_TYPE:facilityType = JAIL_TYPE_NONE;
    if (!strcmp(tokFacility, "state", true) ||
        !strcmp(tokFacility, "prison", true) ||
        !strcmp(tokFacility, "state_prison", true))
    {
        facilityType = JAIL_TYPE_STATE_PRISON;
    }
    else if (!strcmp(tokFacility, "supermax", true) ||
             !strcmp(tokFacility, "federal", true) ||
             !strcmp(tokFacility, "federal_supermax", true))
    {
        facilityType = JAIL_TYPE_FEDERAL_SUPERMAX;
    }
    else
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Суд]: Невірний тип установи. Вкажіть state (15..240 хв) або supermax (60..480 хв).");
        return 1;
    }

    new reason[128];
    reason[0] = EOS;
    new const totalLen = strlen(params);
    while (idx < totalLen && (params[idx] == ' ' || params[idx] == '\t'))
    {
        idx++;
    }
    if (idx < totalLen)
    {
        format(reason, sizeof(reason), "%s", params[idx]);
    }

    Justice_SentenceDetainee(playerid, targetid, facilityType, minutes, reason);
    return 1;
}
alias:sentence("verdict");

CMD:jailtime(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    return Internal_ShowDetentionInfoDialog(playerid);
}

CMD:warrant(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Internal_IsLawEnforcementActor(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Лише співробітники правоохоронних органів можуть видавати ордери та підвищувати розшук.");
        return 1;
    }
    if (Character_GetJailSecondsLeft(playerid) > 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Ув'язнений не може видавати ордери.");
        return 1;
    }

    new const nowTick = GetTickCount();
    if ((nowTick - sJusticeLastCommandTick[playerid]) < JUSTICE_COMMAND_COOLDOWN_MS)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "Не так швидко: дочекайтеся завершення попередньої операції.");
        return 1;
    }
    sJusticeLastCommandTick[playerid] = nowTick;

    new targetid = -1, levels = 0;
    new reason[128];
    if (!Internal_ParseWarrantParams(params, targetid, levels, reason, sizeof(reason)))
    {
        SendClientMessage(playerid, COLOR_UI_INFO,
            "Використання: /warrant [ID гравця] [рівень 1..100] [причина]");
        return 1;
    }
    if (targetid < 0 || targetid >= MAX_PLAYERS || !Character_IsLoaded(targetid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Гравця не знайдено в мережі.");
        return 1;
    }
    if (targetid == playerid)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Ви не можете видати ордер на самого себе.");
        return 1;
    }
    if (levels <= 0 || levels > JUSTICE_MAX_WANTED_LEVEL)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Рівень розшуку має бути від 1 до 100.");
        return 1;
    }

    Justice_AddWantedLevel(targetid, levels, reason, Character_GetId(playerid));

    new actorName[MAX_PLAYER_NAME + 1], targetName[MAX_PLAYER_NAME + 1];
    Character_GetRpName(playerid, actorName, sizeof(actorName));
    Character_GetRpName(targetid, targetName, sizeof(targetName));

    new msg[288];
    format(msg, sizeof(msg),
        "Офіцер %s видав ордер на %s. Рівень розшуку: %d / 100. Причина: %s",
        actorName, targetName, Character_GetWantedLevel(targetid), reason);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    SendClientMessage(targetid, COLOR_UI_WARNING,
        "Правоохоронні органи видали ордер на ваше затримання.");
    return 1;
}

CMD:clearwanted(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Internal_IsLawEnforcementActor(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Лише співробітники правоохоронних органів можуть знімати розшук.");
        return 1;
    }

    new targetid = -1;
    if (!Internal_ParseNonNegativeInt(params, targetid))
    {
        SendClientMessage(playerid, COLOR_UI_INFO, "Використання: /clearwanted [ID гравця]");
        return 1;
    }
    if (targetid < 0 || targetid >= MAX_PLAYERS || !Character_IsLoaded(targetid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Гравця не знайдено в мережі.");
        return 1;
    }
    if (targetid == playerid)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Ви не можете зняти розшук із самого себе таким чином.");
        return 1;
    }

    Justice_SetWantedLevel(targetid, 0, "Розшук скасовано співробітником правоохоронних органів",
        Character_GetId(playerid));
    SendClientMessage(playerid, COLOR_UI_SUCCESS, "Розшук із гравця знято.");
    SendClientMessage(targetid, COLOR_UI_SUCCESS, "Розшук із вас знято.");
    return 1;
}

CMD:labor(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }

    new const jailSeconds = Character_GetJailSecondsLeft(playerid);
    if (jailSeconds <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Виправні роботи доступні лише ув'язненим.");
        return 1;
    }
    if (Character_GetJailType(playerid) == JAIL_TYPE_KPZ && Character_IsCourtPending(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "[СІЗО]: Виправні роботи у колонії стануть доступні після винесення вироку суду (/sentence).");
        return 1;
    }

    new const nowTick = GetTickCount();
    if ((nowTick - sJusticeLastLaborTick[playerid]) < JUSTICE_LABOR_COOLDOWN_MS)
    {
        new const remaining = (JUSTICE_LABOR_COOLDOWN_MS - (nowTick - sJusticeLastLaborTick[playerid])) / 1000;
        new msg[160];
        format(msg, sizeof(msg),
            "Ви втомилися. Наступний вихід на виправні роботи можливий через %d сек.", remaining);
        SendClientMessage(playerid, COLOR_UI_WARNING, msg);
        return 1;
    }
    sJusticeLastLaborTick[playerid] = nowTick;

    new const E_JAIL_TYPE:jailType = Character_GetJailType(playerid);
    if (jailSeconds <= JUSTICE_LABOR_REDUCTION_SECONDS)
    {
        Justice_ReleasePlayer(playerid);
        SendClientMessage(playerid, COLOR_UI_SUCCESS,
            "Виправні роботи завершено, термін покарання повністю відбуто.");
    }
    else
    {
        new const newSeconds = jailSeconds - JUSTICE_LABOR_REDUCTION_SECONDS;
        Character_SetJailState(playerid, newSeconds, jailType, true);

        new sentenceText[48], msg[224];
        Internal_FormatSentence(newSeconds, sentenceText, sizeof(sentenceText));
        format(msg, sizeof(msg),
            "Ви відпрацювали зміну на виправних роботах. Термін скорочено на %d хв. Залишилося: %s.",
            JUSTICE_LABOR_REDUCTION_SECONDS / 60, sentenceText);
        SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    }

    Skills_Add(playerid, SKILL_MINING_LOGGING, JUSTICE_DAILY_JOB_SKILL_GAIN);
    Audit_Log(Character_GetId(playerid), "JAIL_LABOR", "JUSTICE", "CHARACTER",
        0, JUSTICE_LABOR_REDUCTION_SECONDS, "Hard labor in a prison zone");
    return 1;
}
