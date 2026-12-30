/*
 * =============================================================================
 *  SAN ANDREAS RP — Глобальные торговые хабы и порты LS / SF / LV
 *  Файл:      gamemodes/modules/systems/mod_ports.pwn
 *  Пункт:     ROADMAP [6.3] — Глобальные торговые хабы и порты (systems/mod_ports.pwn)
 *  Кодировка: Windows-1251 (CP1251) без BOM
 * =============================================================================
 */

#if defined _mod_ports_included
    #endinput
#endif
#define _mod_ports_included

#include <YSI_Coding\y_hooks>

// =============================================================================
//  1. КОНСТАНТЫ, ПОРТЫ И ДИАЛОГИ
// =============================================================================

#define MAX_PORT_TERMINALS                      (3)
#define MAX_PORT_QUOTES                         (MAX_PORT_TERMINALS * MAX_ITEM_DEFS)
#define MAX_PORT_DIALOG_ROWS                    (96)
#define PORT_DIALOG_BUFFER_LEN                  (8192)
#define PORT_TERMINAL_AREA_RADIUS               (8.0)
#define PORT_INTERACT_RADIUS                    (8.0)
#define PORT_TERMINAL_PICKUP_MODEL              (1274)
#define PORT_COMMAND_COOLDOWN_MS                (400)
#define PORT_LABEL_DRAW_DISTANCE                (60.0)
#define PORT_LABEL_STREAM_DISTANCE              (180.0)

#define PORT_SPREAD_MIN_PERCENT                 (0.12)
#define PORT_PRICE_CLAMP_MIN                    (0.35)
#define PORT_PRICE_CLAMP_MAX                    (3.00)
#define PORT_EXPORT_OWNER_PERCENT               (90)
#define PORT_EXPORT_TRUCKER_PERCENT             (5)
#define PORT_TRUCKER_PERK_BONUS_PERCENT         (20)
#define PORT_AUTHORITY_ORG_ID                   (14)
#define PORT_GOVERNMENT_ORG_ID                  (1)

#define TOTAL_BUILTIN_PORT_QUOTES               (54)

#define DIALOG_PORT_MENU                        (1330)
#define DIALOG_PORT_QUOTES                      (1331)
#define DIALOG_PORT_IMPORT_ITEM                 (1332)
#define DIALOG_PORT_IMPORT_AMOUNT               (1333)

// =============================================================================
//  2. СТРУКТУРЫ КОТИРОВОК И СОСТОЯНИЕ ДИАЛОГОВ
// =============================================================================

enum E_PORT_QUOTE_DATA
{
    bool:E_QUOTE_VALID,
    E_QUOTE_PORT_ID,
    E_QUOTE_ITEM_DEF_ID,
    E_QUOTE_REF_PRICE_USD,
    E_QUOTE_CURRENT_STOCK,
    E_QUOTE_TARGET_STOCK,
    Float:E_QUOTE_SPREAD,
    E_QUOTE_BUY_PRICE_USD,
    E_QUOTE_SELL_PRICE_USD
};

// =============================================================================
//  3. ИНКАПСУЛИРОВАННЫЕ ПУЛЫ И СТАТИЧЕСКИЕ ТЕРМИНАЛЫ (static stock)
// =============================================================================

static stock sPortQuotes[MAX_PORT_QUOTES][E_PORT_QUOTE_DATA];
static stock Iterator:PortQuoteIter<MAX_PORT_QUOTES>;

static stock sPortDialogItemMap[MAX_PLAYERS][MAX_PORT_DIALOG_ROWS];
static stock sPortDialogRowCount[MAX_PLAYERS];
static stock sPortPendingPort[MAX_PLAYERS];
static stock sPortPendingItem[MAX_PLAYERS];
static stock sLastPortCommandTick[MAX_PLAYERS];
static stock STREAMER_TAG_3D_TEXT_LABEL:sPortLabel[MAX_PORT_TERMINALS];
static stock STREAMER_TAG_PICKUP:sPortPickup[MAX_PORT_TERMINALS];
static stock STREAMER_TAG_AREA:sPortArea[MAX_PORT_TERMINALS];
static stock sPortInteriorIds[MAX_PORT_TERMINALS] = { 0, 0, 0 };
static stock sPortVirtualWorlds[MAX_PORT_TERMINALS] = { 0, 0, 0 };
static stock sPortAreaNoticeTick[MAX_PLAYERS];
static stock sPortDialogBuffer[PORT_DIALOG_BUFFER_LEN];

static stock Float:sPortPositions[MAX_PORT_TERMINALS][3] =
{
    { 2746.1, -2437.2, 13.60 }, // Порт Лос-Сантоса (Ocean Docks)
    { -1704.5, 136.0,  3.55  }, // Порт Сан-Фієрро (набережний вантажний термінал доків)
    { 2115.2,  920.1,  10.80 }  // Залізничний вантажний хаб Лас-Вентураса
};

static stock const sBuiltinPortQuotes[TOTAL_BUILTIN_PORT_QUOTES][E_PORT_QUOTE_DATA] =
{
    { true, 1, 76, 22, 12000, 10000, 0.12 },
    { true, 1, 77, 20, 10000, 10000, 0.12 },
    { true, 1, 78, 16, 10000, 10000, 0.12 },
    { true, 1, 79, 8, 15000, 15000, 0.12 },
    { true, 1, 80, 14, 12000, 10000, 0.12 },
    { true, 1, 81, 45, 6000, 8000, 0.12 },
    { true, 1, 82, 55, 8000, 10000, 0.12 },
    { true, 1, 83, 32, 6000, 6000, 0.12 },
    { true, 1, 84, 26, 6000, 6000, 0.12 },
    { true, 1, 85, 12, 10000, 10000, 0.12 },
    { true, 1, 86, 42, 9000, 10000, 0.12 },
    { true, 1, 87, 68, 4000, 5000, 0.12 },
    { true, 1, 88, 25, 8000, 8000, 0.12 },
    { true, 1, 89, 28, 7500, 8000, 0.12 },
    { true, 1, 90, 34, 15000, 15000, 0.12 },
    { true, 1, 48, 650, 1000, 1000, 0.12 },
    { true, 1, 56, 120, 2000, 2000, 0.12 },
    { true, 1, 62, 45, 5000, 5000, 0.12 },
    { true, 2, 76, 24, 9000, 10000, 0.12 },
    { true, 2, 77, 19, 11000, 10000, 0.12 },
    { true, 2, 78, 15, 12000, 10000, 0.12 },
    { true, 2, 79, 8, 15000, 15000, 0.12 },
    { true, 2, 80, 16, 9000, 10000, 0.12 },
    { true, 2, 81, 40, 9000, 8000, 0.12 },
    { true, 2, 82, 54, 10000, 10000, 0.12 },
    { true, 2, 83, 30, 7000, 6000, 0.12 },
    { true, 2, 84, 24, 7500, 6000, 0.12 },
    { true, 2, 85, 12, 10000, 10000, 0.12 },
    { true, 2, 86, 38, 11000, 10000, 0.12 },
    { true, 2, 87, 65, 5000, 5000, 0.12 },
    { true, 2, 88, 24, 9000, 8000, 0.12 },
    { true, 2, 89, 26, 9000, 8000, 0.12 },
    { true, 2, 90, 36, 13000, 15000, 0.12 },
    { true, 2, 50, 280, 1500, 1500, 0.12 },
    { true, 2, 53, 220, 1500, 1500, 0.12 },
    { true, 2, 55, 340, 800, 1000, 0.12 },
    { true, 3, 76, 20, 14000, 10000, 0.12 },
    { true, 3, 77, 18, 14000, 10000, 0.12 },
    { true, 3, 78, 19, 7000, 10000, 0.12 },
    { true, 3, 79, 10, 10000, 15000, 0.12 },
    { true, 3, 80, 17, 8000, 10000, 0.12 },
    { true, 3, 81, 44, 7000, 8000, 0.12 },
    { true, 3, 82, 58, 7500, 10000, 0.12 },
    { true, 3, 83, 34, 5500, 6000, 0.12 },
    { true, 3, 84, 28, 5500, 6000, 0.12 },
    { true, 3, 85, 13, 9000, 10000, 0.12 },
    { true, 3, 86, 40, 10000, 10000, 0.12 },
    { true, 3, 87, 70, 4500, 5000, 0.12 },
    { true, 3, 88, 28, 6500, 8000, 0.12 },
    { true, 3, 89, 30, 7000, 8000, 0.12 },
    { true, 3, 90, 32, 16000, 15000, 0.12 },
    { true, 3, 46, 260, 1200, 1200, 0.12 },
    { true, 3, 54, 150, 1500, 1500, 0.12 },
    { true, 3, 64, 40, 3000, 3000, 0.12 }
};

// Модуль логистики подключается позже: объявляем публичный API заранее.
forward Logistics_UnloadAtPort(playerid, port_id);

// =============================================================================
//  4. ВНУТРЕННИЕ ФУНКЦИИ ПОРТОВ И КОТИРОВОК (static stock)
// =============================================================================

stock Ports_GetPortNameRu(port_id, output[], len = sizeof(output))
{
    switch (port_id)
    {
        case 1: format(output, len, "Порт Лос-Сантоса");
        case 2: format(output, len, "Порт Сан-Фієрро");
        case 3: format(output, len, "Вантажний хаб Лас-Вентураса");
        default: format(output, len, "Торговий порт");
    }
    return 1;
}

stock bool:Ports_GetPortPos(port_id, &Float:x, &Float:y, &Float:z)
{
    x = 0.0;
    y = 0.0;
    z = 0.0;
    if (port_id < 1 || port_id > MAX_PORT_TERMINALS)
    {
        return false;
    }
    x = sPortPositions[port_id - 1][0];
    y = sPortPositions[port_id - 1][1];
    z = sPortPositions[port_id - 1][2];
    return true;
}

stock Ports_FindNearestPort(playerid, Float:radius)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !IsPlayerConnected(playerid))
    {
        return 0;
    }

    new const pInt = GetPlayerInterior(playerid);
    new const pVw = GetPlayerVirtualWorld(playerid);

    for (new idx = 0; idx < MAX_PORT_TERMINALS; idx++)
    {
        if (pInt == sPortInteriorIds[idx] &&
            pVw == sPortVirtualWorlds[idx] &&
            sPortArea[idx] != STREAMER_TAG_AREA:0 &&
            IsPlayerInDynamicArea(playerid, sPortArea[idx]))
        {
            return idx + 1;
        }
    }

    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);

    new bestPort = 0;
    new Float:bestDistance = radius + 0.001;

    for (new portId = 1; portId <= MAX_PORT_TERMINALS; portId++)
    {
        new const pIdx = portId - 1;
        if (pInt != sPortInteriorIds[pIdx] || pVw != sPortVirtualWorlds[pIdx])
        {
            continue;
        }
        new const Float:distance = Utils_GetDistance3D(
            px, py, pz,
            sPortPositions[pIdx][0],
            sPortPositions[pIdx][1],
            sPortPositions[pIdx][2]);

        if (distance <= bestDistance)
        {
            bestDistance = distance;
            bestPort = portId;
        }
    }
    return bestPort;
}

static stock Internal_ResetPortQuote(quote_slot)
{
    sPortQuotes[quote_slot][E_QUOTE_VALID] = false;
    sPortQuotes[quote_slot][E_QUOTE_PORT_ID] = 0;
    sPortQuotes[quote_slot][E_QUOTE_ITEM_DEF_ID] = 0;
    sPortQuotes[quote_slot][E_QUOTE_REF_PRICE_USD] = 0;
    sPortQuotes[quote_slot][E_QUOTE_CURRENT_STOCK] = 0;
    sPortQuotes[quote_slot][E_QUOTE_TARGET_STOCK] = 0;
    sPortQuotes[quote_slot][E_QUOTE_SPREAD] = PORT_SPREAD_MIN_PERCENT;
    sPortQuotes[quote_slot][E_QUOTE_BUY_PRICE_USD] = 0;
    sPortQuotes[quote_slot][E_QUOTE_SELL_PRICE_USD] = 0;
}

static stock Internal_RecalculateQuote(quote_slot)
{
    if (quote_slot < 0 || quote_slot >= MAX_PORT_QUOTES || !sPortQuotes[quote_slot][E_QUOTE_VALID])
    {
        return 0;
    }

    new const Float:target = float(sPortQuotes[quote_slot][E_QUOTE_TARGET_STOCK]);
    new const Float:current = float(sPortQuotes[quote_slot][E_QUOTE_CURRENT_STOCK] + 1);
    new Float:ratio = target / current;

    if (ratio < PORT_PRICE_CLAMP_MIN)
    {
        ratio = PORT_PRICE_CLAMP_MIN;
    }
    if (ratio > PORT_PRICE_CLAMP_MAX)
    {
        ratio = PORT_PRICE_CLAMP_MAX;
    }

    new Float:spread = sPortQuotes[quote_slot][E_QUOTE_SPREAD];
    if (spread < PORT_SPREAD_MIN_PERCENT)
    {
        spread = PORT_SPREAD_MIN_PERCENT;
    }
    if (spread > 0.50)
    {
        spread = 0.50;
    }

    new const Float:midPrice = float(sPortQuotes[quote_slot][E_QUOTE_REF_PRICE_USD]) * ratio;
    new const buyPrice = floatround(midPrice * (1.0 + spread), floatround_ceil);
    new const sellPrice = floatround(midPrice * (1.0 - spread), floatround_floor);

    sPortQuotes[quote_slot][E_QUOTE_BUY_PRICE_USD] = (buyPrice > 0) ? buyPrice : 1;
    sPortQuotes[quote_slot][E_QUOTE_SELL_PRICE_USD] = (sellPrice > 0) ? sellPrice : 1;
    return 1;
}

static stock Internal_AddPortQuote(
    port_id,
    item_def_id,
    refPrice,
    currentStock,
    targetStock,
    Float:spread)
{
    new const quoteSlot = Iter_Free(PortQuoteIter);
    if (quoteSlot == INVALID_ITERATOR_SLOT)
    {
        return -1;
    }

    Iter_Add(PortQuoteIter, quoteSlot);
    Internal_ResetPortQuote(quoteSlot);

    sPortQuotes[quoteSlot][E_QUOTE_VALID] = true;
    sPortQuotes[quoteSlot][E_QUOTE_PORT_ID] = port_id;
    sPortQuotes[quoteSlot][E_QUOTE_ITEM_DEF_ID] = item_def_id;
    sPortQuotes[quoteSlot][E_QUOTE_REF_PRICE_USD] = refPrice;
    sPortQuotes[quoteSlot][E_QUOTE_CURRENT_STOCK] = currentStock;
    sPortQuotes[quoteSlot][E_QUOTE_TARGET_STOCK] = targetStock;
    sPortQuotes[quoteSlot][E_QUOTE_SPREAD] = spread;

    Internal_RecalculateQuote(quoteSlot);
    return quoteSlot;
}

static stock Internal_SeedBuiltinPortQuotes()
{
    for (new i = 0; i < MAX_PORT_QUOTES; i++)
    {
        Internal_ResetPortQuote(i);
    }
    Iter_Init(PortQuoteIter);

    for (new i = 0; i < TOTAL_BUILTIN_PORT_QUOTES; i++)
    {
        new const quoteSlot = Internal_AddPortQuote(
            sBuiltinPortQuotes[i][E_QUOTE_PORT_ID],
            sBuiltinPortQuotes[i][E_QUOTE_ITEM_DEF_ID],
            sBuiltinPortQuotes[i][E_QUOTE_REF_PRICE_USD],
            sBuiltinPortQuotes[i][E_QUOTE_CURRENT_STOCK],
            sBuiltinPortQuotes[i][E_QUOTE_TARGET_STOCK],
            sBuiltinPortQuotes[i][E_QUOTE_SPREAD]);

        if (quoteSlot < 0)
        {
            break;
        }
    }
}

static stock Internal_LoadPortQuotesSync()
{
    for (new i = 0; i < MAX_PORT_QUOTES; i++)
    {
        Internal_ResetPortQuote(i);
    }
    Iter_Init(PortQuoteIter);

    if (!Engine_CallSyncInit("GET", "/ports/quotes", "{}"))
    {
        printf("%s [Systems/Ports] [ERROR] Failed to fetch /api/v1/ports/quotes from sarpEngine!",
            SERVER_LOG_PREFIX);
        return 0;
    }

    new const rowCount = Bridge_RespArraySize("quotes");
    new loadedQuotes = 0;

    for (new row = 0; row < rowCount; row++)
    {
        new const portId = Bridge_RespArrayGetInt("quotes", row, "port_id");
        new const itemDefId = Bridge_RespArrayGetInt("quotes", row, "item_def_id");
        new const refPrice = Bridge_RespArrayGetInt("quotes", row, "ref_price_usd");
        new const currentStock = Bridge_RespArrayGetInt("quotes", row, "current_stock");
        new const targetStock = Bridge_RespArrayGetInt("quotes", row, "target_stock");
        new const Float:spread = Bridge_RespArrayGetFloat("quotes", row, "spread_percent", 0.12);

        if (portId >= 1 && portId <= MAX_PORT_TERMINALS)
        {
            new const Float:anchorX = Bridge_RespArrayGetFloat("quotes", row, "anchor_x", 0.0);
            new const Float:anchorY = Bridge_RespArrayGetFloat("quotes", row, "anchor_y", 0.0);
            new const Float:anchorZ = Bridge_RespArrayGetFloat("quotes", row, "anchor_z", 0.0);
            if (anchorX != 0.0 || anchorY != 0.0)
            {
                new intCode[48];
                Bridge_RespArrayGetString("quotes", row, "interior_code", intCode, sizeof(intCode));
                sPortPositions[portId - 1][0] = anchorX;
                sPortPositions[portId - 1][1] = anchorY;
                sPortPositions[portId - 1][2] = anchorZ;
                sPortInteriorIds[portId - 1] = (intCode[0] != EOS) ? Bridge_ResolveInteriorId(intCode) : 0;
                sPortVirtualWorlds[portId - 1] = Bridge_RespArrayGetInt("quotes", row, "dimension_id", 0);
            }
        }

        if (Internal_AddPortQuote(portId, itemDefId, refPrice, currentStock, targetStock, spread) >= 0)
        {
            loadedQuotes++;
        }
    }



    printf("%s [Systems/Ports] Port market quotes loaded from sarpEngine (entries: %d).",
        SERVER_LOG_PREFIX, loadedQuotes);
    return loadedQuotes;
}

static stock Internal_FindQuoteSlot(port_id, item_def_id)
{
    foreach (new quoteSlot : PortQuoteIter)
    {
        if (sPortQuotes[quoteSlot][E_QUOTE_VALID] &&
            sPortQuotes[quoteSlot][E_QUOTE_PORT_ID] == port_id &&
            sPortQuotes[quoteSlot][E_QUOTE_ITEM_DEF_ID] == item_def_id)
        {
            return quoteSlot;
        }
    }
    return -1;
}

static stock Internal_SaveQuoteStock(quote_slot)
{
    if (quote_slot < 0 || quote_slot >= MAX_PORT_QUOTES || !sPortQuotes[quote_slot][E_QUOTE_VALID])
    {
        return 0;
    }
    if (!DB_IsConnected())
    {
        return 0;
    }

    new payload[160];
    format(payload, sizeof(payload),
        "{\"port_id\":%d,\"item_def_id\":%d,\"current_stock\":%d}",
        sPortQuotes[quote_slot][E_QUOTE_PORT_ID],
        sPortQuotes[quote_slot][E_QUOTE_ITEM_DEF_ID],
        sPortQuotes[quote_slot][E_QUOTE_CURRENT_STOCK]);
    Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/ports/quotes/save", payload);
    return 1;
}

static stock Internal_DropCashToWorld(playerid, amountUsd)
{
    if (amountUsd <= 0)
    {
        return 0;
    }

    new Float:x, Float:y, Float:z;
    GetPlayerPos(playerid, x, y, z);

    new const dropSlot = Storage_CreateWorldDrop(
        x, y, z,
        GetPlayerInterior(playerid),
        GetPlayerVirtualWorld(playerid),
        ITEM_ID_CASH_BUNDLE);
    if (dropSlot == INVALID_STORAGE_SLOT)
    {
        return 0;
    }

    new remaining = amountUsd;
    while (remaining > 0)
    {
        new const chunk = (remaining > 10000) ? 10000 : remaining;
        new outItemSlot = INVALID_STORAGE_ITEM_SLOT;
        new const E_STORAGE_RESULT:result = Storage_AddItem(
            dropSlot,
            ITEM_ID_CASH_BUNDLE,
            chunk,
            0,
            100.0,
            CASH_FLAG_CLEAN,
            CURRENCY_USD,
            "",
            outItemSlot);
        if (result != STORAGE_RES_OK)
        {
            return 0;
        }
        remaining -= chunk;
    }

    SendClientMessage(playerid, COLOR_UI_WARNING,
        "Готівка не вмістилася в інвентар і була видана окремою пачкою на землю.");
    return 1;
}

static stock Internal_AddOrganizationBalance(org_id, amountUsd)
{
    if (amountUsd <= 0 || !DB_IsConnected())
    {
        return 0;
    }

    new payload[128];
    format(payload, sizeof(payload),
        "{\"id\":%d,\"bank_balance_delta\":%d}",
        org_id,
        amountUsd);
    Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/organizations/save", payload);
    return 1;
}

static stock Internal_ExecutePortImport(playerid, port_id, item_def_id, requestedAmount)
{
    new const quoteSlot = Internal_FindQuoteSlot(port_id, item_def_id);
    if (quoteSlot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Порт]: Цей товар не торгується в цьому порту.");
        return 0;
    }

    new amount = requestedAmount;
    new const stockAmount = sPortQuotes[quoteSlot][E_QUOTE_CURRENT_STOCK];
    if (amount > stockAmount)
    {
        amount = stockAmount;
    }
    if (amount <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Порт]: На складі порту немає цього товару.");
        return 0;
    }

    new const buyPrice = sPortQuotes[quoteSlot][E_QUOTE_BUY_PRICE_USD];
    if (buyPrice <= 0 || amount > (2000000000 / buyPrice))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Порт]: Сума угоди занадто велика.");
        return 0;
    }
    new const totalCost = buyPrice * amount;
    if (Character_GetPhysicalCashUsd(playerid) < totalCost)
    {
        new msg[160];
        format(msg, sizeof(msg), "[Порт]: Недостатньо готівки. Потрібно $%d.", totalCost);
        SendClientMessage(playerid, COLOR_UI_ERROR, msg);
        return 0;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Порт]: Інвентар недоступний.");
        return 0;
    }

    new const addedWeightG = Item_CalculateInstanceWeight(item_def_id, amount);
    new const addedVolumeMl = Item_CalculateInstanceVolume(item_def_id, amount);
    new const cashWeightG = Item_CalculateInstanceWeight(ITEM_ID_CASH_BUNDLE, totalCost);
    new const cashVolumeMl = Item_CalculateInstanceVolume(ITEM_ID_CASH_BUNDLE, totalCost);
    new baseWeightG = Storage_GetCurrentWeight(layer1Slot);
    new baseVolumeMl = Storage_GetCurrentVolume(layer1Slot);
    if (baseWeightG < cashWeightG)
    {
        baseWeightG = cashWeightG;
    }
    if (baseVolumeMl < cashVolumeMl)
    {
        baseVolumeMl = cashVolumeMl;
    }
    new const finalWeightG = baseWeightG - cashWeightG + addedWeightG;
    new const finalVolumeMl = baseVolumeMl - cashVolumeMl + addedVolumeMl;

    if (finalWeightG > Storage_GetMaxWeight(layer1Slot) ||
        finalVolumeMl > Storage_GetMaxVolume(layer1Slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Порт]: Партія не вміщається в інвентар. Зменште кількість.");
        return 0;
    }

    if (!Character_RemovePhysicalCashUsd(playerid, totalCost))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Порт]: Не вдалося списати готівку.");
        return 0;
    }

    new outItemSlot = INVALID_STORAGE_ITEM_SLOT;
    new const E_STORAGE_RESULT:addResult = Storage_AddItem(
        layer1Slot,
        item_def_id,
        amount,
        0,
        100.0,
        0,
        0,
        "",
        outItemSlot);

    if (addResult != STORAGE_RES_OK)
    {
        Character_AddPhysicalCashUsd(playerid, totalCost, CASH_FLAG_CLEAN);
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Порт]: Не вдалося видати товар. Гроші повернено.");
        return 0;
    }

    sPortQuotes[quoteSlot][E_QUOTE_CURRENT_STOCK] -= amount;
    Internal_RecalculateQuote(quoteSlot);
    Internal_SaveQuoteStock(quoteSlot);
    Internal_AddOrganizationBalance(PORT_AUTHORITY_ORG_ID, totalCost);

    new itemName[64];
    Item_GetName(item_def_id, itemName);

    new msg[192];
    format(msg, sizeof(msg),
        "[Порт]: Імпорт виконано: %s (кількість: %d) за $%d. Залишок у порту: %d.",
        itemName, amount, totalCost, sPortQuotes[quoteSlot][E_QUOTE_CURRENT_STOCK]);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    new portName[48], auditDetails[192];
    Ports_GetPortNameRu(port_id, portName, sizeof(portName));
    format(auditDetails, sizeof(auditDetails),
        "Import '%s' (Qty: %d) via %s for $%d. The proceeds are credited to the port authority.",
        itemName, amount, portName, totalCost);
    Audit_Log(
        Character_GetId(playerid),
        "PORT_IMPORT",
        "PORT_STOCK",
        "PLAYER_LAYER1",
        item_def_id,
        amount,
        auditDetails);
    return 1;
}

// =============================================================================
//  5. ПУБЛИЧНЫЙ API КОТИРОВОК И ЭКСПОРТА (Ports_*)
// =============================================================================

stock Ports_GetBuyPrice(port_id, item_def_id)
{
    new const quoteSlot = Internal_FindQuoteSlot(port_id, item_def_id);
    if (quoteSlot < 0)
    {
        return 0;
    }
    return sPortQuotes[quoteSlot][E_QUOTE_BUY_PRICE_USD];
}

stock Ports_GetSellPrice(port_id, item_def_id)
{
    new const quoteSlot = Internal_FindQuoteSlot(port_id, item_def_id);
    if (quoteSlot < 0)
    {
        return 0;
    }
    return sPortQuotes[quoteSlot][E_QUOTE_SELL_PRICE_USD];
}

stock Ports_GetStock(port_id, item_def_id)
{
    new const quoteSlot = Internal_FindQuoteSlot(port_id, item_def_id);
    if (quoteSlot < 0)
    {
        return 0;
    }
    return sPortQuotes[quoteSlot][E_QUOTE_CURRENT_STOCK];
}

stock Ports_GetBestSellPrice(item_def_id)
{
    new bestPrice = 0;
    foreach (new quoteSlot : PortQuoteIter)
    {
        if (!sPortQuotes[quoteSlot][E_QUOTE_VALID] ||
            sPortQuotes[quoteSlot][E_QUOTE_ITEM_DEF_ID] != item_def_id)
        {
            continue;
        }
        if (sPortQuotes[quoteSlot][E_QUOTE_SELL_PRICE_USD] > bestPrice)
        {
            bestPrice = sPortQuotes[quoteSlot][E_QUOTE_SELL_PRICE_USD];
        }
    }
    return bestPrice;
}

stock Ports_FindBestExportPort(item_def_id)
{
    new bestPort = 0;
    new bestPrice = 0;

    foreach (new quoteSlot : PortQuoteIter)
    {
        if (!sPortQuotes[quoteSlot][E_QUOTE_VALID] ||
            sPortQuotes[quoteSlot][E_QUOTE_ITEM_DEF_ID] != item_def_id)
        {
            continue;
        }

        new const sellPrice = sPortQuotes[quoteSlot][E_QUOTE_SELL_PRICE_USD];
        if (sellPrice > bestPrice)
        {
            bestPrice = sellPrice;
            bestPort = sPortQuotes[quoteSlot][E_QUOTE_PORT_ID];
        }
    }
    return bestPort;
}

stock Ports_SellCargoToPort(playerid, port_id, item_def_id, amount, source_ent_id, trucker_char_id)
{
    if (amount <= 0 || !Item_IsValid(item_def_id))
    {
        return 0;
    }

    new const quoteSlot = Internal_FindQuoteSlot(port_id, item_def_id);
    if (quoteSlot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Порт]: Цей товар не приймається в цьому порту.");
        return 0;
    }

    new const sellPrice = sPortQuotes[quoteSlot][E_QUOTE_SELL_PRICE_USD];
    if (sellPrice <= 0 || amount > (2000000000 / sellPrice))
    {
        return 0;
    }
    new const totalRevenue = sellPrice * amount;
    if (totalRevenue <= 0)
    {
        return 0;
    }

    new ownerShare = (totalRevenue * PORT_EXPORT_OWNER_PERCENT) / 100;
    new truckerShare = (totalRevenue * PORT_EXPORT_TRUCKER_PERCENT) / 100;
    new taxShare = totalRevenue - ownerShare - truckerShare;

    // Бонус роли «Король Трассы»: +20% к доле дальнобойщика из резерва заказчика
    new const sourceEnterpriseSlot = Enterprise_FindByDbId(source_ent_id);
    new bonusShare = 0;
    if (trucker_char_id > 0 && Enterprise_IsValid(sourceEnterpriseSlot))
    {
        if (Character_IsLoaded(playerid) &&
            Character_GetId(playerid) == trucker_char_id &&
            Roles_HasPerk(Character_GetRoleId(playerid), PERK_TRUCKER_BONUS_20))
        {
            bonusShare = (truckerShare * PORT_TRUCKER_PERK_BONUS_PERCENT) / 100;
            if (bonusShare > 0 && !Enterprise_TakeReserve(sourceEnterpriseSlot, bonusShare))
            {
                bonusShare = 0;
            }
        }
    }
    truckerShare += bonusShare;

    // Обновление физического запаса порта и котировки
    sPortQuotes[quoteSlot][E_QUOTE_CURRENT_STOCK] += amount;
    Internal_RecalculateQuote(quoteSlot);
    Internal_SaveQuoteStock(quoteSlot);

    // Доля владельца предприятия / государственного бюджета
    if (ownerShare > 0)
    {
        if (Enterprise_IsValid(sourceEnterpriseSlot) &&
            Enterprise_GetOwnership(sourceEnterpriseSlot) != ENTERPRISE_OWN_STATE)
        {
            Enterprise_AddReserve(sourceEnterpriseSlot, ownerShare);
        }
        else
        {
            Internal_AddOrganizationBalance(PORT_GOVERNMENT_ORG_ID, ownerShare);
        }
    }

    // Доля дальнобойщика
    if (truckerShare > 0 && trucker_char_id > 0 && playerid >= 0 && playerid < MAX_PLAYERS &&
        IsPlayerConnected(playerid) && Character_IsLoaded(playerid) &&
        Character_GetId(playerid) == trucker_char_id)
    {
        if (!Character_AddPhysicalCashUsd(playerid, truckerShare, CASH_FLAG_CLEAN))
        {
            Internal_DropCashToWorld(playerid, truckerShare);
        }
    }
    else if (truckerShare > 0)
    {
        Internal_AddOrganizationBalance(PORT_GOVERNMENT_ORG_ID, truckerShare);
    }

    // Экспортная пошлина в казну штата
    if (taxShare > 0)
    {
        Internal_AddOrganizationBalance(PORT_GOVERNMENT_ORG_ID, taxShare);
    }

    new itemName[64], portName[48];
    Item_GetName(item_def_id, itemName);
    Ports_GetPortNameRu(port_id, portName, sizeof(portName));

    new msg[224];
    format(msg, sizeof(msg),
        "[Порт]: Експорт %s (кількість: %d) через %s. Виручка: $%d (власник $%d, водій $%d, мито $%d).",
        itemName, amount, portName, totalRevenue, ownerShare, truckerShare, taxShare);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    new auditDetails[224];
    format(auditDetails, sizeof(auditDetails),
        "Export '%s' (Qty: %d) via %s. Revenue $%d: owner $%d, trucker $%d, toll $%d.",
        itemName, amount, portName, totalRevenue, ownerShare, truckerShare, taxShare);
    Audit_Log(
        trucker_char_id,
        "PORT_EXPORT",
        "ENTERPRISE_WAREHOUSE",
        "PORT_STOCK",
        item_def_id,
        amount,
        auditDetails);

    return totalRevenue;
}

// =============================================================================
//  6. ЕЖЕМИНУТНОЕ ОБНОВЛЕНИЕ КОТИРОВОК (вызывается из Tick_Minute)
// =============================================================================

stock Ports_TickMinute()
{
    if (Main_IsServerShuttingDown())
    {
        return 0;
    }

    new updatedQuotes = 0;
    foreach (new quoteSlot : PortQuoteIter)
    {
        if (sPortQuotes[quoteSlot][E_QUOTE_VALID])
        {
            Internal_RecalculateQuote(quoteSlot);
            updatedQuotes++;
        }
    }
    return updatedQuotes;
}

// =============================================================================
//  7. ДИАЛОГИ ПОРТА
// =============================================================================

static stock Internal_ShowPortQuotes(playerid, port_id)
{
    new portName[48];
    sPortDialogBuffer[0] = '\0';
    Ports_GetPortNameRu(port_id, portName, sizeof(portName));

    new quoteCount = 0;
    foreach (new quoteSlot : PortQuoteIter)
    {
        if (!sPortQuotes[quoteSlot][E_QUOTE_VALID] ||
            sPortQuotes[quoteSlot][E_QUOTE_PORT_ID] != port_id)
        {
            continue;
        }

        new itemName[64], rowLine[192];
        Item_GetName(sPortQuotes[quoteSlot][E_QUOTE_ITEM_DEF_ID], itemName);
        format(rowLine, sizeof(rowLine),
            "%s | закупівля: $%d | продаж: $%d | склад: %d / ціль: %d",
            itemName,
            sPortQuotes[quoteSlot][E_QUOTE_BUY_PRICE_USD],
            sPortQuotes[quoteSlot][E_QUOTE_SELL_PRICE_USD],
            sPortQuotes[quoteSlot][E_QUOTE_CURRENT_STOCK],
            sPortQuotes[quoteSlot][E_QUOTE_TARGET_STOCK]);

        strcat(sPortDialogBuffer, rowLine, sizeof(sPortDialogBuffer));
        strcat(sPortDialogBuffer, "\n", sizeof(sPortDialogBuffer));
        quoteCount++;
    }

    if (quoteCount <= 0)
    {
        format(sPortDialogBuffer, sizeof(sPortDialogBuffer), "У порту \"%s\" зараз немає активних котирувань.", portName);
    }

    new title[96];
    format(title, sizeof(title), "Котирування: %s", portName);
    ShowPlayerDialog(playerid, DIALOG_PORT_QUOTES, DIALOG_STYLE_MSGBOX, title, sPortDialogBuffer, "Зрозуміло", "");
    return 1;
}

static stock Internal_ShowPortImportItems(playerid, port_id)
{
    new portName[48];
    sPortDialogBuffer[0] = '\0';
    sPortDialogRowCount[playerid] = 0;
    Ports_GetPortNameRu(port_id, portName, sizeof(portName));

    foreach (new quoteSlot : PortQuoteIter)
    {
        if (!sPortQuotes[quoteSlot][E_QUOTE_VALID] ||
            sPortQuotes[quoteSlot][E_QUOTE_PORT_ID] != port_id ||
            sPortQuotes[quoteSlot][E_QUOTE_CURRENT_STOCK] <= 0)
        {
            continue;
        }
        if (sPortDialogRowCount[playerid] >= MAX_PORT_DIALOG_ROWS)
        {
            break;
        }

        new itemName[64], rowLine[160];
        Item_GetName(sPortQuotes[quoteSlot][E_QUOTE_ITEM_DEF_ID], itemName);
        format(rowLine, sizeof(rowLine),
            "%s | ціна імпорту: $%d | у наявності: %d",
            itemName,
            sPortQuotes[quoteSlot][E_QUOTE_BUY_PRICE_USD],
            sPortQuotes[quoteSlot][E_QUOTE_CURRENT_STOCK]);

        strcat(sPortDialogBuffer, rowLine, sizeof(sPortDialogBuffer));
        strcat(sPortDialogBuffer, "\n", sizeof(sPortDialogBuffer));
        sPortDialogItemMap[playerid][sPortDialogRowCount[playerid]++] =
            sPortQuotes[quoteSlot][E_QUOTE_ITEM_DEF_ID];
    }

    if (sPortDialogRowCount[playerid] <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Порт]: Склад порту порожній.");
        return 0;
    }

    sPortPendingPort[playerid] = port_id;
    new title[96];
    format(title, sizeof(title), "Імпорт через %s", portName);
    ShowPlayerDialog(
        playerid,
        DIALOG_PORT_IMPORT_ITEM,
        DIALOG_STYLE_LIST,
        title,
        sPortDialogBuffer,
        "Обрати",
        "Скасувати");
    return 1;
}

static stock Internal_ShowPortMenu(playerid, port_id)
{
    new portName[48], body[512];
    Ports_GetPortNameRu(port_id, portName, sizeof(portName));
    format(body, sizeof(body),
        "1. Котирування порту\n2. Імпорт товарів\n3. Здати вантаж із вантажівки (експорт)\n4. Інформація про порт");

    sPortPendingPort[playerid] = port_id;
    new title[96];
    format(title, sizeof(title), "%s", portName);
    ShowPlayerDialog(playerid, DIALOG_PORT_MENU, DIALOG_STYLE_LIST, title, body, "Обрати", "Закрити");
    return 1;
}

// =============================================================================
//  8. КОМАНДА /port И ОБРАБОТКА ДИАЛОГОВ
// =============================================================================

CMD:port(playerid, params[])
{
    #pragma unused params

    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Порт]: Вашого персонажа ще не завантажено.");
        return 1;
    }
    if (!Character_IsAlive(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Порт]: Мертвий персонаж не може оформлювати вантажі.");
        return 1;
    }

    new const nowTick = GetTickCount();
    if ((nowTick - sLastPortCommandTick[playerid]) < PORT_COMMAND_COOLDOWN_MS)
    {
        return 1;
    }
    sLastPortCommandTick[playerid] = nowTick;

    new const portId = Ports_FindNearestPort(playerid, PORT_INTERACT_RADIUS);
    if (portId <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Порт]: Підійдіть до портового термінала в Лос-Сантосі, Сан-Фієрро або Лас-Вентурасі.");
        return 1;
    }

    Internal_ShowPortMenu(playerid, portId);
    return 1;
}

hook OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    if (dialogid >= DIALOG_PORT_MENU && dialogid <= DIALOG_PORT_IMPORT_AMOUNT &&
        !Character_IsAlive(playerid))
    {
        return Y_HOOKS_BREAK_RETURN_1;
    }

    switch (dialogid)
    {
        case DIALOG_PORT_MENU:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const portId = sPortPendingPort[playerid];
            if (portId < 1 || portId > MAX_PORT_TERMINALS)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            switch (listitem)
            {
                case 0:
                {
                    Internal_ShowPortQuotes(playerid, portId);
                }
                case 1:
                {
                    Internal_ShowPortImportItems(playerid, portId);
                }
                case 2:
                {
                    Logistics_UnloadAtPort(playerid, portId);
                }
                case 3:
                {
                    new portName[48], body[512];
                    Ports_GetPortNameRu(portId, portName, sizeof(portName));
                    format(body, sizeof(body),
                        "Порт: %s\n\nТут приймаються експортні вантажі.\nІмпорт оплачується готівкою, виручка від експорту ділиться 90%% / 5%% / 5%%.\nДля експорту завантажте товар за контрактом і підженіть вантажівку до термінала.",
                        portName);
                    ShowPlayerDialog(playerid, DIALOG_PORT_QUOTES, DIALOG_STYLE_MSGBOX, "Інформація про порт", body, "Зрозуміло", "");
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PORT_IMPORT_ITEM:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sPortDialogRowCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const portId = sPortPendingPort[playerid];
            new const itemDefId = sPortDialogItemMap[playerid][listitem];
            if (portId < 1 || portId > MAX_PORT_TERMINALS || !Item_IsValid(itemDefId))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            sPortPendingItem[playerid] = itemDefId;

            new itemName[64], body[256];
            Item_GetName(itemDefId, itemName);
            format(body, sizeof(body),
                "Товар: %s\nЦіна імпорту: $%d за од.\nВведіть кількість:",
                itemName,
                Ports_GetBuyPrice(portId, itemDefId));

            ShowPlayerDialog(
                playerid,
                DIALOG_PORT_IMPORT_AMOUNT,
                DIALOG_STYLE_INPUT,
                "Імпорт товарів",
                body,
                "Купити",
                "Скасувати");
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PORT_IMPORT_AMOUNT:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new amount = 0;
            new idx = 0;
            while (inputtext[idx] == ' ' || inputtext[idx] == '\t')
            {
                idx++;
            }
            if (inputtext[idx] < '0' || inputtext[idx] > '9')
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Порт]: Введіть додатне ціле число.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            while (inputtext[idx] >= '0' && inputtext[idx] <= '9')
            {
                amount = (amount * 10) + (inputtext[idx] - '0');
                if (amount > 2000000000)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "[Порт]: Занадто велике число.");
                    return Y_HOOKS_BREAK_RETURN_1;
                }
                idx++;
            }
            while (inputtext[idx] == ' ' || inputtext[idx] == '\t')
            {
                idx++;
            }
            if (amount <= 0 || inputtext[idx] != '\0')
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Порт]: Введіть додатне ціле число.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            Internal_ExecutePortImport(playerid, sPortPendingPort[playerid], sPortPendingItem[playerid], amount);
            return Y_HOOKS_BREAK_RETURN_1;
        }
    }
    return Y_HOOKS_CONTINUE_RETURN_0;
}

// =============================================================================
//  9. СИСТЕМНЫЕ ХУКИ (y_hooks)
// =============================================================================

static stock Internal_CreatePortLabels()
{
    new portName[48], labelText[192];
    for (new portIndex = 0; portIndex < MAX_PORT_TERMINALS; portIndex++)
    {
        Ports_GetPortNameRu(portIndex + 1, portName, sizeof(portName));
        format(labelText, sizeof(labelText),
            "{FFC800}%s{FFFFFF}\nТермінал імпорту та експорту\nВведіть {88CCFF}/port{FFFFFF} або натисніть {88CCFF}Y (/act)",
            portName);

        sPortPickup[portIndex] = CreateDynamicPickup(
            PORT_TERMINAL_PICKUP_MODEL,
            1,
            sPortPositions[portIndex][0],
            sPortPositions[portIndex][1],
            sPortPositions[portIndex][2],
            sPortVirtualWorlds[portIndex],
            sPortInteriorIds[portIndex]);

        sPortArea[portIndex] = CreateDynamicSphere(
            sPortPositions[portIndex][0],
            sPortPositions[portIndex][1],
            sPortPositions[portIndex][2],
            PORT_TERMINAL_AREA_RADIUS,
            sPortVirtualWorlds[portIndex],
            sPortInteriorIds[portIndex]);

        sPortLabel[portIndex] = CreateDynamic3DTextLabel(
            labelText,
            COLOR_UI_INFO,
            sPortPositions[portIndex][0],
            sPortPositions[portIndex][1],
            sPortPositions[portIndex][2] + 1.45,
            PORT_LABEL_DRAW_DISTANCE,
            INVALID_PLAYER_ID,
            INVALID_VEHICLE_ID,
            0,
            sPortVirtualWorlds[portIndex],
            sPortInteriorIds[portIndex],
            -1,
            PORT_LABEL_STREAM_DISTANCE);
    }
}

hook OnPlayerEnterDynamicArea(playerid, STREAMER_TAG_AREA:areaid)
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    for (new portIndex = 0; portIndex < MAX_PORT_TERMINALS; portIndex++)
    {
        if (sPortArea[portIndex] != STREAMER_TAG_AREA:0 && areaid == sPortArea[portIndex])
        {
            new const nowTick = GetTickCount();
            if ((nowTick - sPortAreaNoticeTick[playerid]) >= 8000)
            {
                sPortAreaNoticeTick[playerid] = nowTick;
                new portName[48], msg[192];
                Ports_GetPortNameRu(portIndex + 1, portName, sizeof(portName));
                format(msg, sizeof(msg),
                    "[Порт]: Ви прибули на вантажний термінал \"%s\". Використовуйте /port для імпорту та експорту.",
                    portName);
                SendClientMessage(playerid, COLOR_UI_INFO, msg);
            }
            break;
        }
    }
    return 1;
}

hook OnGameModeInit()
{
    new const loadedQuotes = Internal_LoadPortQuotesSync();
    Internal_CreatePortLabels();

    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        sPortDialogRowCount[i] = 0;
        sPortPendingPort[i] = 0;
        sPortPendingItem[i] = 0;
        sLastPortCommandTick[i] = 0;
        sPortAreaNoticeTick[i] = 0;
    }

    printf("%s [Systems/Ports] The ports module is running (quotes: %d, SF dockside=-1704.5,136.0,3.55).",
        SERVER_LOG_PREFIX, loadedQuotes);
    return 1;
}

hook OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason

    sPortDialogRowCount[playerid] = 0;
    sPortPendingPort[playerid] = 0;
    sPortPendingItem[playerid] = 0;
    sLastPortCommandTick[playerid] = 0;
    sPortAreaNoticeTick[playerid] = 0;
    return 1;
}
