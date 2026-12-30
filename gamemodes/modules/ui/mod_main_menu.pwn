/*
 * =============================================================================
 *  SAN ANDREAS RP — Главное меню персонажа (/mm), Кодекс команд (/help),
 *                   GPS-навигатор (/gps), Настройки (/settings) и Репорты (/report)
 *  Файл:      gamemodes/modules/ui/mod_main_menu.pwn
 *  Фаза:      ROADMAP [12.1, 12.3, 12.4] — Единая система взаимодействия (Command-First UX)
 *  Кодировка: Windows-1251 (CP1251) без BOM
 * =============================================================================
 */

#if defined _mod_main_menu_included
    #endinput
#endif
#define _mod_main_menu_included

#include <YSI_Coding\y_hooks>

// =============================================================================
//  1. КОНСТАНТЫ ИДЕНТИФИКАТОРОВ ДИАЛОГОВ (/mm, /help, /report, /settings, /gps)
// =============================================================================

#define DIALOG_MM_ROOT                          (2100)
#define DIALOG_MM_STATS_CARD                    (2101)
#define DIALOG_MM_SKILLS_CATEGORIES             (2102)
#define DIALOG_MM_SKILLS_LIST                   (2103)
#define DIALOG_MM_HELP_CATEGORIES               (2104)
#define DIALOG_MM_HELP_CONTENT                  (2105)
#define DIALOG_MM_REPORT_INPUT                  (2106)
#define DIALOG_MM_SETTINGS_LIST                 (2107)
#define DIALOG_MM_PASS_OLD                      (2108)
#define DIALOG_MM_PASS_NEW                      (2109)
#define DIALOG_MM_GPS_CATEGORIES                (2110)
#define DIALOG_MM_GPS_LOCATIONS                 (2111)
#define DIALOG_ADMIN_REPORTS_LIST               (2112)
#define DIALOG_ADMIN_REPORT_ACTIONS             (2113)
#define DIALOG_ADMIN_REPORT_REPLY               (2114)

#define MAX_ADMIN_REPORTS                       (64)
#define MAX_REPORT_TEXT_LEN                     (144)
#define REPORT_SUBMIT_COOLDOWN_SEC              (60)
#define MM_ACTION_COOLDOWN_MS                   (300)
#define MAX_GPS_POINTS                          (20)
#define MAX_MM_DIALOG_ROWS                      (32)

// =============================================================================
//  2. ПЕРЕЧИСЛЕНИЯ И ИНКАПСУЛИРОВАННЫЕ МАССИВЫ СОСТОЯНИЯ (static stock)
// =============================================================================

enum E_MM_ROOT_ITEM
{
    MM_ROOT_NONE = 0,
    MM_ROOT_STATS,
    MM_ROOT_SKILLS,
    MM_ROOT_HELP,
    MM_ROOT_REPORT,
    MM_ROOT_SETTINGS,
    MM_ROOT_GPS,
    MM_ROOT_ACT,
    MM_ROOT_INV
};

enum E_GPS_CATEGORY
{
    GPS_CAT_GOV_CIVIC = 0,
    GPS_CAT_LAW_EMERGENCY,
    GPS_CAT_PORTS_TRADE,
    GPS_CAT_PRIMARY_JOBS,
    GPS_CAT_INDUSTRY_SHOPS,
    GPS_CAT_CLEAR
};

enum E_GPS_POINT_DATA
{
    E_GPS_CATEGORY:E_GPS_CAT,
    E_GPS_NAME[56],
    E_GPS_CMD_HINT[32],
    Float:E_GPS_X,
    Float:E_GPS_Y,
    Float:E_GPS_Z
};

enum E_ADMIN_REPORT_ENTRY
{
    bool:E_REP_ACTIVE,
    E_REP_ID,
    E_REP_SENDER_PLAYERID,
    E_REP_SENDER_ACCOUNT_ID,
    E_REP_SENDER_CHAR_ID,
    E_REP_SENDER_NAME[MAX_PLAYER_NAME + 1],
    E_REP_TEXT[MAX_REPORT_TEXT_LEN],
    E_REP_CREATED_UNIX
};

static stock const sGpsCatalog[MAX_GPS_POINTS][E_GPS_POINT_DATA] =
{
    // 1. Государственные учреждения, банки и автосалоны (GPS_CAT_GOV_CIVIC)
    { GPS_CAT_GOV_CIVIC,      "Капітолій та Мерія штату (Лос-Сантос)", "/org /showpass",  1481.0,  -1771.0, 18.8 },
    { GPS_CAT_GOV_CIVIC,      "Центральний банк Лос-Сантоса",             "/bank /atm",      1461.5,  -1012.5, 26.8 },
    { GPS_CAT_GOV_CIVIC,      "Фінансовий банк Сан-Фієрро",       "/bank /atm",     -1981.5,    137.3, 27.7 },
    { GPS_CAT_GOV_CIVIC,      "Комерційний банк Лас-Вентураса",    "/bank /atm",      2134.2,   1990.1, 10.8 },
    { GPS_CAT_GOV_CIVIC,      "Автосалон Лос-Сантоса",             "/vbuy /cars",     2135.0,   1398.0, 10.8 },
    { GPS_CAT_GOV_CIVIC,      "Автосалон Сан-Фієрро",               "/vbuy /cars",    -1980.0,    120.0, 27.7 },

    // 2. Экстренные службы и правоохранительные органы (GPS_CAT_LAW_EMERGENCY)
    { GPS_CAT_LAW_EMERGENCY,  "Лікарня All Saints (Швидка LS)",   "/triage /treat",  1172.8,  -1323.4, 15.4 },
    { GPS_CAT_LAW_EMERGENCY,  "Поліція Лос-Сантоса (Штаб LSPD)", "/arrest /warrant",1554.9,  -1675.6, 16.2 },
    { GPS_CAT_LAW_EMERGENCY,  "Поліція Сан-Фієрро (Штаб SFPD)", "/arrest /warrant",-1605.5,   710.8, 13.9 },
    { GPS_CAT_LAW_EMERGENCY,  "Поліція Лас-Вентураса (Штаб LVPD)",     "/arrest /warrant",2287.0,   2431.8, 10.8 },
    { GPS_CAT_LAW_EMERGENCY,  "Департамент шерифа округу (SASD)",     "/arrest /warrant", 627.6,   -571.8, 17.9 },
    { GPS_CAT_LAW_EMERGENCY,  "Польовий офіс ФБР (Сан-Фієрро)",          "/wiretap /ev",   -2442.2,    502.3, 30.1 },

    // 3. Торговые порты и логистические терминалы (GPS_CAT_PORTS_TRADE)
    { GPS_CAT_PORTS_TRADE,    "Порт Лос-Сантоса (Ocean Docks)",       "/port /contracts",2746.1,  -2437.2, 13.6 },
    { GPS_CAT_PORTS_TRADE,    "Порт Сан-Фієрро (Термінал Доків)",    "/port /contracts",-1704.5,   136.0,  3.55 },
    { GPS_CAT_PORTS_TRADE,    "Вантажний термінал Лас-Вентураса",          "/port /contracts",2115.2,    920.1, 10.8 },

    // 4. Первичная добыча сырья: шахта, нефтевышка, лесопилка, ферма (GPS_CAT_PRIMARY_JOBS)
    { GPS_CAT_PRIMARY_JOBS,   "Залізорудний кар'єр Hunter Quarry",                "/mine /deliver",   595.4,    872.6,-42.5 },
    { GPS_CAT_PRIMARY_JOBS,   "Нафтове родовище Octane Springs",               "/mine /deliver",   261.2,   1411.8, 10.6 },
    { GPS_CAT_PRIMARY_JOBS,   "Лісопилка Angel Pine",             "/mine /deliver",  -533.8,   -179.4, 78.4 },
    { GPS_CAT_PRIMARY_JOBS,   "Зернова ферма Flint County",                "/mine /deliver",  -382.1,  -1426.3, 25.7 },

    // 5. Заводы, переработка и торговля (GPS_CAT_INDUSTRY_SHOPS)
    { GPS_CAT_INDUSTRY_SHOPS, "Металургійний завод Ocean Docks",       "/craft /market",  2180.5,  -2253.8, 13.5 }
};

static stock sAdminReports[MAX_ADMIN_REPORTS][E_ADMIN_REPORT_ENTRY];
static stock sNextReportSeqId = 1;

static stock E_MM_ROOT_ITEM:sPlayerMmRootMap[MAX_PLAYERS][12];
static stock sPlayerMmRootCount[MAX_PLAYERS];

static stock sPlayerSkillCatMap[MAX_PLAYERS][8];
static stock sPlayerHelpCatMap[MAX_PLAYERS][10];
static stock sPlayerGpsPointMap[MAX_PLAYERS][MAX_GPS_POINTS];
static stock sPlayerGpsPointCount[MAX_PLAYERS];
static stock bool:sPlayerGpsActive[MAX_PLAYERS];

static stock bool:sPlayerHintsEnabled[MAX_PLAYERS];
static stock bool:sPlayerTimestampHint[MAX_PLAYERS];
static stock sPlayerPendingNewPass[MAX_PLAYERS][36];
static stock sPlayerLastReportUnix[MAX_PLAYERS];
static stock sPlayerLastMmTick[MAX_PLAYERS];

static stock sAdminReportListMap[MAX_PLAYERS][MAX_ADMIN_REPORTS];
static stock sAdminReportListCount[MAX_PLAYERS];
static stock sAdminSelectedReportSlot[MAX_PLAYERS];
static stock sMmEmptyCmdParams[4];

// =============================================================================
//  3. ВНУТРЕННИЕ ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ (static stock)
// =============================================================================

static stock Internal_ResetPlayerMmState(playerid)
{
    sPlayerMmRootCount[playerid] = 0;
    sPlayerGpsPointCount[playerid] = 0;
    sPlayerGpsActive[playerid] = false;
    sPlayerHintsEnabled[playerid] = true;
    sPlayerTimestampHint[playerid] = true;
    sPlayerPendingNewPass[playerid][0] = '\0';
    sPlayerLastReportUnix[playerid] = 0;
    sPlayerLastMmTick[playerid] = 0;
    sAdminReportListCount[playerid] = 0;
    sAdminSelectedReportSlot[playerid] = -1;
}

static stock bool:Internal_CheckMmCooldown(playerid)
{
    new const nowTick = GetTickCount();
    if ((nowTick - sPlayerLastMmTick[playerid]) < MM_ACTION_COOLDOWN_MS)
    {
        return false;
    }
    sPlayerLastMmTick[playerid] = nowTick;
    return true;
}

static stock Internal_GetActiveReportCount()
{
    new count = 0;
    for (new i = 0; i < MAX_ADMIN_REPORTS; i++)
    {
        if (sAdminReports[i][E_REP_ACTIVE])
        {
            count++;
        }
    }
    return count;
}

static stock Internal_FindReportSlotById(report_id)
{
    if (report_id <= 0)
    {
        return -1;
    }
    for (new i = 0; i < MAX_ADMIN_REPORTS; i++)
    {
        if (sAdminReports[i][E_REP_ACTIVE] && sAdminReports[i][E_REP_ID] == report_id)
        {
            return i;
        }
    }
    return -1;
}

static stock Internal_NotifyAdminsNewReport(slot)
{
    if (slot < 0 || slot >= MAX_ADMIN_REPORTS || !sAdminReports[slot][E_REP_ACTIVE])
    {
        return 0;
    }

    new alert1[192], alert2[192];
    format(alert1, sizeof(alert1),
        "{FFAA00}[Репорт #%d] {FFFFFF}Від %s [ID %d | Перс. #%d]: {FFF59D}%s",
        sAdminReports[slot][E_REP_ID],
        sAdminReports[slot][E_REP_SENDER_NAME],
        sAdminReports[slot][E_REP_SENDER_PLAYERID],
        sAdminReports[slot][E_REP_SENDER_CHAR_ID],
        sAdminReports[slot][E_REP_TEXT]);
    format(alert2, sizeof(alert2),
        "{FFAA00}[Черга репортів] {88CCFF}Активних звернень: %d. Використовуйте /reports, /ans [id] [відповідь] або /apanel -> Репорти.",
        Internal_GetActiveReportCount());

    foreach (new adminId : Player)
    {
        if (!IsPlayerConnected(adminId) || !Character_IsLoaded(adminId))
        {
            continue;
        }
        if (Admin_HasPermission(adminId, ADMIN_PERM_PANEL_ACCESS) || Admin_IsRoot(adminId))
        {
            SendClientMessage(adminId, COLOR_UI_WARNING, alert1);
            SendClientMessage(adminId, COLOR_UI_INFO, alert2);
        }
    }
    return 1;
}

// =============================================================================
//  4. РАЗДЕЛЫ ГЛАВНОГО МЕНЮ (/mm): СТАТИСТИКА, НАВЫКИ, /help, /gps, /settings
// =============================================================================

/*
 * 4.1. Полная карточка статистики персонажа (/stats и раздел 1 в /mm)
 */
stock MainMenu_ShowCharacterStats(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Статистика]: Ваш персонаж ще не завантажений.");
        return 0;
    }

    new rpName[MAX_PLAYER_NAME + 1], roleName[48], ssnBuf[20], ibanBuf[24];
    Character_GetRpName(playerid, rpName, sizeof(rpName));
    Roles_GetNameRu(Character_GetRoleId(playerid), roleName, sizeof(roleName));
    Character_GetSSN(playerid, ssnBuf, sizeof(ssnBuf));
    if (ssnBuf[0] == '\0')
    {
        format(ssnBuf, sizeof(ssnBuf), "Не призначено");
    }
    Character_GetBankIban(playerid, ibanBuf, sizeof(ibanBuf));
    if (ibanBuf[0] == '\0')
    {
        format(ibanBuf, sizeof(ibanBuf), "Немає рахунку");
    }

    new orgName[64], rankTitle[48];
    new const orgId = Character_GetOrgId(playerid);
    new const rankId = Character_GetOrgRankId(playerid);
    if (orgId > 0 && Organizations_IsValid(orgId))
    {
        Organizations_GetName(orgId, orgName, sizeof(orgName));
        new const orgSlot = Organizations_FindByDbId(orgId);
        new const rankIdx = (orgSlot >= 0) ? Organizations_GetRankIndexByDbId(orgSlot, rankId) : -1;
        if (rankIdx >= 0)
        {
            Organizations_GetRankTitle(orgId, rankIdx, rankTitle, sizeof(rankTitle));
        }
        else
        {
            format(rankTitle, sizeof(rankTitle), "Учасник");
        }
    }
    else
    {
        format(orgName, sizeof(orgName), "Немає (Цивільний)");
        format(rankTitle, sizeof(rankTitle), "Н/Д");
    }

    new const cleanUsd = Banking_GetPhysicalCash(playerid, CURRENCY_USD, CASH_FLAG_CLEAN);
    new const dirtyUsd = Banking_GetPhysicalCash(playerid, CURRENCY_USD, CASH_FLAG_DIRTY);
    new const eurCash = Banking_GetPhysicalCash(playerid, CURRENCY_EUR, -1);
    new const cnyCash = Banking_GetPhysicalCash(playerid, CURRENCY_CNY, -1);

    new cleanUsdStr[32], dirtyUsdStr[32], bankStr[32], debtStr[32];
    Utils_FormatMoney(cleanUsd, cleanUsdStr, sizeof(cleanUsdStr));
    Utils_FormatMoney(dirtyUsd, dirtyUsdStr, sizeof(dirtyUsdStr));
    Utils_FormatMoney(Character_GetBankBalanceUsd(playerid), bankStr, sizeof(bankStr));
    Utils_FormatMoney(Character_GetBankDebtUsd(playerid), debtStr, sizeof(debtStr));

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    new const layer2Slot = Character_GetLayer2Slot(playerid);

    new const l1W = Storage_IsValidSlot(layer1Slot) ? Storage_GetCurrentWeight(layer1Slot) : 0;
    new const l1MaxW = Survival_GetMaxCarryWeightGrams(playerid);
    new const l1V = Storage_IsValidSlot(layer1Slot) ? Storage_GetCurrentVolume(layer1Slot) : 0;
    new const l1MaxV = Storage_IsValidSlot(layer1Slot) ? Storage_GetMaxVolume(layer1Slot) : DEFAULT_PLAYER_LAYER1_VOLUME_ML;

    new const l2W = Storage_IsValidSlot(layer2Slot) ? Storage_GetCurrentWeight(layer2Slot) : 0;
    new const l2MaxW = Storage_IsValidSlot(layer2Slot) ? Storage_GetMaxWeight(layer2Slot) : DEFAULT_PLAYER_LAYER2_WEIGHT_G;
    new const l2V = Storage_IsValidSlot(layer2Slot) ? Storage_GetCurrentVolume(layer2Slot) : 0;
    new const l2MaxV = Storage_IsValidSlot(layer2Slot) ? Storage_GetMaxVolume(layer2Slot) : DEFAULT_PLAYER_LAYER2_VOLUME_ML;

    new const wantedLvl = Character_GetWantedLevel(playerid);
    new const decayLeft = 3600 - (Character_GetActivePlaySeconds(playerid) % 3600);

    static body[2048];
    format(body, sizeof(body),
        "{FFC800}1. Особа та правовий профіль:{FFFFFF}\n" \
        "- RP-ім'я: {88CCFF}%s{FFFFFF} | Акаунт: {88CCFF}#%d{FFFFFF} | Персонаж: {88CCFF}#%d{FFFFFF}\n" \
        "- Рівень: {66CC66}%d{FFFFFF} (Активний час: %d / 36000 сек) | Вік: {66CC66}%d р.{FFFFFF} (17 + Рівень)\n" \
        "- Громадянство: %s | Номер соцстрахування (SSN): {88CCFF}%s{FFFFFF}\n" \
        "- Стартова роль: {FFC800}%s (#%d){FFFFFF}\n" \
        "- Фракція / Організація: {88CCFF}%s{FFFFFF} | Ранг: {FFFFFF}%s\n" \
        "- Рівень розшуку: {FF4444}%d / 100{FFFFFF} (Спад -1 через: %d сек) | В'язниця: %d сек\n\n" \
        "{FFC800}2. Готівка та банківський рахунок:{FFFFFF}\n" \
        "- Чиста готівка (USD): {66CC66}%s{FFFFFF} | Брудна готівка (USD): {FF8A65}%s{FFFFFF}\n" \
        "- Іноземна валюта: {81D4FA}%d EUR{FFFFFF} | {FFD54F}%d CNY{FFFFFF}\n" \
        "- Банківський рахунок (IBAN): {88CCFF}%s{FFFFFF} | Баланс: {66CC66}%s{FFFFFF} | Кредитний борг: {FFAA00}%s{FFFFFF}\n\n" \
        "{FFC800}3. Фізіологія та двошаровий інвентар:{FFFFFF}\n" \
        "- Здоров'я: {66CC66}%.1f HP{FFFFFF} | Броня: {81D4FA}%.1f%%{FFFFFF} | Витривалість: {66CC66}%.1f%%{FFFFFF}\n" \
        "- Голод: {FFD54F}%.1f%%{FFFFFF} | Спрага: {81D4FA}%.1f%%{FFFFFF} | Стрес: {FFAB91}%.1f%%{FFFFFF} | Залежність: {CE93D8}%.1f%%{FFFFFF}\n" \
        "- Шар 1 (Зовнішній): {88CCFF}%d.%02d / %d.%02d кг{FFFFFF} | Об'єм: {88CCFF}%d.%02d / %d.%02d л{FFFFFF}\n" \
        "- Шар 2 (Прихований): {88CCFF}%d.%02d / %d.%02d кг{FFFFFF} | Об'єм: {88CCFF}%d.%02d / %d.%02d л{FFFFFF}",
        rpName, Account_GetId(playerid), Character_GetId(playerid),
        Character_GetLevel(playerid), Character_GetExpSeconds(playerid), Character_GetAge(playerid),
        (Character_GetCitizenship(playerid) == CITIZENSHIP_CITIZEN) ? ("{66CC66}Громадянин США{FFFFFF}") : ("{FFAA00}Іммігрант{FFFFFF}"),
        ssnBuf,
        roleName, Character_GetRoleId(playerid),
        orgName, rankTitle,
        wantedLvl, decayLeft, Character_GetJailSecondsLeft(playerid),
        cleanUsdStr, dirtyUsdStr,
        eurCash, cnyCash,
        ibanBuf, bankStr, debtStr,
        Character_GetHP(playerid), Character_GetArmour(playerid), Character_GetStamina(playerid),
        Character_GetHunger(playerid), Character_GetThirst(playerid), Character_GetStress(playerid), Character_GetAddiction(playerid),
        l1W / 1000, (l1W % 1000) / 10, l1MaxW / 1000, (l1MaxW % 1000) / 10,
        l1V / 1000, (l1V % 1000) / 10, l1MaxV / 1000, (l1MaxV % 1000) / 10,
        l2W / 1000, (l2W % 1000) / 10, l2MaxW / 1000, (l2MaxW % 1000) / 10,
        l2V / 1000, (l2V % 1000) / 10, l2MaxV / 1000, (l2MaxV % 1000) / 10
    );

    ShowPlayerDialog(
        playerid,
        DIALOG_MM_STATS_CARD,
        DIALOG_STYLE_MSGBOX,
        "{FFC800}SAN ANDREAS RP {FFFFFF}| Статистика персонажа (/stats)",
        body,
        "Головне меню",
        "Закрити"
    );
    return 1;
}

/*
 * 4.2. Просмотр 41 навыка по 5 категориям и перков выбранной роли (/skills в /mm)
 */
stock MainMenu_ShowSkillsHub(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        return 0;
    }

    new roleName[48];
    Roles_GetNameRu(Character_GetRoleId(playerid), roleName, sizeof(roleName));

    static body[768];
    body[0] = '\0';
    strcat(body, "Категорія\tКількість\tШкала\n", sizeof(body));
    strcat(body, "1. {FFD54F}Повна матриця (усі категорії)\t41 навичка\t0..1000\n", sizeof(body));
    strcat(body, "2. Володіння зброєю та бій\t18 навичок\t0..1000\n", sizeof(body));
    strcat(body, "3. Фізична підготовка та транспорт\t7 навичок\t0..1000\n", sizeof(body));
    strcat(body, "4. Кримінал та приховані дії\t6 навичок\t0..1000\n", sizeof(body));
    strcat(body, "5. Промисловий крафт і видобуток\t5 навичок\t0..1000\n", sizeof(body));
    strcat(body, "6. Медицина, криміналістика та виживання\t5 навичок\t0..1000\n", sizeof(body));

    new roleRow[160];
    format(roleRow, sizeof(roleRow),
        "7. {81D4FA}Стартова роль та перки (%s)\tРоль #%d\tПерки / Дебафи\n",
        roleName, Character_GetRoleId(playerid));
    strcat(body, roleRow, sizeof(body));

    for (new i = 0; i < 7; i++)
    {
        sPlayerSkillCatMap[playerid][i] = i;
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_MM_SKILLS_CATEGORIES,
        DIALOG_STYLE_TABLIST_HEADERS,
        "{FFC800}SAN ANDREAS RP {FFFFFF}| Навички та перки ролі (/skills)",
        body,
        "Переглянути",
        "Головне меню"
    );
    return 1;
}

static stock Internal_ShowSkillCategorySlice(playerid, categoryIdx)
{
    if (categoryIdx == 0)
    {
        Skills_ShowDialog(playerid);
        return 1;
    }
    if (categoryIdx == 6)
    {
        new card[1280];
        Roles_FormatDetailedCardRu(Character_GetRoleId(playerid), card, sizeof(card));
        ShowPlayerDialog(
            playerid,
            DIALOG_MM_SKILLS_LIST,
            DIALOG_STYLE_MSGBOX,
            "{FFC800}SAN ANDREAS RP {FFFFFF}| Стартова роль та модифікатори (/roleinfo)",
            card,
            "Назад",
            "Закрити"
        );
        return 1;
    }

    new firstIdx = 0, lastIdx = 17;
    new catTitle[64];
    switch (categoryIdx)
    {
        case 1: { firstIdx = 0;  lastIdx = 17; format(catTitle, sizeof(catTitle), "Зброя та бій (18 навичок)"); }
        case 2: { firstIdx = 18; lastIdx = 24; format(catTitle, sizeof(catTitle), "Фізика та транспорт (7 навичок)"); }
        case 3: { firstIdx = 25; lastIdx = 30; format(catTitle, sizeof(catTitle), "Кримінал та скритність (6 навичок)"); }
        case 4: { firstIdx = 31; lastIdx = 35; format(catTitle, sizeof(catTitle), "Виробництво та крафт (5 навичок)"); }
        case 5: { firstIdx = 36; lastIdx = 40; format(catTitle, sizeof(catTitle), "Медицина та виживання (5 навичок)"); }
    }

    static body[2048];
    body[0] = '\0';
    strcat(body, "Назва навички\tСфера\tПоточна / Межа\n", sizeof(body));

    new skName[48], skCat[32], row[160];
    for (new s = firstIdx; s <= lastIdx; s++)
    {
        new const E_SKILL_TYPE:sk = E_SKILL_TYPE:s;
        new const val = Skills_Get(playerid, sk);
        new const cap = Skills_GetCap(playerid, sk);
        Skills_GetNameRu(sk, skName, sizeof(skName));
        Skills_GetCategoryRu(sk, skCat, sizeof(skCat));

        format(row, sizeof(row), "%s\t%s\t%d / %d\n", skName, skCat, val, cap);
        strcat(body, row, sizeof(body));
    }

    new header[128];
    format(header, sizeof(header), "{FFC800}Матриця навичок {FFFFFF}| %s", catTitle);

    ShowPlayerDialog(
        playerid,
        DIALOG_MM_SKILLS_LIST,
        DIALOG_STYLE_TABLIST_HEADERS,
        header,
        body,
        "Назад",
        "Закрити"
    );
    return 1;
}

/*
 * 4.3. Полный структурированный Кодекс команд и механик сервера (/help)
 */
stock MainMenu_ShowHelpCodex(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        return 0;
    }

    new orgLabel[64];
    new const orgId = Character_GetOrgId(playerid);
    if (orgId > 0 && Organizations_IsValid(orgId))
    {
        Organizations_GetTag(orgId, orgLabel, sizeof(orgLabel));
    }
    else
    {
        format(orgLabel, sizeof(orgLabel), "Цивільний / Своя орг.");
    }

    static body[1024];
    body[0] = '\0';
    strcat(body, "Розділ\tОсновні команди\tПризначення\n", sizeof(body));
    strcat(body, "1. Керування та гарячі клавіші\t/act (Y), /inv (N), /mm (H/LALT)\tПК і мобільні\n", sizeof(body));
    strcat(body, "2. Рольова гра та чати\t/me, /do, /try, /todo, /b, /s, /w\tIC/OOC та документи\n", sizeof(body));
    strcat(body, "3. Інвентар, виживання і медицина\t/inv, /give, /pay, /triage, /treat, /ck\t2 шари і травми\n", sizeof(body));
    strcat(body, "4. Транспорт і нерухомість\t/engine, /lock, /trunk, /house, /garage\tКлючі, паливо, угон\n", sizeof(body));
    strcat(body, "5. Зв'язок, SIM-картки та рація\t/phone, /call, /sms, /radio, /sim\tТелефони і рації\n", sizeof(body));
    strcat(body, "6. Робота, крафт, порти та економіка\t/mine, /craft, /foundbiz, /editbiz, /biz\tЗамкнена економіка\n", sizeof(body));

    new facRow[160];
    format(facRow, sizeof(facRow),
        "7. {81D4FA}Ваша фракція та закон (%s)\t/org, /cuff, /search, /arrest, /ev\tДовідник фракцій\n",
        orgLabel);
    strcat(body, facRow, sizeof(body));

    for (new i = 0; i < 7; i++)
    {
        sPlayerHelpCatMap[playerid][i] = i;
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_MM_HELP_CATEGORIES,
        DIALOG_STYLE_TABLIST_HEADERS,
        "{FFC800}SAN ANDREAS RP {FFFFFF}| Довідка та кодекс команд (/help)",
        body,
        "Читати",
        "Головне меню"
    );
    return 1;
}

static stock Internal_ShowHelpCategoryPage(playerid, categoryIdx)
{
    static body[3072];
    body[0] = '\0';
    new title[128];

    switch (categoryIdx)
    {
        case 0: // 1. Core Controls & Hotkeys
        {
            format(title, sizeof(title), "{FFC800}Кодекс команд {FFFFFF}| 1. Керування та гарячі клавіші");
            strcat(body,
                "{FFC800}Командне керування (ПК і мобільні пристрої):{FFFFFF}\n" \
                "Кожна механіка на San Andreas RP має чат-команду, щоб гравці на ПК та мобільних (Android/iOS)\n" \
                "мали 100% рівні можливості. Гарячі клавіші працюють як швидкий доступ:\n\n" \
                "{66CC66}- Клавіша [Y] або /act (/interact):{FFFFFF} Сканує 3.0 м навколо: гравці, авто, предмети,\n" \
                "  тіла, двері, верстаки, порти, банки, сейфи фракцій та криміналістичні сліди.\n" \
                "{66CC66}- Клавіша [N] або /inv (/i):{FFFFFF} Відкриває двошаровий інвентар (Шар 1 зовнішній + Шар 2 таємний).\n" \
                "{66CC66}- Клавіша [H] / [LALT] або /mm (/menu):{FFFFFF} Відкриває головне меню, статистику, навички, GPS та репорти.\n\n" \
                "{FFC800}Основні команди навігації та інтерфейсу:{FFFFFF}\n" \
                "- {88CCFF}/mm{FFFFFF} (або {88CCFF}/menu{FFFFFF}) — Відкрити головне меню персонажа\n" \
                "- {88CCFF}/act{FFFFFF} (або {88CCFF}/interact{FFFFFF}) — Контекстний сканер взаємодії з оточенням і гравцями\n" \
                "- {88CCFF}/inv{FFFFFF} (або {88CCFF}/i{FFFFFF}) — Відкрити двошаровий інвентар (фізика грамів та мілілітрів)\n" \
                "- {88CCFF}/stats{FFFFFF} — Переглянути повну статистику, фінанси, вагу та фізіологію\n" \
                "- {88CCFF}/skills{FFFFFF} — Матриця 41 навички (0..1000) та перки стартової ролі ({88CCFF}/roleinfo{FFFFFF})\n" \
                "- {88CCFF}/gps{FFFFFF} — Прокласти маршрут до лікарень, поліції, портів, шахт, банків або скинути мітку\n" \
                "- {88CCFF}/report [текст]{FFFFFF} (або {88CCFF}/ask{FFFFFF}) — Поставити запитання або повідомити про порушення\n" \
                "- {88CCFF}/settings{FFFFFF} (або {88CCFF}/hud{FFFFFF}) — Перемкнути текстовий HUD, підказки та змінити пароль акаунту",
                sizeof(body));
        }
        case 1: // 2. Roleplay & Chat Commands
        {
            format(title, sizeof(title), "{FFC800}Кодекс команд {FFFFFF}| 2. Рольова гра та чат");
            strcat(body,
                "{FFC800}Команди рольової гри та спілкування:{FFFFFF}\n" \
                "Мова інтерфейсу сервера та офіційних повідомлень — українська; у IC/OOC чатах\n" \
                "дозволено спілкуватися будь-якою мовою.\n\n" \
                "- {88CCFF}/me [дія]{FFFFFF} — Фізична дія від першої особи (радіус 18 м + 3D-текст)\n" \
                "- {88CCFF}/do [опис]{FFFFFF} — Опис оточення або стану від третьої особи (радіус 18 м)\n" \
                "- {88CCFF}/try [спроба]{FFFFFF} — Випадкова перевірка дії з результатом {66BB6A}[Вдало]{FFFFFF} / {EF5350}[Невдало]{FFFFFF}\n" \
                "- {88CCFF}/todo [фраза]*[дія]{FFFFFF} — Сказати фразу одночасно з виконанням дії\n" \
                "- {88CCFF}/s [текст]{FFFFFF} (або {88CCFF}/shout{FFFFFF}) — Голосний крик у радіусі 32 м\n" \
                "- {88CCFF}/w [текст]{FFFFFF} (або {88CCFF}/whisper{FFFFFF}) — Тихий шепіт у радіусі 4 м\n" \
                "- {88CCFF}/b [текст]{FFFFFF} — Локальний позаігровий (OOC) чат (радіус 15 м)\n\n" \
                "{FFC800}Особисті документи та посвідчення:{FFFFFF}\n" \
                "- {88CCFF}/showpass [id]{FFFFFF} (або {88CCFF}/pass{FFFFFF}) — Показати паспорт штату San Andreas та SSN\n" \
                "- {88CCFF}/showlic [id]{FFFFFF} (або {88CCFF}/lic{FFFFFF}) — Показати ліцензію на зброю, техпаспорт та банк. картку",
                sizeof(body));
        }
        case 2: // 3. Inventory, Survival & Medical
        {
            format(title, sizeof(title), "{FFC800}Кодекс команд {FFFFFF}| 3. Інвентар, виживання і медицина");
            strcat(body,
                "{FFC800}Двошаровий інвентар та фізика боєприпасів:{FFFFFF}\n" \
                "- {88CCFF}Шар 1 (Зовнішній):{FFFFFF} Кишені, жилети та рюкзаки ({88CCFF}NESTED_BAG{FFFFFF}, глибина до 2). При смерті (PK)\n" \
                "  повністю випадає в контейнер {FF8A65}CORPSE_LOOT{FFFFFF}.\n" \
                "- {88CCFF}Шар 2 (Прихований):{FFFFFF} Паспорти, картки, ключі, телефони та одяг. Зберігається при PK.\n" \
                "- {88CCFF}/inv{FFFFFF} (або {88CCFF}/i{FFFFFF}) — Керувати речами, одягом, рюкзаками, викидати або передавати предмети\n" \
                "- {88CCFF}/pay [id] [сума]{FFFFFF} (або {88CCFF}/give [id] [сума]{FFFFFF}) — Передати фізичні банкноти USD\n" \
                "- {88CCFF}/unload{FFFFFF} — Розрядити або розділити набої між зброєю (окремих пачок набоїв немає)\n" \
                "- {88CCFF}/combine{FFFFFF} — Об'єднати набої двох однакових стволів (із перерахунком маси в грамах)\n\n" \
                "{FFC800}Зональні травми, кровотеча та медицина PK / CK:{FFFFFF}\n" \
                "- {88CCFF}/triage [id]{FFFFFF} — Оглянути пацієнта: травми голови, тулуба, переломи, шок і кровотечу\n" \
                "- {88CCFF}/treat [id]{FFFFFF} — Накласти бинт (венозна), джгут (артеріальна, 90 с), морфін або операцію\n" \
                "- {88CCFF}/frisk [id]{FFFFFF} — Поверхневий огляд зовнішнього спорядження (Шар 1)\n" \
                "- {88CCFF}/search [id]{FFFFFF} — Повний обшук Шару 1 + Шару 2 з вилученням (ціль у кайданках або з піднятими руками)\n" \
                "- {88CCFF}/pickpocket [id]{FFFFFF} — Спроба непомітної крадіжки з Шару 1 (навичка {FFC800}PICKPOCKETING{FFFFFF})\n" \
                "- {88CCFF}/ck{FFFFFF} — Добровільна незворотна смерть персонажа (Character Kill)",
                sizeof(body));
        }
        case 3: // 4. Vehicles & Real Estate
        {
            format(title, sizeof(title), "{FFC800}Кодекс команд {FFFFFF}| 4. Транспорт і нерухомість");
            strcat(body,
                "{FFC800}Транспорт, фізичні ключі, типи палива та викрадення:{FFFFFF}\n" \
                "- {88CCFF}/engine{FFFFFF} (або {88CCFF}/vengine{FFFFFF}, {88CCFF}/en{FFFFFF}) — Завести/заглушити двигун (потрібен ключ або злам)\n" \
                "- {88CCFF}/lock{FFFFFF} (або {88CCFF}/vlock{FFFFFF}) — Замкнути/відімкнути двері авто відповідним фізичним ключем\n" \
                "- {88CCFF}/trunk{FFFFFF} — Відкрити багажник (від 300 л у легкових до 100+ тонн у вантажівках)\n" \
                "- {88CCFF}/glovebox{FFFFFF} — Відкрити бардачок у салоні авто (5-10 л)\n" \
                "- {88CCFF}/refuel{FFFFFF} — Заправитися на АЗС або з каністри 20 л ({88CCFF}REGULAR{FFFFFF}, {88CCFF}DIESEL{FFFFFF}, {88CCFF}JET_FUEL{FFFFFF})\n" \
                "- {88CCFF}/repair{FFFFFF} — Відремонтувати двигун і кузов за допомогою набору механіка\n" \
                "- {88CCFF}/vstats{FFFFFF} — Перевірити номер, паливо та стан двигуна й кузова авто\n" \
                "- {88CCFF}/vkey{FFFFFF} — Зробити дублікат ключа авто | {88CCFF}/vbuy{FFFFFF} ({88CCFF}/cars{FFFFFF}) — Купити авто в салоні\n" \
                "- {88CCFF}/lockpick{FFFFFF} — Зламати замок авто або дверей | {88CCFF}/breakwindow{FFFFFF} — Розбити скло (залишає ДНК/скло)\n" \
                "- {88CCFF}/hotwire{FFFFFF} — Замкнути дроти запалювання | {88CCFF}/chopshop{FFFFFF} ({88CCFF}/chop{FFFFFF}) — Розібрати викрадене авто\n\n" \
                "{FFC800}Нерухомість, комунальні послуги та гаражі:{FFFFFF}\n" \
                "- {88CCFF}/house{FFFFFF} (або {88CCFF}/property{FFFFFF}, {88CCFF}/prop{FFFFFF}, {88CCFF}/rent{FFFFFF}) — Вхід/вихід, купівля, оренда або сховок\n" \
                "- {88CCFF}/plock{FFFFFF} — Замкнути/відімкнути двері житла | {88CCFF}/propertykey{FFFFFF} — Замовити дублікат ключа\n" \
                "- {88CCFF}/paybills{FFFFFF} (або {88CCFF}/payutils{FFFFFF}) — Сплатити рахунки за світло та воду\n" \
                "- {88CCFF}/vpark{FFFFFF} — Поставити авто в гараж | {88CCFF}/garage{FFFFFF} ({88CCFF}/vunpark{FFFFFF}) — Забрати авто з гаража\n" \
                "- {88CCFF}/kickdoor{FFFFFF} — Вибити замкнені двері одним ударом (перк ролі Ex-SWAT)",
                sizeof(body));
        }
        case 4: // 5. Telecom & Radio
        {
            format(title, sizeof(title), "{FFC800}Кодекс команд {FFFFFF}| 5. Зв'язок, SIM-картки та рація");
            strcat(body,
                "{FFC800}Смартфони, одноразові телефони та радіочастоти:{FFFFFF}\n" \
                "- Легальні SIM-картки реєструються на {88CCFF}SSN{FFFFFF} покупця. Одноразові {FFAB91}Burner-телефони{FFFFFF}\n" \
                "  не прив'язані до SSN і зберігають анонімність при стандартній перевірці білінгу.\n\n" \
                "- {88CCFF}/phone{FFFFFF} (або {88CCFF}/tel{FFFFFF}) — Відкрити телефон (номер, дзвінки, SMS, статус SIM)\n" \
                "- {88CCFF}/call [номер]{FFFFFF} — Набрати номер, відповісти або завершити дзвінок\n" \
                "- {88CCFF}/sms [номер] [текст]{FFFFFF} — Надіслати SMS на інший номер\n" \
                "- {88CCFF}/sim{FFFFFF} — Придбати нову SIM-картку в магазині\n" \
                "- {88CCFF}/insertsim [слот]{FFFFFF} — Вставити SIM у телефон | {88CCFF}/ejectsim{FFFFFF} — Вийняти активну SIM\n" \
                "- {88CCFF}/radio [кГц]{FFFFFF} — Налаштувати частоту рації (напр. {88CCFF}104500{FFFFFF} = 104.500 МГц, 0 = ВИМК.)\n" \
                "- {88CCFF}/r [текст]{FFFFFF} — Передати повідомлення на поточній частоті рації\n\n" \
                "{FFC800}Розвідка та прослуховування (ФБР / ЦРУ):{FFFFFF}\n" \
                "- {88CCFF}/wiretap [номер]{FFFFFF} — Поставити телефонний номер на федеральне прослуховування\n" \
                "- {88CCFF}/radioscan{FFFFFF} — Сканувати активні радіочастоти поблизу",
                sizeof(body));
        }
        case 5: // 6. Jobs, Crafting, Ports & Economy
        {
            format(title, sizeof(title), "{FFC800}Кодекс команд {FFFFFF}| 6. Робота, крафт, порти та економіка");
            strcat(body,
                "{FFC800}Замкнена економіка, світові порти та банки:{FFFFFF}\n" \
                "Жоден предмет чи долар не з'являється з повітря. Зарплати виплачуються виключно з\n" \
                "{66CC66}reserve_usd{FFFFFF} підприємства, а експорт ділиться: {FFC800}90% Власник / 5% Водій / 5% Мито{FFFFFF}.\n\n" \
                "- {88CCFF}/mine{FFFFFF} (або {88CCFF}/work{FFFFFF}) — Видобувати руду, нафту, деревину або зерно на родовищі\n" \
                "- {88CCFF}/deliver{FFFFFF} — Здати видобуту сировину на склад підприємства за зарплату\n" \
                "- {88CCFF}/craft{FFFFFF} — Виплавляти сталь, переробляти паливо/пластик або збирати зброю на верстаку\n" \
                "- {88CCFF}/foundbiz{FFFFFF} — Заснувати легальне підприємство або підпільну лабораторію/плантацію\n" \
                "- {88CCFF}/editbiz{FFFFFF} — Налаштувати планування, пікапи, робочі точки та місткість складу\n" \
                "- {88CCFF}/biz{FFFFFF} (або {88CCFF}/enterprise{FFFFFF}) — Керувати резервами, зарплатами та роздрібними товарами\n" \
                "- {88CCFF}/market{FFFFFF} — Переглянути або розмістити B2B-замовлення на сировину й товари\n" \
                "- {88CCFF}/auction{FFFFFF} — Торги за державні підприємства без власника на аукціоні\n" \
                "- {88CCFF}/port{FFFFFF} — Термінал імпорту/експорту в портах LS, SF або LV\n" \
                "- {88CCFF}/contracts{FFFFFF} (або {88CCFF}/contract{FFFFFF}) — Переглянути та взяти логістичні контракти далекобійника\n" \
                "- {88CCFF}/cargo{FFFFFF} — Завантажити або розвантажити вантажні ящики у кузов\n" \
                "- {88CCFF}/bank{FFFFFF} (або {88CCFF}/atm{FFFFFF}) — Рахунок, поповнення/зняття USD, перекази IBAN, обмін EUR/CNY\n" \
                "- {88CCFF}/cash{FFFFFF} — Перевірити чисті та брудні банкноти у кишенях\n" \
                "- {88CCFF}/launder{FFFFFF} (або {88CCFF}/wash{FFFFFF}) — Відмити брудну готівку через бізнес (комісія 15-25%)",
                sizeof(body));
        }
        case 6: // 7. Dynamic Faction & Law Enforcement Commands
        {
            new const orgId = Character_GetOrgId(playerid);
            new orgName[64], orgTag[16];
            if (orgId > 0 && Organizations_IsValid(orgId))
            {
                Organizations_GetName(orgId, orgName, sizeof(orgName));
                Organizations_GetTag(orgId, orgTag, sizeof(orgTag));
            }
            else
            {
                format(orgName, sizeof(orgName), "Без організації");
                format(orgTag, sizeof(orgTag), "НЕМАЄ");
            }

            format(title, sizeof(title), "{FFC800}Кодекс команд {FFFFFF}| 7. Фракції та закон (%s)", orgTag);
            new headerBlock[512];
            format(headerBlock, sizeof(headerBlock),
                "{FFC800}Ваша поточна організація:{FFFFFF} {88CCFF}%s [%s]{FFFFFF}\n\n" \
                "{FFC800}Загальні команди організацій та синдикатів:{FFFFFF}\n" \
                "- {88CCFF}/org{FFFFFF} — Панель керування організацією (ранги, права RBAC, склад, створення)\n" \
                "- {88CCFF}/orginvite [id]{FFFFFF} — Запросити гравця | {88CCFF}/orgfire [id]{FFFFFF} — Звільнити учасника\n" \
                "- {88CCFF}/orgvault{FFFFFF} — Відкрити фізичний сейф фракції ({88CCFF}ORG_VAULT{FFFFFF})\n" \
                "- {88CCFF}/orgbank{FFFFFF} — Корпоративний рахунок | {88CCFF}/orgradio{FFFFFF} — Налаштувати рацію фракції\n" \
                "- {88CCFF}/vaultbreak{FFFFFF} ({88CCFF}/crackvault{FFFFFF}) — Зламати сейф фракції вибухівкою або відмичками\n\n",
                orgName, orgTag);
            strcat(body, headerBlock, sizeof(body));

            strcat(body,
                "{FFC800}Правоохоронці, суд, криміналістика та уряд:{FFFFFF}\n" \
                "- {88CCFF}/cuff [id]{FFFFFF} / {88CCFF}/uncuff [id]{FFFFFF} — Одягнути або зняти сталеві кайданки\n" \
                "- {88CCFF}/frisk [id]{FFFFFF} — Огляд Шару 1 | {88CCFF}/search [id]{FFFFFF} — Повний обшук Шару 1 + Шару 2 з вилученням\n" \
                "- {88CCFF}/warrant [id] [рівень] [причина]{FFFFFF} — Оголосити в розшук (шкала 1..100)\n" \
                "- {88CCFF}/clearwanted [id]{FFFFFF} — Зняти рівень розшуку\n" \
                "- {88CCFF}/arrest [id]{FFFFFF} — Етап 1: помістити затриманого в кайданках до СІЗО біля камер відділку\n" \
                "- {88CCFF}/sentence [id] [state|supermax] [хв]{FFFFFF} — Етап 2: вирок суду (СІЗО -> в'язниця) | {88CCFF}/labor{FFFFFF} — Роботи\n" \
                "- {88CCFF}/raidbiz{FFFFFF} — Рейд та ліквідація підпільної лабораторії чи плантації (LSPD/SFPD/LVPD/SASD/FBI)\n" \
                "- {88CCFF}/evidence{FFFFFF} ({88CCFF}/ev{FFFFFF}) — Сканувати місце злочину на гільзи, ДНК крові, скло та сліди зламу\n" \
                "- {88CCFF}/wiretap [номер]{FFFFFF} та {88CCFF}/radioscan{FFFFFF} — Перехоплення зв'язку ФБР / ЦРУ\n" \
                "- {88CCFF}/orgcharter{FFFFFF}, {88CCFF}/orgstatus{FFFFFF}, {88CCFF}/orgfreeze{FFFFFF} — Урядове регулювання статутів і рахунків",
                sizeof(body));
        }
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_MM_HELP_CONTENT,
        DIALOG_STYLE_MSGBOX,
        title,
        body,
        "До кодексу",
        "Закрити"
    );
    return 1;
}

/*
 * 4.4. Обращение к администрации (/report и /ask)
 */
stock MainMenu_ShowReportDialog(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        return 0;
    }

    new const nowUnix = gettime();
    if ((nowUnix - sPlayerLastReportUnix[playerid]) < REPORT_SUBMIT_COOLDOWN_SEC)
    {
        new const waitSec = REPORT_SUBMIT_COOLDOWN_SEC - (nowUnix - sPlayerLastReportUnix[playerid]);
        new msg[144];
        format(msg, sizeof(msg),
            "[Репорт]: Зачекайте %d сек. перед надсиланням наступного звернення адміністрації.",
            waitSec);
        SendClientMessage(playerid, COLOR_UI_WARNING, msg);
        return 0;
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_MM_REPORT_INPUT,
        DIALOG_STYLE_INPUT,
        "{FFC800}SAN ANDREAS RP {FFFFFF}| Зв'язок з адміністрацією (/report)",
        "{FFFFFF}Детально опишіть ваше запитання, технічну проблему або порушення правил:\n" \
        "{AFAFAF}(Вкажіть ID гравців та обставини. Перезарядка: 60 секунд){FFFFFF}",
        "Надіслати",
        "Назад"
    );
    return 1;
}

static stock Internal_SubmitPlayerReport(playerid, const rawText[])
{
    if (!Character_IsLoaded(playerid))
    {
        return 0;
    }

    new const nowUnix = gettime();
    if ((nowUnix - sPlayerLastReportUnix[playerid]) < REPORT_SUBMIT_COOLDOWN_SEC)
    {
        new const waitSec = REPORT_SUBMIT_COOLDOWN_SEC - (nowUnix - sPlayerLastReportUnix[playerid]);
        new msg[144];
        format(msg, sizeof(msg),
            "[Репорт]: Ви зможете надіслати новий репорт через %d сек.",
            waitSec);
        SendClientMessage(playerid, COLOR_UI_WARNING, msg);
        return 0;
    }

    new cleanText[MAX_REPORT_TEXT_LEN];
    new idx = 0;
    while (rawText[idx] == ' ' || rawText[idx] == '\t')
    {
        idx++;
    }
    format(cleanText, sizeof(cleanText), "%s", rawText[idx]);

    new const textLen = strlen(cleanText);
    if (textLen < 4 || textLen > 130)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Репорт]: Текст звернення має містити від 4 до 130 символів.");
        return 0;
    }

    // Ищем свободный слот в очереди репортов (или перезаписываем самый старый)
    new freeSlot = -1;
    new oldestSlot = 0;
    new oldestTime = 0x7FFFFFFF;

    for (new i = 0; i < MAX_ADMIN_REPORTS; i++)
    {
        if (!sAdminReports[i][E_REP_ACTIVE])
        {
            freeSlot = i;
            break;
        }
        if (sAdminReports[i][E_REP_CREATED_UNIX] < oldestTime)
        {
            oldestTime = sAdminReports[i][E_REP_CREATED_UNIX];
            oldestSlot = i;
        }
    }
    if (freeSlot < 0)
    {
        freeSlot = oldestSlot;
    }

    new const repId = sNextReportSeqId++;
    sAdminReports[freeSlot][E_REP_ACTIVE] = true;
    sAdminReports[freeSlot][E_REP_ID] = repId;
    sAdminReports[freeSlot][E_REP_SENDER_PLAYERID] = playerid;
    sAdminReports[freeSlot][E_REP_SENDER_ACCOUNT_ID] = Account_GetId(playerid);
    sAdminReports[freeSlot][E_REP_SENDER_CHAR_ID] = Character_GetId(playerid);
    Character_GetRpName(playerid, sAdminReports[freeSlot][E_REP_SENDER_NAME], MAX_PLAYER_NAME + 1);
    format(sAdminReports[freeSlot][E_REP_TEXT], MAX_REPORT_TEXT_LEN, "%s", cleanText);
    sAdminReports[freeSlot][E_REP_CREATED_UNIX] = nowUnix;

    sPlayerLastReportUnix[playerid] = nowUnix;

    new confirmMsg[192];
    format(confirmMsg, sizeof(confirmMsg),
        "[Репорт #%d]: Ваше звернення надіслано адміністрації: \"%s\"",
        repId, cleanText);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, confirmMsg);

    Internal_NotifyAdminsNewReport(freeSlot);

    Audit_Log(
        Character_GetId(playerid),
        "PLAYER_REPORT_SUBMIT",
        "CHARACTER",
        "ADMIN_QUEUE",
        0,
        repId,
        cleanText
    );
    return 1;
}

/*
 * 4.5. Настройки интерфейса и смена пароля аккаунта (/settings)
 */
stock MainMenu_ShowSettings(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        return 0;
    }

    static body[512];
    body[0] = '\0';
    strcat(body, "Параметр\tПоточний стан\n", sizeof(body));

    new row[144];
    format(row, sizeof(row), "1. Текстовий HUD виживання (/hud)\t%s\n",
        HUD_IsVisible(playerid) ? ("{66CC66}УВІМКНЕНО{FFFFFF}") : ("{FF4444}ПРИХОВАНО{FFFFFF}"));
    strcat(body, row, sizeof(body));

    format(row, sizeof(row), "2. Контекстні підказки для новачків\t%s\n",
        sPlayerHintsEnabled[playerid] ? ("{66CC66}УВІМКНЕНО{FFFFFF}") : ("{AFAFAF}ВИМКНЕНО{FFFFFF}"));
    strcat(body, row, sizeof(body));

    format(row, sizeof(row), "3. Поради щодо часу та рядків чату\t%s\n",
        sPlayerTimestampHint[playerid] ? ("{81D4FA}АКТИВНО{FFFFFF}") : ("{AFAFAF}ВИМКНЕНО{FFFFFF}"));
    strcat(body, row, sizeof(body));

    strcat(body, "4. {FFD54F}Змінити пароль акаунту (bcrypt cost = 12)\tБезпека >>\n", sizeof(body));

    ShowPlayerDialog(
        playerid,
        DIALOG_MM_SETTINGS_LIST,
        DIALOG_STYLE_TABLIST_HEADERS,
        "{FFC800}SAN ANDREAS RP {FFFFFF}| Налаштування інтерфейсу та акаунту (/settings)",
        body,
        "Змінити / Відкрити",
        "Головне меню"
    );
    return 1;
}

/*
 * 4.6. GPS-навигатор по ключевым локациям штата (/gps)
 */
stock MainMenu_ShowGpsCategories(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        return 0;
    }

    static body[640];
    body[0] = '\0';
    strcat(body, "Категорія локацій\tОб'єкти\n", sizeof(body));
    strcat(body, "1. Державні установи, банки та автосалони\tМерія, банки LS/SF/LV, автосалони\n", sizeof(body));
    strcat(body, "2. Лікарні, поліція та федеральні служби\tЛікарня, LSPD, SFPD, LVPD, SASD, ФБР\n", sizeof(body));
    strcat(body, "3. Торгові порти та вантажні хаби\tПорт LS, Порт SF, термінал LV\n", sizeof(body));
    strcat(body, "4. Родовища та первинна робота\tКар'єр, нафта, лісопилка, ферма\n", sizeof(body));
    strcat(body, "5. Промислові заводи та металургія\tМеталургійний завод Ocean Docks\n", sizeof(body));
    strcat(body, "6. {FF8A65}Вимкнути активну мітку GPS\tОчистити маршрут\n", sizeof(body));

    ShowPlayerDialog(
        playerid,
        DIALOG_MM_GPS_CATEGORIES,
        DIALOG_STYLE_TABLIST_HEADERS,
        "{FFC800}SAN ANDREAS RP {FFFFFF}| Навігатор штату (/gps)",
        body,
        "Обрати",
        "Головне меню"
    );
    return 1;
}

static stock Internal_ShowGpsCategoryPoints(playerid, E_GPS_CATEGORY:cat)
{
    if (cat == GPS_CAT_CLEAR)
    {
        DisablePlayerCheckpoint(playerid);
        sPlayerGpsActive[playerid] = false;
        SendClientMessage(playerid, COLOR_UI_INFO, "[GPS]: Активну точку маршруту видалено з радара.");
        return 1;
    }

    sPlayerGpsPointCount[playerid] = 0;
    new Float:px = 0.0, Float:py = 0.0, Float:pz = 0.0;
    GetPlayerPos(playerid, px, py, pz);

    static body[1536];
    body[0] = '\0';
    strcat(body, "Пункт призначення\tКоманди\tВідстань\n", sizeof(body));

    for (new i = 0; i < MAX_GPS_POINTS; i++)
    {
        if (sGpsCatalog[i][E_GPS_CAT] != cat)
        {
            continue;
        }

        new const Float:dist = Utils_GetDistance3D(
            px, py, pz,
            sGpsCatalog[i][E_GPS_X],
            sGpsCatalog[i][E_GPS_Y],
            sGpsCatalog[i][E_GPS_Z]);

        new row[160];
        format(row, sizeof(row), "%s\t{88CCFF}%s{FFFFFF}\t%.0f м\n",
            sGpsCatalog[i][E_GPS_NAME],
            sGpsCatalog[i][E_GPS_CMD_HINT],
            dist);
        strcat(body, row, sizeof(body));

        sPlayerGpsPointMap[playerid][sPlayerGpsPointCount[playerid]++] = i;
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_MM_GPS_LOCATIONS,
        DIALOG_STYLE_TABLIST_HEADERS,
        "{FFC800}Навігатор штату {FFFFFF}| Оберіть пункт призначення",
        body,
        "Прокласти",
        "Назад"
    );
    return 1;
}

// =============================================================================
//  5. ПУБЛИЧНЫЙ API ГЛАВНОГО МЕНЮ (/mm) И ОЧЕРЕДИ РЕПОРТОВ (/apanel)
// =============================================================================

stock MainMenu_Open(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Меню]: Завершіть вхід персонажа перед відкриттям головного меню.");
        return 0;
    }

    sPlayerMmRootCount[playerid] = 0;

    static body[1024];
    body[0] = '\0';
    strcat(body, "Розділ\tКоманда\tОпис\n", sizeof(body));

    sPlayerMmRootMap[playerid][sPlayerMmRootCount[playerid]++] = MM_ROOT_STATS;
    strcat(body, "1. Статистика персонажа\t/stats\tБіографія, SSN, гроші, вага та стан\n", sizeof(body));

    sPlayerMmRootMap[playerid][sPlayerMmRootCount[playerid]++] = MM_ROOT_SKILLS;
    strcat(body, "2. Навички та перки ролі\t/skills\tМатриця 41 навички (0..1000) та перки\n", sizeof(body));

    sPlayerMmRootMap[playerid][sPlayerMmRootCount[playerid]++] = MM_ROOT_HELP;
    strcat(body, "3. Довідка та кодекс команд\t/help\tПовний довідник команд і фракцій\n", sizeof(body));

    sPlayerMmRootMap[playerid][sPlayerMmRootCount[playerid]++] = MM_ROOT_REPORT;
    strcat(body, "4. Зв'язок з адміністрацією\t/report\tПоставити питання або поскаржитися\n", sizeof(body));

    sPlayerMmRootMap[playerid][sPlayerMmRootCount[playerid]++] = MM_ROOT_SETTINGS;
    strcat(body, "5. Налаштування інтерфейсу\t/settings\tHUD, підказки та зміна пароля\n", sizeof(body));

    sPlayerMmRootMap[playerid][sPlayerMmRootCount[playerid]++] = MM_ROOT_GPS;
    strcat(body, "6. GPS та ключові локації\t/gps\tМаршрут до робіт, портів, банків і штабів\n", sizeof(body));

    sPlayerMmRootMap[playerid][sPlayerMmRootCount[playerid]++] = MM_ROOT_ACT;
    strcat(body, "7. {81D4FA}Контекстний сканер взаємодії\t/act (Клавіша Y)\tВзаємодія з гравцями, авто та світом\n", sizeof(body));

    sPlayerMmRootMap[playerid][sPlayerMmRootCount[playerid]++] = MM_ROOT_INV;
    strcat(body, "8. {FFD54F}Двошаровий інвентар\t/inv (Клавіша N)\tШар 1 (зовнішній) та Шар 2 (таємний)\n", sizeof(body));

    new rpName[MAX_PLAYER_NAME + 1], header[128];
    Character_GetRpName(playerid, rpName, sizeof(rpName));
    format(header, sizeof(header),
        "{FFC800}SAN ANDREAS RP {FFFFFF}| Головне меню — %s [ID %d]",
        rpName, playerid);

    ShowPlayerDialog(
        playerid,
        DIALOG_MM_ROOT,
        DIALOG_STYLE_TABLIST_HEADERS,
        header,
        body,
        "Обрати",
        "Закрити"
    );
    return 1;
}

stock AdminReports_GetActiveCount()
{
    return Internal_GetActiveReportCount();
}

stock AdminReports_OpenQueueDialog(playerid)
{
    if (!Admin_HasPermission(playerid, ADMIN_PERM_PANEL_ACCESS) && !Admin_IsRoot(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Недостатньо прав для перегляду черги репортів.");
        Admin_LogDenied(playerid, "ADMIN_REPORTS_VIEW", "RBAC failure: insufficient rights");
        return 0;
    }

    sAdminReportListCount[playerid] = 0;

    static body[3072];
    body[0] = '\0';
    strcat(body, "Тікет #\tГравець [ID]\tЧас (сек)\tПовідомлення\n", sizeof(body));

    new const nowUnix = gettime();
    for (new i = 0; i < MAX_ADMIN_REPORTS; i++)
    {
        if (!sAdminReports[i][E_REP_ACTIVE])
        {
            continue;
        }

        new const ageSec = nowUnix - sAdminReports[i][E_REP_CREATED_UNIX];
        new row[224];
        format(row, sizeof(row), "#%d\t%s [%d]\t%dс тому\t%.64s\n",
            sAdminReports[i][E_REP_ID],
            sAdminReports[i][E_REP_SENDER_NAME],
            sAdminReports[i][E_REP_SENDER_PLAYERID],
            ageSec,
            sAdminReports[i][E_REP_TEXT]);
        strcat(body, row, sizeof(body));

        sAdminReportListMap[playerid][sAdminReportListCount[playerid]++] = i;
    }

    if (sAdminReportListCount[playerid] == 0)
    {
        SendClientMessage(playerid, COLOR_UI_INFO, "[Репорти]: Черга звернень гравців наразі порожня.");
        return 0;
    }

    new title[128];
    format(title, sizeof(title),
        "{FFC800}Адмін-панель {FFFFFF}| Активні репорти гравців (%d)",
        sAdminReportListCount[playerid]);

    ShowPlayerDialog(
        playerid,
        DIALOG_ADMIN_REPORTS_LIST,
        DIALOG_STYLE_TABLIST_HEADERS,
        title,
        body,
        "Керувати",
        "Закрити"
    );
    return 1;
}

static stock Internal_ShowAdminReportActions(playerid, slot)
{
    if (slot < 0 || slot >= MAX_ADMIN_REPORTS || !sAdminReports[slot][E_REP_ACTIVE])
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Репорти]: Це звернення вже оброблено або закрито.");
        AdminReports_OpenQueueDialog(playerid);
        return 0;
    }

    sAdminSelectedReportSlot[playerid] = slot;

    new title[128];
    format(title, sizeof(title),
        "Репорт #%d від %s [ID %d]",
        sAdminReports[slot][E_REP_ID],
        sAdminReports[slot][E_REP_SENDER_NAME],
        sAdminReports[slot][E_REP_SENDER_PLAYERID]);

    new body[512];
    format(body, sizeof(body),
        "1. {66CC66}Відповісти гравцю та закрити тікет (/ans){FFFFFF}\n" \
        "2. {81D4FA}Стежити за відправником (/sp %d){FFFFFF}\n" \
        "3. {FFD54F}Телепортуватися до гравця (/goto %d){FFFFFF}\n" \
        "4. {EF5350}Закрити тікет без відповіді{FFFFFF}",
        sAdminReports[slot][E_REP_SENDER_PLAYERID],
        sAdminReports[slot][E_REP_SENDER_PLAYERID]);

    ShowPlayerDialog(
        playerid,
        DIALOG_ADMIN_REPORT_ACTIONS,
        DIALOG_STYLE_LIST,
        title,
        body,
        "Обрати",
        "Назад"
    );
    return 1;
}

// =============================================================================
//  6. АСИНХРОННЫЕ КОЛБЕКИ СМЕНЫ ПАРОЛЯ (bcrypt_verify / bcrypt_hash)
// =============================================================================

forward OnMmOldPasswordVerified(playerid, bool:success, sessionToken);
public OnMmOldPasswordVerified(playerid, bool:success, sessionToken)
{
    if (!Config_ValidatePlayerToken(playerid, sessionToken))
    {
        return 1;
    }
    if (!success)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Безпека]: Неправильний поточний пароль! Зміну пароля скасовано.");
        Audit_Log(Character_GetId(playerid), "ACCOUNT_PASS_CHANGE_FAIL", "ACCOUNT", "SECURITY",
            0, Account_GetId(playerid), "Failed current password check in /settings");
        return 1;
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_MM_PASS_NEW,
        DIALOG_STYLE_PASSWORD,
        "{FFC800}Безпека акаунту {FFFFFF}| Новий пароль (Крок 2/2)",
        "{66CC66}Поточний пароль підтверджено.{FFFFFF}\n\n" \
        "Введіть новий пароль для вашого акаунту (від 6 до 32 символів, без пробілів):",
        "Оновити",
        "Скасувати"
    );
    return 1;
}

forward OnMmNewPasswordHashed(playerid, sessionToken);
public OnMmNewPasswordHashed(playerid, sessionToken)
{
    if (!Config_ValidatePlayerToken(playerid, sessionToken))
    {
        return 1;
    }

    new newHash[BCRYPT_HASH_LENGTH];
    bcrypt_get_hash(newHash, sizeof(newHash));
    sPlayerPendingNewPass[playerid][0] = '\0';

    if (!Account_UpdatePasswordHash(playerid, newHash))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Безпека]: Не вдалося оновити хеш пароля. Спробуйте ще раз.");
        return 1;
    }

    SendClientMessage(playerid, COLOR_UI_SUCCESS,
        "[Безпека]: Пароль вашого акаунту успішно оновлено (bcrypt cost = 12).");
    Audit_Log(Character_GetId(playerid), "ACCOUNT_PASS_CHANGED", "ACCOUNT", "SECURITY",
        0, Account_GetId(playerid), "Player changed account password via /settings");
    return 1;
}

// =============================================================================
//  7. СИСТЕМНЫЕ ХУКИ (y_hooks)
// =============================================================================

hook OnGameModeInit()
{
    for (new i = 0; i < MAX_ADMIN_REPORTS; i++)
    {
        sAdminReports[i][E_REP_ACTIVE] = false;
        sAdminReports[i][E_REP_ID] = 0;
        sAdminReports[i][E_REP_SENDER_PLAYERID] = INVALID_PLAYER_ID;
        sAdminReports[i][E_REP_SENDER_ACCOUNT_ID] = 0;
        sAdminReports[i][E_REP_SENDER_CHAR_ID] = 0;
        sAdminReports[i][E_REP_SENDER_NAME][0] = '\0';
        sAdminReports[i][E_REP_TEXT][0] = '\0';
        sAdminReports[i][E_REP_CREATED_UNIX] = 0;
    }
    for (new p = 0; p < MAX_PLAYERS; p++)
    {
        Internal_ResetPlayerMmState(p);
    }

    printf("%s [UI/MainMenu] Phase 12 Command-First Main Menu (/mm), Help Codex (/help), GPS (/gps) and Reports (/report) initialized.",
        SERVER_LOG_PREFIX);
    return 1;
}

hook OnPlayerConnect(playerid)
{
    Internal_ResetPlayerMmState(playerid);
    return 1;
}

hook OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason
    for (new i = 0; i < MAX_ADMIN_REPORTS; i++)
    {
        if (sAdminReports[i][E_REP_ACTIVE] && sAdminReports[i][E_REP_SENDER_PLAYERID] == playerid)
        {
            sAdminReports[i][E_REP_ACTIVE] = false;
        }
    }
    Internal_ResetPlayerMmState(playerid);
    return 1;
}

hook OnPlayerEnterCheckpoint(playerid)
{
    if (sPlayerGpsActive[playerid])
    {
        DisablePlayerCheckpoint(playerid);
        sPlayerGpsActive[playerid] = false;
        GameTextForPlayer(playerid, "~g~ПУНКТ ПРИЗНАЧЕННЯ", 2500, 3);
        SendClientMessage(playerid, COLOR_UI_SUCCESS, "[GPS]: Ви прибули до пункту призначення.");
    }
    return 1;
}

hook OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    switch (dialogid)
    {
        case DIALOG_MM_ROOT:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sPlayerMmRootCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            switch (sPlayerMmRootMap[playerid][listitem])
            {
                case MM_ROOT_STATS:    MainMenu_ShowCharacterStats(playerid);
                case MM_ROOT_SKILLS:   MainMenu_ShowSkillsHub(playerid);
                case MM_ROOT_HELP:     MainMenu_ShowHelpCodex(playerid);
                case MM_ROOT_REPORT:   MainMenu_ShowReportDialog(playerid);
                case MM_ROOT_SETTINGS: MainMenu_ShowSettings(playerid);
                case MM_ROOT_GPS:      MainMenu_ShowGpsCategories(playerid);
                case MM_ROOT_ACT:      Dialogs_OpenActMenu(playerid);
                case MM_ROOT_INV:      Dialogs_OpenInventory(playerid, INV_VIEW_LAYER_1);
                default: {}
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_MM_STATS_CARD:
        {
            if (response)
            {
                MainMenu_Open(playerid);
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_MM_SKILLS_CATEGORIES:
        {
            if (!response)
            {
                MainMenu_Open(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= 7)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            Internal_ShowSkillCategorySlice(playerid, sPlayerSkillCatMap[playerid][listitem]);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_MM_SKILLS_LIST:
        {
            if (response)
            {
                MainMenu_ShowSkillsHub(playerid);
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_MM_HELP_CATEGORIES:
        {
            if (!response)
            {
                MainMenu_Open(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= 7)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            Internal_ShowHelpCategoryPage(playerid, sPlayerHelpCatMap[playerid][listitem]);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_MM_HELP_CONTENT:
        {
            if (response)
            {
                MainMenu_ShowHelpCodex(playerid);
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_MM_REPORT_INPUT:
        {
            if (!response)
            {
                MainMenu_Open(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            Internal_SubmitPlayerReport(playerid, inputtext);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_MM_SETTINGS_LIST:
        {
            if (!response)
            {
                MainMenu_Open(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            switch (listitem)
            {
                case 0:
                {
                    pc_cmd_hud(playerid, sMmEmptyCmdParams);
                    MainMenu_ShowSettings(playerid);
                }
                case 1:
                {
                    sPlayerHintsEnabled[playerid] = !sPlayerHintsEnabled[playerid];
                    SendClientMessage(playerid, COLOR_UI_INFO,
                        sPlayerHintsEnabled[playerid]
                            ? ("[Налаштування]: Контекстні підказки для новачків УВІМКНЕНО.")
                            : ("[Налаштування]: Контекстні підказки для новачків ВИМКНЕНО."));
                    MainMenu_ShowSettings(playerid);
                }
                case 2:
                {
                    sPlayerTimestampHint[playerid] = !sPlayerTimestampHint[playerid];
                    SendClientMessage(playerid, COLOR_UI_INFO,
                        "[Налаштування]: Використовуйте /timestamp та /pagesize [10-20], щоб налаштувати час і кількість рядків чату.");
                    MainMenu_ShowSettings(playerid);
                }
                case 3:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_MM_PASS_OLD,
                        DIALOG_STYLE_PASSWORD,
                        "{FFC800}Безпека акаунту {FFFFFF}| Підтвердження пароля (Крок 1/2)",
                        "{FFFFFF}Введіть поточний пароль акаунту для підтвердження зміни:",
                        "Підтвердити",
                        "Назад"
                    );
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_MM_PASS_OLD:
        {
            if (!response)
            {
                MainMenu_ShowSettings(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (strlen(inputtext) < 1)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Безпека]: Поточний пароль не може бути порожнім.");
                MainMenu_ShowSettings(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new currentHash[BCRYPT_HASH_LENGTH];
            Account_GetPasswordHash(playerid, currentHash, sizeof(currentHash));
            bcrypt_verify(
                playerid,
                "OnMmOldPasswordVerified",
                inputtext,
                currentHash,
                "d",
                Config_GetPlayerSessionToken(playerid)
            );
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_MM_PASS_NEW:
        {
            if (!response)
            {
                MainMenu_ShowSettings(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new const passLen = strlen(inputtext);
            if (passLen < 6 || passLen > 32)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Безпека]: Новий пароль має містити від 6 до 32 символів.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            for (new i = 0; i < passLen; i++)
            {
                if (inputtext[i] < 33 || inputtext[i] == '%')
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "[Безпека]: Пароль не може містити пробілів або керуючих символів.");
                    return Y_HOOKS_BREAK_RETURN_1;
                }
            }
            format(sPlayerPendingNewPass[playerid], sizeof(sPlayerPendingNewPass[]), "%s", inputtext);
            bcrypt_hash(
                playerid,
                "OnMmNewPasswordHashed",
                sPlayerPendingNewPass[playerid],
                BCRYPT_WORK_FACTOR,
                "d",
                Config_GetPlayerSessionToken(playerid)
            );
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_MM_GPS_CATEGORIES:
        {
            if (!response)
            {
                MainMenu_Open(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem > 5)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            Internal_ShowGpsCategoryPoints(playerid, E_GPS_CATEGORY:listitem);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_MM_GPS_LOCATIONS:
        {
            if (!response)
            {
                MainMenu_ShowGpsCategories(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sPlayerGpsPointCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new const gpsIdx = sPlayerGpsPointMap[playerid][listitem];
            if (gpsIdx < 0 || gpsIdx >= MAX_GPS_POINTS)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            SetPlayerCheckpoint(
                playerid,
                sGpsCatalog[gpsIdx][E_GPS_X],
                sGpsCatalog[gpsIdx][E_GPS_Y],
                sGpsCatalog[gpsIdx][E_GPS_Z],
                4.5
            );
            sPlayerGpsActive[playerid] = true;

            new msg[160];
            format(msg, sizeof(msg),
                "[GPS]: Маршрут прокладено до \"%s\". Корисні команди на місці: %s",
                sGpsCatalog[gpsIdx][E_GPS_NAME],
                sGpsCatalog[gpsIdx][E_GPS_CMD_HINT]);
            SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_REPORTS_LIST:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sAdminReportListCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            Internal_ShowAdminReportActions(playerid, sAdminReportListMap[playerid][listitem]);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_REPORT_ACTIONS:
        {
            if (!response)
            {
                AdminReports_OpenQueueDialog(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new const slot = sAdminSelectedReportSlot[playerid];
            if (slot < 0 || slot >= MAX_ADMIN_REPORTS || !sAdminReports[slot][E_REP_ACTIVE])
            {
                SendClientMessage(playerid, COLOR_UI_WARNING, "[Репорти]: Звернення вже не активне.");
                AdminReports_OpenQueueDialog(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const senderId = sAdminReports[slot][E_REP_SENDER_PLAYERID];
            switch (listitem)
            {
                case 0:
                {
                    new prompt[384];
                    format(prompt, sizeof(prompt),
                        "{FFC800}Тікет #%d від %s [ID %d]:{FFFFFF}\n\"%s\"\n\nВведіть офіційну відповідь гравцю:",
                        sAdminReports[slot][E_REP_ID],
                        sAdminReports[slot][E_REP_SENDER_NAME],
                        senderId,
                        sAdminReports[slot][E_REP_TEXT]);
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ADMIN_REPORT_REPLY,
                        DIALOG_STYLE_INPUT,
                        "Відповідь на репорт (/ans)",
                        prompt,
                        "Надіслати",
                        "Назад"
                    );
                }
                case 1:
                {
                    new arg[16];
                    format(arg, sizeof(arg), "%d", senderId);
                    pc_cmd_sp(playerid, arg);
                }
                case 2:
                {
                    new arg[16];
                    format(arg, sizeof(arg), "%d", senderId);
                    pc_cmd_goto(playerid, arg);
                }
                case 3:
                {
                    new const repId = sAdminReports[slot][E_REP_ID];
                    new const targetAcc = sAdminReports[slot][E_REP_SENDER_ACCOUNT_ID];
                    new const targetChar = sAdminReports[slot][E_REP_SENDER_CHAR_ID];
                    sAdminReports[slot][E_REP_ACTIVE] = false;

                    if (IsPlayerConnected(senderId) && Character_IsLoaded(senderId) &&
                        Character_GetId(senderId) == targetChar)
                    {
                        new notice[144];
                        format(notice, sizeof(notice),
                            "[Репорт #%d]: Ваше звернення розглянуто та закрито адміністратором.",
                            repId);
                        SendClientMessage(senderId, COLOR_UI_INFO, notice);
                    }

                    new details[128];
                    format(details, sizeof(details), "Closed report #%d", repId);
                    Admin_Audit(playerid, targetAcc, targetChar, "ADMIN_REPORT_CLOSE", 0, repId, details);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Репорти]: Тікет закрито.");
                    AdminReports_OpenQueueDialog(playerid);
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ADMIN_REPORT_REPLY:
        {
            new const slot = sAdminSelectedReportSlot[playerid];
            if (!response)
            {
                if (slot >= 0 && slot < MAX_ADMIN_REPORTS && sAdminReports[slot][E_REP_ACTIVE])
                {
                    Internal_ShowAdminReportActions(playerid, slot);
                }
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (slot < 0 || slot >= MAX_ADMIN_REPORTS || !sAdminReports[slot][E_REP_ACTIVE])
            {
                SendClientMessage(playerid, COLOR_UI_WARNING, "[Репорти]: Звернення вже не активне.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (strlen(inputtext) < 2)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Репорти]: Текст відповіді занадто короткий.");
                Internal_ShowAdminReportActions(playerid, slot);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const repId = sAdminReports[slot][E_REP_ID];
            new const senderId = sAdminReports[slot][E_REP_SENDER_PLAYERID];
            new const targetAcc = sAdminReports[slot][E_REP_SENDER_ACCOUNT_ID];
            new const targetChar = sAdminReports[slot][E_REP_SENDER_CHAR_ID];
            sAdminReports[slot][E_REP_ACTIVE] = false;

            new adminName[MAX_PLAYER_NAME + 1];
            GetPlayerName(playerid, adminName, sizeof(adminName));

            if (IsPlayerConnected(senderId) && Character_IsLoaded(senderId) &&
                Character_GetId(senderId) == targetChar)
            {
                new replyMsg[224];
                format(replyMsg, sizeof(replyMsg),
                    "{66CC66}[Відповідь на репорт #%d] %s [%d]: {FFFFFF}%s",
                    repId, adminName, playerid, inputtext);
                SendClientMessage(senderId, COLOR_UI_SUCCESS, replyMsg);
            }

            new confirmAdmin[224];
            format(confirmAdmin, sizeof(confirmAdmin),
                "{66CC66}[Репорт #%d вирішено] {FFFFFF}Ви відповіли %s [%d]: %s",
                repId, sAdminReports[slot][E_REP_SENDER_NAME], senderId, inputtext);
            SendClientMessage(playerid, COLOR_UI_SUCCESS, confirmAdmin);

            new auditBuf[192];
            format(auditBuf, sizeof(auditBuf), "Reply to report #%d: %.120s", repId, inputtext);
            Admin_Audit(playerid, targetAcc, targetChar, "ADMIN_REPORT_REPLY", 0, repId, auditBuf);
            return Y_HOOKS_BREAK_RETURN_1;
        }
    }
    return Y_HOOKS_CONTINUE_RETURN_0;
}

// =============================================================================
//  8. КОМАНДЫ (/mm, /menu, /help, /report, /ask, /settings, /gps, /reports, /ans)
// =============================================================================

CMD:mm(playerid, params[])
{
    #pragma unused params
    if (!Internal_CheckMmCooldown(playerid))
    {
        return 1;
    }
    MainMenu_Open(playerid);
    return 1;
}
alias:mm("menu", "mainmenu");

CMD:help(playerid, params[])
{
    #pragma unused params
    if (!Internal_CheckMmCooldown(playerid))
    {
        return 1;
    }
    MainMenu_ShowHelpCodex(playerid);
    return 1;
}
alias:help("commands", "cmds", "codex", "faq");

CMD:report(playerid, params[])
{
    if (!Internal_CheckMmCooldown(playerid))
    {
        return 1;
    }
    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Репорт]: Спочатку завершіть вхід персонажа.");
        return 1;
    }

    new idx = 0;
    while (params[idx] == ' ' || params[idx] == '\t')
    {
        idx++;
    }
    if (params[idx] == '\0')
    {
        MainMenu_ShowReportDialog(playerid);
        return 1;
    }

    Internal_SubmitPlayerReport(playerid, params[idx]);
    return 1;
}
alias:report("ask", "rep");

CMD:settings(playerid, params[])
{
    #pragma unused params
    if (!Internal_CheckMmCooldown(playerid))
    {
        return 1;
    }
    MainMenu_ShowSettings(playerid);
    return 1;
}

CMD:gps(playerid, params[])
{
    if (!Internal_CheckMmCooldown(playerid))
    {
        return 1;
    }
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!strcmp(params, "off", true) || !strcmp(params, "clear", true))
    {
        Internal_ShowGpsCategoryPoints(playerid, GPS_CAT_CLEAR);
        return 1;
    }
    MainMenu_ShowGpsCategories(playerid);
    return 1;
}
alias:gps("nav");

CMD:reports(playerid, params[])
{
    #pragma unused params
    if (!Internal_CheckMmCooldown(playerid))
    {
        return 1;
    }
    AdminReports_OpenQueueDialog(playerid);
    return 1;
}

CMD:ans(playerid, params[])
{
    if (!Admin_HasPermission(playerid, ADMIN_PERM_PANEL_ACCESS) && !Admin_IsRoot(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Недостатньо прав для цієї команди.");
        Admin_LogDenied(playerid, "ADMIN_ANS", "RBAC failure: insufficient rights");
        return 1;
    }
    if (!Internal_CheckMmCooldown(playerid))
    {
        return 1;
    }

    new i = 0;
    while (params[i] == ' ' || params[i] == '\t') i++;
    if (params[i] < '0' || params[i] > '9')
    {
        SendClientMessage(playerid, COLOR_UI_INFO, "Використання: /ans [ID гравця або ID репорту] [текст відповіді]");
        return 1;
    }

    new idTok[16];
    new j = 0;
    while (params[i] >= '0' && params[i] <= '9' && j < sizeof(idTok) - 1)
    {
        idTok[j++] = params[i++];
    }
    idTok[j] = '\0';

    while (params[i] == ' ' || params[i] == '\t') i++;
    if (params[i] == '\0')
    {
        SendClientMessage(playerid, COLOR_UI_INFO, "Використання: /ans [ID гравця або ID репорту] [текст відповіді]");
        return 1;
    }

    new const numId = strval(idTok);
    new slot = Internal_FindReportSlotById(numId);
    if (slot < 0)
    {
        for (new s = 0; s < MAX_ADMIN_REPORTS; s++)
        {
            if (sAdminReports[s][E_REP_ACTIVE] && sAdminReports[s][E_REP_SENDER_PLAYERID] == numId)
            {
                slot = s;
                break;
            }
        }
    }

    new adminName[MAX_PLAYER_NAME + 1];
    GetPlayerName(playerid, adminName, sizeof(adminName));

    if (slot >= 0)
    {
        new const repId = sAdminReports[slot][E_REP_ID];
        new const senderId = sAdminReports[slot][E_REP_SENDER_PLAYERID];
        new const targetAcc = sAdminReports[slot][E_REP_SENDER_ACCOUNT_ID];
        new const targetChar = sAdminReports[slot][E_REP_SENDER_CHAR_ID];
        sAdminReports[slot][E_REP_ACTIVE] = false;

        if (IsPlayerConnected(senderId) && Character_IsLoaded(senderId))
        {
            new msg[224];
            format(msg, sizeof(msg),
                "{66CC66}[Відповідь на репорт #%d] %s [%d]: {FFFFFF}%s",
                repId, adminName, playerid, params[i]);
            SendClientMessage(senderId, COLOR_UI_SUCCESS, msg);
        }

        new confirm[224];
        format(confirm, sizeof(confirm),
            "{66CC66}[Репорт #%d вирішено] {FFFFFF}Відповідь гравцю %s [%d]: %s",
            repId, sAdminReports[slot][E_REP_SENDER_NAME], senderId, params[i]);
        SendClientMessage(playerid, COLOR_UI_SUCCESS, confirm);

        new auditDetails[192];
        format(auditDetails, sizeof(auditDetails), "Reply to report #%d: %.120s", repId, params[i]);
        Admin_Audit(playerid, targetAcc, targetChar, "ADMIN_REPORT_REPLY", 0, repId, auditDetails);
        return 1;
    }

    // Если активного тикета нет — прямой ответ онлайн-игроку по ID
    if (numId < 0 || numId >= MAX_PLAYERS || !IsPlayerConnected(numId) || !Character_IsLoaded(numId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Репорти]: Активний тікет або гравця онлайн із таким ID не знайдено.");
        return 1;
    }

    new directMsg[224];
    format(directMsg, sizeof(directMsg),
        "{66CC66}[Повідомлення від адміністратора %s (%d)]: {FFFFFF}%s",
        adminName, playerid, params[i]);
    SendClientMessage(numId, COLOR_UI_SUCCESS, directMsg);

    new targetName[MAX_PLAYER_NAME + 1];
    Character_GetRpName(numId, targetName, sizeof(targetName));
    format(directMsg, sizeof(directMsg),
        "{66CC66}[Адмін-ПМ гравцю %s (%d)]: {FFFFFF}%s",
        targetName, numId, params[i]);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, directMsg);

    new auditDetails[192];
    format(auditDetails, sizeof(auditDetails), "Direct answer to player: %.120s", params[i]);
    Admin_Audit(playerid, Account_GetId(numId), Character_GetId(numId), "ADMIN_DIRECT_ANSWER", 0, 0, auditDetails);
    return 1;
}
alias:ans("pm", "ar");
