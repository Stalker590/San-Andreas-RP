/*
 * =============================================================================
 *  SAN ANDREAS RP — Банки, мультивалютность и отмывание денег
 *  Файл:      gamemodes/modules/systems/mod_banking.pwn
 *  Пункт:     ROADMAP [7.1] — Банки, мультивалютность и отмывание денег
 *  Кодировка: Windows-1251 (CP1251) без BOM
 * =============================================================================
 */

#if defined _mod_banking_included
    #endinput
#endif
#define _mod_banking_included

#include <YSI_Coding\y_hooks>

// =============================================================================
//  1. КОНСТАНТЫ БАНКОВСКОЙ СИСТЕМЫ, КУРСОВ И ДИАЛОГОВ
// =============================================================================

#define DIALOG_BANK_MAIN                        (1400)
#define DIALOG_BANK_AMOUNT                      (1401)
#define DIALOG_BANK_TRANSFER_IBAN               (1402)
#define DIALOG_BANK_TRANSFER_AMOUNT             (1403)
#define DIALOG_BANK_LAUNDER_AMOUNT              (1404)
#define DIALOG_BANK_EXCHANGE_MENU               (1405)
#define DIALOG_BANK_EXCHANGE_AMOUNT             (1406)
#define DIALOG_BANK_STATEMENT                   (1407)
#define DIALOG_BANK_LAUNDER_LIST                (1408)

#define BANK_BRANCH_COUNT                       (3)
#define BANK_BRANCH_INTERACT_DISTANCE           (5.0)
#define BANK_LAUNDER_INTERACT_DISTANCE          (15.0)
#define BANK_STATEMENT_MAX_ROWS                 (8)
#define BANK_IBAN_LENGTH                        (16)
#define BANK_STATEMENT_BUFFER_LEN               (3072)
#define BANK_MAX_MENU_ACTIONS                   (10)
#define BANK_MAX_LAUNDER_ROWS                   (32)
#define BANK_LAUNDER_BASE_TAX_PERCENT           (15)
#define BANK_LAUNDER_MAX_TAX_PERCENT            (25)
#define BANK_LAUNDER_TAX_STEP_USD               (25000)
#define BANK_STATE_AVG_DAILY_TURNOVER_USD       (50000)
#define BANK_LAUNDER_ALERT_MULTIPLIER           (3)
#define BANK_COMMAND_COOLDOWN_MS                (500)

// Курсы обмена физической валюты (в центах США за 1 единицу валюты).
// Банк продает валюту дороже, а покупает дешевле: спред защищает экономику.
#define BANK_EUR_SELL_RATE_CENTS                (108)
#define BANK_EUR_BUY_RATE_CENTS                 (104)
#define BANK_CNY_SELL_RATE_CENTS                (15)
#define BANK_CNY_BUY_RATE_CENTS                 (13)

// Асинхронные уведомления аналитикам ФБР/Минфина (реализуются mod_organizations)
forward Organizations_SendFinancialAlert(source_org_id, actor_char_id, amount, const details[]);
forward Organizations_AddGovernmentFunds(amount, const details[]);
forward bool:Banking_DebitAccount(playerid, amount, const reason[]);
forward bool:Banking_CreditAccount(playerid, amount, const reason[]);

// =============================================================================
//  2. ПЕРЕЧИСЛЕНИЯ И ИНКАПСУЛИРОВАННЫЕ МАССИВЫ СОСТОЯНИЯ (static stock)
// =============================================================================

enum E_BANK_ACTION
{
    BANK_ACTION_NONE = 0,
    BANK_ACTION_OPEN_ACCOUNT,
    BANK_ACTION_DEPOSIT,
    BANK_ACTION_WITHDRAW,
    BANK_ACTION_TRANSFER_IBAN,
    BANK_ACTION_TRANSFER_AMOUNT,
    BANK_ACTION_LAUNDER,
    BANK_ACTION_EXCHANGE,
    BANK_ACTION_STATEMENT,
    BANK_ACTION_CASH_INFO
};

static stock E_BANK_ACTION:sBankAction[MAX_PLAYERS];
static stock sBankAmount[MAX_PLAYERS];
static stock sBankExchangeFrom[MAX_PLAYERS];
static stock sBankExchangeTo[MAX_PLAYERS];
static stock sBankTargetIban[MAX_PLAYERS][24];
static stock sBankMenuAction[MAX_PLAYERS][BANK_MAX_MENU_ACTIONS];
static stock sBankMenuActionCount[MAX_PLAYERS];
static stock sBankLaunderRowMap[MAX_PLAYERS][BANK_MAX_LAUNDER_ROWS];
static stock sBankLaunderRowCount[MAX_PLAYERS];
static stock sBankLaunderEnterprise[MAX_PLAYERS];
static stock sBankLastCommandTick[MAX_PLAYERS];
static stock sBankDailyLaunderVolume[MAX_ENTERPRISES];
static stock sBankDailyLaunderDay[MAX_ENTERPRISES];
static stock bool:sBankLaunderAlertSent[MAX_ENTERPRISES];

static stock const Float:sBankBranches[BANK_BRANCH_COUNT][3] =
{
    { 1461.5, -1012.5, 26.8 },      // Центральный банк Лос-Сантоса
    { -1981.5, 137.3, 27.7 },       // Банк Сан-Фиерро
    { 2134.2, 1990.1, 10.8 }        // Банк Лас-Вентураса
};

// =============================================================================
//  3. ВНУТРЕННИЕ ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ (static stock)
// =============================================================================

static stock Internal_GetCurrencyCode(currency, output[], len = sizeof(output))
{
    switch (currency)
    {
        case CURRENCY_USD: format(output, len, "USD");
        case CURRENCY_EUR: format(output, len, "EUR");
        case CURRENCY_CNY: format(output, len, "CNY");
        default:           format(output, len, "USD");
    }
    return 1;
}

static stock Internal_GetCurrencyNameRu(currency, output[], len = sizeof(output))
{
    switch (currency)
    {
        case CURRENCY_USD: format(output, len, "Долари США (USD)");
        case CURRENCY_EUR: format(output, len, "Євро (EUR)");
        case CURRENCY_CNY: format(output, len, "Китайський юань (CNY)");
        default:           format(output, len, "Невідома валюта");
    }
    return 1;
}

static stock Internal_GetCashFlagNameRu(cash_flag, output[], len = sizeof(output))
{
    if (cash_flag == CASH_FLAG_DIRTY)
    {
        format(output, len, "брудна");
    }
    else
    {
        format(output, len, "чиста");
    }
    return 1;
}

static stock Internal_FormatCurrencyAmount(amount, currency, output[], len = sizeof(output))
{
    if (currency == CURRENCY_USD)
    {
        Utils_FormatMoney(amount, output, len);
    }
    else
    {
        new code[8];
        Internal_GetCurrencyCode(currency, code, sizeof(code));
        format(output, len, "%d %s", amount, code);
    }
    return 1;
}

static stock bool:Internal_IsPlayerNearBankBranch(playerid)
{
    if (!IsPlayerConnected(playerid))
    {
        return false;
    }
    for (new i = 0; i < BANK_BRANCH_COUNT; i++)
    {
        if (Utils_IsPlayerNearPoint(
            playerid,
            BANK_BRANCH_INTERACT_DISTANCE,
            sBankBranches[i][0],
            sBankBranches[i][1],
            sBankBranches[i][2]))
        {
            return true;
        }
    }
    return false;
}

static stock Internal_FindPlayerByCharId(char_db_id)
{
    if (char_db_id <= 0)
    {
        return INVALID_PLAYER_ID;
    }
    foreach (new playerid : Player)
    {
        if (Character_IsLoaded(playerid) && Character_GetId(playerid) == char_db_id)
        {
            return playerid;
        }
    }
    return INVALID_PLAYER_ID;
}

static stock Internal_CountCash(playerid, currency, cash_flag)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !Character_IsLoaded(playerid))
    {
        return 0;
    }

    new total = 0;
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
            if (Storage_GetItemDefId(itemSlot) == ITEM_ID_CASH_BUNDLE &&
                Storage_GetItemMetaInt2(itemSlot) == currency &&
                (cash_flag < 0 || Storage_GetItemMetaInt1(itemSlot) == cash_flag))
            {
                total += Storage_GetItemAmount(itemSlot);
            }
            itemSlot = Storage_GetNextItemSlot(itemSlot);
        }
    }
    return total;
}

static stock bool:Internal_RemoveCash(playerid, currency, cash_flag, amount)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !Character_IsLoaded(playerid) || amount <= 0)
    {
        return false;
    }
    if (Internal_CountCash(playerid, currency, cash_flag) < amount)
    {
        return false;
    }

    new remaining = amount;
    new slots[2];
    slots[0] = Character_GetLayer1Slot(playerid);
    slots[1] = Character_GetLayer2Slot(playerid);

    for (new s = 0; s < 2 && remaining > 0; s++)
    {
        if (!Storage_IsValidSlot(slots[s]))
        {
            continue;
        }
        new itemSlot = Storage_GetFirstItemSlot(slots[s]);
        while (itemSlot != INVALID_STORAGE_ITEM_SLOT && remaining > 0)
        {
            new const nextItemSlot = Storage_GetNextItemSlot(itemSlot);
            if (Storage_GetItemDefId(itemSlot) == ITEM_ID_CASH_BUNDLE &&
                Storage_GetItemMetaInt2(itemSlot) == currency &&
                (cash_flag < 0 || Storage_GetItemMetaInt1(itemSlot) == cash_flag))
            {
                new const stackAmount = Storage_GetItemAmount(itemSlot);
                new const takeAmount = (stackAmount > remaining) ? remaining : stackAmount;
                if (Storage_RemoveItem(slots[s], itemSlot, takeAmount))
                {
                    remaining -= takeAmount;
                }
            }
            itemSlot = nextItemSlot;
        }
    }
    return (remaining == 0);
}

static stock bool:Internal_AddCash(playerid, currency, cash_flag, amount)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !Character_IsLoaded(playerid) || amount <= 0)
    {
        return false;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        return false;
    }

    new const cashWeightG = Item_CalculateInstanceWeight(ITEM_ID_CASH_BUNDLE, amount);
    new const cashVolumeMl = Item_CalculateInstanceVolume(ITEM_ID_CASH_BUNDLE, amount);
    if ((Storage_GetCurrentWeight(layer1Slot) + cashWeightG) > Storage_GetMaxWeight(layer1Slot) ||
        (Storage_GetCurrentVolume(layer1Slot) + cashVolumeMl) > Storage_GetMaxVolume(layer1Slot))
    {
        return false;
    }

    new currencyCode[8], currencyName[32];
    Internal_GetCurrencyCode(currency, currencyCode, sizeof(currencyCode));
    Internal_GetCurrencyNameRu(currency, currencyName, sizeof(currencyName));

    new remaining = amount;
    new added = 0;
    while (remaining > 0)
    {
        new const chunk = (remaining > 10000) ? 10000 : remaining;
        new outItemSlot = INVALID_STORAGE_ITEM_SLOT;
        new const E_STORAGE_RESULT:result = Storage_AddItem(
            layer1Slot,
            ITEM_ID_CASH_BUNDLE,
            chunk,
            0,
            100.0,
            cash_flag,
            currency,
            currencyCode,
            outItemSlot);

        if (result != STORAGE_RES_OK)
        {
            if (added > 0)
            {
                Internal_RemoveCash(playerid, currency, cash_flag, added);
            }
            return false;
        }

        added += chunk;
        remaining -= chunk;
    }
    return true;
}

static stock bool:Internal_PlayerHasItemDef(playerid, storage_slot, def_id)
{
    #pragma unused playerid
    if (!Storage_IsValidSlot(storage_slot))
    {
        return false;
    }
    new itemSlot = Storage_GetFirstItemSlot(storage_slot);
    while (itemSlot != INVALID_STORAGE_ITEM_SLOT)
    {
        if (Storage_GetItemDefId(itemSlot) == def_id)
        {
            return true;
        }
        itemSlot = Storage_GetNextItemSlot(itemSlot);
    }
    return false;
}

static stock bool:Internal_HasPassportWithSsn(playerid, const ssn[])
{
    if (ssn[0] == EOS)
    {
        return false;
    }
    new const layer2 = Character_GetLayer2Slot(playerid);
    if (!Storage_IsValidSlot(layer2))
    {
        return false;
    }
    new itemSlot = Storage_GetFirstItemSlot(layer2);
    while (itemSlot != INVALID_STORAGE_ITEM_SLOT)
    {
        if (Storage_GetItemDefId(itemSlot) == ITEM_ID_PASSPORT)
        {
            new passportSsn[32];
            Storage_GetItemMetaStr(itemSlot, passportSsn, sizeof(passportSsn));
            if (!strcmp(passportSsn, ssn, false))
            {
                return true;
            }
        }
        itemSlot = Storage_GetNextItemSlot(itemSlot);
    }
    return false;
}

static stock Internal_IssueBankCard(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        return 0;
    }
    new const layer2Slot = Character_GetLayer2Slot(playerid);
    if (!Storage_IsValidSlot(layer2Slot))
    {
        return 0;
    }
    if (Internal_PlayerHasItemDef(playerid, layer2Slot, ITEM_ID_BANK_CARD))
    {
        return 1;
    }

    new cardMeta[32];
    format(cardMeta, sizeof(cardMeta), "BANK-CARD-%d", Character_GetId(playerid));
    new outItemSlot = INVALID_STORAGE_ITEM_SLOT;
    return (Storage_AddItem(
        layer2Slot,
        ITEM_ID_BANK_CARD,
        1,
        0,
        100.0,
        Character_GetBankAccountDbId(playerid),
        CURRENCY_USD,
        cardMeta,
        outItemSlot) == STORAGE_RES_OK);
}

static stock Internal_ShowMainMenu(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        return 0;
    }

    new const bool:hasAccount = Character_HasBankAccount(playerid);
    new balanceStr[32];
    Utils_FormatMoney(Character_GetBankBalanceUsd(playerid), balanceStr);

    new caption[144];
    if (hasAccount)
    {
        format(caption, sizeof(caption),
            "{FFC800}Центральний банк Сан-Андреасу {FFFFFF}| Баланс: {66CC66}%s",
            balanceStr);
    }
    else
    {
        format(caption, sizeof(caption),
            "{FFC800}Центральний банк Сан-Андреасу {FFFFFF}| Рахунок не відкрито");
    }

    new body[1024];
    new actionCount = 0;
    body[0] = '\0';

    if (hasAccount)
    {
        strcat(body, "Поповнити рахунок готівкою\n", sizeof(body));
        sBankMenuAction[playerid][actionCount++] = _:BANK_ACTION_DEPOSIT;
        strcat(body, "Зняти готівку з рахунку\n", sizeof(body));
        sBankMenuAction[playerid][actionCount++] = _:BANK_ACTION_WITHDRAW;
        strcat(body, "Переказ іншому клієнту за IBAN\n", sizeof(body));
        sBankMenuAction[playerid][actionCount++] = _:BANK_ACTION_TRANSFER_IBAN;
        strcat(body, "Обмін фізичної валюти\n", sizeof(body));
        sBankMenuAction[playerid][actionCount++] = _:BANK_ACTION_EXCHANGE;
        strcat(body, "Виписка за рахунком\n", sizeof(body));
        sBankMenuAction[playerid][actionCount++] = _:BANK_ACTION_STATEMENT;
        strcat(body, "Легалізувати брудну готівку через бізнес\n", sizeof(body));
        sBankMenuAction[playerid][actionCount++] = _:BANK_ACTION_LAUNDER;
        strcat(body, "Перевірити готівку та валютні пачки\n", sizeof(body));
        sBankMenuAction[playerid][actionCount++] = _:BANK_ACTION_CASH_INFO;
    }
    else
    {
        strcat(body, "Відкрити банківський рахунок\n", sizeof(body));
        sBankMenuAction[playerid][actionCount++] = _:BANK_ACTION_OPEN_ACCOUNT;
        strcat(body, "Перевірити готівку та валютні пачки\n", sizeof(body));
        sBankMenuAction[playerid][actionCount++] = _:BANK_ACTION_CASH_INFO;
    }

    sBankMenuActionCount[playerid] = actionCount;
    ShowPlayerDialog(
        playerid,
        DIALOG_BANK_MAIN,
        DIALOG_STYLE_LIST,
        caption,
        body,
        "Обрати",
        "Закрити");
    return 1;
}

static stock Internal_ShowExchangeMenu(playerid)
{
    sBankMenuActionCount[playerid] = 4;
    sBankMenuAction[playerid][0] = CURRENCY_USD;
    sBankMenuAction[playerid][1] = CURRENCY_EUR;
    sBankMenuAction[playerid][2] = CURRENCY_USD;
    sBankMenuAction[playerid][3] = CURRENCY_CNY;

    ShowPlayerDialog(
        playerid,
        DIALOG_BANK_EXCHANGE_MENU,
        DIALOG_STYLE_LIST,
        "{FFC800}Обмінний пункт Центрального банку",
        "Купити євро за долари США (курс 1 EUR = 1.08 USD)\n" \
        "Продати євро за долари США (курс 1 EUR = 1.04 USD)\n" \
        "Купити китайські юані за долари США (курс 1 CNY = 0.15 USD)\n" \
        "Продати китайські юані за долари США (курс 1 CNY = 0.13 USD)",
        "Обрати",
        "Закрити");
    return 1;
}

static stock Internal_ShowCashInfo(playerid)
{
    new usdClean, eurClean, cnyClean, usdDirty;
    usdClean = Internal_CountCash(playerid, CURRENCY_USD, CASH_FLAG_CLEAN);
    eurClean = Internal_CountCash(playerid, CURRENCY_EUR, CASH_FLAG_CLEAN);
    cnyClean = Internal_CountCash(playerid, CURRENCY_CNY, CASH_FLAG_CLEAN);
    usdDirty = Internal_CountCash(playerid, CURRENCY_USD, CASH_FLAG_DIRTY);

    new usdStr[32], eurStr[32], cnyStr[32], dirtyStr[32];
    Utils_FormatMoney(usdClean, usdStr);
    Internal_FormatCurrencyAmount(eurClean, CURRENCY_EUR, eurStr);
    Internal_FormatCurrencyAmount(cnyClean, CURRENCY_CNY, cnyStr);
    Utils_FormatMoney(usdDirty, dirtyStr);

    new body[512];
    format(body, sizeof(body),
        "{FFC800}Готівка у вашому інвентарі:{FFFFFF}\n" \
        "- Долари США (USD), чисті: {66CC66}%s{FFFFFF}\n" \
        "- Євро (EUR), чисті: {66CC66}%s{FFFFFF}\n" \
        "- Китайський юань (CNY), чисті: {66CC66}%s{FFFFFF}\n" \
        "- Долари США (USD), брудні: {FFAA00}%s{FFFFFF}\n\n" \
        "Брудна готівка не приймається в банкоматах. Її можна легалізувати через касу власного легального бізнесу.",
        usdStr, eurStr, cnyStr, dirtyStr);

    ShowPlayerDialog(
        playerid,
        DIALOG_BANK_STATEMENT,
        DIALOG_STYLE_MSGBOX,
        "{FFC800}Готівка та валютні пачки",
        body,
        "Зрозуміло",
        "Закрити");
    return 1;
}

static stock Internal_ShowDepositInput(playerid)
{
    sBankAction[playerid] = BANK_ACTION_DEPOSIT;
    ShowPlayerDialog(
        playerid,
        DIALOG_BANK_AMOUNT,
        DIALOG_STYLE_INPUT,
        "{FFC800}Поповнення банківського рахунку",
        "Введіть суму чистої готівки USD для внесення на рахунок.\n" \
        "Брудна готівка в банкоматі не приймається.",
        "Внести",
        "Скасувати");
    return 1;
}

static stock Internal_ShowWithdrawInput(playerid)
{
    new balanceStr[32];
    Utils_FormatMoney(Character_GetBankBalanceUsd(playerid), balanceStr);
    sBankAction[playerid] = BANK_ACTION_WITHDRAW;

    new body[256];
    format(body, sizeof(body),
        "Введіть суму в USD для зняття готівкою.\n" \
        "Доступний баланс рахунку: %s.",
        balanceStr);
    ShowPlayerDialog(
        playerid,
        DIALOG_BANK_AMOUNT,
        DIALOG_STYLE_INPUT,
        "{FFC800}Зняття готівки з рахунку",
        body,
        "Зняти",
        "Скасувати");
    return 1;
}

static stock Internal_ShowTransferIbanInput(playerid)
{
    sBankAction[playerid] = BANK_ACTION_TRANSFER_IBAN;
    ShowPlayerDialog(
        playerid,
        DIALOG_BANK_TRANSFER_IBAN,
        DIALOG_STYLE_INPUT,
        "{FFC800}Переказ за IBAN",
        "Введіть IBAN отримувача у форматі SA00XXXX00000000.\n" \
        "Перекази здійснюються лише в доларах США (USD).",
        "Далі",
        "Скасувати");
    return 1;
}

static stock Internal_ShowTransferAmountInput(playerid)
{
    new balanceStr[32];
    Utils_FormatMoney(Character_GetBankBalanceUsd(playerid), balanceStr);
    sBankAction[playerid] = BANK_ACTION_TRANSFER_AMOUNT;

    new body[320];
    format(body, sizeof(body),
        "Отримувач: %s\n" \
        "Доступний баланс: %s\n\n" \
        "Введіть суму переказу в USD.",
        sBankTargetIban[playerid],
        balanceStr);
    ShowPlayerDialog(
        playerid,
        DIALOG_BANK_TRANSFER_AMOUNT,
        DIALOG_STYLE_INPUT,
        "{FFC800}Сума банківського переказу",
        body,
        "Переказати",
        "Скасувати");
    return 1;
}

static stock Internal_ShowStatement(playerid)
{
    if (!DB_IsConnected())
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "Виписка тимчасово недоступна: немає зв'язку з банківською базою.");
        return 0;
    }

    new const charId = Character_GetId(playerid);
    if (charId <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Не вдалося визначити ID вашого персонажа.");
        return 0;
    }

    new endpoint[96];
    format(endpoint, sizeof(endpoint), "/banking/statement?char_id=%d", charId);
    new const sessionToken = Config_GetPlayerSessionToken(playerid);
    Engine_RequestAsync(
        playerid,
        sessionToken,
        "GET",
        endpoint,
        "{}",
        "OnBankStatementLoaded",
        "dd",
        playerid,
        sessionToken);
    return 1;
}

static stock Internal_ExecuteDeposit(playerid, amount)
{
    if (!Character_HasBankAccount(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "У вас немає відкритого банківського рахунку.");
        return 0;
    }
    if (Character_IsBankFrozen(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Ваш банківський рахунок заморожено за рішенням суду або FBI.");
        return 0;
    }
    if (amount <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Сума поповнення має бути додатною.");
        return 0;
    }
    if (Internal_CountCash(playerid, CURRENCY_USD, CASH_FLAG_CLEAN) < amount)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "У вас недостатньо чистої готівки USD для поповнення рахунку.");
        return 0;
    }
    if (!Internal_RemoveCash(playerid, CURRENCY_USD, CASH_FLAG_CLEAN, amount))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося вилучити готівку з інвентарю.");
        return 0;
    }
    if (!Banking_CreditAccount(playerid, amount, "Поповнення рахунку готівкою"))
    {
        Internal_AddCash(playerid, CURRENCY_USD, CASH_FLAG_CLEAN, amount);
        SendClientMessage(playerid, COLOR_UI_ERROR, "Банк відхилив операцію поповнення.");
        return 0;
    }

    new amountStr[32], balanceStr[32];
    Utils_FormatMoney(amount, amountStr);
    Utils_FormatMoney(Character_GetBankBalanceUsd(playerid), balanceStr);

    new msg[192];
    format(msg, sizeof(msg),
        "Ви внесли %s на банківський рахунок. Поточний баланс: %s.",
        amountStr, balanceStr);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    return 1;
}

static stock Internal_ExecuteWithdraw(playerid, amount)
{
    if (!Character_HasBankAccount(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "У вас немає відкритого банківського рахунку.");
        return 0;
    }
    if (Character_IsBankFrozen(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Ваш банківський рахунок заморожено. Зняття готівки неможливе.");
        return 0;
    }
    if (amount <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Сума зняття має бути додатною.");
        return 0;
    }
    if (Character_GetBankBalanceUsd(playerid) < amount)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "На рахунку недостатньо коштів для зняття вказаної суми.");
        return 0;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (Storage_IsValidSlot(layer1Slot))
    {
        new const cashWeightG = Item_CalculateInstanceWeight(ITEM_ID_CASH_BUNDLE, amount);
        new const cashVolumeMl = Item_CalculateInstanceVolume(ITEM_ID_CASH_BUNDLE, amount);
        if ((Storage_GetCurrentWeight(layer1Slot) + cashWeightG) > Storage_GetMaxWeight(layer1Slot) ||
            (Storage_GetCurrentVolume(layer1Slot) + cashVolumeMl) > Storage_GetMaxVolume(layer1Slot))
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "В інвентарі недостатньо місця для такої суми готівки.");
            return 0;
        }
    }

    if (!Banking_DebitAccount(playerid, amount, "Зняття готівки з рахунку"))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Банк відхилив операцію зняття коштів.");
        return 0;
    }
    if (!Internal_AddCash(playerid, CURRENCY_USD, CASH_FLAG_CLEAN, amount))
    {
        Banking_CreditAccount(playerid, amount, "Повернення після невдалого зняття");
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Не вдалося видати готівку: інвентар переповнений. Операцію скасовано.");
        return 0;
    }

    new amountStr[32], balanceStr[32];
    Utils_FormatMoney(amount, amountStr);
    Utils_FormatMoney(Character_GetBankBalanceUsd(playerid), balanceStr);

    new msg[192];
    format(msg, sizeof(msg),
        "Ви зняли %s готівкою. Поточний баланс: %s.",
        amountStr, balanceStr);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    return 1;
}

static stock Internal_ExecuteExchange(playerid, fromCurrency, toCurrency, amount)
{
    if (amount <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Сума обміну має бути додатною.");
        return 0;
    }
    if (fromCurrency == toCurrency)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Оберіть різні валюти для обміну.");
        return 0;
    }
    if (Internal_CountCash(playerid, fromCurrency, CASH_FLAG_CLEAN) < amount)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "У вас недостатньо чистої готівки у вибраній валюті.");
        return 0;
    }

    new targetAmount = 0;
    if (fromCurrency == CURRENCY_USD && toCurrency == CURRENCY_EUR)
    {
        targetAmount = (amount * 100) / BANK_EUR_SELL_RATE_CENTS;
    }
    else if (fromCurrency == CURRENCY_EUR && toCurrency == CURRENCY_USD)
    {
        targetAmount = (amount * BANK_EUR_BUY_RATE_CENTS) / 100;
    }
    else if (fromCurrency == CURRENCY_USD && toCurrency == CURRENCY_CNY)
    {
        targetAmount = (amount * 100) / BANK_CNY_SELL_RATE_CENTS;
    }
    else if (fromCurrency == CURRENCY_CNY && toCurrency == CURRENCY_USD)
    {
        targetAmount = (amount * BANK_CNY_BUY_RATE_CENTS) / 100;
    }
    else
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Цей напрямок обміну не підтримується.");
        return 0;
    }

    if (targetAmount <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Сума занадто мала для обміну.");
        return 0;
    }

    if (!Internal_RemoveCash(playerid, fromCurrency, CASH_FLAG_CLEAN, amount))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося списати вихідну валюту.");
        return 0;
    }
    if (!Internal_AddCash(playerid, toCurrency, CASH_FLAG_CLEAN, targetAmount))
    {
        Internal_AddCash(playerid, fromCurrency, CASH_FLAG_CLEAN, amount);
        SendClientMessage(playerid, COLOR_UI_ERROR, "Недостатньо місця для цільової валюти. Обмін скасовано.");
        return 0;
    }

    new fromName[32], toName[32], fromStr[32], toStr[32];
    Internal_GetCurrencyNameRu(fromCurrency, fromName, sizeof(fromName));
    Internal_GetCurrencyNameRu(toCurrency, toName, sizeof(toName));
    Internal_FormatCurrencyAmount(amount, fromCurrency, fromStr);
    Internal_FormatCurrencyAmount(targetAmount, toCurrency, toStr);

    new msg[256];
    format(msg, sizeof(msg),
        "Обмін завершено: %s %s -> %s %s.",
        fromStr, fromName, toStr, toName);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    new details[160];
    format(details, sizeof(details), "Exchange %s for %s at a bank branch", fromName, toName);
    Audit_Log(Character_GetId(playerid), "BANK_EXCHANGE", "PHYSICAL_CASH", "PHYSICAL_CASH",
        ITEM_ID_CASH_BUNDLE, amount, details);
    return 1;
}

static stock bool:Internal_IsLaunderEnterpriseType(E_ENTERPRISE_TYPE:type)
{
    switch (type)
    {
        case ENTERPRISE_RETAIL_SHOP,
             ENTERPRISE_GAS_STATION,
             ENTERPRISE_REFINERY,
             ENTERPRISE_FACTORY:
        {
            return true;
        }
    }
    return false;
}

static stock Internal_ShowLaunderMenu(playerid)
{
    if (!Character_HasBankAccount(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Для легалізації брудної готівки потрібен відкритий банківський рахунок.");
        return 0;
    }
    if (Character_IsBankFrozen(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Ваш банківський рахунок заморожено: легалізація неможлива.");
        return 0;
    }
    if (Internal_CountCash(playerid, CURRENCY_USD, CASH_FLAG_DIRTY) <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "У вас немає брудної готівки в доларах США.");
        return 0;
    }

    new charId = Character_GetId(playerid);
    new rowCount = 0;
    new dialogBody[1024];
    dialogBody[0] = '\0';

    foreach (new enterpriseId : EnterpriseIter)
    {
        if (!Enterprise_IsValid(enterpriseId) || rowCount >= BANK_MAX_LAUNDER_ROWS)
        {
            continue;
        }
        if (Enterprise_GetOwnership(enterpriseId) != ENTERPRISE_OWN_PRIVATE)
        {
            continue;
        }
        if (Enterprise_GetOwnerCharId(enterpriseId) != charId)
        {
            continue;
        }
        if (!Internal_IsLaunderEnterpriseType(Enterprise_GetType(enterpriseId)))
        {
            continue;
        }

        new Float:ex, Float:ey, Float:ez;
        if (!Enterprise_GetPos(enterpriseId, ex, ey, ez))
        {
            continue;
        }
        if (!Utils_IsPlayerNearPoint(playerid, BANK_LAUNDER_INTERACT_DISTANCE, ex, ey, ez))
        {
            continue;
        }

        new entName[64], typeName[48], row[160];
        Enterprise_GetName(enterpriseId, entName, sizeof(entName));
        Enterprise_GetTypeTitleRu(Enterprise_GetType(enterpriseId), typeName, sizeof(typeName));
        format(row, sizeof(row), "%s | %s\n", entName, typeName);
        if ((strlen(dialogBody) + strlen(row)) >= sizeof(dialogBody))
        {
            break;
        }
        strcat(dialogBody, row, sizeof(dialogBody));
        sBankLaunderRowMap[playerid][rowCount++] = enterpriseId;
    }

    sBankLaunderRowCount[playerid] = rowCount;
    if (rowCount == 0)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "Поруч немає вашого легального бізнесу з касою для легалізації готівки.");
        return 0;
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_BANK_LAUNDER_LIST,
        DIALOG_STYLE_LIST,
        "{FFC800}Легалізація брудної готівки через касу бізнесу",
        dialogBody,
        "Обрати",
        "Скасувати");
    return 1;
}

static stock Internal_ExecuteLaunder(playerid, enterpriseId, amount)
{
    if (!Enterprise_IsValid(enterpriseId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Бізнес не знайдено.");
        return 0;
    }
    if (Enterprise_GetOwnership(enterpriseId) != ENTERPRISE_OWN_PRIVATE ||
        Enterprise_GetOwnerCharId(enterpriseId) != Character_GetId(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Ви не є власником цього бізнесу.");
        return 0;
    }
    if (!Internal_IsLaunderEnterpriseType(Enterprise_GetType(enterpriseId)))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Цей бізнес не має права приймати готівку для легалізації.");
        return 0;
    }

    new Float:ex, Float:ey, Float:ez;
    if (!Enterprise_GetPos(enterpriseId, ex, ey, ez) ||
        !Utils_IsPlayerNearPoint(playerid, BANK_LAUNDER_INTERACT_DISTANCE, ex, ey, ez))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Ви занадто далеко від каси підприємства.");
        return 0;
    }

    if (!Character_HasBankAccount(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "У вас немає банківського рахунку для зарахування чистих коштів.");
        return 0;
    }
    if (Character_IsBankFrozen(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Ваш банківський рахунок заморожено.");
        return 0;
    }
    if (amount <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Сума легалізації має бути додатною.");
        return 0;
    }
    if (Internal_CountCash(playerid, CURRENCY_USD, CASH_FLAG_DIRTY) < amount)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "У вас недостатньо брудної готівки в доларах США.");
        return 0;
    }

    new taxPercent = BANK_LAUNDER_BASE_TAX_PERCENT + (amount / BANK_LAUNDER_TAX_STEP_USD);
    if (taxPercent > BANK_LAUNDER_MAX_TAX_PERCENT)
    {
        taxPercent = BANK_LAUNDER_MAX_TAX_PERCENT;
    }
    if (Roles_HasPerk(Character_GetRoleId(playerid), PERK_TAX_DISCOUNT_20))
    {
        taxPercent = (taxPercent * 80) / 100;
    }

    new const taxAmount = (amount * taxPercent) / 100;
    new const netAmount = amount - taxAmount;
    if (netAmount <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Після сплати податку сума до зарахування дорівнює нулю.");
        return 0;
    }

    if (!Internal_RemoveCash(playerid, CURRENCY_USD, CASH_FLAG_DIRTY, amount))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Не вдалося вилучити брудну готівку з інвентарю.");
        return 0;
    }
    if (!Banking_CreditAccount(playerid, netAmount, "Легалізація готівки через касу підприємства"))
    {
        Internal_AddCash(playerid, CURRENCY_USD, CASH_FLAG_DIRTY, amount);
        SendClientMessage(playerid, COLOR_UI_ERROR, "Банк відхилив зарахування чистих коштів.");
        return 0;
    }

    new const today = gettime() / 86400;
    if (sBankDailyLaunderDay[enterpriseId] != today)
    {
        sBankDailyLaunderDay[enterpriseId] = today;
        sBankDailyLaunderVolume[enterpriseId] = 0;
        sBankLaunderAlertSent[enterpriseId] = false;
    }
    sBankDailyLaunderVolume[enterpriseId] += amount;

    new amountStr[32], netStr[32], taxStr[32];
    Utils_FormatMoney(amount, amountStr);
    Utils_FormatMoney(netAmount, netStr);
    Utils_FormatMoney(taxAmount, taxStr);

    new msg[288];
    format(msg, sizeof(msg),
        "Легалізацію завершено: %s брудної готівки. Утримано податок %d%% (%s), на рахунок зараховано %s.",
        amountStr, taxPercent, taxStr, netStr);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    new details[192];
    format(details, sizeof(details),
        "Legalization through enterprise #%d, tax %d%%, credited %d USD",
        Enterprise_GetDbId(enterpriseId), taxPercent, netAmount);
    Audit_Log(Character_GetId(playerid), "MONEY_LAUNDER", "DIRTY_CASH", "BANK_ACCOUNT",
        ITEM_ID_CASH_BUNDLE, amount, details);

    if (taxAmount > 0)
    {
        new taxDetails[160];
        format(taxDetails, sizeof(taxDetails),
            "Legalization tax from character #%d through enterprise #%d",
            Character_GetId(playerid), Enterprise_GetDbId(enterpriseId));
        Organizations_AddGovernmentFunds(taxAmount, taxDetails);
    }

    if (sBankDailyLaunderVolume[enterpriseId] > (BANK_STATE_AVG_DAILY_TURNOVER_USD * BANK_LAUNDER_ALERT_MULTIPLIER) &&
        !sBankLaunderAlertSent[enterpriseId])
    {
        sBankLaunderAlertSent[enterpriseId] = true;
        new alertText[192];
        format(alertText, sizeof(alertText),
            "Аномальний денний обіг готівки підприємства #%d: %d USD. Потрібна фінперевірка.",
            Enterprise_GetDbId(enterpriseId), sBankDailyLaunderVolume[enterpriseId]);
        Organizations_SendFinancialAlert(0, Character_GetId(playerid), sBankDailyLaunderVolume[enterpriseId], alertText);
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "Увага: підвищений обіг готівки привернув увагу аналітиків FBI та Мінфіну.");
    }
    return 1;
}

static stock Internal_OpenBankAccount(playerid)
{
    if (Character_HasBankAccount(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "У вас вже є відкритий банківський рахунок.");
        return 0;
    }
    if (!Internal_IsPlayerNearBankBranch(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Відкрити рахунок можна лише у відділенні Центрального банку Сан-Андреасу.");
        return 0;
    }
    if (Character_GetCitizenship(playerid) != CITIZENSHIP_CITIZEN)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Банківський рахунок відкривається лише громадянам США з SSN.");
        return 0;
    }

    new ssn[SSN_STRING_LENGTH];
    Character_GetSSN(playerid, ssn, sizeof(ssn));
    if (ssn[0] == EOS)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Для відкриття рахунку потрібен дійсний номер соціального страхування (SSN).");
        return 0;
    }
    if (Roles_HasPerk(Character_GetRoleId(playerid), PERK_FIRE_RESIST_50))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Релігійні переконання персонажа забороняють користуватися банківською системою.");
        return 0;
    }
    if (!Internal_HasPassportWithSsn(playerid, ssn))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Для відкриття рахунку потрібен паспорт із дійсним SSN у таємному Шарі 2.");
        return 0;
    }

    new iban[IBAN_STRING_LENGTH];
    Utils_GenerateIBAN(iban, sizeof(iban));
    Character_SetBankAccount(playerid, iban, 0, false, 0);

    if (DB_IsConnected())
    {
        new safeIban[IBAN_STRING_LENGTH * 2];
        Bridge_EscapeJson(iban, safeIban, sizeof(safeIban));
        new payload[192];
        format(payload, sizeof(payload),
            "{\"action\":\"create\",\"iban\":\"%s\",\"owner_char_id\":%d,\"balance_usd\":0}",
            safeIban,
            Character_GetId(playerid));
        new const sessionToken = Config_GetPlayerSessionToken(playerid);
        Engine_RequestAsync(
            playerid,
            sessionToken,
            "POST",
            "/banking/accounts/save",
            payload,
            "OnBankAccountOpened",
            "dds",
            playerid,
            sessionToken,
            iban);
    }

    new const bool:cardIssued = (Internal_IssueBankCard(playerid) != 0);

    new msg[224];
    if (cardIssued)
    {
        format(msg, sizeof(msg),
            "Банківський рахунок успішно відкрито. Ваш IBAN: %s. Дебетову картку видано в Шар 2.",
            iban);
    }
    else
    {
        format(msg, sizeof(msg),
            "Банківський рахунок успішно відкрито. Ваш IBAN: %s. Щоб отримати картку, звільніть місце в Шарі 2.",
            iban);
    }
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    new details[160];
    format(details, sizeof(details), "Opening a bank account %s", iban);
    Audit_Log(Character_GetId(playerid), "BANK_OPEN", "BANK", "CHARACTER", 0, 0, details);
    return 1;
}

static stock bool:Internal_ParsePositiveInt(const input[], &outValue)
{
    outValue = 0;
    if (input[0] == EOS)
    {
        return false;
    }
    for (new i = 0, len = strlen(input); i < len; i++)
    {
        if (input[i] < '0' || input[i] > '9')
        {
            return false;
        }
        if (outValue > 200000000)
        {
            return false;
        }
        outValue = (outValue * 10) + (input[i] - '0');
    }
    return (outValue > 0);
}

// =============================================================================
//  4. ПУБЛИЧНЫЙ API БАНКА ДЛЯ ДРУГИХ МОДУЛЕЙ (Banking_*)
// =============================================================================

stock Banking_GetPhysicalCash(playerid, currency, cash_flag = CASH_FLAG_CLEAN)
{
    return Internal_CountCash(playerid, currency, cash_flag);
}

stock Banking_HasAccount(playerid)
{
    return Character_HasBankAccount(playerid);
}

stock Banking_IsFrozen(playerid)
{
    return Character_IsBankFrozen(playerid);
}

stock Banking_GetBalance(playerid)
{
    return Character_GetBankBalanceUsd(playerid);
}

stock bool:Banking_DebitAccount(playerid, amount, const reason[])
{
    if (!Character_IsLoaded(playerid) || amount <= 0)
    {
        return false;
    }
    if (!Character_HasBankAccount(playerid) || Character_IsBankFrozen(playerid))
    {
        return false;
    }
    if (Character_GetBankBalanceUsd(playerid) < amount)
    {
        return false;
    }

    Character_SetBankBalanceUsd(playerid, Character_GetBankBalanceUsd(playerid) - amount);

    if (DB_IsConnected())
    {
        new payload[128];
        format(payload, sizeof(payload),
            "{\"owner_char_id\":%d,\"balance_delta\":%d}",
            Character_GetId(playerid),
            -amount);
        Engine_RequestAsync(playerid, Config_GetPlayerSessionToken(playerid), "POST", "/banking/accounts/save", payload);
    }

    Audit_Log(Character_GetId(playerid), "BANK_DEBIT", "BANK_ACCOUNT", "CASH", 0, amount, reason);
    return true;
}

stock bool:Banking_CreditAccount(playerid, amount, const reason[])
{
    if (!Character_IsLoaded(playerid) || amount <= 0)
    {
        return false;
    }
    if (!Character_HasBankAccount(playerid) || Character_IsBankFrozen(playerid))
    {
        return false;
    }

    Character_SetBankBalanceUsd(playerid, Character_GetBankBalanceUsd(playerid) + amount);

    if (DB_IsConnected())
    {
        new payload[128];
        format(payload, sizeof(payload),
            "{\"owner_char_id\":%d,\"balance_delta\":%d}",
            Character_GetId(playerid),
            amount);
        Engine_RequestAsync(playerid, Config_GetPlayerSessionToken(playerid), "POST", "/banking/accounts/save", payload);
    }

    Audit_Log(Character_GetId(playerid), "BANK_CREDIT", "CASH", "BANK_ACCOUNT", 0, amount, reason);
    return true;
}

// =============================================================================
//  5. АСИНХРОННЫЕ SQL-КОЛБЕКИ (forward / public)
// =============================================================================

forward OnBankStatementLoaded(playerid, sessionToken);
public OnBankStatementLoaded(playerid, sessionToken)
{
    if (!IsPlayerConnected(playerid) || !Config_ValidatePlayerToken(playerid, sessionToken))
    {
        return 0;
    }
    if (!Character_IsLoaded(playerid))
    {
        return 0;
    }

    if (!Bridge_RespOk())
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "Виписка тимчасово недоступна: банківська мережа не відповіла.");
        return 1;
    }

    new rows = Bridge_RespArraySize("rows");
    if (rows <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_INFO, "За вашим рахунком ще немає банківських операцій.");
        return 1;
    }
    if (rows > BANK_STATEMENT_MAX_ROWS)
    {
        rows = BANK_STATEMENT_MAX_ROWS;
    }

    new body[BANK_STATEMENT_BUFFER_LEN];
    body[0] = '\0';
    strcat(body, "{FFC800}Останні банківські операції:{FFFFFF}\n\n", sizeof(body));

    for (new r = 0; r < rows; r++)
    {
        new actionType[33], details[160], createdAt[32];
        new amount = 0;
        Bridge_RespArrayGetString("rows", r, "action_type", actionType, sizeof(actionType));
        amount = Bridge_RespArrayGetInt("rows", r, "amount", 0);
        Bridge_RespArrayGetString("rows", r, "details", details, sizeof(details));
        Bridge_RespArrayGetString("rows", r, "created_at", createdAt, sizeof(createdAt));

        new amountStr[32];
        Utils_FormatMoney(amount, amountStr);

        new row[512];
        format(row, sizeof(row),
            "{FFFFFF}- %s | {66CC66}%s{FFFFFF} | %s\n  {88CCFF}%s{FFFFFF}\n",
            createdAt, amountStr, actionType, details);
        if ((strlen(body) + strlen(row)) >= sizeof(body))
        {
            break;
        }
        strcat(body, row, sizeof(body));
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_BANK_STATEMENT,
        DIALOG_STYLE_MSGBOX,
        "{FFC800}Банківська виписка",
        body,
        "Зрозуміло",
        "Закрити");
    return 1;
}

forward OnBankAccountOpened(playerid, sessionToken, const iban[]);
public OnBankAccountOpened(playerid, sessionToken, const iban[])
{
    if (!IsPlayerConnected(playerid) || !Config_ValidatePlayerToken(playerid, sessionToken))
    {
        return 0;
    }
    if (!Character_IsLoaded(playerid))
    {
        return 0;
    }
    if (!Bridge_RespOk())
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "Банк не зміг підтвердити реєстрацію рахунку. Зверніться до відділення пізніше.");
        return 1;
    }

    new const accountId = Bridge_RespInsertId();
    if (accountId > 0)
    {
        Character_SetBankAccount(playerid, iban, Character_GetBankBalanceUsd(playerid),
            Character_IsBankFrozen(playerid), accountId);
    }
    return 1;
}

forward OnBankTransferLookup(playerid, sessionToken, amount, const targetIban[]);
public OnBankTransferLookup(playerid, sessionToken, amount, const targetIban[])
{
    if (!IsPlayerConnected(playerid) || !Config_ValidatePlayerToken(playerid, sessionToken))
    {
        return 0;
    }
    if (!Character_IsLoaded(playerid) || amount <= 0)
    {
        return 0;
    }
    if (!Bridge_RespOk())
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Банківська мережа тимчасово недоступна.");
        return 1;
    }

    if (Bridge_RespArraySize("rows") <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Отримувача з указаним IBAN не знайдено в банківській системі.");
        return 1;
    }

    new const targetAccId = Bridge_RespArrayGetInt("rows", 0, "id", 0);
    new const targetCharId = Bridge_RespArrayGetInt("rows", 0, "owner_char_id", 0);
    new const targetFrozen = Bridge_RespArrayGetInt("rows", 0, "is_frozen", 0);

    if (targetCharId <= 0 || targetAccId <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Банківський рахунок отримувача некоректний.");
        return 1;
    }
    if (targetCharId == Character_GetId(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Не можна переказувати кошти на власний рахунок.");
        return 1;
    }
    if (targetFrozen != 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Рахунок отримувача заморожено. Переказ відхилено.");
        return 1;
    }
    if (Character_IsBankFrozen(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Ваш рахунок заморожено. Перекази неможливі.");
        return 1;
    }
    if (Character_GetBankBalanceUsd(playerid) < amount)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "На вашому рахунку недостатньо коштів для переказу.");
        return 1;
    }

    new payload[256];
    format(payload, sizeof(payload),
        "{\"action\":\"transfer\",\"sender_char_id\":%d,\"target_bank_id\":%d,\"debit_usd\":%d,\"credit_usd\":%d,\"gov_fee_usd\":0}",
        Character_GetId(playerid),
        targetAccId,
        amount,
        amount);
    Engine_RequestAsync(
        playerid,
        sessionToken,
        "POST",
        "/banking/accounts/save",
        payload,
        "OnBankTransferCommitted",
        "ddddds",
        playerid,
        sessionToken,
        amount,
        targetCharId,
        targetAccId,
        targetIban);
    return 1;
}

forward OnBankTransferCommitted(playerid, sessionToken, amount, targetCharId, targetAccId, const targetIban[]);
public OnBankTransferCommitted(playerid, sessionToken, amount, targetCharId, targetAccId, const targetIban[])
{
    if (!IsPlayerConnected(playerid) || !Config_ValidatePlayerToken(playerid, sessionToken))
    {
        return 0;
    }
    if (!Character_IsLoaded(playerid) || amount <= 0)
    {
        return 0;
    }
    if (!Bridge_RespOk())
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Банк відхилив переказ: недостатньо коштів або рахунок заморожено.");
        return 1;
    }

    Character_SetBankBalanceUsd(playerid, Character_GetBankBalanceUsd(playerid) - amount);

    new const targetPlayer = Internal_FindPlayerByCharId(targetCharId);
    if (targetPlayer != INVALID_PLAYER_ID && Character_IsLoaded(targetPlayer))
    {
        Character_SetBankBalanceUsd(targetPlayer, Character_GetBankBalanceUsd(targetPlayer) + amount);

        new targetMsg[192];
        format(targetMsg, sizeof(targetMsg),
            "На ваш банківський рахунок надійшов переказ %d USD.",
            amount);
        SendClientMessage(targetPlayer, COLOR_UI_SUCCESS, targetMsg);
    }

    new amountStr[32], balanceStr[32];
    Utils_FormatMoney(amount, amountStr);
    Utils_FormatMoney(Character_GetBankBalanceUsd(playerid), balanceStr);

    new msg[224];
    format(msg, sizeof(msg),
        "Переказ %s на IBAN %s виконано. Ваш баланс: %s.",
        amountStr, targetIban, balanceStr);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    new details[192];
    format(details, sizeof(details),
        "Transfer to IBAN %s, recipient account #%d", targetIban, targetAccId);
    Audit_Log(Character_GetId(playerid), "BANK_TRANSFER", "BANK_ACCOUNT", "BANK_ACCOUNT",
        0, amount, details);
    return 1;
}

// =============================================================================
//  6. ХУКИ СИСТЕМНЫХ КОЛБЕКОВ (y_hooks)
// =============================================================================

hook OnGameModeInit()
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        sBankAction[i] = BANK_ACTION_NONE;
        sBankAmount[i] = 0;
        sBankExchangeFrom[i] = CURRENCY_USD;
        sBankExchangeTo[i] = CURRENCY_EUR;
        sBankTargetIban[i][0] = EOS;
        sBankMenuActionCount[i] = 0;
        sBankLaunderRowCount[i] = 0;
        sBankLaunderEnterprise[i] = INVALID_ENTERPRISE_ID;
        sBankLastCommandTick[i] = 0;
    }
    for (new e = 0; e < MAX_ENTERPRISES; e++)
    {
        sBankDailyLaunderVolume[e] = 0;
        sBankDailyLaunderDay[e] = 0;
        sBankLaunderAlertSent[e] = false;
    }
    printf("%s [Systems/Banking] Banking system and exchange rates have been initialized.",
        SERVER_LOG_PREFIX);
    return 1;
}

hook OnPlayerConnect(playerid)
{
    sBankAction[playerid] = BANK_ACTION_NONE;
    sBankAmount[playerid] = 0;
    sBankExchangeFrom[playerid] = CURRENCY_USD;
    sBankExchangeTo[playerid] = CURRENCY_EUR;
    sBankTargetIban[playerid][0] = EOS;
    sBankMenuActionCount[playerid] = 0;
    sBankLaunderRowCount[playerid] = 0;
    sBankLaunderEnterprise[playerid] = INVALID_ENTERPRISE_ID;
    sBankLastCommandTick[playerid] = 0;
    return 1;
}

hook OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason
    sBankAction[playerid] = BANK_ACTION_NONE;
    sBankAmount[playerid] = 0;
    sBankTargetIban[playerid][0] = EOS;
    sBankMenuActionCount[playerid] = 0;
    sBankLaunderRowCount[playerid] = 0;
    sBankLaunderEnterprise[playerid] = INVALID_ENTERPRISE_ID;
    return 1;
}

hook OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    switch (dialogid)
    {
        case DIALOG_BANK_MAIN:
        {
            if (!response || listitem < 0 || listitem >= sBankMenuActionCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new E_BANK_ACTION:action = E_BANK_ACTION:sBankMenuAction[playerid][listitem];
            switch (action)
            {
                case BANK_ACTION_OPEN_ACCOUNT: Internal_OpenBankAccount(playerid);
                case BANK_ACTION_DEPOSIT: Internal_ShowDepositInput(playerid);
                case BANK_ACTION_WITHDRAW: Internal_ShowWithdrawInput(playerid);
                case BANK_ACTION_TRANSFER_IBAN: Internal_ShowTransferIbanInput(playerid);
                case BANK_ACTION_EXCHANGE: Internal_ShowExchangeMenu(playerid);
                case BANK_ACTION_STATEMENT: Internal_ShowStatement(playerid);
                case BANK_ACTION_LAUNDER: Internal_ShowLaunderMenu(playerid);
                case BANK_ACTION_CASH_INFO: Internal_ShowCashInfo(playerid);
                default: Internal_ShowMainMenu(playerid);
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_BANK_AMOUNT:
        {
            if (!response)
            {
                Internal_ShowMainMenu(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new parsedAmount = 0;
            if (!Internal_ParsePositiveInt(inputtext, parsedAmount))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Введіть коректну додатну суму цифрами.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const E_BANK_ACTION:action = E_BANK_ACTION:sBankAction[playerid];
            sBankAction[playerid] = BANK_ACTION_NONE;

            switch (action)
            {
                case BANK_ACTION_DEPOSIT: Internal_ExecuteDeposit(playerid, parsedAmount);
                case BANK_ACTION_WITHDRAW: Internal_ExecuteWithdraw(playerid, parsedAmount);
                default: SendClientMessage(playerid, COLOR_UI_ERROR, "Невідома банківська операція.");
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_BANK_TRANSFER_IBAN:
        {
            if (!response)
            {
                Internal_ShowMainMenu(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new iban[24];
            format(iban, sizeof(iban), "%s", inputtext);
            new bool:ibanCharsValid = true;
            for (new c = 0, len = strlen(iban); c < len; c++)
            {
                iban[c] = toupper(iban[c]);
                if (!(('A' <= iban[c] <= 'Z') || ('0' <= iban[c] <= '9')))
                {
                    ibanCharsValid = false;
                    break;
                }
            }
            if (strlen(iban) != BANK_IBAN_LENGTH || iban[0] != 'S' || iban[1] != 'A' || !ibanCharsValid)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "Некоректний формат IBAN. Очікується 16 символів, починаючи з SA (напр. SA42LSBK12345678).");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!DB_IsConnected())
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Банківська мережа тимчасово недоступна.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            format(sBankTargetIban[playerid], 24, "%s", iban);
            Internal_ShowTransferAmountInput(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_BANK_TRANSFER_AMOUNT:
        {
            if (!response)
            {
                Internal_ShowMainMenu(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new amount = 0;
            if (!Internal_ParsePositiveInt(inputtext, amount))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Введіть коректну суму переказу цифрами.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new endpoint[96];
            format(endpoint, sizeof(endpoint), "/banking/lookup?iban=%s", sBankTargetIban[playerid]);
            new const sessionToken = Config_GetPlayerSessionToken(playerid);
            Engine_RequestAsync(
                playerid,
                sessionToken,
                "GET",
                endpoint,
                "{}",
                "OnBankTransferLookup",
                "ddds",
                playerid,
                sessionToken,
                amount,
                sBankTargetIban[playerid]);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_BANK_LAUNDER_LIST:
        {
            if (!response || listitem < 0 || listitem >= sBankLaunderRowCount[playerid])
            {
                sBankLaunderRowCount[playerid] = 0;
                return Y_HOOKS_BREAK_RETURN_1;
            }

            sBankLaunderEnterprise[playerid] = sBankLaunderRowMap[playerid][listitem];
            sBankAction[playerid] = BANK_ACTION_LAUNDER;

            new dirty = Internal_CountCash(playerid, CURRENCY_USD, CASH_FLAG_DIRTY);
            new dirtyStr[32];
            Utils_FormatMoney(dirty, dirtyStr);

            new body[320];
            format(body, sizeof(body),
                "Введіть суму брудної готівки USD для легалізації.\n" \
                "Доступно в інвентарі: %s.\n" \
                "Податок становить від 15%% до 25%% залежно від суми.",
                dirtyStr);
            ShowPlayerDialog(
                playerid,
                DIALOG_BANK_LAUNDER_AMOUNT,
                DIALOG_STYLE_INPUT,
                "{FFC800}Легалізація брудної готівки",
                body,
                "Легалізувати",
                "Скасувати");
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_BANK_EXCHANGE_MENU:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            sBankLaunderRowCount[playerid] = 0;
            sBankAction[playerid] = BANK_ACTION_EXCHANGE;
            switch (listitem)
            {
                case 0:
                {
                    sBankExchangeFrom[playerid] = CURRENCY_USD;
                    sBankExchangeTo[playerid] = CURRENCY_EUR;
                }
                case 1:
                {
                    sBankExchangeFrom[playerid] = CURRENCY_EUR;
                    sBankExchangeTo[playerid] = CURRENCY_USD;
                }
                case 2:
                {
                    sBankExchangeFrom[playerid] = CURRENCY_USD;
                    sBankExchangeTo[playerid] = CURRENCY_CNY;
                }
                case 3:
                {
                    sBankExchangeFrom[playerid] = CURRENCY_CNY;
                    sBankExchangeTo[playerid] = CURRENCY_USD;
                }
                default:
                {
                    return Y_HOOKS_BREAK_RETURN_1;
                }
            }

            new fromName[32];
            Internal_GetCurrencyNameRu(sBankExchangeFrom[playerid], fromName, sizeof(fromName));
            new body[256];
            format(body, sizeof(body),
                "Введіть суму у валюті %s для обміну.\n" \
                "Банк здійснює обмін за поточним внутрішнім курсом.",
                fromName);
            ShowPlayerDialog(
                playerid,
                DIALOG_BANK_EXCHANGE_AMOUNT,
                DIALOG_STYLE_INPUT,
                "{FFC800}Обмін валют",
                body,
                "Обміняти",
                "Скасувати");
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_BANK_EXCHANGE_AMOUNT:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new amount = 0;
            if (!Internal_ParsePositiveInt(inputtext, amount))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Введіть коректну суму обміну.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            Internal_ExecuteExchange(
                playerid,
                sBankExchangeFrom[playerid],
                sBankExchangeTo[playerid],
                amount);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_BANK_LAUNDER_AMOUNT:
        {
            if (!response)
            {
                sBankLaunderEnterprise[playerid] = INVALID_ENTERPRISE_ID;
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new amount = 0;
            if (!Internal_ParsePositiveInt(inputtext, amount))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "Введіть коректну суму легалізації цифрами.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            Internal_ExecuteLaunder(playerid, sBankLaunderEnterprise[playerid], amount);
            return Y_HOOKS_BREAK_RETURN_1;
        }
    }
    return Y_HOOKS_CONTINUE_RETURN_1;
}

// =============================================================================
//  7. КОМАНДЫ (Pawn.CMD)
// =============================================================================

CMD:bank(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    new const nowTick = GetTickCount();
    if ((nowTick - sBankLastCommandTick[playerid]) < BANK_COMMAND_COOLDOWN_MS)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "Не так швидко: дочекайтеся завершення попередньої операції.");
        return 1;
    }
    sBankLastCommandTick[playerid] = nowTick;
    Internal_ShowMainMenu(playerid);
    return 1;
}
alias:bank("atm");

CMD:cash(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    Internal_ShowCashInfo(playerid);
    return 1;
}

CMD:launder(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    new const nowTick = GetTickCount();
    if ((nowTick - sBankLastCommandTick[playerid]) < BANK_COMMAND_COOLDOWN_MS)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "Не так швидко: дочекайтеся завершення попередньої операції.");
        return 1;
    }
    sBankLastCommandTick[playerid] = nowTick;
    Internal_ShowLaunderMenu(playerid);
    return 1;
}
alias:launder("wash");

stock bool:Banking_IsPlayerNearBranch(playerid)
{
    return Internal_IsPlayerNearBankBranch(playerid);
}

