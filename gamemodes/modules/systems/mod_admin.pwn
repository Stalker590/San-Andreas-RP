/*
 * =============================================================================
 *  SAN ANDREAS RP — Динамическая админ-система, RBAC-ранги и аудит
 *  Файл:      gamemodes/modules/systems/mod_admin.pwn
 *  Пункт:     ROADMAP [10.1] — БД и ядро RBAC, системная Root-роль
 *  Кодировка: Windows-1251 (CP1251) без BOM
 * =============================================================================
 */

#if defined _mod_admin_included
    #endinput
#endif
#define _mod_admin_included

#include <YSI_Coding\y_hooks>

// =============================================================================
//  1. КОНСТАНТЫ RBAC, ПУЛЫ ПАМЯТИ И ПЕРЕЧИСЛЕНИЕ РАЗРЕШЕНИЙ
// =============================================================================

#define MAX_ADMIN_ROLES                         (64)
#define MAX_ADMIN_ROLE_NAME                     (48)
#define MAX_ADMIN_PERMISSIONS                   (64)
#define ADMIN_PERM_TOTAL                        (55)
#define ADMIN_INVALID_ROLE                      (-1)
#define ADMIN_PERMISSION_KEY_LEN                (48)
#define ADMIN_PERMISSION_NAME_LEN               (64)
#define ADMIN_PERMISSION_CATEGORY_LEN           (32)

enum E_ADMIN_PERM
{
    ADMIN_PERM_NONE = 0,
    ADMIN_PERM_PANEL_ACCESS,
    ADMIN_PERM_HELP_ACCESS,
    ADMIN_PERM_MANAGE_ADMINS,
    ADMIN_PERM_MANAGE_ROLES,
    ADMIN_PERM_VIEW_AUDIT,
    ADMIN_PERM_VIEW_ANTICHEAT,
    ADMIN_PERM_PLAYER_TELEPORT,
    ADMIN_PERM_PLAYER_GET_HERE,
    ADMIN_PERM_PLAYER_SPECTATE,
    ADMIN_PERM_PLAYER_FREEZE,
    ADMIN_PERM_PLAYER_SLAP,
    ADMIN_PERM_PLAYER_SET_STATS,
    ADMIN_PERM_PLAYER_SET_SKIN,
    ADMIN_PERM_PLAYER_KICK,
    ADMIN_PERM_PLAYER_BAN,
    ADMIN_PERM_PLAYER_UNBAN,
    ADMIN_PERM_PLAYER_MUTE,
    ADMIN_PERM_PLAYER_WARN,
    ADMIN_PERM_PLAYER_JAIL,
    ADMIN_PERM_PLAYER_SET_WANTED,
    ADMIN_PERM_ORG_SET_LEADER,
    ADMIN_PERM_ORG_SET_MEMBER,
    ADMIN_PERM_ORG_MANAGE_RANKS,
    ADMIN_PERM_CHAR_SET_LEVEL,
    ADMIN_PERM_CHAR_SET_EXP,
    ADMIN_PERM_CHAR_SET_SKILLS,
    ADMIN_PERM_CHAR_SET_LICENSES,
    ADMIN_PERM_CHAR_SET_STATUS,
    ADMIN_PERM_ECON_GIVE_CASH,
    ADMIN_PERM_ECON_SET_BANK,
    ADMIN_PERM_ECON_CLEAR_DEBT,
    ADMIN_PERM_ECON_ISSUE_DEBT,
    ADMIN_PERM_INV_VIEW,
    ADMIN_PERM_INV_GIVE_ITEM,
    ADMIN_PERM_INV_EDIT_ITEM,
    ADMIN_PERM_INV_CLEAR,
    ADMIN_PERM_PROP_GIVE,
    ADMIN_PERM_PROP_REMOVE,
    ADMIN_PERM_PROP_CREATE,
    ADMIN_PERM_PROP_EDIT,
    ADMIN_PERM_ENT_CREATE,
    ADMIN_PERM_ENT_EDIT,
    ADMIN_PERM_VEH_SPAWN,
    ADMIN_PERM_VEH_DELETE,
    ADMIN_PERM_VEH_KEYS,
    ADMIN_PERM_VEH_REFUEL,
    ADMIN_PERM_VEH_REPAIR,
    ADMIN_PERM_VEH_TELEPORT,
    ADMIN_PERM_WORLD_TELEPORT,
    ADMIN_PERM_WORLD_WEATHER,
    ADMIN_PERM_WORLD_TIME,
    ADMIN_PERM_WORLD_ANNOUNCE,
    ADMIN_PERM_SERVER_SAVE,
    ADMIN_PERM_SERVER_RESTART,
    ADMIN_PERM_COUNT
};

enum E_PUNISHMENT_TYPE
{
    PUNISHMENT_MUTE = 0,
    PUNISHMENT_WARN,
    PUNISHMENT_DEMORGAN,
    PUNISHMENT_BAN_TEMP,
    PUNISHMENT_BAN_PERM
};

enum E_ADMIN_PERM_META
{
    E_APM_KEY[ADMIN_PERMISSION_KEY_LEN],
    E_APM_NAME[ADMIN_PERMISSION_NAME_LEN],
    E_APM_CATEGORY[ADMIN_PERMISSION_CATEGORY_LEN]
};

enum E_ADMIN_ROLE_DATA
{
    bool:E_AR_VALID,
    E_AR_DB_ID,
    E_AR_NAME[MAX_ADMIN_ROLE_NAME],
    E_AR_LEVEL,
    bool:E_AR_IS_ROOT,
    bool:E_AR_IS_SYSTEM
};

// =============================================================================
//  2. ИНКАПСУЛИРОВАННОЕ СОСТОЯНИЕ RBAC (static stock)
// =============================================================================

static stock sAdminRoles[MAX_ADMIN_ROLES][E_ADMIN_ROLE_DATA];
static stock sAdminRolePerms[MAX_ADMIN_ROLES][MAX_ADMIN_PERMISSIONS];
static stock sAdminRoleCount = 0;
static stock sNextAdminRoleDbId = 1;

static stock sPlayerAdminRole[MAX_PLAYERS];
static stock bool:sPlayerAdminLoaded[MAX_PLAYERS];
static stock sPlayerMuteUntil[MAX_PLAYERS];
static stock sPlayerWarnCount[MAX_PLAYERS];

static stock sAdminSqlBuffer[768];

static stock const sAdminPermMeta[ADMIN_PERM_TOTAL][E_ADMIN_PERM_META] =
{
    { "", "Без права", "Службове" },
    { "ADMIN_PANEL_ACCESS", "Доступ до адмін-панелі", "Доступ" },
    { "ADMIN_HELP_ACCESS", "Доступ до довідки /ahelp", "Доступ" },
    { "MANAGE_ADMINS", "Призначення та зняття адміністраторів", "Доступ" },
    { "MANAGE_ROLES", "Створення та налаштування адмін-ролей", "Доступ" },
    { "VIEW_AUDIT", "Перегляд журналу аудиту", "Доступ" },
    { "VIEW_ANTICHEAT", "Перегляд статистики античиту", "Доступ" },
    { "PLAYER_TELEPORT", "Телепорт до гравця (/goto)", "Гравці" },
    { "PLAYER_GET_HERE", "Телепорт гравця до себе (/gethere)", "Гравці" },
    { "PLAYER_SPECTATE", "Стеження за гравцем (/sp)", "Гравці" },
    { "PLAYER_FREEZE", "Заморожування та розморожування гравця", "Гравці" },
    { "PLAYER_SLAP", "Ляпас гравцю (slap)", "Гравці" },
    { "PLAYER_SET_STATS", "Зміна HP, броні та фізіології", "Гравці" },
    { "PLAYER_SET_SKIN", "Видача комплекту одягу (скін-предмет)", "Гравці" },
    { "PLAYER_KICK", "Кік та тихий кік", "Гравці" },
    { "PLAYER_BAN", "Тимчасовий та перманентний бан", "Гравці" },
    { "PLAYER_UNBAN", "Розбан акаунта", "Гравці" },
    { "PLAYER_MUTE", "Мут гравця", "Гравці" },
    { "PLAYER_WARN", "Видача попередження (warn)", "Гравці" },
    { "PLAYER_JAIL", "Адмін-в'язниця (деморган)", "Гравці" },
    { "PLAYER_SET_WANTED", "Зміна рівня розшуку", "Гравці" },
    { "ORG_SET_LEADER", "Призначення лідера організації", "Фракції" },
    { "ORG_SET_MEMBER", "Призначення учасника організації", "Фракції" },
    { "ORG_MANAGE_RANKS", "Керування рангами організації", "Фракції" },
    { "CHAR_SET_LEVEL", "Зміна рівня персонажа", "Персонаж" },
    { "CHAR_SET_EXP", "Зміна досвіду персонажа", "Персонаж" },
    { "CHAR_SET_SKILLS", "Зміна навичок персонажа", "Персонаж" },
    { "CHAR_SET_LICENSES", "Керування ліцензіями", "Персонаж" },
    { "CHAR_SET_STATUS", "Зміна статусу персонажа", "Персонаж" },
    { "ECON_GIVE_CASH", "Видача та вилучення готівки", "Економіка" },
    { "ECON_SET_BANK", "Зміна банківського балансу", "Економіка" },
    { "ECON_CLEAR_DEBT", "Погашення банківського боргу", "Економіка" },
    { "ECON_ISSUE_DEBT", "Видача банківського боргу", "Економіка" },
    { "INV_VIEW", "Перегляд інвентарю та сховищ", "Інвентар" },
    { "INV_GIVE_ITEM", "Видача предметів", "Інвентар" },
    { "INV_EDIT_ITEM", "Редагування предметів", "Інвентар" },
    { "INV_CLEAR", "Очищення інвентарю", "Інвентар" },
    { "PROP_GIVE", "Видача нерухомості", "Нерухомість" },
    { "PROP_REMOVE", "Вилучення нерухомості", "Нерухомість" },
    { "PROP_CREATE", "Створення нерухомості (/createprop)", "Нерухомість" },
    { "PROP_EDIT", "Редагування нерухомості (/editprop, /delprop)", "Нерухомість" },
    { "ENT_CREATE", "Створення підприємств і робочих зон (/createent)", "Економіка" },
    { "ENT_EDIT", "Редагування підприємств (/editent, /delent)", "Економіка" },
    { "VEH_SPAWN", "Спавн транспорту", "Транспорт" },
    { "VEH_DELETE", "Видалення та респавн транспорту", "Транспорт" },
    { "VEH_KEYS", "Видача ключів від транспорту", "Транспорт" },
    { "VEH_REFUEL", "Заправка транспорту", "Транспорт" },
    { "VEH_REPAIR", "Ремонт транспорту", "Транспорт" },
    { "VEH_TELEPORT", "Телепорт транспорту", "Транспорт" },
    { "WORLD_TELEPORT", "Телепорт за координатами та світами", "Світ" },
    { "WORLD_WEATHER", "Зміна погоди", "Світ" },
    { "WORLD_TIME", "Зміна часу доби", "Світ" },
    { "WORLD_ANNOUNCE", "Глобальні оголошення", "Світ" },
    { "SERVER_SAVE", "Аварійне збереження бази даних", "Сервер" },
    { "SERVER_RESTART", "Перезапуск сервера", "Сервер" }
};

// =============================================================================
//  3. ВНУТРЕННИЕ ФУНКЦИИ РОЛЕЙ И ИГРОКОВ
// =============================================================================

static stock Internal_FindRoleIndexByDbId(role_db_id)
{
    if (role_db_id <= 0)
    {
        return ADMIN_INVALID_ROLE;
    }
    for (new i = 0; i < sAdminRoleCount; i++)
    {
        if (sAdminRoles[i][E_AR_VALID] && sAdminRoles[i][E_AR_DB_ID] == role_db_id)
        {
            return i;
        }
    }
    return ADMIN_INVALID_ROLE;
}

static stock Internal_FindRoleIndexByName(const name[])
{
    for (new i = 0; i < sAdminRoleCount; i++)
    {
        if (sAdminRoles[i][E_AR_VALID] && !strcmp(sAdminRoles[i][E_AR_NAME], name, true))
        {
            return i;
        }
    }
    return ADMIN_INVALID_ROLE;
}

static stock Internal_AddRoleToPool(db_id, const name[], level, bool:is_root, bool:is_system)
{
    new slot = ADMIN_INVALID_ROLE;
    for (new i = 0; i < sAdminRoleCount; i++)
    {
        if (!sAdminRoles[i][E_AR_VALID])
        {
            slot = i;
            break;
        }
    }
    if (slot == ADMIN_INVALID_ROLE)
    {
        if (sAdminRoleCount >= MAX_ADMIN_ROLES)
        {
            return ADMIN_INVALID_ROLE;
        }
        slot = sAdminRoleCount;
        sAdminRoleCount++;
    }

    sAdminRoles[slot][E_AR_VALID] = true;
    sAdminRoles[slot][E_AR_DB_ID] = db_id;
    format(sAdminRoles[slot][E_AR_NAME], MAX_ADMIN_ROLE_NAME, "%s", name);
    sAdminRoles[slot][E_AR_LEVEL] = level;
    sAdminRoles[slot][E_AR_IS_ROOT] = is_root;
    sAdminRoles[slot][E_AR_IS_SYSTEM] = is_system;

    for (new p = 0; p < MAX_ADMIN_PERMISSIONS; p++)
    {
        sAdminRolePerms[slot][p] = is_root;
    }

    if (db_id >= sNextAdminRoleDbId)
    {
        sNextAdminRoleDbId = db_id + 1;
    }
    return slot;
}

static stock Internal_FindPlayerByAccountId(account_id)
{
    if (account_id <= 0)
    {
        return INVALID_PLAYER_ID;
    }
    foreach (new playerid : Player)
    {
        if (Account_IsLogged(playerid) && Account_GetId(playerid) == account_id)
        {
            return playerid;
        }
    }
    return INVALID_PLAYER_ID;
}

static stock Internal_ApplyRoleToOnline(account_id, role_db_id)
{
    new const playerid = Internal_FindPlayerByAccountId(account_id);
    if (playerid == INVALID_PLAYER_ID)
    {
        return 0;
    }
    sPlayerAdminRole[playerid] = Internal_FindRoleIndexByDbId(role_db_id);
    sPlayerAdminLoaded[playerid] = true;
    return 1;
}

// =============================================================================
//  4. ПУБЛИЧНЫЙ API RBAC
// =============================================================================

stock Admin_ResetRuntime()
{
    sAdminRoleCount = 0;
    sNextAdminRoleDbId = 1;
    for (new i = 0; i < MAX_ADMIN_ROLES; i++)
    {
        sAdminRoles[i][E_AR_VALID] = false;
        for (new p = 0; p < MAX_ADMIN_PERMISSIONS; p++)
        {
            sAdminRolePerms[i][p] = false;
        }
    }
    for (new p = 0; p < MAX_PLAYERS; p++)
    {
        sPlayerAdminRole[p] = ADMIN_INVALID_ROLE;
        sPlayerAdminLoaded[p] = false;
        sPlayerMuteUntil[p] = 0;
        sPlayerWarnCount[p] = 0;
    }
    return 1;
}

stock Admin_LoadRoles()
{
    Admin_ResetRuntime();

    if (Engine_CallSyncInit("GET", "/admin/roles", "{}"))
    {
        new const roleRows = Bridge_RespArraySize("roles");
        for (new row = 0; row < roleRows; row++)
        {
            new name[MAX_ADMIN_ROLE_NAME];
            new const dbId = Bridge_RespArrayGetInt("roles", row, "id", 0);
            Bridge_RespArrayGetString("roles", row, "name", name, sizeof(name));
            new const level = Bridge_RespArrayGetInt("roles", row, "level", 1);
            new const isRoot = Bridge_RespArrayGetInt("roles", row, "is_root", 0);
            new const isSystem = Bridge_RespArrayGetInt("roles", row, "is_system", 0);
            Internal_AddRoleToPool(dbId, name, level, (isRoot != 0), (isSystem != 0));
        }

        new const permRows = Bridge_RespArraySize("permissions");
        for (new row = 0; row < permRows; row++)
        {
            new key[ADMIN_PERMISSION_KEY_LEN];
            new const roleDbId = Bridge_RespArrayGetInt("permissions", row, "role_id", 0);
            Bridge_RespArrayGetString("permissions", row, "permission_key", key, sizeof(key));
            new const allowed = Bridge_RespArrayGetInt("permissions", row, "is_allowed", 0);

            new const roleIndex = Internal_FindRoleIndexByDbId(roleDbId);
            if (roleIndex == ADMIN_INVALID_ROLE || sAdminRoles[roleIndex][E_AR_IS_ROOT])
            {
                continue;
            }

            for (new p = 1; p < _:ADMIN_PERM_COUNT; p++)
            {
                if (!strcmp(sAdminPermMeta[p][E_APM_KEY], key, true))
                {
                    sAdminRolePerms[roleIndex][p] = (allowed != 0);
                    break;
                }
            }
        }
    }

    if (Admin_GetRootRoleDbId() == 0)
    {
        new rootRoleId = 1;
        if (Internal_FindRoleIndexByDbId(rootRoleId) != ADMIN_INVALID_ROLE)
        {
            rootRoleId = sNextAdminRoleDbId++;
        }
        Internal_AddRoleToPool(rootRoleId, "Root-адміністратор", 100, true, true);
    }

    printf("%s [Systems/Admin] Loaded admin roles: %d (Root: %s).",
        SERVER_LOG_PREFIX,
        sAdminRoleCount,
        (Admin_GetRootRoleDbId() > 0) ? ("Yes") : ("No"));
    return 1;
}

stock Admin_GetRootRoleDbId()
{
    for (new i = 0; i < sAdminRoleCount; i++)
    {
        if (sAdminRoles[i][E_AR_VALID] && sAdminRoles[i][E_AR_IS_ROOT])
        {
            return sAdminRoles[i][E_AR_DB_ID];
        }
    }
    return 0;
}

stock Admin_GetRoleDbIdByIndex(index)
{
    if (index < 0 || index >= sAdminRoleCount || !sAdminRoles[index][E_AR_VALID])
    {
        return 0;
    }
    return sAdminRoles[index][E_AR_DB_ID];
}

stock Admin_GetRoleNameByDbId(role_db_id, output[], len = sizeof(output))
{
    output[0] = EOS;
    new const index = Internal_FindRoleIndexByDbId(role_db_id);
    if (index == ADMIN_INVALID_ROLE)
    {
        return 0;
    }
    format(output, len, "%s", sAdminRoles[index][E_AR_NAME]);
    return 1;
}

stock Admin_GetRoleLevelByDbId(role_db_id)
{
    new const index = Internal_FindRoleIndexByDbId(role_db_id);
    if (index == ADMIN_INVALID_ROLE)
    {
        return 0;
    }
    return sAdminRoles[index][E_AR_LEVEL];
}

stock Admin_IsRoot(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !sPlayerAdminLoaded[playerid])
    {
        return 0;
    }
    new const index = sPlayerAdminRole[playerid];
    if (index == ADMIN_INVALID_ROLE)
    {
        return 0;
    }
    return sAdminRoles[index][E_AR_IS_ROOT] ? 1 : 0;
}

stock bool:Admin_HasPermission(playerid, E_ADMIN_PERM:perm)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !IsPlayerConnected(playerid))
    {
        return false;
    }
    if (!sPlayerAdminLoaded[playerid] || !Account_IsLogged(playerid))
    {
        return false;
    }

    new const index = sPlayerAdminRole[playerid];
    if (index == ADMIN_INVALID_ROLE || !sAdminRoles[index][E_AR_VALID])
    {
        return false;
    }
    if (sAdminRoles[index][E_AR_IS_ROOT])
    {
        return true;
    }
    if (_:perm <= 0 || _:perm >= _:ADMIN_PERM_COUNT)
    {
        return false;
    }
    return (sAdminRolePerms[index][_:perm] != 0);
}

stock Admin_GetRoleName(playerid, output[], len = sizeof(output))
{
    output[0] = EOS;
    if (playerid < 0 || playerid >= MAX_PLAYERS || !sPlayerAdminLoaded[playerid])
    {
        return 0;
    }
    new const index = sPlayerAdminRole[playerid];
    if (index == ADMIN_INVALID_ROLE)
    {
        return 0;
    }
    format(output, len, "%s", sAdminRoles[index][E_AR_NAME]);
    return 1;
}

stock Admin_GetRoleLevel(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !sPlayerAdminLoaded[playerid])
    {
        return 0;
    }
    new const index = sPlayerAdminRole[playerid];
    if (index == ADMIN_INVALID_ROLE)
    {
        return 0;
    }
    return sAdminRoles[index][E_AR_LEVEL];
}

stock Admin_GetPlayerRoleDbId(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !sPlayerAdminLoaded[playerid])
    {
        return 0;
    }
    new const index = sPlayerAdminRole[playerid];
    if (index == ADMIN_INVALID_ROLE)
    {
        return 0;
    }
    return sAdminRoles[index][E_AR_DB_ID];
}

stock Admin_GetPermissionKey(E_ADMIN_PERM:perm, output[], len = sizeof(output))
{
    output[0] = EOS;
    if (_:perm <= 0 || _:perm >= _:ADMIN_PERM_COUNT)
    {
        return 0;
    }
    new idx = _:perm;
    format(output, len, "%s", sAdminPermMeta[idx][E_APM_KEY]);
    return 1;
}

stock Admin_GetPermissionNameRu(E_ADMIN_PERM:perm, output[], len = sizeof(output))
{
    output[0] = EOS;
    if (_:perm <= 0 || _:perm >= _:ADMIN_PERM_COUNT)
    {
        return 0;
    }
    new idx = _:perm;
    format(output, len, "%s", sAdminPermMeta[idx][E_APM_NAME]);
    return 1;
}

stock Admin_GetPermissionCategoryRu(E_ADMIN_PERM:perm, output[], len = sizeof(output))
{
    output[0] = EOS;
    if (_:perm <= 0 || _:perm >= _:ADMIN_PERM_COUNT)
    {
        return 0;
    }
    new idx = _:perm;
    format(output, len, "%s", sAdminPermMeta[idx][E_APM_CATEGORY]);
    return 1;
}

stock Admin_GetRolePermission(role_db_id, E_ADMIN_PERM:perm)
{
    new const index = Internal_FindRoleIndexByDbId(role_db_id);
    if (index == ADMIN_INVALID_ROLE || _:perm <= 0 || _:perm >= _:ADMIN_PERM_COUNT)
    {
        return 0;
    }
    if (sAdminRoles[index][E_AR_IS_ROOT])
    {
        return 1;
    }
    return sAdminRolePerms[index][_:perm] ? 1 : 0;
}

stock Admin_GetRoleCount()
{
    return sAdminRoleCount;
}

timer Admin_DelayedKick[250](playerid, sessionToken)
{
    if (Config_ValidatePlayerToken(playerid, sessionToken))
    {
        Kick(playerid);
    }
}

// =============================================================================
//  5. АУДИТ И НАКАЗАНИЯ
// =============================================================================

stock Admin_Audit(playerid, target_account_id, target_char_id, const action[], item_def_id, amount, const details[])
{
    new admin_account_id = 0;
    new actor_char_id = 0;
    if (playerid >= 0 && playerid < MAX_PLAYERS)
    {
        if (Account_IsLogged(playerid)) admin_account_id = Account_GetId(playerid);
        if (Character_IsLoaded(playerid)) actor_char_id = Character_GetId(playerid);
    }
    return Audit_LogAdmin(admin_account_id, target_account_id, target_char_id, actor_char_id,
        action, "ADMIN_PANEL", "PLAYER", item_def_id, amount, details);
}

stock Admin_LogDenied(playerid, const action[], const details[])
{
    #pragma unused action
    new admin_account_id = 0;
    new actor_char_id = 0;
    if (playerid >= 0 && playerid < MAX_PLAYERS)
    {
        if (Account_IsLogged(playerid)) admin_account_id = Account_GetId(playerid);
        if (Character_IsLoaded(playerid)) actor_char_id = Character_GetId(playerid);
    }
    return Audit_LogAdmin(admin_account_id, 0, 0, actor_char_id, "ADMIN_DENIED",
        "ADMIN_PANEL", "ACCESS", 0, 0, details);
}

stock bool:Admin_IsMuted(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return false;
    }
    if (sPlayerMuteUntil[playerid] == 0)
    {
        return false;
    }
    if (sPlayerMuteUntil[playerid] <= gettime())
    {
        sPlayerMuteUntil[playerid] = 0;
        return false;
    }
    return true;
}

stock Admin_GetMuteSecondsLeft(playerid)
{
    if (!Admin_IsMuted(playerid))
    {
        return 0;
    }
    return sPlayerMuteUntil[playerid] - gettime();
}

stock Admin_Unmute(playerid, target_playerid)
{
    if (target_playerid < 0 || target_playerid >= MAX_PLAYERS || !Character_IsLoaded(target_playerid))
    {
        return 0;
    }
    sPlayerMuteUntil[target_playerid] = 0;
    new const target_account_id = Account_GetId(target_playerid);
    if (target_account_id > 0 && DB_IsConnected())
    {
        new const admin_account_id = Account_IsLogged(playerid) ? Account_GetId(playerid) : 0;
        format(sAdminSqlBuffer, sizeof(sAdminSqlBuffer),
            "{\"admin_account_id\":%d,\"target_account_id\":%d,\"punishment_type\":\"MUTE\"}",
            admin_account_id,
            target_account_id);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/admin/unpunish", sAdminSqlBuffer);
    }
    SendClientMessage(target_playerid, COLOR_UI_INFO, "Адміністратор зняв із вас мут.");
    Admin_Audit(playerid, target_account_id, Character_GetId(target_playerid), "ADMIN_UNMUTE", 0, 0, "Зняття муту");
    return 1;
}

stock Admin_GetWarnCount(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS) return 0;
    return sPlayerWarnCount[playerid];
}

stock bool:Admin_BanAccount(playerid, target_account_id, minutes, const reason[])
{
    if (target_account_id <= 0)
    {
        return false;
    }

    new admin_account_id = Account_IsLogged(playerid) ? Account_GetId(playerid) : 0;
    new target_char_id = 0;
    new const target_playerid = Internal_FindPlayerByAccountId(target_account_id);
    if (target_playerid != INVALID_PLAYER_ID && Character_IsLoaded(target_playerid))
    {
        target_char_id = Character_GetId(target_playerid);
    }

    if (DB_IsConnected())
    {
        new escReason[192];
        Bridge_EscapeJson(reason, escReason, sizeof(escReason));
        format(sAdminSqlBuffer, sizeof(sAdminSqlBuffer),
            "{\"admin_account_id\":%d,\"target_account_id\":%d,\"target_char_id\":%d,\"punishment_type\":\"%s\",\"reason\":\"%s\",\"duration_seconds\":%d}",
            admin_account_id,
            target_account_id,
            target_char_id,
            (minutes > 0) ? ("BAN_TEMP") : ("BAN_PERM"),
            escReason,
            (minutes > 0) ? (minutes * 60) : 0);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/admin/punish", sAdminSqlBuffer);
    }

    if (target_playerid != INVALID_PLAYER_ID)
    {
        if (minutes > 0)
        {
            new msg[192];
            format(msg, sizeof(msg),
                "Вас заблоковано на %d хв. Причина: %s", minutes, reason);
            SendClientMessage(target_playerid, COLOR_UI_ERROR, msg);
        }
        else
        {
            SendClientMessage(target_playerid, COLOR_UI_ERROR,
                "Вас заблоковано назавжди. Причину вказано в журналі адміністрації.");
        }
        defer Admin_DelayedKick(target_playerid, Config_GetPlayerSessionToken(target_playerid));
    }

    Admin_Audit(playerid, target_account_id, target_char_id, "ADMIN_BAN", 0, minutes, reason);
    return true;
}

stock bool:Admin_UnbanAccount(playerid, target_account_id)
{
    if (target_account_id <= 0)
    {
        return false;
    }
    new const admin_account_id = Account_IsLogged(playerid) ? Account_GetId(playerid) : 0;

    if (DB_IsConnected())
    {
        format(sAdminSqlBuffer, sizeof(sAdminSqlBuffer),
            "{\"admin_account_id\":%d,\"target_account_id\":%d,\"punishment_type\":\"BAN_ANY\"}",
            admin_account_id,
            target_account_id);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/admin/unpunish", sAdminSqlBuffer);
    }

    Admin_Audit(playerid, target_account_id, 0, "ADMIN_UNBAN", 0, 0, "Зняття бану");
    return true;
}

stock Admin_Punish(playerid, target_playerid, E_PUNISHMENT_TYPE:type, const reason[], duration_sec)
{
    if (target_playerid < 0 || target_playerid >= MAX_PLAYERS || !IsPlayerConnected(target_playerid))
    {
        return 0;
    }
    if (!Character_IsLoaded(target_playerid))
    {
        return 0;
    }

    new const target_account_id = Account_GetId(target_playerid);
    new const target_char_id = Character_GetId(target_playerid);
    new const admin_account_id = Account_IsLogged(playerid) ? Account_GetId(playerid) : 0;

    if (target_account_id <= 0)
    {
        return 0;
    }

    if (type == PUNISHMENT_BAN_TEMP || type == PUNISHMENT_BAN_PERM)
    {
        return Admin_BanAccount(playerid, target_account_id, (type == PUNISHMENT_BAN_PERM) ? 0 : (duration_sec / 60), reason) ? 1 : 0;
    }

    if (type == PUNISHMENT_MUTE)
    {
        sPlayerMuteUntil[target_playerid] = gettime() + ((duration_sec > 0) ? duration_sec : 300);
        SendClientMessage(target_playerid, COLOR_UI_ERROR, "Вам видано мут. Причину вказав адміністратор.");
    }
    else if (type == PUNISHMENT_WARN)
    {
        sPlayerWarnCount[target_playerid]++;
        new msg[160];
        format(msg, sizeof(msg), "Ви отримали попередження (%d). Причина: %s",
            sPlayerWarnCount[target_playerid], reason);
        SendClientMessage(target_playerid, COLOR_UI_WARNING, msg);
    }
    else if (type == PUNISHMENT_DEMORGAN)
    {
        Justice_AdminJail(target_playerid, duration_sec, reason);
    }

    new typeName[24];
    if (type == PUNISHMENT_MUTE) format(typeName, sizeof(typeName), "MUTE");
    else if (type == PUNISHMENT_WARN) format(typeName, sizeof(typeName), "WARN");
    else format(typeName, sizeof(typeName), "DEMORGAN");
    if (DB_IsConnected())
    {
        new escReason[192];
        Bridge_EscapeJson(reason, escReason, sizeof(escReason));
        format(sAdminSqlBuffer, sizeof(sAdminSqlBuffer),
            "{\"admin_account_id\":%d,\"target_account_id\":%d,\"target_char_id\":%d,\"punishment_type\":\"%s\",\"reason\":\"%s\",\"duration_seconds\":%d}",
            admin_account_id,
            target_account_id,
            target_char_id,
            typeName,
            escReason,
            (duration_sec > 0) ? duration_sec : 0);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/admin/punish", sAdminSqlBuffer);
    }

    Admin_Audit(playerid, target_account_id, target_char_id, "ADMIN_PUNISH", 0, duration_sec, reason);
    return 1;
}

// =============================================================================
//  6. УПРАВЛЕНИЕ РОЛЯМИ И СОСТАВОМ
// =============================================================================

stock Admin_CreateRole(playerid, const name[], level)
{
    if (!Admin_HasPermission(playerid, ADMIN_PERM_MANAGE_ROLES))
    {
        Admin_LogDenied(playerid, "ADMIN_ROLE_CREATE", "Недостатньо прав MANAGE_ROLES");
        return 0;
    }
    if (strlen(name) < 2 || level < 1 || level > 99 || Internal_FindRoleIndexByName(name) != ADMIN_INVALID_ROLE)
    {
        return 0;
    }
    if (!Admin_IsRoot(playerid) && level >= Admin_GetRoleLevel(playerid))
    {
        Admin_LogDenied(playerid, "ADMIN_ROLE_CREATE", "Не можна створити роль свого рівня або вище");
        return 0;
    }
    if (sAdminRoleCount >= MAX_ADMIN_ROLES)
    {
        return 0;
    }

    new const role_db_id = sNextAdminRoleDbId++;
    new const index = Internal_AddRoleToPool(role_db_id, name, level, false, false);
    if (index == ADMIN_INVALID_ROLE)
    {
        return 0;
    }

    if (DB_IsConnected())
    {
        new escName[64];
        new const admin_account_id = Account_IsLogged(playerid) ? Account_GetId(playerid) : 0;
        Bridge_EscapeJson(name, escName, sizeof(escName));
        format(sAdminSqlBuffer, sizeof(sAdminSqlBuffer),
            "{\"force_id\":%d,\"admin_account_id\":%d,\"name\":\"%s\",\"level\":%d}",
            role_db_id,
            admin_account_id,
            escName,
            level);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/admin/roles/create", sAdminSqlBuffer);
    }

    new details[160];
    format(details, sizeof(details), "Створено адмін-роль \"%s\" (рівень %d)", name, level);
    Admin_Audit(playerid, 0, 0, "ADMIN_ROLE_CREATE", 0, level, details);
    return role_db_id;
}

stock Admin_DeleteRole(playerid, role_db_id)
{
    if (!Admin_HasPermission(playerid, ADMIN_PERM_MANAGE_ROLES))
    {
        Admin_LogDenied(playerid, "ADMIN_ROLE_DELETE", "Недостатньо прав MANAGE_ROLES");
        return 0;
    }
    new const index = Internal_FindRoleIndexByDbId(role_db_id);
    if (index == ADMIN_INVALID_ROLE || sAdminRoles[index][E_AR_IS_ROOT] || sAdminRoles[index][E_AR_IS_SYSTEM])
    {
        return 0;
    }
    if (!Admin_IsRoot(playerid) && sAdminRoles[index][E_AR_LEVEL] >= Admin_GetRoleLevel(playerid))
    {
        Admin_LogDenied(playerid, "ADMIN_ROLE_DELETE", "Не можна видалити роль свого рівня або вище");
        return 0;
    }

    new roleName[MAX_ADMIN_ROLE_NAME];
    format(roleName, sizeof(roleName), "%s", sAdminRoles[index][E_AR_NAME]);
    sAdminRoles[index][E_AR_VALID] = false;
    for (new p = 0; p < MAX_ADMIN_PERMISSIONS; p++)
    {
        sAdminRolePerms[index][p] = false;
    }

    if (DB_IsConnected())
    {
        new const admin_account_id = Account_IsLogged(playerid) ? Account_GetId(playerid) : 0;
        format(sAdminSqlBuffer, sizeof(sAdminSqlBuffer),
            "{\"admin_account_id\":%d,\"role_id\":%d}",
            admin_account_id,
            role_db_id);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/admin/roles/delete", sAdminSqlBuffer);
    }

    foreach (new target : Player)
    {
        if (sPlayerAdminRole[target] == index)
        {
            sPlayerAdminRole[target] = ADMIN_INVALID_ROLE;
        }
    }

    new details[160];
    format(details, sizeof(details), "Видалено адмін-роль \"%s\" (id %d)", roleName, role_db_id);
    Admin_Audit(playerid, 0, 0, "ADMIN_ROLE_DELETE", 0, role_db_id, details);
    return 1;
}

stock Admin_SetRolePermission(playerid, role_db_id, E_ADMIN_PERM:perm, bool:allowed)
{
    if (!Admin_HasPermission(playerid, ADMIN_PERM_MANAGE_ROLES))
    {
        Admin_LogDenied(playerid, "ADMIN_ROLE_PERM", "Недостатньо прав MANAGE_ROLES");
        return 0;
    }
    new const index = Internal_FindRoleIndexByDbId(role_db_id);
    if (index == ADMIN_INVALID_ROLE || _:perm <= 0 || _:perm >= _:ADMIN_PERM_COUNT)
    {
        return 0;
    }
    if (sAdminRoles[index][E_AR_IS_ROOT])
    {
        return 0;
    }
    if (!Admin_IsRoot(playerid))
    {
        if (sAdminRoles[index][E_AR_LEVEL] >= Admin_GetRoleLevel(playerid))
        {
            Admin_LogDenied(playerid, "ADMIN_ROLE_PERM", "Не можна змінювати права ролі свого рівня або вище.");
            return 0;
        }
        if (allowed && !Admin_HasPermission(playerid, perm))
        {
            Admin_LogDenied(playerid, "ADMIN_ROLE_PERM", "Не можна видати право, якого немає у вас.");
            return 0;
        }
    }

    sAdminRolePerms[index][_:perm] = allowed ? 1 : 0;

    if (DB_IsConnected())
    {
        new key[ADMIN_PERMISSION_KEY_LEN];
        new const admin_account_id = Account_IsLogged(playerid) ? Account_GetId(playerid) : 0;
        Admin_GetPermissionKey(perm, key, sizeof(key));
        format(sAdminSqlBuffer, sizeof(sAdminSqlBuffer),
            "{\"admin_account_id\":%d,\"role_id\":%d,\"permission_key\":\"%s\",\"is_allowed\":%s}",
            admin_account_id,
            role_db_id,
            key,
            allowed ? ("true") : ("false"));
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/admin/roles/permission", sAdminSqlBuffer);
    }

    new details[160];
    new const permIndex = _:perm;
    format(details, sizeof(details), "Роль %d: право %s = %s", role_db_id,
        sAdminPermMeta[permIndex][E_APM_KEY], allowed ? ("дозволено") : ("заборонено"));
    Admin_Audit(playerid, 0, 0, "ADMIN_ROLE_PERM", 0, _:perm, details);
    return 1;
}

stock Admin_AssignRole(playerid, target_account_id, role_db_id)
{
    if (!Admin_HasPermission(playerid, ADMIN_PERM_MANAGE_ADMINS))
    {
        Admin_LogDenied(playerid, "ADMIN_ROLE_ASSIGN", "Недостатньо прав MANAGE_ADMINS");
        return 0;
    }
    if (target_account_id <= 0)
    {
        return 0;
    }

    if (role_db_id <= 0)
    {
        new const target_playerid = Internal_FindPlayerByAccountId(target_account_id);
        if (target_playerid != INVALID_PLAYER_ID && Admin_IsRoot(target_playerid))
        {
            Admin_LogDenied(playerid, "ADMIN_ROLE_ASSIGN", "Роль Root не можна зняти через адмін-панель");
            return 0;
        }
    }

    if (role_db_id > 0)
    {
        new const index = Internal_FindRoleIndexByDbId(role_db_id);
        if (index == ADMIN_INVALID_ROLE)
        {
            return 0;
        }
        if (sAdminRoles[index][E_AR_IS_ROOT] && !Admin_IsRoot(playerid))
        {
            Admin_LogDenied(playerid, "ADMIN_ROLE_ASSIGN", "Призначати роль Root може лише Root");
            return 0;
        }
        if (!Admin_IsRoot(playerid) && sAdminRoles[index][E_AR_LEVEL] > Admin_GetRoleLevel(playerid))
        {
            Admin_LogDenied(playerid, "ADMIN_ROLE_ASSIGN", "Не можна призначити роль вище за свій рівень");
            return 0;
        }
    }

    if (DB_IsConnected())
    {
        new const admin_account_id = Account_IsLogged(playerid) ? Account_GetId(playerid) : 0;
        format(sAdminSqlBuffer, sizeof(sAdminSqlBuffer),
            "{\"admin_account_id\":%d,\"target_account_id\":%d,\"role_id\":%d}",
            admin_account_id,
            target_account_id,
            (role_db_id > 0) ? role_db_id : 0);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/admin/assign", sAdminSqlBuffer);
    }

    Internal_ApplyRoleToOnline(target_account_id, (role_db_id > 0) ? role_db_id : 0);

    new details[160];
    format(details, sizeof(details), "Акаунт %d: призначено адмін-роль %d", target_account_id, role_db_id);
    Admin_Audit(playerid, target_account_id, 0, "ADMIN_ROLE_ASSIGN", 0, role_db_id, details);
    return 1;
}

stock Admin_RemoveRole(playerid, target_account_id)
{
    return Admin_AssignRole(playerid, target_account_id, 0);
}

stock bool:Admin_BanOffline(playerid, const field[], const value[], minutes, const reason[])
{
    if (strlen(value) < 2)
    {
        return false;
    }
    new column[16];
    if (!strcmp(field, "nick", true)) format(column, sizeof(column), "username");
    else if (!strcmp(field, "ip", true)) format(column, sizeof(column), "last_ip");
    else if (!strcmp(field, "hwid", true)) format(column, sizeof(column), "last_hwid");
    else return false;

    new admin_account_id = Account_IsLogged(playerid) ? Account_GetId(playerid) : 0;
    if (DB_IsConnected())
    {
        new escValue[128];
        new escReason[192];
        Bridge_EscapeJson(value, escValue, sizeof(escValue));
        Bridge_EscapeJson(reason, escReason, sizeof(escReason));
        format(sAdminSqlBuffer, sizeof(sAdminSqlBuffer),
            "{\"admin_account_id\":%d,\"target_account_id\":0,\"match_field\":\"%s\",\"match_value\":\"%s\",\"punishment_type\":\"%s\",\"reason\":\"%s\",\"duration_seconds\":%d}",
            admin_account_id,
            column,
            escValue,
            (minutes > 0) ? ("BAN_TEMP") : ("BAN_PERM"),
            escReason,
            (minutes > 0) ? (minutes * 60) : 0);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/admin/punish", sAdminSqlBuffer);
    }

    new details[192];
    format(details, sizeof(details), "Офлайн-бан за %s \"%s\" на %d хв: %s", field, value, minutes, reason);
    Admin_Audit(playerid, 0, 0, "ADMIN_BAN_OFFLINE", 0, minutes, details);
    return true;
}

stock bool:Admin_UnbanByUsername(playerid, const username[])
{
    if (strlen(username) < 2)
    {
        return false;
    }
    new admin_account_id = Account_IsLogged(playerid) ? Account_GetId(playerid) : 0;

    if (DB_IsConnected())
    {
        new escUser[64];
        Bridge_EscapeJson(username, escUser, sizeof(escUser));
        format(sAdminSqlBuffer, sizeof(sAdminSqlBuffer),
            "{\"admin_account_id\":%d,\"target_username\":\"%s\",\"punishment_type\":\"BAN_ANY\"}",
            admin_account_id,
            escUser);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/admin/unpunish", sAdminSqlBuffer);
    }

    new details[128];
    format(details, sizeof(details), "Розбан акаунта \"%s\"", username);
    Admin_Audit(playerid, 0, 0, "ADMIN_UNBAN_OFFLINE", 0, 0, details);
    return true;
}

// =============================================================================
//  7. ЗАГРУЗКА РОЛИ И НАКАЗАНИЙ ПРИ ВХОДЕ
// =============================================================================

stock Admin_LoadPlayerRole(playerid)
{
    sPlayerAdminRole[playerid] = ADMIN_INVALID_ROLE;
    sPlayerAdminLoaded[playerid] = false;
    sPlayerMuteUntil[playerid] = 0;
    sPlayerWarnCount[playerid] = 0;

    new const account_id = Account_GetId(playerid);
    if (account_id <= 0 || !DB_IsConnected())
    {
        sPlayerAdminLoaded[playerid] = true;
        return 0;
    }

    new endpoint[64];
    format(endpoint, sizeof(endpoint), "/admin/account-state?account_id=%d", account_id);
    Engine_RequestAsync(
        playerid,
        Config_GetPlayerSessionToken(playerid),
        "GET",
        endpoint,
        "{}",
        "OnAdminAccountStateLoaded",
        "dd",
        playerid,
        Config_GetPlayerSessionToken(playerid));
    return 1;
}

stock Admin_LoadPunishments(playerid)
{
    return Admin_LoadPlayerRole(playerid);
}

forward OnAdminAccountStateLoaded(playerid, sessionToken);
public OnAdminAccountStateLoaded(playerid, sessionToken)
{
    if (!Config_ValidatePlayerToken(playerid, sessionToken))
    {
        return 0;
    }

    if (!Bridge_RespOk())
    {
        sPlayerAdminLoaded[playerid] = true;
        return 1;
    }

    new const role_db_id = Bridge_RespGetInt("role_id", 0);
    sPlayerAdminRole[playerid] = Internal_FindRoleIndexByDbId(role_db_id);
    sPlayerAdminLoaded[playerid] = true;

    sPlayerMuteUntil[playerid] = 0;
    sPlayerWarnCount[playerid] = 0;

    new const rows = Bridge_RespArraySize("punishments");
    for (new row = 0; row < rows; row++)
    {
        new typeStr[16];
        Bridge_RespArrayGetString("punishments", row, "punishment_type", typeStr, sizeof(typeStr));
        new const expiresUnix = Bridge_RespArrayGetInt("punishments", row, "expires_unix", 0);

        if (!strcmp(typeStr, "MUTE", true))
        {
            sPlayerMuteUntil[playerid] = (expiresUnix > 0) ? expiresUnix : (gettime() + 86400);
        }
        else if (!strcmp(typeStr, "WARN", true))
        {
            sPlayerWarnCount[playerid]++;
        }
    }
    return 1;
}

forward bool:Admin_CheckPropCreatePerm(playerid, const action[]);
public bool:Admin_CheckPropCreatePerm(playerid, const action[])
{
    if (Admin_HasPermission(playerid, ADMIN_PERM_PROP_CREATE))
    {
        return true;
    }
    SendClientMessage(playerid, COLOR_UI_ERROR, "Недостатньо прав для цієї дії (потрібне право PROP_CREATE).");
    Admin_LogDenied(playerid, action, "Відмова RBAC: потрібне право PROP_CREATE");
    return false;
}

forward bool:Admin_CheckPropEditPerm(playerid, const action[]);
public bool:Admin_CheckPropEditPerm(playerid, const action[])
{
    if (Admin_HasPermission(playerid, ADMIN_PERM_PROP_EDIT))
    {
        return true;
    }
    SendClientMessage(playerid, COLOR_UI_ERROR, "Недостатньо прав для цієї дії (потрібне право PROP_EDIT).");
    Admin_LogDenied(playerid, action, "Відмова RBAC: потрібне право PROP_EDIT");
    return false;
}

forward bool:Admin_HasPropEditPermSilent(playerid);
public bool:Admin_HasPropEditPermSilent(playerid)
{
    return Admin_HasPermission(playerid, ADMIN_PERM_PROP_EDIT);
}

forward Admin_AuditPropertyAction(playerid, prop_db_id, const action[], amount, const details[]);
public Admin_AuditPropertyAction(playerid, prop_db_id, const action[], amount, const details[])
{
    Admin_Audit(playerid, 0, 0, action, 0, (amount != 0) ? amount : prop_db_id, details);
    return 1;
}

forward bool:Admin_CheckEntCreatePerm(playerid, const action[]);
public bool:Admin_CheckEntCreatePerm(playerid, const action[])
{
    if (Admin_HasPermission(playerid, ADMIN_PERM_ENT_CREATE))
    {
        return true;
    }
    SendClientMessage(playerid, COLOR_UI_ERROR, "Недостатньо прав для цієї дії (потрібне право ENT_CREATE).");
    Admin_LogDenied(playerid, action, "Відмова RBAC: потрібне право ENT_CREATE");
    return false;
}

forward bool:Admin_CheckEntEditPerm(playerid, const action[]);
public bool:Admin_CheckEntEditPerm(playerid, const action[])
{
    if (Admin_HasPermission(playerid, ADMIN_PERM_ENT_EDIT))
    {
        return true;
    }
    SendClientMessage(playerid, COLOR_UI_ERROR, "Недостатньо прав для цієї дії (потрібне право ENT_EDIT).");
    Admin_LogDenied(playerid, action, "Відмова RBAC: потрібне право ENT_EDIT");
    return false;
}

forward Admin_AuditEnterpriseAction(playerid, ent_db_id, const action[], amount, const details[]);
public Admin_AuditEnterpriseAction(playerid, ent_db_id, const action[], amount, const details[])
{
    Admin_Audit(playerid, 0, 0, action, 0, (amount != 0) ? amount : ent_db_id, details);
    return 1;
}

forward bool:Admin_HasEntManageOverride(playerid);
public bool:Admin_HasEntManageOverride(playerid)
{
    return Admin_HasPermission(playerid, ADMIN_PERM_ENT_EDIT);
}

forward bool:Admin_HasJailOverride(playerid);
public bool:Admin_HasJailOverride(playerid)
{
    return Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_JAIL);
}

forward OnAdminGiveOutfitResponse(playerid, sessionToken);
public OnAdminGiveOutfitResponse(playerid, sessionToken)
{
    if (!IsPlayerConnected(playerid) || gPlayerSessionToken[playerid] != sessionToken)
    {
        return 0;
    }
    return 1;
}

// Фаза 17.2: Видача скіна через /apanel та /setskin виключно як фізичного предмета одягу (ID 91) у PLAYER_LAYER1
stock bool:Admin_GiveOutfitItem(playerid, target_playerid, skin_id)
{
    if (!Admin_HasPermission(playerid, ADMIN_PERM_PLAYER_SET_SKIN) &&
        !Admin_HasPermission(playerid, ADMIN_PERM_INV_GIVE_ITEM))
    {
        Admin_LogDenied(playerid, "ADMIN_GIVE_OUTFIT_ITEM",
            "Відмова RBAC: потрібне право PLAYER_SET_SKIN або INV_GIVE_ITEM");
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Адмін-панель]: Недостатньо прав для видачі комплекту одягу.");
        return false;
    }

    if (target_playerid < 0 || target_playerid >= MAX_PLAYERS ||
        !IsPlayerConnected(target_playerid) || !Character_IsLoaded(target_playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Адмін-панель]: Цільового гравця не знайдено або персонажа не завантажено.");
        return false;
    }

    if (!Character_IsValidOutfitSkin(skin_id))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Адмін-панель]: Некоректний ID скіна (допустимий діапазон: 1..311, окрім 74).");
        return false;
    }

    new const layer1Slot = Character_GetLayer1Slot(target_playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Адмін-панель]: Зовнішній інвентар (Шар 1) цілі ще не готовий.");
        return false;
    }

    new outfitCode[48];
    Bridge_EncodeSkinCode(skin_id, outfitCode, sizeof(outfitCode));

    new outItemSlot = INVALID_STORAGE_ITEM_SLOT;
    new const E_STORAGE_RESULT:giveRes = Storage_GiveItem(
        layer1Slot,
        ITEM_ID_CLOTHING_OUTFIT,
        1,
        0,
        100.0,
        skin_id,
        CLOTHING_STATE_BAG,
        outfitCode,
        outItemSlot,
        playerid);

    if (giveRes != STORAGE_RES_OK || !Storage_IsValidItemSlot(outItemSlot))
    {
        if (giveRes == STORAGE_RES_WEIGHT_EXCEEDED || giveRes == STORAGE_RES_VOLUME_EXCEEDED)
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Адмін-панель]: У зовнішньому інвентарі (Шар 1) гравця недостатньо місця (потрібно 3000 г / 3000 мл).");
        }
        else if (giveRes == STORAGE_RES_LOCKED)
        {
            SendClientMessage(playerid, COLOR_UI_WARNING,
                "[Адмін-панель]: Інвентар гравця зараз зайнятий іншою транзакцією. Спробуйте ще раз.");
        }
        else
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Адмін-панель]: Не вдалося видати комплект одягу до інвентарю гравця.");
        }
        return false;
    }

    new const itemInstanceId = Storage_GetItemDbId(outItemSlot);
    new const adminAccountId = Account_IsLogged(playerid) ? Account_GetId(playerid) : 0;
    new const actorCharId = Character_IsLoaded(playerid) ? Character_GetId(playerid) : 0;
    new const targetAccountId = Account_GetId(target_playerid);
    new const targetCharId = Character_GetId(target_playerid);

    if (DB_IsConnected() && targetCharId > 0)
    {
        new escCode[64];
        Bridge_EscapeJson(outfitCode, escCode, sizeof(escCode));
        format(sAdminSqlBuffer, sizeof(sAdminSqlBuffer),
            "{\"admin_account_id\":%d,\"actor_char_id\":%d,\"target_char_id\":%d,\"force_id\":%d,\"outfit_code\":\"%s\",\"meta_int1\":%d,\"meta_int2\":0,\"skip_audit\":true}",
            adminAccountId,
            actorCharId,
            targetCharId,
            itemInstanceId,
            escCode,
            skin_id);
        Engine_RequestAsync(
            playerid,
            Config_GetPlayerSessionToken(playerid),
            "POST",
            "/admin/give-outfit-item",
            sAdminSqlBuffer,
            "OnAdminGiveOutfitResponse",
            "dd",
            playerid,
            Config_GetPlayerSessionToken(playerid));
    }

    Character_SyncInventorySkin(target_playerid);
    Survival_RecalculateEncumbrance(target_playerid);

    new auditDetails[192];
    format(auditDetails, sizeof(auditDetails),
        "Issued GEAR_CLOTHING_OUTFIT (item_def_id=91, meta_int1=%d, meta_int2=0, code=%s, instance=%d) to char=%d",
        skin_id, outfitCode, itemInstanceId, targetCharId);
    Admin_Audit(playerid, targetAccountId, targetCharId, "ADMIN_GIVE_OUTFIT_ITEM",
        ITEM_ID_CLOTHING_OUTFIT, skin_id, auditDetails);

    new targetName[MAX_PLAYER_NAME + 1], msg[224];
    Character_GetRpName(target_playerid, targetName, sizeof(targetName));

    format(msg, sizeof(msg),
        "[Адмін-панель]: Комплект одягу (скін #%d, 3.0 кг) видано до інвентарю %s [ID %d].",
        skin_id, targetName, target_playerid);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    format(msg, sizeof(msg),
        "[Гардероб]: Адміністратор видав вам комплект одягу (скін #%d) у зовнішній інвентар (/inv -> Використати).",
        skin_id);
    SendClientMessage(target_playerid, COLOR_UI_INFO, msg);
    return true;
}

// =============================================================================
//  8. ХУКИ
// =============================================================================

hook OnGameModeInit()
{
    Admin_ResetRuntime();
    Admin_LoadRoles();
    return 1;
}

hook OnPlayerConnect(playerid)
{
    sPlayerAdminRole[playerid] = ADMIN_INVALID_ROLE;
    sPlayerAdminLoaded[playerid] = false;
    sPlayerMuteUntil[playerid] = 0;
    sPlayerWarnCount[playerid] = 0;
    return 1;
}

hook OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason
    sPlayerAdminRole[playerid] = ADMIN_INVALID_ROLE;
    sPlayerAdminLoaded[playerid] = false;
    sPlayerMuteUntil[playerid] = 0;
    sPlayerWarnCount[playerid] = 0;
    return 1;
}

hook OnAccountAuthenticated(playerid, bool:isNewRegistration)
{
    #pragma unused isNewRegistration
    Admin_LoadPlayerRole(playerid);
    return 1;
}

hook OnPlayerSpawn(playerid)
{
    if (!sPlayerAdminLoaded[playerid] && Account_IsLogged(playerid))
    {
        Admin_LoadPlayerRole(playerid);
    }
    return 1;
}

hook OnPlayerText(playerid, text[])
{
    #pragma unused text
    if (Admin_IsMuted(playerid))
    {
        new msg[192];
        format(msg, sizeof(msg),
            "Ви позбавлені права писати в чат ще на %d сек. Причину муту вказав адміністратор.",
            Admin_GetMuteSecondsLeft(playerid));
        SendClientMessage(playerid, COLOR_UI_ERROR, msg);
        return Y_HOOKS_BREAK_RETURN_0;
    }
    return 1;
}
