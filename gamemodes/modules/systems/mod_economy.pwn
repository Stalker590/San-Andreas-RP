/*
 * =============================================================================
 *  SAN ANDREAS RP — Управление предприятиями, магазинами и аукционами
 *  Файл:      gamemodes/modules/systems/mod_economy.pwn
 *  Пункт:     ROADMAP [6.2] — Управление предприятиями и аукционами (systems/mod_economy.pwn)
 *  Кодировка: Windows-1251 (CP1251) без BOM
 * =============================================================================
 */

#if defined _mod_economy_included
    #endinput
#endif
#define _mod_economy_included

#include <YSI_Coding\y_hooks>

// =============================================================================
//  1. КОНСТАНТЫ, ДИАЛОГИ И ОБЩИЕ ИДЕНТИФИКАТОРЫ ЛОГИСТИКИ
// =============================================================================

#define MAX_MARKET_ORDERS                       (1024)
#define MAX_ECONOMY_DIALOG_ROWS                 (96)
#define ECONOMY_DIALOG_BUFFER_LEN               (24576)
#define ECONOMY_MENU_MAX_ACTIONS                (16)
#define ECONOMY_PANEL_RADIUS                    (25.0)
#define ECONOMY_TRADE_RADIUS                    (15.0)
#define ECONOMY_COMMAND_COOLDOWN_MS             (350)

#define LOGISTICS_DEST_ENTERPRISE               (1)
#define LOGISTICS_DEST_PORT                     (2)

#define DIALOG_ECONOMY_MENU                     (1310)
#define DIALOG_ECONOMY_INFO                     (1311)
#define DIALOG_ECONOMY_ITEM_SELECT              (1312)
#define DIALOG_ECONOMY_INPUT_PRICE              (1313)
#define DIALOG_ECONOMY_INPUT_TARGET             (1314)
#define DIALOG_ECONOMY_INPUT_AMOUNT             (1315)
#define DIALOG_ECONOMY_ORDERS                   (1316)
#define DIALOG_ECONOMY_MARKET                   (1317)
#define DIALOG_ECONOMY_AUCTION                  (1318)
#define DIALOG_ECONOMY_CONTRACT_DEST            (1319)
#define DIALOG_ECONOMY_ORDER_ACTION             (1320)
#define DIALOG_ECONOMY_TRANSFER_INPUT           (1321)
#define DIALOG_ECONOMY_SELL_CONFIRM             (1322)
#define ECONOMY_CONTRACT_MAX_DESTS              (4)

#define DIALOG_ENT_BUILDER_INSPECTOR            (1350)
#define DIALOG_ENT_BUILDER_NAME                 (1351)
#define DIALOG_ENT_BUILDER_TYPE                 (1352)
#define DIALOG_ENT_BUILDER_OWNERSHIP            (1353)
#define DIALOG_ENT_BUILDER_OWNER_ID             (1354)
#define DIALOG_ENT_BUILDER_FINANCE              (1355)
#define DIALOG_ENT_BUILDER_WAGE                 (1356)
#define DIALOG_ENT_BUILDER_WAREHOUSE            (1357)
#define DIALOG_ENT_BUILDER_WORK_MODE            (1358)
#define DIALOG_ENT_BUILDER_PRESET               (1359)
#define DIALOG_ENT_BUILDER_YIELD                (1360)
#define DIALOG_ENT_BUILDER_DURATION             (1361)
#define DIALOG_ENT_BUILDER_WORKPOINTS           (1362)
#define DIALOG_ENT_BUILDER_SELECT_ENT           (1363)
#define DIALOG_ENT_BUILDER_COOLDOWN             (1364)

#define DIALOG_FOUNDBIZ_MAIN                    (1365)
#define DIALOG_FOUNDBIZ_REG_MODE                (1366)
#define DIALOG_FOUNDBIZ_OWNER_MODE              (1367)
#define DIALOG_FOUNDBIZ_TYPE                    (1368)
#define DIALOG_FOUNDBIZ_NAME                    (1369)
#define DIALOG_FOUNDBIZ_PICKUP                  (1370)
#define DIALOG_FOUNDBIZ_WORK_MODE               (1371)
#define DIALOG_FOUNDBIZ_RESERVE                 (1372)

#define DIALOG_EDITBIZ_MAIN                     (1373)
#define DIALOG_EDITBIZ_RENAME                   (1374)
#define DIALOG_EDITBIZ_PICKUP_MODEL             (1375)
#define DIALOG_EDITBIZ_WORK_MODE                (1376)
#define DIALOG_EDITBIZ_NODES_MENU               (1377)
#define DIALOG_EDITBIZ_NODE_SELECT              (1378)
#define DIALOG_EDITBIZ_NODE_MODEL               (1379)
#define DIALOG_EDITBIZ_NODE_OUTPUT              (1380)
#define DIALOG_EDITBIZ_NODE_COOLDOWN            (1381)
#define DIALOG_EDITBIZ_UPGRADE_CONFIRM          (1382)

#define MAX_ENT_INSPECTOR_ROWS                  (20)
#define ENT_WP_ROW_INTERACTIVE_MODE             (-10)
#define ENT_WP_ROW_ADD_HERE                     (-11)
#define ENT_WP_ROW_DEL_NEAREST                  (-12)
#define ENT_WP_ROW_CLEAR_ALL                    (-13)
#define ENT_WP_ROW_SET_COOLDOWN                 (-14)
#define ENT_SELECT_ROW_CREATE_NEW               (-20)

#define TOTAL_BUILTIN_MARKET_ORDERS             (18)

forward bool:Admin_CheckEntCreatePerm(playerid, const action[]);
forward bool:Admin_CheckEntEditPerm(playerid, const action[]);
forward Admin_AuditEnterpriseAction(playerid, ent_db_id, const action[], amount, const details[]);
forward bool:Organizations_IsValidId(org_db_id);
forward Organizations_CopyName(org_db_id, output[], len);
forward Organizations_AddGovernmentFunds(amount, const details[]);
forward bool:Organizations_CanManageEnterprise(playerid, org_db_id);

// =============================================================================
//  2. СТРУКТУРЫ ОРДЕРОВ И СОСТОЯНИЕ ДИАЛОГОВ
// =============================================================================

enum E_MARKET_ORDER_TYPE
{
    MARKET_ORDER_BUY_RAW = 0,
    MARKET_ORDER_SELL_PRODUCT
};

enum E_MARKET_ORDER_DATA
{
    bool:E_ORDER_VALID,
    E_ORDER_DB_ID,
    E_ORDER_ENTERPRISE_ID,
    E_MARKET_ORDER_TYPE:E_ORDER_TYPE,
    E_ORDER_ITEM_DEF_ID,
    E_ORDER_PRICE_PER_UNIT_USD,
    E_ORDER_TARGET_AMOUNT,
    E_ORDER_FULFILLED_AMOUNT
};

enum E_ECONOMY_ACTION
{
    ECON_ACTION_NONE = 0,
    ECON_ACTION_INFO,
    ECON_ACTION_OBTAIN_WORK_TOOL,
    ECON_ACTION_SET_BUY_ORDER,
    ECON_ACTION_SET_SELL_ORDER,
    ECON_ACTION_DEPOSIT,
    ECON_ACTION_WITHDRAW,
    ECON_ACTION_SET_WAGE,
    ECON_ACTION_MANAGE_ORDERS,
    ECON_ACTION_CREATE_CONTRACT,
    ECON_ACTION_WITHDRAW_GOODS,
    ECON_ACTION_DEPOSIT_GOODS,
    ECON_ACTION_TRANSFER_BIZ,
    ECON_ACTION_SELL_BIZ,
    ECON_ACTION_MARKET_TRADE,
    ECON_ACTION_AUCTION,
    ECON_ACTION_EDIT_BIZ
};

enum E_ENT_INSPECTOR_ROW
{
    ENT_ROW_NONE = 0,
    ENT_ROW_COMMIT,
    ENT_ROW_NAME,
    ENT_ROW_TYPE,
    ENT_ROW_OWNERSHIP,
    ENT_ROW_FINANCE,
    ENT_ROW_WAGE,
    ENT_ROW_WAREHOUSE,
    ENT_ROW_WORK_MODE,
    ENT_ROW_VISUAL_PRESET,
    ENT_ROW_YIELD,
    ENT_ROW_DURATION,
    ENT_ROW_NODE_COOLDOWN,
    ENT_ROW_REQUIRE_TOOL,
    ENT_ROW_WORKPOINTS,
    ENT_ROW_STOCK_GOODS,
    ENT_ROW_RELOCATE_POS,
    ENT_ROW_DELETE_ENT
};

enum E_ADMIN_ENT_EDITOR
{
    bool:E_AEE_ACTIVE,
    bool:E_AEE_EDIT_MODE,
    bool:E_AEE_PLACEMENT_MODE,
    E_AEE_ENT_SLOT,
    E_AEE_ENT_DB_ID,
    E_AEE_NAME[64],
    E_ENTERPRISE_TYPE:E_AEE_TYPE,
    E_ENTERPRISE_OWNERSHIP:E_AEE_OWNERSHIP,
    E_AEE_OWNER_CHAR_ID,
    E_AEE_OWNER_ORG_ID,
    E_AEE_RESERVE_USD,
    E_AEE_AUCTION_PRICE_USD,
    E_AEE_WAGE_PER_KG_USD,
    E_AEE_MAX_WEIGHT_G,
    E_AEE_MAX_VOLUME_ML,
    E_ENTERPRISE_WORK_MODE:E_AEE_WORK_MODE,
    E_AEE_VISUAL_PRESET,
    bool:E_AEE_REQUIRE_TOOL,
    E_AEE_WORK_DURATION_SEC,
    E_AEE_NODE_COOLDOWN_SEC,
    E_AEE_YIELD_ITEM_DEF_ID,
    E_AEE_YIELD_MIN_G,
    E_AEE_YIELD_MAX_G,
    bool:E_AEE_STOCK_INITIAL,
    Float:E_AEE_POS_X,
    Float:E_AEE_POS_Y,
    Float:E_AEE_POS_Z
};

// =============================================================================
//  3. ИНКАПСУЛИРОВАННЫЕ ПУЛЫ И СОСТОЯНИЕ ИГРОКОВ (static stock)
// =============================================================================

static stock sMarketOrders[MAX_MARKET_ORDERS][E_MARKET_ORDER_DATA];
static stock Iterator:MarketOrderIter<MAX_MARKET_ORDERS>;
static stock sNextMarketOrderDbId = 1;

static stock sEconomyPendingEnterprise[MAX_PLAYERS];
static stock E_ECONOMY_ACTION:sEconomyPendingAction[MAX_PLAYERS];
static stock sEconomyPendingItem[MAX_PLAYERS];
static stock sEconomyPendingPrice[MAX_PLAYERS];
static stock sEconomyPendingOrderSlot[MAX_PLAYERS];
static stock sEconomyPendingAmount[MAX_PLAYERS];
static stock sEconomyContractDestType[MAX_PLAYERS][ECONOMY_CONTRACT_MAX_DESTS];
static stock sEconomyContractDestId[MAX_PLAYERS][ECONOMY_CONTRACT_MAX_DESTS];
static stock sEconomyContractDestCount[MAX_PLAYERS];
static stock sEconomyItemRowMap[MAX_PLAYERS][MAX_ECONOMY_DIALOG_ROWS];
static stock sEconomyOrderRowMap[MAX_PLAYERS][MAX_ECONOMY_DIALOG_ROWS];
static stock sEconomyRowCount[MAX_PLAYERS];
static stock E_ECONOMY_ACTION:sEconomyMenuAction[MAX_PLAYERS][ECONOMY_MENU_MAX_ACTIONS];
static stock sEconomyMenuActionCount[MAX_PLAYERS];
static stock sLastEconomyCommandTick[MAX_PLAYERS];
static stock sEconomyDialogBuffer[ECONOMY_DIALOG_BUFFER_LEN];

static stock sAdminEntEditor[MAX_PLAYERS][E_ADMIN_ENT_EDITOR];
static stock E_ENT_INSPECTOR_ROW:sAdminEntInspectorRowMap[MAX_PLAYERS][MAX_ENT_INSPECTOR_ROWS];
static stock sAdminEntInspectorRowCount[MAX_PLAYERS];
static stock sAdminEntListMap[MAX_PLAYERS][MAX_ECONOMY_DIALOG_ROWS];
static stock sAdminEntListCount[MAX_PLAYERS];
static stock sAdminEntWpMap[MAX_PLAYERS][MAX_ECONOMY_DIALOG_ROWS];
static stock sAdminEntWpCount[MAX_PLAYERS];

enum E_FOUNDBIZ_BUILDER
{
    bool:E_FBB_ACTIVE,
    bool:E_FBB_IS_REGISTERED,
    bool:E_FBB_FOR_ORG,
    E_ENTERPRISE_TYPE:E_FBB_TYPE,
    E_FBB_NAME[64],
    E_FBB_PICKUP_MODEL,
    E_ENTERPRISE_WORK_MODE:E_FBB_WORK_MODE,
    E_FBB_RESERVE_USD
};

enum E_EDITBIZ_NODE_OP
{
    EDITBIZ_NODE_OP_NONE = 0,
    EDITBIZ_NODE_OP_MOVE,
    EDITBIZ_NODE_OP_MODEL_OUTPUT,
    EDITBIZ_NODE_OP_COOLDOWN,
    EDITBIZ_NODE_OP_DELETE
};

static stock sFoundBizBuilder[MAX_PLAYERS][E_FOUNDBIZ_BUILDER];
static stock E_ENTERPRISE_TYPE:sFoundBizTypeMap[MAX_PLAYERS][12];
static stock sFoundBizTypeCount[MAX_PLAYERS];

static stock sEditBizEntSlot[MAX_PLAYERS];
static stock E_EDITBIZ_NODE_OP:sEditBizNodeOp[MAX_PLAYERS];
static stock sEditBizSelectedWpSlot[MAX_PLAYERS];
static stock sEditBizPendingNodeModel[MAX_PLAYERS];
static stock sEditBizNodeMap[MAX_PLAYERS][16];
static stock sEditBizNodeCount[MAX_PLAYERS];
static stock sEditBizOutputMap[MAX_PLAYERS][16];
static stock sEditBizOutputCount[MAX_PLAYERS];

static stock const sBuiltinMarketOrders[TOTAL_BUILTIN_MARKET_ORDERS][E_MARKET_ORDER_DATA] =
{
    { true, 1, 5, MARKET_ORDER_BUY_RAW, 76, 20, 5000, 0 },
    { true, 2, 6, MARKET_ORDER_BUY_RAW, 77, 18, 5000, 0 },
    { true, 3, 6, MARKET_ORDER_BUY_RAW, 76, 20, 2000, 0 },
    { true, 4, 7, MARKET_ORDER_BUY_RAW, 82, 48, 3000, 0 },
    { true, 5, 7, MARKET_ORDER_BUY_RAW, 86, 36, 2000, 0 },
    { true, 6, 7, MARKET_ORDER_BUY_RAW, 88, 22, 2000, 0 },
    { true, 7, 11, MARKET_ORDER_BUY_RAW, 90, 28, 4000, 0 },
    { true, 8, 12, MARKET_ORDER_BUY_RAW, 90, 28, 4000, 0 },
    { true, 9, 13, MARKET_ORDER_BUY_RAW, 90, 28, 4000, 0 },
    { true, 10, 5, MARKET_ORDER_SELL_PRODUCT, 90, 32, 5000, 0 },
    { true, 11, 5, MARKET_ORDER_SELL_PRODUCT, 86, 40, 2000, 0 },
    { true, 12, 6, MARKET_ORDER_SELL_PRODUCT, 82, 52, 3000, 0 },
    { true, 13, 6, MARKET_ORDER_SELL_PRODUCT, 83, 30, 2000, 0 },
    { true, 14, 6, MARKET_ORDER_SELL_PRODUCT, 84, 24, 2000, 0 },
    { true, 15, 8, MARKET_ORDER_SELL_PRODUCT, 61, 15, 500, 0 },
    { true, 16, 8, MARKET_ORDER_SELL_PRODUCT, 63, 25, 500, 0 },
    { true, 17, 8, MARKET_ORDER_SELL_PRODUCT, 58, 30, 300, 0 },
    { true, 18, 8, MARKET_ORDER_SELL_PRODUCT, 41, 180, 100, 0 }
};

// Модуль логистики подключается позже: объявляем публичный API заранее.
forward bool:Logistics_CreateContract(source_ent_id, dest_type, dest_id, item_def_id, amount, create_by_char_id);
forward Ports_FindBestExportPort(item_def_id);
forward Ports_GetBestSellPrice(item_def_id);
forward Ports_GetPortNameRu(port_id, output[], len = sizeof(output));
forward Ports_GetSellPrice(port_id, item_def_id);
forward Economy_FindBuyRawOrderForItem(item_def_id, exclude_enterprise_id = 0);
forward Economy_GetOrderCount();
forward Economy_GetBuyRawPrice(enterprise_id, item_def_id);
forward Economy_GetOrderPrice(order_slot);
forward Economy_GetOrderItem(order_slot);
forward Economy_GetOrderEnterprise(order_slot);

// =============================================================================
//  4. ВНУТРЕННИЕ ФУНКЦИИ ЗАГРУЗКИ ОРДЕРОВ (static stock)
// =============================================================================

static stock Internal_ResetMarketOrder(order_slot)
{
    sMarketOrders[order_slot][E_ORDER_VALID] = false;
    sMarketOrders[order_slot][E_ORDER_DB_ID] = 0;
    sMarketOrders[order_slot][E_ORDER_ENTERPRISE_ID] = 0;
    sMarketOrders[order_slot][E_ORDER_TYPE] = MARKET_ORDER_BUY_RAW;
    sMarketOrders[order_slot][E_ORDER_ITEM_DEF_ID] = 0;
    sMarketOrders[order_slot][E_ORDER_PRICE_PER_UNIT_USD] = 0;
    sMarketOrders[order_slot][E_ORDER_TARGET_AMOUNT] = 0;
    sMarketOrders[order_slot][E_ORDER_FULFILLED_AMOUNT] = 0;
}

static stock Internal_AddMarketOrder(
    dbId,
    enterpriseId,
    E_MARKET_ORDER_TYPE:orderType,
    itemDefId,
    pricePerUnit,
    targetAmount,
    fulfilledAmount)
{
    if (!Enterprise_IsValid(enterpriseId))
    {
        return -1;
    }

    new const orderSlot = Iter_Free(MarketOrderIter);
    if (orderSlot == INVALID_ITERATOR_SLOT)
    {
        return -1;
    }

    Iter_Add(MarketOrderIter, orderSlot);
    Internal_ResetMarketOrder(orderSlot);

    sMarketOrders[orderSlot][E_ORDER_VALID] = true;
    sMarketOrders[orderSlot][E_ORDER_DB_ID] = dbId;
    sMarketOrders[orderSlot][E_ORDER_ENTERPRISE_ID] = enterpriseId;
    sMarketOrders[orderSlot][E_ORDER_TYPE] = orderType;
    sMarketOrders[orderSlot][E_ORDER_ITEM_DEF_ID] = itemDefId;
    sMarketOrders[orderSlot][E_ORDER_PRICE_PER_UNIT_USD] = pricePerUnit;
    sMarketOrders[orderSlot][E_ORDER_TARGET_AMOUNT] = targetAmount;
    sMarketOrders[orderSlot][E_ORDER_FULFILLED_AMOUNT] = fulfilledAmount;

    if (dbId >= sNextMarketOrderDbId)
    {
        sNextMarketOrderDbId = dbId + 1;
    }
    return orderSlot;
}

static stock Internal_SeedBuiltinMarketOrders()
{
    for (new i = 0; i < MAX_MARKET_ORDERS; i++)
    {
        Internal_ResetMarketOrder(i);
    }
    Iter_Init(MarketOrderIter);
    sNextMarketOrderDbId = 1;

    for (new i = 0; i < TOTAL_BUILTIN_MARKET_ORDERS; i++)
    {
        new const enterpriseSlot = Enterprise_FindByDbId(
            sBuiltinMarketOrders[i][E_ORDER_ENTERPRISE_ID]);
        if (!Enterprise_IsValid(enterpriseSlot))
        {
            continue;
        }

        new const orderSlot = Internal_AddMarketOrder(
            sBuiltinMarketOrders[i][E_ORDER_DB_ID],
            enterpriseSlot,
            sBuiltinMarketOrders[i][E_ORDER_TYPE],
            sBuiltinMarketOrders[i][E_ORDER_ITEM_DEF_ID],
            sBuiltinMarketOrders[i][E_ORDER_PRICE_PER_UNIT_USD],
            sBuiltinMarketOrders[i][E_ORDER_TARGET_AMOUNT],
            sBuiltinMarketOrders[i][E_ORDER_FULFILLED_AMOUNT]);

        if (orderSlot < 0)
        {
            break;
        }
    }
}

static stock Internal_LoadMarketOrdersSync()
{
    for (new i = 0; i < MAX_MARKET_ORDERS; i++)
    {
        Internal_ResetMarketOrder(i);
    }
    Iter_Init(MarketOrderIter);
    sNextMarketOrderDbId = 1;

    if (!Engine_CallSyncInit("GET", "/economy/orders", "{}"))
    {
        printf("%s [Systems/Economy] [ERROR] Failed to fetch /api/v1/economy/orders from sarpEngine!",
            SERVER_LOG_PREFIX);
        return 0;
    }

    new const rowCount = Bridge_RespArraySize("orders");
    new loadedOrders = 0;

    for (new row = 0; row < rowCount; row++)
    {
        new typeStr[20];
        new const dbId = Bridge_RespArrayGetInt("orders", row, "id");
        new const enterpriseId = Bridge_RespArrayGetInt("orders", row, "enterprise_id");
        Bridge_RespArrayGetString("orders", row, "order_type", typeStr, sizeof(typeStr));
        new const itemDefId = Bridge_RespArrayGetInt("orders", row, "item_def_id");
        new const price = Bridge_RespArrayGetInt("orders", row, "price_per_unit_usd");
        new const target = Bridge_RespArrayGetInt("orders", row, "target_amount");
        new const fulfilled = Bridge_RespArrayGetInt("orders", row, "fulfilled_amount");

        new const E_MARKET_ORDER_TYPE:orderType =
            (!strcmp(typeStr, "SELL_PRODUCT", true)) ? MARKET_ORDER_SELL_PRODUCT : MARKET_ORDER_BUY_RAW;

        new const enterpriseSlot = Enterprise_FindByDbId(enterpriseId);
        if (!Enterprise_IsValid(enterpriseSlot))
        {
            continue;
        }

        if (Internal_AddMarketOrder(dbId, enterpriseSlot, orderType, itemDefId, price, target, fulfilled) >= 0)
        {
            loadedOrders++;
        }
    }

    printf("%s [Systems/Economy] Exchange orders loaded from sarpEngine (records: %d).",
        SERVER_LOG_PREFIX, loadedOrders);
    return loadedOrders;
}

// =============================================================================
//  5. ВНУТРЕННИЕ ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ ЭКОНОМИКИ (static stock)
// =============================================================================

static stock bool:Internal_ParsePositiveInt(const input[], &outValue)
{
    outValue = 0;
    new idx = 0;
    while (input[idx] == ' ' || input[idx] == '\t')
    {
        idx++;
    }
    if (input[idx] == '\0')
    {
        return false;
    }

    new foundDigit = 0;
    while (input[idx] >= '0' && input[idx] <= '9')
    {
        outValue = (outValue * 10) + (input[idx] - '0');
        if (outValue > 2000000000)
        {
            return false;
        }
        foundDigit = 1;
        idx++;
    }

    while (input[idx] == ' ' || input[idx] == '\t')
    {
        idx++;
    }
    return (foundDigit == 1 && input[idx] == '\0');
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

static stock Internal_MoveStorageItemToPlayer(
    playerid,
    source_slot,
    def_id,
    max_amount,
    &movedAmount)
{
    movedAmount = 0;
    if (!Storage_IsValidSlot(source_slot) || max_amount <= 0)
    {
        return 0;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        return 0;
    }

    new remaining = max_amount;
    new itemSlot = Storage_GetFirstItemSlot(source_slot);

    while (itemSlot != INVALID_STORAGE_ITEM_SLOT && remaining > 0)
    {
        new const nextItemSlot = Storage_GetNextItemSlot(itemSlot);
        if (Storage_GetItemDefId(itemSlot) == def_id)
        {
            new const itemAmount = Storage_GetItemAmount(itemSlot);
            new const takeAmount = (itemAmount < remaining) ? itemAmount : remaining;

            if (takeAmount > 0 &&
                Storage_TransferItem(
                    playerid,
                    source_slot,
                    itemSlot,
                    layer1Slot,
                    takeAmount,
                    Character_GetId(playerid)) == STORAGE_RES_OK)
            {
                remaining -= takeAmount;
            }
        }
        itemSlot = nextItemSlot;
    }

    movedAmount = max_amount - remaining;
    return movedAmount;
}

static stock Internal_MovePlayerItemToStorage(
    playerid,
    source_slot,
    target_slot,
    def_id,
    max_amount,
    depth = 0)
{
    if (!Storage_IsValidSlot(source_slot) || !Storage_IsValidSlot(target_slot) ||
        max_amount <= 0 || depth > MAX_NESTING_DEPTH)
    {
        return 0;
    }

    new remaining = max_amount;
    new itemSlot = Storage_GetFirstItemSlot(source_slot);

    while (itemSlot != INVALID_STORAGE_ITEM_SLOT && remaining > 0)
    {
        new const nextItemSlot = Storage_GetNextItemSlot(itemSlot);
        if (Storage_GetItemDefId(itemSlot) == def_id)
        {
            new const itemAmount = Storage_GetItemAmount(itemSlot);
            new const takeAmount = (itemAmount < remaining) ? itemAmount : remaining;

            if (takeAmount > 0 &&
                Storage_TransferItem(
                    playerid,
                    source_slot,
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
                new const nestedMoved = Internal_MovePlayerItemToStorage(
                    playerid,
                    nestedSlot,
                    target_slot,
                    def_id,
                    remaining,
                    depth + 1);
                if (nestedMoved > 0)
                {
                    remaining -= nestedMoved;
                }
            }
        }
        itemSlot = nextItemSlot;
    }

    return (max_amount - remaining);
}

static stock Internal_IsTradeableItem(def_id)
{
    if (!Item_IsValid(def_id) || def_id == ITEM_ID_CASH_BUNDLE)
    {
        return false;
    }

    switch (Item_GetCategory(def_id))
    {
        case ITEM_CAT_NONE, ITEM_CAT_DOCUMENT_CURRENCY:
        {
            return false;
        }
        case ITEM_CAT_RAW, ITEM_CAT_INTERMEDIATE, ITEM_CAT_MELEE, ITEM_CAT_FIREARM,
             ITEM_CAT_HEAVY_THROWABLE, ITEM_CAT_GEAR_ELECTRONICS, ITEM_CAT_MEDICAL_FOOD,
             ITEM_CAT_ILLEGAL:
        {
            return true;
        }
    }
    return false;
}

static stock Internal_GetCategoryTitleRu(E_ITEM_CATEGORY:category, output[], len = sizeof(output))
{
    switch (category)
    {
        case ITEM_CAT_RAW:              format(output, len, "Сировина");
        case ITEM_CAT_INTERMEDIATE:     format(output, len, "Промисловість");
        case ITEM_CAT_MELEE:            format(output, len, "Холодна зброя");
        case ITEM_CAT_FIREARM:          format(output, len, "Зброя");
        case ITEM_CAT_HEAVY_THROWABLE:  format(output, len, "Важке озброєння");
        case ITEM_CAT_GEAR_ELECTRONICS: format(output, len, "Спорядження");
        case ITEM_CAT_MEDICAL_FOOD:     format(output, len, "Медицина та їжа");
        case ITEM_CAT_ILLEGAL:          format(output, len, "Нелегальний товар");
        default:                        format(output, len, "Товар");
    }
    return 1;
}

static stock Internal_CountActiveOrdersForEnterprise(enterpriseId)
{
    new count = 0;
    foreach (new orderSlot : MarketOrderIter)
    {
        if (sMarketOrders[orderSlot][E_ORDER_VALID] &&
            sMarketOrders[orderSlot][E_ORDER_ENTERPRISE_ID] == enterpriseId &&
            sMarketOrders[orderSlot][E_ORDER_FULFILLED_AMOUNT] < sMarketOrders[orderSlot][E_ORDER_TARGET_AMOUNT])
        {
            count++;
        }
    }
    return count;
}

static stock Internal_AddOrderFulfilled(order_slot, deltaAmount)
{
    if (order_slot < 0 || order_slot >= MAX_MARKET_ORDERS ||
        !sMarketOrders[order_slot][E_ORDER_VALID] || deltaAmount <= 0)
    {
        return 0;
    }

    sMarketOrders[order_slot][E_ORDER_FULFILLED_AMOUNT] += deltaAmount;

    if (DB_IsConnected())
    {
        new payload[128];
        format(payload, sizeof(payload),
            "{\"action\":\"update\",\"id\":%d,\"fulfilled_delta\":%d}",
            sMarketOrders[order_slot][E_ORDER_DB_ID],
            deltaAmount);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/economy/orders/save", payload);
    }
    return 1;
}

static stock Internal_ShowEnterpriseInfo(playerid, enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Об'єкт не знайдено.");
        return 0;
    }

    new name[64], typeTitle[32], ownerTitle[32];
    new body[1024];
    new warehouseSlot = Enterprise_GetWarehouseSlot(enterprise_id);

    Enterprise_GetName(enterprise_id, name);
    Enterprise_GetTypeTitleRu(Enterprise_GetType(enterprise_id), typeTitle, sizeof(typeTitle));
    Enterprise_GetOwnershipTitleRu(Enterprise_GetOwnership(enterprise_id), ownerTitle, sizeof(ownerTitle));

    new stockInfo[160];
    static stockContents[1024];
    stockContents[0] = EOS;

    if (Storage_IsValidSlot(warehouseSlot))
    {
        new weightStr[32], maxWeightStr[32], volumeStr[32], maxVolumeStr[32];
        Utils_FormatWeightGrams(Storage_GetCurrentWeight(warehouseSlot), weightStr);
        Utils_FormatWeightGrams(Storage_GetMaxWeight(warehouseSlot), maxWeightStr);
        Utils_FormatVolumeMl(Storage_GetCurrentVolume(warehouseSlot), volumeStr);
        Utils_FormatVolumeMl(Storage_GetMaxVolume(warehouseSlot), maxVolumeStr);
        format(stockInfo, sizeof(stockInfo), "Місткість складу: %s / %s | %s / %s",
            weightStr, maxWeightStr, volumeStr, maxVolumeStr);

        new listedItems = 0;
        for (new defId = 1; defId < MAX_ITEM_DEFS && listedItems < 16; defId++)
        {
            if (!Item_IsValid(defId)) continue;
            new const qty = Storage_CountItemInTree(warehouseSlot, defId);
            if (qty <= 0) continue;

            new itemName[64], itemLine[96];
            Item_GetName(defId, itemName, sizeof(itemName));
            format(itemLine, sizeof(itemLine), "\n  - %s (#%d): %d шт.", itemName, defId, qty);
            strcat(stockContents, itemLine, sizeof(stockContents));
            listedItems++;
        }
        if (listedItems == 0)
        {
            strcat(stockContents, "\n  - Склад наразі порожній.", sizeof(stockContents));
        }
    }
    else
    {
        format(stockInfo, sizeof(stockInfo), "Склад: ініціалізація");
    }

    new const bool:isReg = Enterprise_IsRegistered(enterprise_id);
    new const entDbId = Enterprise_GetDbId(enterprise_id);
    new const activeNodes = WorkPoint_CountForEnterprise(entDbId);
    new const maxNodes = Enterprise_GetMaxWorkNodes(enterprise_id);

    format(body, sizeof(body),
        "Підприємство: %s (#%d)\nТип: %s\nСтатус реєстрації: %s\nВласність: %s\nОбіговий капітал: $%d USD\nОплата праці за 1 кг: $%d USD\nРобочі вузли: %d / %d\nАктивні ринкові ордери: %d\n%s\n\nТовари на складі:%s",
        name,
        entDbId,
        typeTitle,
        isReg ? ("Зареєстроване (держреєстр)") : ("Підпільне / незареєстроване"),
        ownerTitle,
        Enterprise_GetReserve(enterprise_id),
        Enterprise_GetWagePerKg(enterprise_id),
        activeNodes,
        maxNodes,
        Internal_CountActiveOrdersForEnterprise(enterprise_id),
        stockInfo,
        stockContents);

    if (Enterprise_GetOwnership(enterprise_id) == ENTERPRISE_OWN_UNOWNED &&
        Enterprise_GetAuctionPrice(enterprise_id) > 0)
    {
        new auctionLine[96];
        format(auctionLine, sizeof(auctionLine), "\n\n{66CC66}Ціна викупу на аукціоні: $%d USD (/biz buy або /auction)",
            Enterprise_GetAuctionPrice(enterprise_id));
        strcat(body, auctionLine, sizeof(body));
    }

    ShowPlayerDialog(playerid, DIALOG_ECONOMY_INFO, DIALOG_STYLE_MSGBOX, "Інформація про підприємство", body, "Назад", "Закрити");
    return 1;
}

static stock Internal_ShowEnterpriseMenu(playerid, enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }

    new name[64], menu[1536];
    Enterprise_GetName(enterprise_id, name);

    sEconomyPendingEnterprise[playerid] = enterprise_id;
    sEconomyMenuActionCount[playerid] = 0;
    menu[0] = '\0';

    strcat(menu, "1. Інформація про підприємство та склад (/biz info)\n", sizeof(menu));
    sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_INFO;

    strcat(menu, "2. Торговий зал та ринкові ордери (/market)\n", sizeof(menu));
    sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_MARKET_TRADE;

    new const E_ENTERPRISE_TYPE:entType = Enterprise_GetType(enterprise_id);
    if (entType == ENTERPRISE_MINE_ORE || entType == ENTERPRISE_OIL_RIG ||
        entType == ENTERPRISE_SAWMILL || entType == ENTERPRISE_FARM ||
        Enterprise_GetWorkMode(enterprise_id) != ENT_WORK_NONE)
    {
        new const toolDef = Enterprise_GetRequiredWorkTool(enterprise_id);
        new toolName[48], toolRow[128];
        if (toolDef > 0 && Item_IsValid(toolDef))
        {
            Item_GetName(toolDef, toolName, sizeof(toolName));
        }
        else
        {
            format(toolName, sizeof(toolName), "Робочий інструмент");
        }
        format(toolRow, sizeof(toolRow),
            "{66CC66}Отримати інструмент: %s (%s) (/worktool){FFFFFF}\n",
            toolName,
            Character_HasClaimedFreeTool(playerid) ? ("$50 USD") : ("БЕЗКОШТОВНО (1-й раз)"));
        strcat(menu, toolRow, sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_OBTAIN_WORK_TOOL;
    }

    if (Enterprise_GetOwnership(enterprise_id) == ENTERPRISE_OWN_UNOWNED &&
        Enterprise_GetAuctionPrice(enterprise_id) > 0)
    {
        new buyRow[128];
        format(buyRow, sizeof(buyRow),
            "{FFC800}Купити підприємство на держ. аукціоні ($%d USD) (/auction){FFFFFF}\n",
            Enterprise_GetAuctionPrice(enterprise_id));
        strcat(menu, buyRow, sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_AUCTION;
    }

    if (Enterprise_IsOwnedByPlayer(playerid, enterprise_id))
    {
        strcat(menu, "{81D4FA}Редактор планування та робочих вузлів (/editbiz){FFFFFF}\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_EDIT_BIZ;

        strcat(menu, "Створити / змінити ордер закупівлі сировини\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_SET_BUY_ORDER;

        strcat(menu, "Створити / змінити ордер продажу продукції\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_SET_SELL_ORDER;

        strcat(menu, "Поповнити обіговий капітал (/biz deposit)\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_DEPOSIT;

        strcat(menu, "Зняти з обігового капіталу (/biz withdraw)\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_WITHDRAW;

        strcat(menu, "Встановити оплату працівникам за 1 кг (/biz wage)\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_SET_WAGE;

        strcat(menu, "Керування ринковими ордерами (/biz orders)\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_MANAGE_ORDERS;

        strcat(menu, "Створити контракт на перевезення вантажу\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_CREATE_CONTRACT;

        strcat(menu, "Забрати товар зі складу підприємства\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_WITHDRAW_GOODS;

        strcat(menu, "Покласти товар із рюкзака на склад\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_DEPOSIT_GOODS;

        strcat(menu, "Передати підприємство іншому гравцю (/biz transfer)\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_TRANSFER_BIZ;

        strcat(menu, "{FF6666}Продати підприємство державі (/biz sell){FFFFFF}\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_SELL_BIZ;
    }

    new title[128];
    format(title, sizeof(title), "Керування: %s (#%d) [%s]",
        name,
        Enterprise_GetDbId(enterprise_id),
        Enterprise_IsRegistered(enterprise_id) ? ("Зареєстроване") : ("Підпільне"));
    ShowPlayerDialog(
        playerid,
        DIALOG_ECONOMY_MENU,
        DIALOG_STYLE_LIST,
        title,
        menu,
        "Обрати",
        "Закрити");
    return 1;
}

static stock Internal_ShowItemSelection(playerid, enterprise_id, E_ECONOMY_ACTION:action)
{
    new const bool:buyOrder = (action == ECON_ACTION_SET_BUY_ORDER);

    sEconomyDialogBuffer[0] = '\0';
    sEconomyRowCount[playerid] = 0;

    for (new defId = 1; defId < MAX_ITEM_DEFS; defId++)
    {
        if (!Item_IsValid(defId) || defId == ITEM_ID_CASH_BUNDLE)
        {
            continue;
        }

        new const E_ITEM_CATEGORY:category = Item_GetCategory(defId);
        if (buyOrder)
        {
            if (category != ITEM_CAT_RAW && category != ITEM_CAT_INTERMEDIATE)
            {
                continue;
            }
        }
        else
        {
            if (!Internal_IsTradeableItem(defId))
            {
                continue;
            }
        }

        if (sEconomyRowCount[playerid] >= MAX_ECONOMY_DIALOG_ROWS)
        {
            break;
        }

        if (action == ECON_ACTION_CREATE_CONTRACT || action == ECON_ACTION_WITHDRAW_GOODS)
        {
            new const warehouseSlot = Enterprise_GetWarehouseSlot(enterprise_id);
            if (!Storage_IsValidSlot(warehouseSlot) ||
                Storage_CountItemInTree(warehouseSlot, defId) <= 0)
            {
                continue;
            }
        }
        else if (action == ECON_ACTION_DEPOSIT_GOODS)
        {
            new const layer1Slot = Character_GetLayer1Slot(playerid);
            if (!Storage_IsValidSlot(layer1Slot) ||
                Storage_CountItemInTree(layer1Slot, defId) <= 0)
            {
                continue;
            }
        }

        new itemName[64], categoryTitle[32], rowLine[128];
        Item_GetName(defId, itemName);
        Internal_GetCategoryTitleRu(category, categoryTitle, sizeof(categoryTitle));

        if (action == ECON_ACTION_CREATE_CONTRACT || action == ECON_ACTION_WITHDRAW_GOODS)
        {
            new const warehouseSlot = Enterprise_GetWarehouseSlot(enterprise_id);
            format(rowLine, sizeof(rowLine), "%s (#%d) | %s | на складі: %d шт.",
                itemName, defId, categoryTitle, Storage_CountItemInTree(warehouseSlot, defId));
        }
        else if (action == ECON_ACTION_DEPOSIT_GOODS)
        {
            new const layer1Slot = Character_GetLayer1Slot(playerid);
            format(rowLine, sizeof(rowLine), "%s (#%d) | %s | в інвентарі: %d шт.",
                itemName, defId, categoryTitle, Storage_CountItemInTree(layer1Slot, defId));
        }
        else
        {
            format(rowLine, sizeof(rowLine), "%s (#%d) | %s", itemName, defId, categoryTitle);
        }

        strcat(sEconomyDialogBuffer, rowLine, sizeof(sEconomyDialogBuffer));
        strcat(sEconomyDialogBuffer, "\n", sizeof(sEconomyDialogBuffer));
        sEconomyItemRowMap[playerid][sEconomyRowCount[playerid]++] = defId;
    }

    if (sEconomyRowCount[playerid] <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Підприємство]: Немає доступних товарів для цієї дії.");
        return 0;
    }

    sEconomyPendingEnterprise[playerid] = enterprise_id;
    sEconomyPendingAction[playerid] = action;

    new title[96];
    switch (action)
    {
        case ECON_ACTION_SET_BUY_ORDER:      format(title, sizeof(title), "Закупівля сировини: оберіть товар");
        case ECON_ACTION_SET_SELL_ORDER:     format(title, sizeof(title), "Продаж продукції: оберіть товар");
        case ECON_ACTION_CREATE_CONTRACT:    format(title, sizeof(title), "Контракт: оберіть вантаж зі складу");
        case ECON_ACTION_WITHDRAW_GOODS:     format(title, sizeof(title), "Склад: оберіть товар для видачі");
        case ECON_ACTION_DEPOSIT_GOODS:      format(title, sizeof(title), "Склад: оберіть товар для здачі");
        default:                             format(title, sizeof(title), "Оберіть товар");
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_ECONOMY_ITEM_SELECT,
        DIALOG_STYLE_LIST,
        title,
        sEconomyDialogBuffer,
        "Обрати",
        "Скасувати");
    return 1;
}

static stock Internal_ShowOrdersManagement(playerid, enterprise_id)
{
    sEconomyDialogBuffer[0] = '\0';
    sEconomyRowCount[playerid] = 0;

    foreach (new orderSlot : MarketOrderIter)
    {
        if (!sMarketOrders[orderSlot][E_ORDER_VALID] ||
            sMarketOrders[orderSlot][E_ORDER_ENTERPRISE_ID] != enterprise_id)
        {
            continue;
        }
        if (sEconomyRowCount[playerid] >= MAX_ECONOMY_DIALOG_ROWS)
        {
            break;
        }

        new itemName[64], typeTitle[24], rowLine[160];
        Item_GetName(sMarketOrders[orderSlot][E_ORDER_ITEM_DEF_ID], itemName);
        if (sMarketOrders[orderSlot][E_ORDER_TYPE] == MARKET_ORDER_BUY_RAW)
        {
            format(typeTitle, sizeof(typeTitle), "ЗАКУПІВЛЯ");
        }
        else
        {
            format(typeTitle, sizeof(typeTitle), "ПРОДАЖ");
        }

        format(rowLine, sizeof(rowLine),
            "#%d [%s] %s (#%d) | $%d/шт. | Виконано: %d/%d | [Змінити / Скасувати]",
            sMarketOrders[orderSlot][E_ORDER_DB_ID],
            typeTitle,
            itemName,
            sMarketOrders[orderSlot][E_ORDER_ITEM_DEF_ID],
            sMarketOrders[orderSlot][E_ORDER_PRICE_PER_UNIT_USD],
            sMarketOrders[orderSlot][E_ORDER_FULFILLED_AMOUNT],
            sMarketOrders[orderSlot][E_ORDER_TARGET_AMOUNT]);

        strcat(sEconomyDialogBuffer, rowLine, sizeof(sEconomyDialogBuffer));
        strcat(sEconomyDialogBuffer, "\n", sizeof(sEconomyDialogBuffer));
        sEconomyOrderRowMap[playerid][sEconomyRowCount[playerid]++] = orderSlot;
    }

    if (sEconomyRowCount[playerid] <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Підприємство]: У цього підприємства немає ордерів.");
        return 0;
    }

    sEconomyPendingEnterprise[playerid] = enterprise_id;
    ShowPlayerDialog(
        playerid,
        DIALOG_ECONOMY_ORDERS,
        DIALOG_STYLE_LIST,
        "Керування ордерами (оберіть ордер)",
        sEconomyDialogBuffer,
        "Керувати",
        "Назад");
    return 1;
}

static stock Internal_ShowMarket(playerid, enterprise_id)
{
    sEconomyDialogBuffer[0] = '\0';
    sEconomyRowCount[playerid] = 0;

    foreach (new orderSlot : MarketOrderIter)
    {
        if (!sMarketOrders[orderSlot][E_ORDER_VALID] ||
            sMarketOrders[orderSlot][E_ORDER_ENTERPRISE_ID] != enterprise_id)
        {
            continue;
        }
        if (sMarketOrders[orderSlot][E_ORDER_FULFILLED_AMOUNT] >= sMarketOrders[orderSlot][E_ORDER_TARGET_AMOUNT])
        {
            continue;
        }
        if (sEconomyRowCount[playerid] >= MAX_ECONOMY_DIALOG_ROWS)
        {
            break;
        }

        new itemName[64], rowLine[192];
        Item_GetName(sMarketOrders[orderSlot][E_ORDER_ITEM_DEF_ID], itemName);

        if (sMarketOrders[orderSlot][E_ORDER_TYPE] == MARKET_ORDER_SELL_PRODUCT)
        {
            new const warehouseSlot = Enterprise_GetWarehouseSlot(enterprise_id);
            new stockAmount = 0;
            if (Storage_IsValidSlot(warehouseSlot))
            {
                stockAmount = Storage_CountItemInTree(
                    warehouseSlot, sMarketOrders[orderSlot][E_ORDER_ITEM_DEF_ID]);
            }
            format(rowLine, sizeof(rowLine),
                "[КУПІВЛЯ] %s | $%d/шт. | на складі: %d | залиш.: %d",
                itemName,
                sMarketOrders[orderSlot][E_ORDER_PRICE_PER_UNIT_USD],
                stockAmount,
                sMarketOrders[orderSlot][E_ORDER_TARGET_AMOUNT] -
                    sMarketOrders[orderSlot][E_ORDER_FULFILLED_AMOUNT]);
        }
        else
        {
            format(rowLine, sizeof(rowLine),
                "[ПРОДАЖ] %s | $%d/шт. | потрібно: %d",
                itemName,
                sMarketOrders[orderSlot][E_ORDER_PRICE_PER_UNIT_USD],
                sMarketOrders[orderSlot][E_ORDER_TARGET_AMOUNT] -
                    sMarketOrders[orderSlot][E_ORDER_FULFILLED_AMOUNT]);
        }

        strcat(sEconomyDialogBuffer, rowLine, sizeof(sEconomyDialogBuffer));
        strcat(sEconomyDialogBuffer, "\n", sizeof(sEconomyDialogBuffer));
        sEconomyOrderRowMap[playerid][sEconomyRowCount[playerid]++] = orderSlot;
    }

    if (sEconomyRowCount[playerid] <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Торговий зал]: Усі ордери виконані або відсутні.");
        return 0;
    }

    sEconomyPendingEnterprise[playerid] = enterprise_id;
    ShowPlayerDialog(
        playerid,
        DIALOG_ECONOMY_MARKET,
        DIALOG_STYLE_LIST,
        "Торговий зал підприємства",
        sEconomyDialogBuffer,
        "Обрати",
        "Закрити");
    return 1;
}

static stock Internal_CreateOrUpdateOrder(
    playerid,
    enterprise_id,
    E_MARKET_ORDER_TYPE:orderType,
    itemDefId,
    pricePerUnit,
    targetAmount)
{
    if (!Enterprise_IsValid(enterprise_id) || !Item_IsValid(itemDefId) ||
        pricePerUnit <= 0 || targetAmount <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Некоректні параметри ордера.");
        return 0;
    }

    // Если такой ордер уже есть — обновляем цену и цель
    foreach (new orderSlot : MarketOrderIter)
    {
        if (sMarketOrders[orderSlot][E_ORDER_VALID] &&
            sMarketOrders[orderSlot][E_ORDER_ENTERPRISE_ID] == enterprise_id &&
            sMarketOrders[orderSlot][E_ORDER_TYPE] == orderType &&
            sMarketOrders[orderSlot][E_ORDER_ITEM_DEF_ID] == itemDefId)
        {
            sMarketOrders[orderSlot][E_ORDER_PRICE_PER_UNIT_USD] = pricePerUnit;
            sMarketOrders[orderSlot][E_ORDER_TARGET_AMOUNT] = targetAmount;
            if (sMarketOrders[orderSlot][E_ORDER_FULFILLED_AMOUNT] >= targetAmount)
            {
                sMarketOrders[orderSlot][E_ORDER_FULFILLED_AMOUNT] = 0;
            }

            if (DB_IsConnected())
            {
                new payload[192];
                format(payload, sizeof(payload),
                    "{\"action\":\"update\",\"id\":%d,\"price_per_unit_usd\":%d,\"target_amount\":%d,\"fulfilled_amount\":%d}",
                    sMarketOrders[orderSlot][E_ORDER_DB_ID],
                    pricePerUnit,
                    sMarketOrders[orderSlot][E_ORDER_TARGET_AMOUNT],
                    sMarketOrders[orderSlot][E_ORDER_FULFILLED_AMOUNT]);
                Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/economy/orders/save", payload);
            }

            new auditDetails[192];
            format(auditDetails, sizeof(auditDetails),
                "Order #%d updated: product %d, price $%d, target %d.",
                sMarketOrders[orderSlot][E_ORDER_DB_ID], itemDefId,
                pricePerUnit, sMarketOrders[orderSlot][E_ORDER_TARGET_AMOUNT]);
            Audit_Log(
                Character_GetId(playerid),
                "ORDER_UPDATE",
                "ENTERPRISE",
                "MARKET_ORDER",
                itemDefId,
                sMarketOrders[orderSlot][E_ORDER_TARGET_AMOUNT],
                auditDetails);

            SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Підприємство]: Ордер оновлено.");
            return 1;
        }
    }

    new const dbId = sNextMarketOrderDbId;
    new const orderSlot = Internal_AddMarketOrder(
        dbId,
        enterprise_id,
        orderType,
        itemDefId,
        pricePerUnit,
        targetAmount,
        0);

    if (orderSlot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Пул ордерів заповнено.");
        return 0;
    }

    if (DB_IsConnected())
    {
        new payload[256];
        format(payload, sizeof(payload),
            "{\"action\":\"create\",\"id\":%d,\"enterprise_id\":%d,\"order_type\":\"%s\",\"item_def_id\":%d,\"price_per_unit_usd\":%d,\"target_amount\":%d,\"fulfilled_amount\":0}",
            dbId,
            Enterprise_GetDbId(enterprise_id),
            (orderType == MARKET_ORDER_BUY_RAW) ? ("BUY_RAW") : ("SELL_PRODUCT"),
            itemDefId,
            pricePerUnit,
            targetAmount);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/economy/orders/save", payload);
    }

    new auditDetails[192];
    format(auditDetails, sizeof(auditDetails),
        "Order #%d was created: product %d, price $%d, target %d.",
        dbId, itemDefId, pricePerUnit, targetAmount);
    Audit_Log(
        Character_GetId(playerid),
        "ORDER_CREATE",
        "ENTERPRISE",
        "MARKET_ORDER",
        itemDefId,
        targetAmount,
        auditDetails);

    SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Підприємство]: Новий ордер створено.");
    return 1;
}

static stock Internal_ExecuteMarketPurchase(playerid, order_slot, requestedAmount)
{
    if (order_slot < 0 || order_slot >= MAX_MARKET_ORDERS || !sMarketOrders[order_slot][E_ORDER_VALID])
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий зал]: Ордер не знайдено.");
        return 0;
    }

    new const enterpriseId = sMarketOrders[order_slot][E_ORDER_ENTERPRISE_ID];
    new const itemDefId = sMarketOrders[order_slot][E_ORDER_ITEM_DEF_ID];
    if (sMarketOrders[order_slot][E_ORDER_TYPE] != MARKET_ORDER_SELL_PRODUCT)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий зал]: Цей ордер не призначений для продажу товарів.");
        return 0;
    }
    if (!Enterprise_IsPlayerNearWarehouse(playerid, enterpriseId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий зал]: Підійдіть ближче до складу магазину.");
        return 0;
    }

    new const warehouseSlot = Enterprise_GetWarehouseSlot(enterpriseId);
    if (!Storage_IsValidSlot(warehouseSlot) || !Storage_AreItemsReady(warehouseSlot))
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Торговий зал]: Склад ще завантажується. Повторіть за секунду.");
        return 0;
    }

    new amount = requestedAmount;
    new const remainingTarget = sMarketOrders[order_slot][E_ORDER_TARGET_AMOUNT] -
        sMarketOrders[order_slot][E_ORDER_FULFILLED_AMOUNT];
    if (amount > remainingTarget)
    {
        amount = remainingTarget;
    }

    new const stockAmount = Storage_CountItemInTree(warehouseSlot, itemDefId);
    if (amount > stockAmount)
    {
        amount = stockAmount;
    }
    if (amount <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий зал]: Цього товару немає на складі.");
        return 0;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий зал]: Інвентар недоступний.");
        return 0;
    }

    // Ограничение партии свободной грузоподъемностью и объемом инвентаря
    new const unitWeightG = Item_CalculateInstanceWeight(itemDefId, 1);
    new const unitVolumeMl = Item_CalculateInstanceVolume(itemDefId, 1);
    new const freeWeightG = Storage_GetMaxWeight(layer1Slot) - Storage_GetCurrentWeight(layer1Slot);
    new const freeVolumeMl = Storage_GetMaxVolume(layer1Slot) - Storage_GetCurrentVolume(layer1Slot);
    if (unitWeightG > 0)
    {
        new const fitByWeight = freeWeightG / unitWeightG;
        if (amount > fitByWeight)
        {
            amount = fitByWeight;
        }
    }
    if (unitVolumeMl > 0)
    {
        new const fitByVolume = freeVolumeMl / unitVolumeMl;
        if (amount > fitByVolume)
        {
            amount = fitByVolume;
        }
    }
    if (amount <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Торговий зал]: Товар не вміщається в інвентар. Звільніть місце.");
        return 0;
    }

    new const pricePerUnit = sMarketOrders[order_slot][E_ORDER_PRICE_PER_UNIT_USD];
    if (pricePerUnit <= 0 || amount > (2000000000 / pricePerUnit))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий зал]: Сума угоди занадто велика.");
        return 0;
    }
    new const totalCost = pricePerUnit * amount;
    if (Character_GetPhysicalCashUsd(playerid) < totalCost)
    {
        new msg[160];
        format(msg, sizeof(msg), "[Торговий зал]: Недостатньо готівки. Потрібно $%d.", totalCost);
        SendClientMessage(playerid, COLOR_UI_ERROR, msg);
        return 0;
    }

    new itemName[64];
    Item_GetName(itemDefId, itemName);

    new const bool:cashRemoved = Character_RemovePhysicalCashUsd(playerid, totalCost);
    if (!cashRemoved)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий зал]: Не вдалося списати готівку.");
        return 0;
    }

    new movedAmount = 0;
    Internal_MoveStorageItemToPlayer(playerid, warehouseSlot, itemDefId, amount, movedAmount);

    if (movedAmount <= 0)
    {
        Character_AddPhysicalCashUsd(playerid, totalCost, CASH_FLAG_CLEAN);
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Торговий зал]: Не вдалося видати товар (інвентар повний). Гроші повернено.");
        return 0;
    }

    if (movedAmount < amount)
    {
        new const refund = pricePerUnit * (amount - movedAmount);
        Character_AddPhysicalCashUsd(playerid, refund, CASH_FLAG_CLEAN);
    }

    new const actualCost = pricePerUnit * movedAmount;
    Enterprise_AddReserve(enterpriseId, actualCost);
    Internal_AddOrderFulfilled(order_slot, movedAmount);

    new msg[192];
    format(msg, sizeof(msg),
        "[Торговий зал]: Ви купили %s (кількість: %d) за $%d.",
        itemName, movedAmount, actualCost);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    new auditDetails[192];
    format(auditDetails, sizeof(auditDetails),
        "Purchase of product '%s' (quantity: %d) in the store of the company #%d for $%d.",
        itemName, movedAmount, Enterprise_GetDbId(enterpriseId), actualCost);
    Audit_Log(
        Character_GetId(playerid),
        "SHOP_PURCHASE",
        "ENTERPRISE_WAREHOUSE",
        "PLAYER_LAYER1",
        itemDefId,
        movedAmount,
        auditDetails);
    return 1;
}

static stock Internal_ExecuteMarketSale(playerid, order_slot, requestedAmount)
{
    if (order_slot < 0 || order_slot >= MAX_MARKET_ORDERS || !sMarketOrders[order_slot][E_ORDER_VALID])
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий зал]: Ордер не знайдено.");
        return 0;
    }

    new const enterpriseId = sMarketOrders[order_slot][E_ORDER_ENTERPRISE_ID];
    new const itemDefId = sMarketOrders[order_slot][E_ORDER_ITEM_DEF_ID];
    if (sMarketOrders[order_slot][E_ORDER_TYPE] != MARKET_ORDER_BUY_RAW)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий зал]: Цей ордер не приймає сировину.");
        return 0;
    }
    if (!Enterprise_IsPlayerNearWarehouse(playerid, enterpriseId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий зал]: Підійдіть ближче до складу підприємства.");
        return 0;
    }

    new const warehouseSlot = Enterprise_GetWarehouseSlot(enterpriseId);
    if (!Storage_IsValidSlot(warehouseSlot) || !Storage_AreItemsReady(warehouseSlot))
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Торговий зал]: Склад ще завантажується. Повторіть за секунду.");
        return 0;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий зал]: Інвентар недоступний.");
        return 0;
    }

    new amount = requestedAmount;
    new const remainingTarget = sMarketOrders[order_slot][E_ORDER_TARGET_AMOUNT] -
        sMarketOrders[order_slot][E_ORDER_FULFILLED_AMOUNT];
    if (amount > remainingTarget)
    {
        amount = remainingTarget;
    }

    new const playerAmount = Storage_CountItemInTree(layer1Slot, itemDefId);
    if (amount > playerAmount)
    {
        amount = playerAmount;
    }
    if (amount <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий зал]: У вас немає цього товару.");
        return 0;
    }

    new const pricePerUnit = sMarketOrders[order_slot][E_ORDER_PRICE_PER_UNIT_USD];
    if (pricePerUnit <= 0 || amount > (2000000000 / pricePerUnit))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий зал]: Сума угоди занадто велика.");
        return 0;
    }
    new const payout = pricePerUnit * amount;
    if (Enterprise_GetReserve(enterpriseId) < payout)
    {
        new msg[160];
        format(msg, sizeof(msg),
            "[Торговий зал]: У касі підприємства недостатньо коштів. Потрібно $%d, є $%d.",
            payout, Enterprise_GetReserve(enterpriseId));
        SendClientMessage(playerid, COLOR_UI_ERROR, msg);
        return 0;
    }

    new itemName[64];
    Item_GetName(itemDefId, itemName);

    new const movedAmount = Internal_MovePlayerItemToStorage(
        playerid, layer1Slot, warehouseSlot, itemDefId, amount, 0);

    if (movedAmount <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий зал]: Не вдалося передати товар на склад.");
        return 0;
    }

    new const actualPayout = pricePerUnit * movedAmount;
    if (!Character_AddPhysicalCashUsd(playerid, actualPayout, CASH_FLAG_CLEAN))
    {
        Internal_DropCashToWorld(playerid, actualPayout);
    }
    Enterprise_TakeReserve(enterpriseId, actualPayout);
    Internal_AddOrderFulfilled(order_slot, movedAmount);

    new msg[192];
    format(msg, sizeof(msg),
        "[Торговий зал]: Ви продали %s (кількість: %d) за $%d.",
        itemName, movedAmount, actualPayout);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    new auditDetails[192];
    format(auditDetails, sizeof(auditDetails),
        "Sale of raw materials '%s' (quantity: %d) to enterprise #%d for $%d.",
        itemName, movedAmount, Enterprise_GetDbId(enterpriseId), actualPayout);
    Audit_Log(
        Character_GetId(playerid),
        "ORDER_SELL",
        "PLAYER_LAYER1",
        "ENTERPRISE_WAREHOUSE",
        itemDefId,
        movedAmount,
        auditDetails);
    return 1;
}

static stock Internal_ExecuteAuctionBuyout(playerid, enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        return 0;
    }
    if (Enterprise_GetOwnership(enterprise_id) != ENTERPRISE_OWN_UNOWNED)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Аукціон]: У підприємства вже є власник.");
        return 0;
    }

    new const price = Enterprise_GetAuctionPrice(enterprise_id);
    if (price <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Аукціон]: Ціну викупу не встановлено.");
        return 0;
    }
    if (Character_GetPhysicalCashUsd(playerid) < price)
    {
        new msg[160];
        format(msg, sizeof(msg), "[Аукціон]: Недостатньо готівки. Потрібно $%d.", price);
        SendClientMessage(playerid, COLOR_UI_ERROR, msg);
        return 0;
    }
    if (!Character_RemovePhysicalCashUsd(playerid, price))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Аукціон]: Не вдалося списати готівку.");
        return 0;
    }

    if (!Enterprise_SetPrivateOwner(enterprise_id, Character_GetId(playerid)))
    {
        Character_AddPhysicalCashUsd(playerid, price, CASH_FLAG_CLEAN);
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Аукціон]: Помилка оформлення права власності. Гроші повернено.");
        return 0;
    }

    if (DB_IsConnected())
    {
        new payload[128];
        format(payload, sizeof(payload),
            "{\"id\":1,\"bank_balance_delta\":%d}",
            price);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/organizations/save", payload);
    }

    new enterpriseName[64];
    Enterprise_GetName(enterprise_id, enterpriseName);

    new msg[192];
    format(msg, sizeof(msg),
        "[Аукціон]: Вітаємо! Ви купили підприємство \"%s\" за $%d.",
        enterpriseName, price);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    new auditDetails[192];
    format(auditDetails, sizeof(auditDetails),
        "Auction purchase of the enterprise '%s' (#%d) for $%d in favor of the state treasury.",
        enterpriseName, Enterprise_GetDbId(enterprise_id), price);
    Audit_Log(
        Character_GetId(playerid),
        "AUCTION_BUY",
        "GOVERNMENT_TREASURY",
        "ENTERPRISE",
        0,
        price,
        auditDetails);
    return 1;
}

static stock Internal_CreateContractToDestination(
    playerid,
    enterprise_id,
    item_def_id,
    amount,
    dest_type,
    dest_id)
{
    if (!Enterprise_IsValid(enterprise_id) || !Enterprise_IsOwnedByPlayer(playerid, enterprise_id))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
        return 0;
    }
    if (!Item_IsValid(item_def_id) || amount <= 0 || amount > 100000)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Некоректний вантаж для контракту.");
        return 0;
    }

    if (!Logistics_CreateContract(
            Enterprise_GetDbId(enterprise_id),
            dest_type,
            dest_id,
            item_def_id,
            amount,
            Character_GetId(playerid)))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Підприємство]: Не вдалося створити контракт (немає вантажу на складі або пул повний).");
        return 0;
    }

    new itemName[64], destName[64], msg[192];
    Item_GetName(item_def_id, itemName);
    if (dest_type == LOGISTICS_DEST_PORT)
    {
        Ports_GetPortNameRu(dest_id, destName, sizeof(destName));
        format(msg, sizeof(msg),
            "[Підприємство]: Експортний контракт створено: %s (кількість: %d) -> %s.",
            itemName, amount, destName);
    }
    else
    {
        new const destEnterpriseSlot = Enterprise_FindByDbId(dest_id);
        if (Enterprise_IsValid(destEnterpriseSlot))
        {
            Enterprise_GetName(destEnterpriseSlot, destName);
        }
        else
        {
            format(destName, sizeof(destName), "Підприємство #%d", dest_id);
        }
        format(msg, sizeof(msg),
            "[Підприємство]: Контракт створено: %s (кількість: %d) -> %s.",
            itemName, amount, destName);
    }
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    return 1;
}

static stock Internal_ShowContractDestinations(playerid, enterprise_id, item_def_id, amount)
{
    new const destEnterpriseSlot = Economy_FindBuyRawOrderForItem(item_def_id, enterprise_id);
    sEconomyContractDestCount[playerid] = 0;

    new rowLine[128];
    sEconomyDialogBuffer[0] = '\0';

    if (Enterprise_IsValid(destEnterpriseSlot))
    {
        new destName[64];
        Enterprise_GetName(destEnterpriseSlot, destName);
        sEconomyContractDestType[playerid][sEconomyContractDestCount[playerid]] = LOGISTICS_DEST_ENTERPRISE;
        sEconomyContractDestId[playerid][sEconomyContractDestCount[playerid]] = Enterprise_GetDbId(destEnterpriseSlot);
        format(rowLine, sizeof(rowLine), "Покупець: %s", destName);
        strcat(sEconomyDialogBuffer, rowLine, sizeof(sEconomyDialogBuffer));
        strcat(sEconomyDialogBuffer, "\n", sizeof(sEconomyDialogBuffer));
        sEconomyContractDestCount[playerid]++;
    }

    new portName[48];
    for (new portId = 1; portId <= 3; portId++)
    {
        if (Ports_GetSellPrice(portId, item_def_id) <= 0)
        {
            continue;
        }
        if (sEconomyContractDestCount[playerid] >= ECONOMY_CONTRACT_MAX_DESTS)
        {
            break;
        }

        Ports_GetPortNameRu(portId, portName, sizeof(portName));
        sEconomyContractDestType[playerid][sEconomyContractDestCount[playerid]] = LOGISTICS_DEST_PORT;
        sEconomyContractDestId[playerid][sEconomyContractDestCount[playerid]] = portId;
        format(rowLine, sizeof(rowLine), "Порт: %s", portName);
        strcat(sEconomyDialogBuffer, rowLine, sizeof(sEconomyDialogBuffer));
        strcat(sEconomyDialogBuffer, "\n", sizeof(sEconomyDialogBuffer));
        sEconomyContractDestCount[playerid]++;
    }

    if (sEconomyContractDestCount[playerid] <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Підприємство]: Для цього товару немає ордерів на закупівлю або портових котирувань.");
        return 0;
    }

    sEconomyPendingEnterprise[playerid] = enterprise_id;
    sEconomyPendingItem[playerid] = item_def_id;
    sEconomyPendingAmount[playerid] = amount;

    if (sEconomyContractDestCount[playerid] == 1)
    {
        return Internal_CreateContractToDestination(
            playerid,
            enterprise_id,
            item_def_id,
            amount,
            sEconomyContractDestType[playerid][0],
            sEconomyContractDestId[playerid][0]);
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_ECONOMY_CONTRACT_DEST,
        DIALOG_STYLE_LIST,
        "Куди доставити вантаж?",
        sEconomyDialogBuffer,
        "Створити контракт",
        "Скасувати");
    return 1;
}

static stock Internal_HandleInputAmount(playerid, amount)
{
    new const enterpriseId = sEconomyPendingEnterprise[playerid];
    if (!Enterprise_IsValid(enterpriseId))
    {
        return 0;
    }

    switch (sEconomyPendingAction[playerid])
    {
        case ECON_ACTION_DEPOSIT:
        {
            if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                return 0;
            }
            if (Character_GetPhysicalCashUsd(playerid) < amount)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Недостатньо готівки для поповнення каси.");
                return 0;
            }
            if (!Character_RemovePhysicalCashUsd(playerid, amount))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Не вдалося списати готівку.");
                return 0;
            }
            Enterprise_AddReserve(enterpriseId, amount);

            new msg[160];
            format(msg, sizeof(msg), "[Підприємство]: Обіговий капітал поповнено на $%d. У касі: $%d.",
                amount, Enterprise_GetReserve(enterpriseId));
            SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

            new auditDetails[160];
            format(auditDetails, sizeof(auditDetails),
                "Replenishment of working capital of the enterprise #%d by $%d.",
                Enterprise_GetDbId(enterpriseId), amount);
            Audit_Log(
                Character_GetId(playerid),
                "ENTERPRISE_DEPOSIT",
                "PLAYER_LAYER1",
                "ENTERPRISE_RESERVE",
                0,
                amount,
                auditDetails);
            return 1;
        }

        case ECON_ACTION_WITHDRAW:
        {
            if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                return 0;
            }
            if (Enterprise_GetReserve(enterpriseId) < amount)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: У касі недостатньо коштів.");
                return 0;
            }
            if (!Character_AddPhysicalCashUsd(playerid, amount, CASH_FLAG_CLEAN))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Підприємство]: Готівка не вміщається в інвентар. Зніміть меншу суму.");
                return 0;
            }
            Enterprise_TakeReserve(enterpriseId, amount);

            new msg[160];
            format(msg, sizeof(msg), "[Підприємство]: Ви зняли $%d із каси. Залишок: $%d.",
                amount, Enterprise_GetReserve(enterpriseId));
            SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

            new auditDetails[160];
            format(auditDetails, sizeof(auditDetails),
                "Withdrawal of $%d from the working capital of enterprise #%d.",
                amount, Enterprise_GetDbId(enterpriseId));
            Audit_Log(
                Character_GetId(playerid),
                "ENTERPRISE_WITHDRAW",
                "ENTERPRISE_RESERVE",
                "PLAYER_LAYER1",
                0,
                amount,
                auditDetails);
            return 1;
        }

        case ECON_ACTION_SET_WAGE:
        {
            if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                return 0;
            }
            Enterprise_SetWagePerKg(enterpriseId, amount);

            new msg[160];
            format(msg, sizeof(msg), "[Підприємство]: Оплату за 1 кг видобутку встановлено: $%d.",
                Enterprise_GetWagePerKg(enterpriseId));
            SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

            new auditDetails[160];
            format(auditDetails, sizeof(auditDetails),
                "The salary per 1 kg at the enterprise #%d has been changed: $%d.",
                Enterprise_GetDbId(enterpriseId), Enterprise_GetWagePerKg(enterpriseId));
            Audit_Log(
                Character_GetId(playerid),
                "WAGE_CHANGE",
                "ENTERPRISE",
                "PAYROLL",
                0,
                Enterprise_GetWagePerKg(enterpriseId),
                auditDetails);
            return 1;
        }

        case ECON_ACTION_CREATE_CONTRACT:
        {
            if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                return 0;
            }
            new const itemDefId = sEconomyPendingItem[playerid];
            if (!Item_IsValid(itemDefId) || amount <= 0 || amount > 100000)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Підприємство]: Некоректна кількість вантажу (допустимо від 1 до 100 000 од.).");
                return 0;
            }

            return Internal_ShowContractDestinations(playerid, enterpriseId, itemDefId, amount);
        }

        case ECON_ACTION_WITHDRAW_GOODS:
        {
            if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                return 0;
            }
            if (!Enterprise_IsPlayerNearWarehouse(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Підійдіть ближче до складу.");
                return 0;
            }
            new const itemDefId = sEconomyPendingItem[playerid];
            new const warehouseSlot = Enterprise_GetWarehouseSlot(enterpriseId);
            if (!Item_IsValid(itemDefId) || !Storage_IsValidSlot(warehouseSlot) ||
                !Storage_AreItemsReady(warehouseSlot))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Склад недоступний.");
                return 0;
            }

            new stockAmount = Storage_CountItemInTree(warehouseSlot, itemDefId);
            if (amount > stockAmount)
            {
                amount = stockAmount;
            }
            if (amount <= 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Цього товару немає на складі.");
                return 0;
            }

            new const layer1Slot = Character_GetLayer1Slot(playerid);
            if (!Storage_IsValidSlot(layer1Slot))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Інвентар недоступний.");
                return 0;
            }

            new const unitWeightG = Item_CalculateInstanceWeight(itemDefId, 1);
            new const unitVolumeMl = Item_CalculateInstanceVolume(itemDefId, 1);
            new const freeWeightG = Storage_GetMaxWeight(layer1Slot) - Storage_GetCurrentWeight(layer1Slot);
            new const freeVolumeMl = Storage_GetMaxVolume(layer1Slot) - Storage_GetCurrentVolume(layer1Slot);
            if (unitWeightG > 0 && amount > (freeWeightG / unitWeightG))
            {
                amount = freeWeightG / unitWeightG;
            }
            if (unitVolumeMl > 0 && amount > (freeVolumeMl / unitVolumeMl))
            {
                amount = freeVolumeMl / unitVolumeMl;
            }
            if (amount <= 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Підприємство]: Товар не вміщається в інвентар. Звільніть місце.");
                return 0;
            }

            new movedAmount = 0;
            Internal_MoveStorageItemToPlayer(playerid, warehouseSlot, itemDefId, amount, movedAmount);
            if (movedAmount <= 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Не вдалося забрати товар зі складу.");
                return 0;
            }

            new itemName[64], msg[192];
            Item_GetName(itemDefId, itemName);
            format(msg, sizeof(msg),
                "[Підприємство]: Отримано зі складу: %s (кількість: %d).",
                itemName, movedAmount);
            SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

            new auditDetails[192];
            format(auditDetails, sizeof(auditDetails),
                "Receipt of goods '%s' (quantity: %d) from the warehouse of enterprise #%d by the owner.",
                itemName, movedAmount, Enterprise_GetDbId(enterpriseId));
            Audit_Log(
                Character_GetId(playerid),
                "ENTERPRISE_WITHDRAW_GOODS",
                "ENTERPRISE_WAREHOUSE",
                "PLAYER_LAYER1",
                itemDefId,
                movedAmount,
                auditDetails);
            return 1;
        }

        case ECON_ACTION_DEPOSIT_GOODS:
        {
            if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                return 0;
            }
            if (!Enterprise_IsPlayerNearWarehouse(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Підійдіть ближче до складу підприємства.");
                return 0;
            }
            new const itemDefId = sEconomyPendingItem[playerid];
            new const warehouseSlot = Enterprise_GetWarehouseSlot(enterpriseId);
            new const layer1Slot = Character_GetLayer1Slot(playerid);
            if (!Item_IsValid(itemDefId) || !Storage_IsValidSlot(warehouseSlot) ||
                !Storage_AreItemsReady(warehouseSlot) || !Storage_IsValidSlot(layer1Slot))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Склад або інвентар недоступні.");
                return 0;
            }

            new availAmount = Storage_CountItemInTree(layer1Slot, itemDefId);
            if (amount > availAmount)
            {
                amount = availAmount;
            }
            if (amount <= 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: У вас немає цього товару в інвентарі.");
                return 0;
            }

            new const movedAmount = Internal_MovePlayerItemToStorage(
                playerid, layer1Slot, warehouseSlot, itemDefId, amount, 0);
            if (movedAmount <= 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Не вдалося покласти товар на склад (можливо, склад переповнений).");
                return 0;
            }

            Survival_RecalculateEncumbrance(playerid);
            new itemName[64], msg[192], auditDetails[192];
            Item_GetName(itemDefId, itemName);
            format(msg, sizeof(msg),
                "[Підприємство]: Покладено на склад підприємства: %s (кількість: %d).",
                itemName, movedAmount);
            SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

            format(auditDetails, sizeof(auditDetails),
                "Owner deposited '%s' (quantity: %d) into warehouse of Enterprise #%d.",
                itemName, movedAmount, Enterprise_GetDbId(enterpriseId));
            Audit_Log(
                Character_GetId(playerid),
                "ENTERPRISE_DEPOSIT_GOODS",
                "PLAYER_LAYER1",
                "ENTERPRISE_WAREHOUSE",
                itemDefId,
                movedAmount,
                auditDetails);
            return 1;
        }

        case ECON_ACTION_MARKET_TRADE:
        {
            new const orderSlot = sEconomyPendingOrderSlot[playerid];
            if (orderSlot < 0 || orderSlot >= MAX_MARKET_ORDERS)
            {
                return 0;
            }
            if (sMarketOrders[orderSlot][E_ORDER_TYPE] == MARKET_ORDER_SELL_PRODUCT)
            {
                return Internal_ExecuteMarketPurchase(playerid, orderSlot, amount);
            }
            return Internal_ExecuteMarketSale(playerid, orderSlot, amount);
        }
    }
    return 0;
}

static stock Internal_ExecuteTransferEnterprise(playerid, enterprise_id, target_playerid)
{
    if (!Enterprise_IsValid(enterprise_id) || !Enterprise_IsOwnedByPlayer(playerid, enterprise_id))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не маєте прав власника цього підприємства.");
        return 0;
    }
    if (target_playerid < 0 || target_playerid >= MAX_PLAYERS ||
        !IsPlayerConnected(target_playerid) || !Character_IsLoaded(target_playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Гравець не в мережі або ще не завантажив персонажа.");
        return 0;
    }
    if (target_playerid == playerid)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви вже є власником цього підприємства.");
        return 0;
    }
    if (Utils_GetDistanceBetweenPlayers(playerid, target_playerid) > 8.0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Отримувач має бути в межах 8 м від вас для підписання документів.");
        return 0;
    }

    new const targetCharId = Character_GetId(target_playerid);
    if (!Enterprise_TransferToChar(enterprise_id, targetCharId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Не вдалося передати право власності на підприємство.");
        return 0;
    }

    new entName[64], actorName[MAX_PLAYER_NAME + 1], targetName[MAX_PLAYER_NAME + 1];
    Enterprise_GetName(enterprise_id, entName, sizeof(entName));
    Character_GetRpName(playerid, actorName, sizeof(actorName));
    Character_GetRpName(target_playerid, targetName, sizeof(targetName));

    new msg[192], auditDetails[192];
    format(msg, sizeof(msg),
        "[Підприємство]: Ви передали право власності на \"%s\" (#%d) гравцю %s [ID %d].",
        entName, Enterprise_GetDbId(enterprise_id), targetName, target_playerid);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    format(msg, sizeof(msg),
        "[Підприємство]: %s [ID %d] передав вам право власності на підприємство \"%s\" (#%d).",
        actorName, playerid, entName, Enterprise_GetDbId(enterprise_id));
    SendClientMessage(target_playerid, COLOR_UI_SUCCESS, msg);

    format(auditDetails, sizeof(auditDetails),
        "Transferred enterprise #%d (%s) from Char #%d to Char #%d (%s).",
        Enterprise_GetDbId(enterprise_id), entName, Character_GetId(playerid), targetCharId, targetName);
    Audit_Log(
        Character_GetId(playerid),
        "ENTERPRISE_TRANSFER",
        "ENTERPRISE",
        "CHARACTER",
        0,
        Enterprise_GetDbId(enterprise_id),
        auditDetails);
    return 1;
}

static stock Internal_ExecuteSellEnterpriseToState(playerid, enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id) || !Enterprise_IsOwnedByPlayer(playerid, enterprise_id))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не маєте прав власника цього підприємства.");
        return 0;
    }

    new const reserveUsd = Enterprise_GetReserve(enterprise_id);
    new baseAuctionPrice = Enterprise_GetAuctionPrice(enterprise_id);
    if (baseAuctionPrice <= 0)
    {
        baseAuctionPrice = 250000;
    }
    new const stateLiquidationPayout = (baseAuctionPrice / 2) + reserveUsd;

    if (reserveUsd > 0)
    {
        Enterprise_TakeReserve(enterprise_id, reserveUsd);
    }

    if (!Enterprise_ReleaseToAuction(enterprise_id, baseAuctionPrice))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Не вдалося ліквідувати підприємство.");
        return 0;
    }

    if (stateLiquidationPayout > 0)
    {
        if (!Character_AddPhysicalCashUsd(playerid, stateLiquidationPayout, CASH_FLAG_CLEAN))
        {
            Internal_DropCashToWorld(playerid, stateLiquidationPayout);
        }
    }

    new entName[64], msg[224], auditDetails[192];
    Enterprise_GetName(enterprise_id, entName, sizeof(entName));
    format(msg, sizeof(msg),
        "[Підприємство]: Продано \"%s\" (#%d) до держфонду аукціонів. Виплата: $%d USD (включно з $%d резерву).",
        entName, Enterprise_GetDbId(enterprise_id), stateLiquidationPayout, reserveUsd);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    format(auditDetails, sizeof(auditDetails),
        "Sold enterprise #%d (%s) to State Auction Fund. Payout: $%d (reserve: $%d).",
        Enterprise_GetDbId(enterprise_id), entName, stateLiquidationPayout, reserveUsd);
    Audit_Log(
        Character_GetId(playerid),
        "ENTERPRISE_SELL_STATE",
        "ENTERPRISE",
        "PLAYER_LAYER1",
        0,
        stateLiquidationPayout,
        auditDetails);
    return 1;
}

static stock Internal_FinishOrderCreation(playerid, targetAmount)
{
    new const enterpriseId = sEconomyPendingEnterprise[playerid];
    new const itemDefId = sEconomyPendingItem[playerid];
    new const price = sEconomyPendingPrice[playerid];

    if (!Enterprise_IsValid(enterpriseId) || !Item_IsValid(itemDefId) ||
        price <= 0 || targetAmount <= 0 ||
        !Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Некоректні параметри ордера або немає прав власника.");
        return 0;
    }

    new const E_MARKET_ORDER_TYPE:orderType =
        (sEconomyPendingAction[playerid] == ECON_ACTION_SET_BUY_ORDER)
            ? MARKET_ORDER_BUY_RAW
            : MARKET_ORDER_SELL_PRODUCT;

    return Internal_CreateOrUpdateOrder(playerid, enterpriseId, orderType, itemDefId, price, targetAmount);
}

// =============================================================================
//  6. ПУБЛИЧНЫЙ API ОРДЕРОВ (Economy_*)
// =============================================================================

stock Economy_GetOrderCount()
{
    return Iter_Count(MarketOrderIter);
}

stock Economy_FindBuyRawOrderForItem(item_def_id, exclude_enterprise_id = 0)
{
    foreach (new orderSlot : MarketOrderIter)
    {
        if (!sMarketOrders[orderSlot][E_ORDER_VALID])
        {
            continue;
        }
        if (sMarketOrders[orderSlot][E_ORDER_TYPE] != MARKET_ORDER_BUY_RAW)
        {
            continue;
        }
        if (sMarketOrders[orderSlot][E_ORDER_ITEM_DEF_ID] != item_def_id)
        {
            continue;
        }
        if (sMarketOrders[orderSlot][E_ORDER_ENTERPRISE_ID] == exclude_enterprise_id)
        {
            continue;
        }
        if (sMarketOrders[orderSlot][E_ORDER_FULFILLED_AMOUNT] >= sMarketOrders[orderSlot][E_ORDER_TARGET_AMOUNT])
        {
            continue;
        }
        return sMarketOrders[orderSlot][E_ORDER_ENTERPRISE_ID];
    }
    return INVALID_ENTERPRISE_ID;
}

stock Economy_GetBuyRawPrice(enterprise_id, item_def_id)
{
    foreach (new orderSlot : MarketOrderIter)
    {
        if (!sMarketOrders[orderSlot][E_ORDER_VALID])
        {
            continue;
        }
        if (sMarketOrders[orderSlot][E_ORDER_ENTERPRISE_ID] != enterprise_id ||
            sMarketOrders[orderSlot][E_ORDER_TYPE] != MARKET_ORDER_BUY_RAW ||
            sMarketOrders[orderSlot][E_ORDER_ITEM_DEF_ID] != item_def_id)
        {
            continue;
        }
        return sMarketOrders[orderSlot][E_ORDER_PRICE_PER_UNIT_USD];
    }
    return 0;
}

stock Economy_GetOrderPrice(order_slot)
{
    if (order_slot < 0 || order_slot >= MAX_MARKET_ORDERS || !sMarketOrders[order_slot][E_ORDER_VALID])
    {
        return 0;
    }
    return sMarketOrders[order_slot][E_ORDER_PRICE_PER_UNIT_USD];
}

stock Economy_GetOrderItem(order_slot)
{
    if (order_slot < 0 || order_slot >= MAX_MARKET_ORDERS || !sMarketOrders[order_slot][E_ORDER_VALID])
    {
        return 0;
    }
    return sMarketOrders[order_slot][E_ORDER_ITEM_DEF_ID];
}

stock Economy_GetOrderEnterprise(order_slot)
{
    if (order_slot < 0 || order_slot >= MAX_MARKET_ORDERS || !sMarketOrders[order_slot][E_ORDER_VALID])
    {
        return INVALID_ENTERPRISE_ID;
    }
    return sMarketOrders[order_slot][E_ORDER_ENTERPRISE_ID];
}

// =============================================================================
//  7. КОМАНДЫ УПРАВЛЕНИЯ И ТОРГОВЛИ (Pawn.CMD)
// =============================================================================

CMD:enterprise(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Вашого персонажа ще не завантажено.");
        return 1;
    }
    if (!Character_IsAlive(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Мертвий персонаж не може керувати бізнесом.");
        return 1;
    }

    new const nowTick = GetTickCount();
    if ((nowTick - sLastEconomyCommandTick[playerid]) < ECONOMY_COMMAND_COOLDOWN_MS)
    {
        return 1;
    }
    sLastEconomyCommandTick[playerid] = nowTick;

    new const enterpriseId = Enterprise_FindNearest(playerid, ECONOMY_PANEL_RADIUS);
    if (enterpriseId == INVALID_ENTERPRISE_ID)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Підприємство]: Підійдіть до будівлі підприємства (в межах 25 м), щоб відкрити панель керування.");
        return 1;
    }

    new idx = 0;
    while (params[idx] == ' ' || params[idx] == '\t')
    {
        idx++;
    }
    if (params[idx] == EOS)
    {
        Internal_ShowEnterpriseMenu(playerid, enterpriseId);
        return 1;
    }

    new subCmd[24];
    new subLen = 0;
    while (params[idx] != EOS && params[idx] != ' ' && params[idx] != '\t' && subLen < (sizeof(subCmd) - 1))
    {
        subCmd[subLen++] = params[idx++];
    }
    subCmd[subLen] = EOS;
    while (params[idx] == ' ' || params[idx] == '\t')
    {
        idx++;
    }

    sEconomyPendingEnterprise[playerid] = enterpriseId;

    if (!strcmp(subCmd, "info", true) || !strcmp(subCmd, "stats", true) || !strcmp(subCmd, "stock", true))
    {
        Internal_ShowEnterpriseInfo(playerid, enterpriseId);
        return 1;
    }
    if (!strcmp(subCmd, "market", true) || !strcmp(subCmd, "trade", true))
    {
        Internal_ShowMarket(playerid, enterpriseId);
        return 1;
    }
    if (!strcmp(subCmd, "tool", true) || !strcmp(subCmd, "worktool", true))
    {
        Enterprise_IssueWorkTool(playerid, enterpriseId);
        return 1;
    }
    if (!strcmp(subCmd, "buy", true) || !strcmp(subCmd, "auction", true))
    {
        Internal_ExecuteAuctionBuyout(playerid, enterpriseId);
        return 1;
    }

    if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником або уповноваженим керуючим цього підприємства.");
        return 1;
    }

    if (!strcmp(subCmd, "deposit", true))
    {
        new amount = 0;
        if (params[idx] != EOS && Internal_ParsePositiveInt(params[idx], amount))
        {
            sEconomyPendingAction[playerid] = ECON_ACTION_DEPOSIT;
            Internal_HandleInputAmount(playerid, amount);
            return 1;
        }
        sEconomyPendingAction[playerid] = ECON_ACTION_DEPOSIT;
        ShowPlayerDialog(
            playerid,
            DIALOG_ECONOMY_INPUT_AMOUNT,
            DIALOG_STYLE_INPUT,
            "Поповнення обігового капіталу ($ USD)",
            "Введіть суму в USD для поповнення резерву підприємства:",
            "Підтвердити",
            "Скасувати");
        return 1;
    }
    if (!strcmp(subCmd, "withdraw", true))
    {
        new amount = 0;
        if (params[idx] != EOS && Internal_ParsePositiveInt(params[idx], amount))
        {
            sEconomyPendingAction[playerid] = ECON_ACTION_WITHDRAW;
            Internal_HandleInputAmount(playerid, amount);
            return 1;
        }
        sEconomyPendingAction[playerid] = ECON_ACTION_WITHDRAW;
        ShowPlayerDialog(
            playerid,
            DIALOG_ECONOMY_INPUT_AMOUNT,
            DIALOG_STYLE_INPUT,
            "Зняття обігового капіталу ($ USD)",
            "Введіть суму в USD для зняття з резерву підприємства:",
            "Підтвердити",
            "Скасувати");
        return 1;
    }
    if (!strcmp(subCmd, "wage", true) || !strcmp(subCmd, "salary", true))
    {
        new amount = 0;
        if (params[idx] != EOS && Internal_ParsePositiveInt(params[idx], amount))
        {
            sEconomyPendingAction[playerid] = ECON_ACTION_SET_WAGE;
            Internal_HandleInputAmount(playerid, amount);
            return 1;
        }
        sEconomyPendingAction[playerid] = ECON_ACTION_SET_WAGE;
        ShowPlayerDialog(
            playerid,
            DIALOG_ECONOMY_INPUT_AMOUNT,
            DIALOG_STYLE_INPUT,
            "Оплата праці за 1 кг ($ USD)",
            "Введіть оплату в USD за 1 кг видобутої сировини (1..1000):",
            "Підтвердити",
            "Скасувати");
        return 1;
    }
    if (!strcmp(subCmd, "orders", true))
    {
        Internal_ShowOrdersManagement(playerid, enterpriseId);
        return 1;
    }
    if (!strcmp(subCmd, "buyorder", true) || !strcmp(subCmd, "sellorder", true))
    {
        new const E_MARKET_ORDER_TYPE:oType = (!strcmp(subCmd, "buyorder", true)) ? MARKET_ORDER_BUY_RAW : MARKET_ORDER_SELL_PRODUCT;
        new const E_ECONOMY_ACTION:oAct = (oType == MARKET_ORDER_BUY_RAW) ? ECON_ACTION_SET_BUY_ORDER : ECON_ACTION_SET_SELL_ORDER;
        if (params[idx] != EOS)
        {
            new itemDefId = strval(params[idx]);
            while (params[idx] != EOS && params[idx] != ' ') idx++;
            while (params[idx] == ' ') idx++;
            new price = strval(params[idx]);
            while (params[idx] != EOS && params[idx] != ' ') idx++;
            while (params[idx] == ' ') idx++;
            new target = strval(params[idx]);
            if (Item_IsValid(itemDefId) && price > 0 && target > 0)
            {
                Internal_CreateOrUpdateOrder(playerid, enterpriseId, oType, itemDefId, price, target);
                return 1;
            }
            SendClientMessage(playerid, COLOR_UI_INFO, "Використання: /biz [buyorder|sellorder] [id_товару] [ціна_USD] [кількість]");
            return 1;
        }
        Internal_ShowItemSelection(playerid, enterpriseId, oAct);
        return 1;
    }
    if (!strcmp(subCmd, "cancelorder", true) || !strcmp(subCmd, "delorder", true))
    {
        new orderDbId = 0;
        if (params[idx] == EOS || !Internal_ParsePositiveInt(params[idx], orderDbId))
        {
            Internal_ShowOrdersManagement(playerid, enterpriseId);
            return 1;
        }
        foreach (new orderSlot : MarketOrderIter)
        {
            if (sMarketOrders[orderSlot][E_ORDER_VALID] &&
                sMarketOrders[orderSlot][E_ORDER_ENTERPRISE_ID] == enterpriseId &&
                sMarketOrders[orderSlot][E_ORDER_DB_ID] == orderDbId)
            {
                if (DB_IsConnected())
                {
                    new payload[96];
                    format(payload, sizeof(payload), "{\"id\":%d}", orderDbId);
                    Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/economy/orders/delete", payload);
                }
                new auditDetails[160];
                format(auditDetails, sizeof(auditDetails),
                    "Order #%d of enterprise #%d has been removed via /biz cancelorder.",
                    orderDbId, Enterprise_GetDbId(enterpriseId));
                Audit_Log(
                    Character_GetId(playerid),
                    "ORDER_DELETE",
                    "MARKET_ORDER",
                    "ENTERPRISE",
                    sMarketOrders[orderSlot][E_ORDER_ITEM_DEF_ID],
                    sMarketOrders[orderSlot][E_ORDER_TARGET_AMOUNT],
                    auditDetails);
                Iter_Remove(MarketOrderIter, orderSlot);
                Internal_ResetMarketOrder(orderSlot);
                SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Підприємство]: Ринковий ордер скасовано та видалено.");
                return 1;
            }
        }
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ордер із таким ID не знайдено для цього підприємства.");
        return 1;
    }
    if (!strcmp(subCmd, "transfer", true))
    {
        if (params[idx] != EOS)
        {
            new const targetId = strval(params[idx]);
            Internal_ExecuteTransferEnterprise(playerid, enterpriseId, targetId);
            return 1;
        }
        ShowPlayerDialog(
            playerid,
            DIALOG_ECONOMY_TRANSFER_INPUT,
            DIALOG_STYLE_INPUT,
            "Передача права власності",
            "Введіть ID гравця, який стоїть поруч (у межах 8 м), для передачі підприємства:",
            "Передати",
            "Скасувати");
        return 1;
    }
    if (!strcmp(subCmd, "sell", true))
    {
        new const reserveUsd = Enterprise_GetReserve(enterpriseId);
        new basePrice = Enterprise_GetAuctionPrice(enterpriseId);
        if (basePrice <= 0) basePrice = 250000;
        new const payout = (basePrice / 2) + reserveUsd;
        new body[320];
        format(body, sizeof(body),
            "Ви впевнені, що хочете ліквідувати та продати підприємство державі?\n\nБазова вартість: $%d USD\n50%% ліквідаційної вартості: $%d USD\nПоточний обіговий резерв: $%d USD\nЗагальна виплата вам: $%d USD",
            basePrice, (basePrice / 2), reserveUsd, payout);
        ShowPlayerDialog(
            playerid,
            DIALOG_ECONOMY_SELL_CONFIRM,
            DIALOG_STYLE_MSGBOX,
            "Продаж підприємства державі",
            body,
            "Ліквідувати",
            "Скасувати");
        return 1;
    }

    Internal_ShowEnterpriseMenu(playerid, enterpriseId);
    return 1;
}
alias:enterprise("biz");

CMD:market(playerid, params[])
{
    #pragma unused params

    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий зал]: Вашого персонажа ще не завантажено.");
        return 1;
    }
    if (!Character_IsAlive(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий зал]: Мертвий персонаж не може торгувати.");
        return 1;
    }

    new const enterpriseId = Enterprise_FindNearest(playerid, ECONOMY_TRADE_RADIUS);
    if (enterpriseId == INVALID_ENTERPRISE_ID)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Торговий зал]: Підійдіть ближче до складу магазину або підприємства.");
        return 1;
    }

    Internal_ShowMarket(playerid, enterpriseId);
    return 1;
}

CMD:auction(playerid, params[])
{
    #pragma unused params

    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Аукціон]: Вашого персонажа ще не завантажено.");
        return 1;
    }
    if (!Character_IsAlive(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Аукціон]: Мертвий персонаж не може брати участь в аукціоні.");
        return 1;
    }

    new const enterpriseId = Enterprise_FindNearest(playerid, ECONOMY_PANEL_RADIUS);
    if (enterpriseId == INVALID_ENTERPRISE_ID)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Аукціон]: Підійдіть до підприємства, виставленого на продаж.");
        return 1;
    }

    if (Enterprise_GetOwnership(enterpriseId) != ENTERPRISE_OWN_UNOWNED)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Аукціон]: Це підприємство вже має власника.");
        return 1;
    }

    new const price = Enterprise_GetAuctionPrice(enterpriseId);
    if (price <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Аукціон]: Це підприємство не виставлено на аукціон.");
        return 1;
    }

    new enterpriseName[64], body[512];
    Enterprise_GetName(enterpriseId, enterpriseName);
    format(body, sizeof(body),
        "Підприємство: %s\nЦіна викупу: $%d\nВаша готівка: $%d\n\nПідтвердьте купівлю. Кошти надійдуть до державної скарбниці.",
        enterpriseName,
        price,
        Character_GetPhysicalCashUsd(playerid));

    sEconomyPendingEnterprise[playerid] = enterpriseId;
    ShowPlayerDialog(
        playerid,
        DIALOG_ECONOMY_AUCTION,
        DIALOG_STYLE_MSGBOX,
        "Аукціон підприємств",
        body,
        "Викупити",
        "Скасувати");
    return 1;
}

// =============================================================================
//  8. ОБРАБОТКА ДИАЛОГОВ ЭКОНОМИКИ
// =============================================================================

// =============================================================================
//  8.1. IN-GAME ENTERPRISE & WORK ZONE CONSTRUCTOR (/createent, /editent, /delent)
// =============================================================================

static stock Internal_ResetAdminEntEditor(playerid)
{
    sAdminEntEditor[playerid][E_AEE_ACTIVE] = false;
    sAdminEntEditor[playerid][E_AEE_EDIT_MODE] = false;
    sAdminEntEditor[playerid][E_AEE_PLACEMENT_MODE] = false;
    sAdminEntEditor[playerid][E_AEE_ENT_SLOT] = INVALID_ENTERPRISE_ID;
    sAdminEntEditor[playerid][E_AEE_ENT_DB_ID] = 0;
    format(sAdminEntEditor[playerid][E_AEE_NAME], 64, "Hunter Quarry");
    sAdminEntEditor[playerid][E_AEE_TYPE] = ENTERPRISE_MINE_ORE;
    sAdminEntEditor[playerid][E_AEE_OWNERSHIP] = ENTERPRISE_OWN_STATE;
    sAdminEntEditor[playerid][E_AEE_OWNER_CHAR_ID] = 0;
    sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID] = 1;
    sAdminEntEditor[playerid][E_AEE_RESERVE_USD] = 50000;
    sAdminEntEditor[playerid][E_AEE_AUCTION_PRICE_USD] = 250000;
    sAdminEntEditor[playerid][E_AEE_WAGE_PER_KG_USD] = 8;
    sAdminEntEditor[playerid][E_AEE_MAX_WEIGHT_G] = 500000000;
    sAdminEntEditor[playerid][E_AEE_MAX_VOLUME_ML] = 500000000;
    sAdminEntEditor[playerid][E_AEE_WORK_MODE] = ENT_WORK_CARRY_PROP;
    sAdminEntEditor[playerid][E_AEE_VISUAL_PRESET] = ENT_VISUAL_PRESET_ORE;
    sAdminEntEditor[playerid][E_AEE_REQUIRE_TOOL] = true;
    sAdminEntEditor[playerid][E_AEE_WORK_DURATION_SEC] = 5;
    sAdminEntEditor[playerid][E_AEE_NODE_COOLDOWN_SEC] = 30;
    sAdminEntEditor[playerid][E_AEE_YIELD_ITEM_DEF_ID] = 77;
    sAdminEntEditor[playerid][E_AEE_YIELD_MIN_G] = 10;
    sAdminEntEditor[playerid][E_AEE_YIELD_MAX_G] = 20;
    sAdminEntEditor[playerid][E_AEE_STOCK_INITIAL] = false;
    sAdminEntEditor[playerid][E_AEE_POS_X] = 0.0;
    sAdminEntEditor[playerid][E_AEE_POS_Y] = 0.0;
    sAdminEntEditor[playerid][E_AEE_POS_Z] = 0.0;
    sAdminEntInspectorRowCount[playerid] = 0;
    sAdminEntListCount[playerid] = 0;
    sAdminEntWpCount[playerid] = 0;
}

static stock Internal_ApplyTypeDefaultsToEditor(playerid, E_ENTERPRISE_TYPE:type)
{
    sAdminEntEditor[playerid][E_AEE_TYPE] = type;

    new wG = 100000000, vMl = 100000000;
    Enterprise_GetDefaultStorageLimits(type, wG, vMl);
    sAdminEntEditor[playerid][E_AEE_MAX_WEIGHT_G] = wG;
    sAdminEntEditor[playerid][E_AEE_MAX_VOLUME_ML] = vMl;

    switch (type)
    {
        case ENTERPRISE_MINE_ORE:
        {
            sAdminEntEditor[playerid][E_AEE_WORK_MODE] = ENT_WORK_CARRY_PROP;
            sAdminEntEditor[playerid][E_AEE_VISUAL_PRESET] = ENT_VISUAL_PRESET_ORE;
            sAdminEntEditor[playerid][E_AEE_REQUIRE_TOOL] = true;
            sAdminEntEditor[playerid][E_AEE_WORK_DURATION_SEC] = 5;
            sAdminEntEditor[playerid][E_AEE_NODE_COOLDOWN_SEC] = 30;
            sAdminEntEditor[playerid][E_AEE_YIELD_ITEM_DEF_ID] = 77;
            sAdminEntEditor[playerid][E_AEE_YIELD_MIN_G] = 10;
            sAdminEntEditor[playerid][E_AEE_YIELD_MAX_G] = 20;
        }
        case ENTERPRISE_OIL_RIG:
        {
            sAdminEntEditor[playerid][E_AEE_WORK_MODE] = ENT_WORK_INVENTORY;
            sAdminEntEditor[playerid][E_AEE_VISUAL_PRESET] = ENT_VISUAL_PRESET_OIL;
            sAdminEntEditor[playerid][E_AEE_REQUIRE_TOOL] = true;
            sAdminEntEditor[playerid][E_AEE_WORK_DURATION_SEC] = 6;
            sAdminEntEditor[playerid][E_AEE_NODE_COOLDOWN_SEC] = 60;
            sAdminEntEditor[playerid][E_AEE_YIELD_ITEM_DEF_ID] = 76;
            sAdminEntEditor[playerid][E_AEE_YIELD_MIN_G] = 10;
            sAdminEntEditor[playerid][E_AEE_YIELD_MAX_G] = 20;
        }
        case ENTERPRISE_SAWMILL:
        {
            sAdminEntEditor[playerid][E_AEE_WORK_MODE] = ENT_WORK_CARRY_PROP;
            sAdminEntEditor[playerid][E_AEE_VISUAL_PRESET] = ENT_VISUAL_PRESET_TIMBER;
            sAdminEntEditor[playerid][E_AEE_REQUIRE_TOOL] = true;
            sAdminEntEditor[playerid][E_AEE_WORK_DURATION_SEC] = 5;
            sAdminEntEditor[playerid][E_AEE_NODE_COOLDOWN_SEC] = 30;
            sAdminEntEditor[playerid][E_AEE_YIELD_ITEM_DEF_ID] = 78;
            sAdminEntEditor[playerid][E_AEE_YIELD_MIN_G] = 10;
            sAdminEntEditor[playerid][E_AEE_YIELD_MAX_G] = 20;
        }
        case ENTERPRISE_FARM:
        {
            sAdminEntEditor[playerid][E_AEE_WORK_MODE] = ENT_WORK_CARRY_PROP;
            sAdminEntEditor[playerid][E_AEE_VISUAL_PRESET] = ENT_VISUAL_PRESET_HAY;
            sAdminEntEditor[playerid][E_AEE_REQUIRE_TOOL] = false;
            sAdminEntEditor[playerid][E_AEE_WORK_DURATION_SEC] = 4;
            sAdminEntEditor[playerid][E_AEE_NODE_COOLDOWN_SEC] = 30;
            sAdminEntEditor[playerid][E_AEE_YIELD_ITEM_DEF_ID] = 80;
            sAdminEntEditor[playerid][E_AEE_YIELD_MIN_G] = 10;
            sAdminEntEditor[playerid][E_AEE_YIELD_MAX_G] = 20;
        }
        case ENTERPRISE_GAS_STATION, ENTERPRISE_REFINERY:
        {
            sAdminEntEditor[playerid][E_AEE_WORK_MODE] = ENT_WORK_NONE;
            sAdminEntEditor[playerid][E_AEE_VISUAL_PRESET] = ENT_VISUAL_PRESET_OIL;
            sAdminEntEditor[playerid][E_AEE_REQUIRE_TOOL] = false;
            sAdminEntEditor[playerid][E_AEE_WORK_DURATION_SEC] = 5;
            sAdminEntEditor[playerid][E_AEE_NODE_COOLDOWN_SEC] = 30;
            sAdminEntEditor[playerid][E_AEE_YIELD_ITEM_DEF_ID] = 90;
        }
        default:
        {
            sAdminEntEditor[playerid][E_AEE_WORK_MODE] = ENT_WORK_NONE;
            sAdminEntEditor[playerid][E_AEE_VISUAL_PRESET] = ENT_VISUAL_PRESET_CRATE;
            sAdminEntEditor[playerid][E_AEE_REQUIRE_TOOL] = false;
            sAdminEntEditor[playerid][E_AEE_WORK_DURATION_SEC] = 5;
            sAdminEntEditor[playerid][E_AEE_NODE_COOLDOWN_SEC] = 30;
            sAdminEntEditor[playerid][E_AEE_YIELD_ITEM_DEF_ID] = 82;
        }
    }
}

static stock Internal_LoadEnterpriseIntoEditor(playerid, enterprise_slot)
{
    if (!Enterprise_IsValid(enterprise_slot))
    {
        return 0;
    }

    Internal_ResetAdminEntEditor(playerid);
    sAdminEntEditor[playerid][E_AEE_ACTIVE] = true;
    sAdminEntEditor[playerid][E_AEE_EDIT_MODE] = true;
    sAdminEntEditor[playerid][E_AEE_PLACEMENT_MODE] = false;
    sAdminEntEditor[playerid][E_AEE_ENT_SLOT] = enterprise_slot;
    sAdminEntEditor[playerid][E_AEE_ENT_DB_ID] = Enterprise_GetDbId(enterprise_slot);

    Enterprise_GetName(enterprise_slot, sAdminEntEditor[playerid][E_AEE_NAME], 64);
    sAdminEntEditor[playerid][E_AEE_TYPE] = Enterprise_GetType(enterprise_slot);
    sAdminEntEditor[playerid][E_AEE_OWNERSHIP] = Enterprise_GetOwnership(enterprise_slot);
    sAdminEntEditor[playerid][E_AEE_OWNER_CHAR_ID] = Enterprise_GetOwnerCharId(enterprise_slot);
    sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID] = Enterprise_GetOwnerOrgId(enterprise_slot);
    sAdminEntEditor[playerid][E_AEE_RESERVE_USD] = Enterprise_GetReserve(enterprise_slot);
    sAdminEntEditor[playerid][E_AEE_AUCTION_PRICE_USD] = Enterprise_GetAuctionPrice(enterprise_slot);
    sAdminEntEditor[playerid][E_AEE_WAGE_PER_KG_USD] = Enterprise_GetWagePerKg(enterprise_slot);

    new const warehouseSlot = Enterprise_GetWarehouseSlot(enterprise_slot);
    if (Storage_IsValidSlot(warehouseSlot))
    {
        sAdminEntEditor[playerid][E_AEE_MAX_WEIGHT_G] = Storage_GetMaxWeight(warehouseSlot);
        sAdminEntEditor[playerid][E_AEE_MAX_VOLUME_ML] = Storage_GetMaxVolume(warehouseSlot);
    }
    else
    {
        new wG = 100000000, vMl = 100000000;
        Enterprise_GetDefaultStorageLimits(sAdminEntEditor[playerid][E_AEE_TYPE], wG, vMl);
        sAdminEntEditor[playerid][E_AEE_MAX_WEIGHT_G] = wG;
        sAdminEntEditor[playerid][E_AEE_MAX_VOLUME_ML] = vMl;
    }

    sAdminEntEditor[playerid][E_AEE_WORK_MODE] = Enterprise_GetWorkMode(enterprise_slot);
    sAdminEntEditor[playerid][E_AEE_VISUAL_PRESET] = Enterprise_GetVisualPreset(enterprise_slot);
    sAdminEntEditor[playerid][E_AEE_REQUIRE_TOOL] = Enterprise_GetRequireTool(enterprise_slot);
    sAdminEntEditor[playerid][E_AEE_WORK_DURATION_SEC] = Enterprise_GetWorkDurationSec(enterprise_slot);
    sAdminEntEditor[playerid][E_AEE_NODE_COOLDOWN_SEC] = WorkPoint_GetEnterpriseCooldown(sAdminEntEditor[playerid][E_AEE_ENT_DB_ID]);
    sAdminEntEditor[playerid][E_AEE_YIELD_ITEM_DEF_ID] = Enterprise_GetResolvedYieldItem(enterprise_slot);

    new minG = 10, maxG = 20;
    Enterprise_GetYieldRange(enterprise_slot, minG, maxG);
    sAdminEntEditor[playerid][E_AEE_YIELD_MIN_G] = minG;
    sAdminEntEditor[playerid][E_AEE_YIELD_MAX_G] = maxG;

    Enterprise_GetPos(
        enterprise_slot,
        sAdminEntEditor[playerid][E_AEE_POS_X],
        sAdminEntEditor[playerid][E_AEE_POS_Y],
        sAdminEntEditor[playerid][E_AEE_POS_Z]);
    return 1;
}

static stock Internal_SyncEditSessionToEnterprise(playerid)
{
    if (!sAdminEntEditor[playerid][E_AEE_ACTIVE] || !sAdminEntEditor[playerid][E_AEE_EDIT_MODE])
    {
        return 0;
    }
    new const entSlot = sAdminEntEditor[playerid][E_AEE_ENT_SLOT];
    if (!Enterprise_IsValid(entSlot))
    {
        return 0;
    }

    Enterprise_UpdateDynamic(
        entSlot,
        sAdminEntEditor[playerid][E_AEE_NAME],
        sAdminEntEditor[playerid][E_AEE_TYPE],
        sAdminEntEditor[playerid][E_AEE_OWNERSHIP],
        sAdminEntEditor[playerid][E_AEE_OWNER_CHAR_ID],
        sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID],
        sAdminEntEditor[playerid][E_AEE_RESERVE_USD],
        sAdminEntEditor[playerid][E_AEE_WAGE_PER_KG_USD],
        sAdminEntEditor[playerid][E_AEE_AUCTION_PRICE_USD],
        sAdminEntEditor[playerid][E_AEE_MAX_WEIGHT_G],
        sAdminEntEditor[playerid][E_AEE_MAX_VOLUME_ML],
        sAdminEntEditor[playerid][E_AEE_POS_X],
        sAdminEntEditor[playerid][E_AEE_POS_Y],
        sAdminEntEditor[playerid][E_AEE_POS_Z],
        sAdminEntEditor[playerid][E_AEE_WORK_MODE],
        sAdminEntEditor[playerid][E_AEE_VISUAL_PRESET],
        sAdminEntEditor[playerid][E_AEE_REQUIRE_TOOL],
        sAdminEntEditor[playerid][E_AEE_WORK_DURATION_SEC],
        sAdminEntEditor[playerid][E_AEE_YIELD_ITEM_DEF_ID],
        sAdminEntEditor[playerid][E_AEE_YIELD_MIN_G],
        sAdminEntEditor[playerid][E_AEE_YIELD_MAX_G]);

    new details[160];
    format(details, sizeof(details), "Updated enterprise #%d (%s) via /editent",
        sAdminEntEditor[playerid][E_AEE_ENT_DB_ID],
        sAdminEntEditor[playerid][E_AEE_NAME]);
    Admin_AuditEnterpriseAction(
        playerid,
        sAdminEntEditor[playerid][E_AEE_ENT_DB_ID],
        "ADMIN_ENT_EDIT",
        sAdminEntEditor[playerid][E_AEE_RESERVE_USD],
        details);
    return 1;
}

static stock Internal_StockInitialEnterpriseGoods(playerid, enterprise_slot)
{
    if (!Enterprise_IsValid(enterprise_slot))
    {
        return 0;
    }

    new const E_ENTERPRISE_TYPE:type = Enterprise_GetType(enterprise_slot);
    if (type != ENTERPRISE_RETAIL_SHOP && type != ENTERPRISE_GAS_STATION)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "[Конструктор підприємств]: Стартова закупівля товарів доступна лише для RETAIL_SHOP та GAS_STATION.");
        return 0;
    }

    new const warehouseSlot = Enterprise_GetWarehouseSlot(enterprise_slot);
    if (!Storage_IsValidSlot(warehouseSlot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Конструктор підприємств]: Слот складу недоступний.");
        return 0;
    }

    new const E_ENTERPRISE_OWNERSHIP:own = Enterprise_GetOwnership(enterprise_slot);
    new const wholesaleCost = (type == ENTERPRISE_GAS_STATION) ? 12000 : 10000;
    if (own != ENTERPRISE_OWN_STATE)
    {
        if (Enterprise_GetReserve(enterprise_slot) < wholesaleCost)
        {
            new msg[192];
            format(msg, sizeof(msg),
                "[Конструктор підприємств]: Для недержавного підприємства потрібно щонайменше $%d у резерві на стартову закупівлю.",
                wholesaleCost);
            SendClientMessage(playerid, COLOR_UI_ERROR, msg);
            return 0;
        }
        Enterprise_TakeReserve(enterprise_slot, wholesaleCost);
        sAdminEntEditor[playerid][E_AEE_RESERVE_USD] = Enterprise_GetReserve(enterprise_slot);
    }

    new outSlot = INVALID_STORAGE_ITEM_SLOT;
    if (type == ENTERPRISE_RETAIL_SHOP)
    {
        Storage_AddItem(warehouseSlot, 61, 50, 0, 100.0, 0, 0, "", outSlot);
        Storage_AddItem(warehouseSlot, 63, 50, 0, 100.0, 0, 0, "", outSlot);
        Storage_AddItem(warehouseSlot, 65, 50, 0, 100.0, 0, 0, "", outSlot);
        Storage_AddItem(warehouseSlot, 58, 40, 0, 100.0, 0, 0, "", outSlot);
        Storage_AddItem(warehouseSlot, 56, 20, 0, 100.0, 0, 0, "", outSlot);
        Storage_AddItem(warehouseSlot, 50, 15, 0, 100.0, 0, 0, "", outSlot);
        Storage_AddItem(warehouseSlot, 52, 30, 0, 100.0, 0, 0, "", outSlot);
        Storage_AddItem(warehouseSlot, 41, 15, 0, 100.0, 0, 0, "", outSlot);
        Storage_AddItem(warehouseSlot, 54, 15, 0, 100.0, 0, 0, "", outSlot);

        Internal_CreateOrUpdateOrder(playerid, enterprise_slot, MARKET_ORDER_SELL_PRODUCT, 61, 15, 500);
        Internal_CreateOrUpdateOrder(playerid, enterprise_slot, MARKET_ORDER_SELL_PRODUCT, 63, 20, 500);
        Internal_CreateOrUpdateOrder(playerid, enterprise_slot, MARKET_ORDER_SELL_PRODUCT, 65, 25, 500);
        Internal_CreateOrUpdateOrder(playerid, enterprise_slot, MARKET_ORDER_SELL_PRODUCT, 58, 35, 400);
        Internal_CreateOrUpdateOrder(playerid, enterprise_slot, MARKET_ORDER_SELL_PRODUCT, 56, 120, 200);
        Internal_CreateOrUpdateOrder(playerid, enterprise_slot, MARKET_ORDER_SELL_PRODUCT, 50, 350, 150);
        Internal_CreateOrUpdateOrder(playerid, enterprise_slot, MARKET_ORDER_SELL_PRODUCT, 52, 50, 300);
        Internal_CreateOrUpdateOrder(playerid, enterprise_slot, MARKET_ORDER_SELL_PRODUCT, 41, 280, 150);
        Internal_CreateOrUpdateOrder(playerid, enterprise_slot, MARKET_ORDER_SELL_PRODUCT, 54, 220, 150);
    }
    else
    {
        Storage_AddItem(warehouseSlot, 48, 40, 0, 100.0, 0, 0, "", outSlot);
        Storage_AddItem(warehouseSlot, 46, 20, 0, 100.0, 0, 0, "", outSlot);
        Storage_AddItem(warehouseSlot, 90, 500, 0, 100.0, 0, 0, "", outSlot);
        Storage_AddItem(warehouseSlot, 61, 40, 0, 100.0, 0, 0, "", outSlot);

        Internal_CreateOrUpdateOrder(playerid, enterprise_slot, MARKET_ORDER_SELL_PRODUCT, 48, 110, 400);
        Internal_CreateOrUpdateOrder(playerid, enterprise_slot, MARKET_ORDER_SELL_PRODUCT, 46, 240, 200);
        Internal_CreateOrUpdateOrder(playerid, enterprise_slot, MARKET_ORDER_SELL_PRODUCT, 61, 15, 400);
        Internal_CreateOrUpdateOrder(playerid, enterprise_slot, MARKET_ORDER_BUY_RAW, 90, 28, 4000);
    }

    new const entDbId = Enterprise_GetDbId(enterprise_slot);
    new details[160];
    format(details, sizeof(details), "Stocked initial retail/fuel goods for Enterprise #%d", entDbId);
    Admin_AuditEnterpriseAction(playerid, entDbId, "ADMIN_ENT_STOCK", wholesaleCost, details);

    SendClientMessage(playerid, COLOR_UI_SUCCESS,
        "[Конструктор підприємств]: Склад заповнено стартовими товарами та налаштовано ордери продажу.");
    return 1;
}

static stock Internal_AddEntInspectorRow(
    playerid,
    body[],
    body_size,
    E_ENT_INSPECTOR_ROW:row_type,
    const param_label[],
    const value_label[],
    const note_label[])
{
    new const idx = sAdminEntInspectorRowCount[playerid];
    if (idx < 0 || idx >= MAX_ENT_INSPECTOR_ROWS)
    {
        return 0;
    }
    sAdminEntInspectorRowMap[playerid][idx] = row_type;
    sAdminEntInspectorRowCount[playerid] = idx + 1;

    new line[224];
    format(line, sizeof(line), "%s\t%s\t%s\n", param_label, value_label, note_label);
    strcat(body, line, body_size);
    return 1;
}

static stock Internal_ShowEntBuilderDialog(playerid)
{
    if (!sAdminEntEditor[playerid][E_AEE_ACTIVE])
    {
        return 0;
    }

    sAdminEntInspectorRowCount[playerid] = 0;

    new typeTitle[32], ownerSummary[64], workModeTitle[48], presetTitle[48], itemTitle[64];
    Enterprise_GetTypeTitleRu(sAdminEntEditor[playerid][E_AEE_TYPE], typeTitle, sizeof(typeTitle));
    Enterprise_GetWorkModeTitle(sAdminEntEditor[playerid][E_AEE_WORK_MODE], workModeTitle, sizeof(workModeTitle));
    Enterprise_GetVisualPresetTitle(sAdminEntEditor[playerid][E_AEE_VISUAL_PRESET], presetTitle, sizeof(presetTitle));

    switch (sAdminEntEditor[playerid][E_AEE_OWNERSHIP])
    {
        case ENTERPRISE_OWN_STATE:
        {
            format(ownerSummary, sizeof(ownerSummary), "ДЕРЖАВНЕ (Орг #%d)",
                (sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID] > 0) ? sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID] : 1);
        }
        case ENTERPRISE_OWN_PRIVATE:
        {
            format(ownerSummary, sizeof(ownerSummary), "ПРИВАТНЕ (Перс #%d)",
                sAdminEntEditor[playerid][E_AEE_OWNER_CHAR_ID]);
        }
        case ENTERPRISE_OWN_ORG_OWNED:
        {
            new orgName[40];
            Organizations_CopyName(sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID], orgName, sizeof(orgName));
            if (orgName[0] != EOS)
                format(ownerSummary, sizeof(ownerSummary), "ОРГАНІЗАЦІЯ (%s #%d)", orgName, sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID]);
            else
                format(ownerSummary, sizeof(ownerSummary), "ОРГАНІЗАЦІЯ (Орг #%d)", sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID]);
        }
        default:
        {
            format(ownerSummary, sizeof(ownerSummary), "ВІЛЬНЕ (Держ. аукціон)");
        }
    }

    new const yieldDef = sAdminEntEditor[playerid][E_AEE_YIELD_ITEM_DEF_ID];
    if (yieldDef > 0 && Item_IsValid(yieldDef))
    {
        Item_GetName(yieldDef, itemTitle, sizeof(itemTitle));
    }
    else
    {
        format(itemTitle, sizeof(itemTitle), "Немає");
    }

    new financeVal[64], wageVal[32], whVal[64], yieldVal[96], durVal[48], cdVal[48], wpVal[48], posVal[64];
    format(financeVal, sizeof(financeVal), "Резерв: $%d | Аукціон: $%d",
        sAdminEntEditor[playerid][E_AEE_RESERVE_USD],
        sAdminEntEditor[playerid][E_AEE_AUCTION_PRICE_USD]);
    format(wageVal, sizeof(wageVal), "$%d / кг", sAdminEntEditor[playerid][E_AEE_WAGE_PER_KG_USD]);
    format(whVal, sizeof(whVal), "%d кг / %d л",
        sAdminEntEditor[playerid][E_AEE_MAX_WEIGHT_G] / 1000,
        sAdminEntEditor[playerid][E_AEE_MAX_VOLUME_ML] / 1000);
    format(yieldVal, sizeof(yieldVal), "%s (#%d) [%d..%d]",
        itemTitle, yieldDef,
        sAdminEntEditor[playerid][E_AEE_YIELD_MIN_G],
        sAdminEntEditor[playerid][E_AEE_YIELD_MAX_G]);
    format(durVal, sizeof(durVal), "%d сек", sAdminEntEditor[playerid][E_AEE_WORK_DURATION_SEC]);
    format(cdVal, sizeof(cdVal), "%d сек", sAdminEntEditor[playerid][E_AEE_NODE_COOLDOWN_SEC]);

    new const wpCount = sAdminEntEditor[playerid][E_AEE_EDIT_MODE]
        ? WorkPoint_CountForEnterprise(sAdminEntEditor[playerid][E_AEE_ENT_DB_ID])
        : 0;
    format(wpVal, sizeof(wpVal), "%d акт. вузлів", wpCount);
    format(posVal, sizeof(posVal), "(%.1f, %.1f, %.1f)",
        sAdminEntEditor[playerid][E_AEE_POS_X],
        sAdminEntEditor[playerid][E_AEE_POS_Y],
        sAdminEntEditor[playerid][E_AEE_POS_Z]);

    static body[3072];
    body[0] = EOS;
    strcat(body, "Параметр\tПоточне значення\tПримітка / Дія\n", sizeof(body));

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_COMMIT,
        "{66CC66}[>>] СТВОРИТИ / ЗБЕРЕГТИ",
        sAdminEntEditor[playerid][E_AEE_EDIT_MODE] ? ("{66CC66}Зберегти зміни та закрити") : ("{66CC66}Створити підприємство і склад"),
        "Зберегти у світ та БД");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_NAME,
        "Назва підприємства",
        sAdminEntEditor[playerid][E_AEE_NAME],
        "Натисніть, щоб змінити назву");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_TYPE,
        "Тип підприємства",
        typeTitle,
        "MINE_ORE, OIL_RIG, SAWMILL, FARM, ...");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_OWNERSHIP,
        "Форма власності",
        ownerSummary,
        "STATE, UNOWNED, PRIVATE, ORG_OWNED");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_FINANCE,
        "Стартовий резерв та аукціон ($ USD)",
        financeVal,
        "Обіговий капітал та ціна аукціону");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_WAGE,
        "Оплата за 1 кг ($ USD)",
        wageVal,
        "Виплата виключно з резерву");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_WAREHOUSE,
        "Макс. вага / об'єм складу",
        whVal,
        "Місткість складу підприємства");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_WORK_MODE,
        "Режим роботи",
        workModeTitle,
        "NONE / INVENTORY / CARRY_PROP");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_VISUAL_PRESET,
        "Маркер та пресет анімації",
        presetTitle,
        "3D пікап, об'єкт та анімація");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_YIELD,
        "Продукція та видобуток",
        yieldVal,
        "ID товару (1..114) та мін..макс од.");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_DURATION,
        "Тривалість роботи (сек)",
        durVal,
        "Час анімації (2..30 сек)");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_NODE_COOLDOWN,
        "Кулдаун робочого вузла (сек)",
        cdVal,
        "Відновлення вузла (5..600 сек)");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_REQUIRE_TOOL,
        "Потрібен інструмент",
        sAdminEntEditor[playerid][E_AEE_REQUIRE_TOOL] ? ("{FFC800}Так (Кайло/Бензопила тощо)") : ("{66CC66}Ні (Голими руками)"),
        "Натисніть, щоб перемкнути");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_WORKPOINTS,
        "{FFC800}[+] Робочі точки (чекпоїнти)",
        wpVal,
        "Режим [Y] або /addworkpoint");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_STOCK_GOODS,
        "{81D4FA}[+] Заповнити стартовий склад",
        sAdminEntEditor[playerid][E_AEE_EDIT_MODE]
            ? ("Натисніть, щоб заповнити")
            : (sAdminEntEditor[playerid][E_AEE_STOCK_INITIAL] ? ("{66CC66}Увімкнено при створенні") : ("Вимкнено")),
        "Для RETAIL_SHOP / GAS_STATION");

    if (sAdminEntEditor[playerid][E_AEE_EDIT_MODE])
    {
        Internal_AddEntInspectorRow(
            playerid, body, sizeof(body), ENT_ROW_RELOCATE_POS,
            "{AED581}[+] Перенести точку складу сюди",
            posVal,
            "Перемістити головну точку до вас");

        Internal_AddEntInspectorRow(
            playerid, body, sizeof(body), ENT_ROW_DELETE_ENT,
            "{FF6666}[X] Видалити підприємство (/delent)",
            "Безповоротне видалення",
            "Видаляє вузли та склад");
    }

    new caption[144];
    if (sAdminEntEditor[playerid][E_AEE_EDIT_MODE])
    {
        format(caption, sizeof(caption),
            "{FFC800}Інспектор підприємства {FFFFFF}| Редагування #%d: %s",
            sAdminEntEditor[playerid][E_AEE_ENT_DB_ID],
            sAdminEntEditor[playerid][E_AEE_NAME]);
    }
    else
    {
        format(caption, sizeof(caption),
            "{FFC800}Конструктор підприємств {FFFFFF}| Нове підприємство (/createent)");
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_ENT_BUILDER_INSPECTOR,
        DIALOG_STYLE_TABLIST_HEADERS,
        caption,
        body,
        "Обрати",
        "Закрити");
    return 1;
}

static stock Internal_FinalizeCreateEnterprise(playerid, bool:closeAfter = true)
{
    if (!sAdminEntEditor[playerid][E_AEE_ACTIVE])
    {
        return INVALID_ENTERPRISE_ID;
    }

    if (sAdminEntEditor[playerid][E_AEE_EDIT_MODE])
    {
        Internal_SyncEditSessionToEnterprise(playerid);
        new const existingSlot = sAdminEntEditor[playerid][E_AEE_ENT_SLOT];
        if (closeAfter)
        {
            SendClientMessage(playerid, COLOR_UI_SUCCESS,
                "[Конструктор підприємств]: Параметри підприємства та робочої зони збережено.");
            Internal_ResetAdminEntEditor(playerid);
        }
        return existingSlot;
    }

    new const slotId = Enterprise_CreateDynamic(
        sAdminEntEditor[playerid][E_AEE_NAME],
        sAdminEntEditor[playerid][E_AEE_TYPE],
        sAdminEntEditor[playerid][E_AEE_OWNERSHIP],
        sAdminEntEditor[playerid][E_AEE_OWNER_CHAR_ID],
        sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID],
        sAdminEntEditor[playerid][E_AEE_RESERVE_USD],
        sAdminEntEditor[playerid][E_AEE_WAGE_PER_KG_USD],
        sAdminEntEditor[playerid][E_AEE_AUCTION_PRICE_USD],
        sAdminEntEditor[playerid][E_AEE_MAX_WEIGHT_G],
        sAdminEntEditor[playerid][E_AEE_MAX_VOLUME_ML],
        sAdminEntEditor[playerid][E_AEE_POS_X],
        sAdminEntEditor[playerid][E_AEE_POS_Y],
        sAdminEntEditor[playerid][E_AEE_POS_Z],
        sAdminEntEditor[playerid][E_AEE_WORK_MODE],
        sAdminEntEditor[playerid][E_AEE_VISUAL_PRESET],
        sAdminEntEditor[playerid][E_AEE_REQUIRE_TOOL],
        sAdminEntEditor[playerid][E_AEE_WORK_DURATION_SEC],
        sAdminEntEditor[playerid][E_AEE_YIELD_ITEM_DEF_ID],
        sAdminEntEditor[playerid][E_AEE_YIELD_MIN_G],
        sAdminEntEditor[playerid][E_AEE_YIELD_MAX_G]);

    if (slotId == INVALID_ENTERPRISE_ID)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Конструктор підприємств]: Не вдалося створити підприємство (ліміт MAX_ENTERPRISES або сховищ).");
        return INVALID_ENTERPRISE_ID;
    }

    new const entDbId = Enterprise_GetDbId(slotId);
    sAdminEntEditor[playerid][E_AEE_EDIT_MODE] = true;
    sAdminEntEditor[playerid][E_AEE_ENT_SLOT] = slotId;
    sAdminEntEditor[playerid][E_AEE_ENT_DB_ID] = entDbId;

    if (sAdminEntEditor[playerid][E_AEE_STOCK_INITIAL])
    {
        Internal_StockInitialEnterpriseGoods(playerid, slotId);
    }

    new typeTitle[32], msg[256], details[160];
    Enterprise_GetTypeTitleRu(sAdminEntEditor[playerid][E_AEE_TYPE], typeTitle, sizeof(typeTitle));
    format(msg, sizeof(msg),
        "[Конструктор підприємств]: Створено %s #%d \"%s\" (Склад #%d | Резерв: $%d | Оплата: $%d/кг).",
        typeTitle,
        entDbId,
        sAdminEntEditor[playerid][E_AEE_NAME],
        Enterprise_GetWarehouseDbId(slotId),
        sAdminEntEditor[playerid][E_AEE_RESERVE_USD],
        sAdminEntEditor[playerid][E_AEE_WAGE_PER_KG_USD]);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    format(details, sizeof(details), "Created enterprise #%d (%s - %s)",
        entDbId, typeTitle, sAdminEntEditor[playerid][E_AEE_NAME]);
    Admin_AuditEnterpriseAction(playerid, entDbId, "ADMIN_ENT_CREATE",
        sAdminEntEditor[playerid][E_AEE_RESERVE_USD], details);

    if (closeAfter)
    {
        Internal_ResetAdminEntEditor(playerid);
    }
    return slotId;
}

static stock Internal_ShowWorkPointsManager(playerid)
{
    if (!sAdminEntEditor[playerid][E_AEE_ACTIVE])
    {
        return 0;
    }
    if (!sAdminEntEditor[playerid][E_AEE_EDIT_MODE])
    {
        if (Internal_FinalizeCreateEnterprise(playerid, false) == INVALID_ENTERPRISE_ID)
        {
            return 0;
        }
    }

    new const entDbId = sAdminEntEditor[playerid][E_AEE_ENT_DB_ID];
    sAdminEntWpCount[playerid] = 0;

    static body[3072];
    body[0] = EOS;
    strcat(body, "Дія / Вузол\tКоординати / Статус\tКулдаун / Підказка\n", sizeof(body));

    sAdminEntWpMap[playerid][sAdminEntWpCount[playerid]++] = ENT_WP_ROW_INTERACTIVE_MODE;
    strcat(body, "{66CC66}[+] Інтерактивний режим розміщення\t{FFFFFF}Біжіть та тисніть [Y] (/act)\t{66CC66}Або /addworkpoint\n", sizeof(body));

    sAdminEntWpMap[playerid][sAdminEntWpCount[playerid]++] = ENT_WP_ROW_ADD_HERE;
    strcat(body, "{81D4FA}[+] Поставити вузол тут\t{FFFFFF}Додати 1 вузол на поточній позиції\t{81D4FA}Миттєво\n", sizeof(body));

    sAdminEntWpMap[playerid][sAdminEntWpCount[playerid]++] = ENT_WP_ROW_DEL_NEAREST;
    strcat(body, "{FFB74D}[-] Видалити найближчий вузол\t{FFFFFF}У межах 5 м (/delworkpoint)\t{FFB74D}Видаляє найближчий\n", sizeof(body));

    sAdminEntWpMap[playerid][sAdminEntWpCount[playerid]++] = ENT_WP_ROW_SET_COOLDOWN;
    new cdLine[192];
    format(cdLine, sizeof(cdLine),
        "{81D4FA}[~] Задати кулдаун вузлів (сек)\t{FFFFFF}Поточний: %d сек\t{81D4FA}Для всіх вузлів (5..600с)\n",
        sAdminEntEditor[playerid][E_AEE_NODE_COOLDOWN_SEC]);
    strcat(body, cdLine, sizeof(body));

    sAdminEntWpMap[playerid][sAdminEntWpCount[playerid]++] = ENT_WP_ROW_CLEAR_ALL;
    strcat(body, "{FF6666}[-] Очистити всі вузли\t{FFFFFF}Видалити всі вузли цього об'єкта\t{FF6666}Скинути зону\n", sizeof(body));

    new orderIdx = 0;
    while (sAdminEntWpCount[playerid] < MAX_ECONOMY_DIALOG_ROWS)
    {
        new const wpSlot = WorkPoint_GetSlotByEnterpriseAndOrder(entDbId, orderIdx);
        if (wpSlot == INVALID_WORK_POINT_SLOT)
        {
            break;
        }
        orderIdx++;

        new wpDbId, wpEntId, nodeIdx, cdSec, interior, vw;
        new Float:wx, Float:wy, Float:wz;
        WorkPoint_GetInfo(wpSlot, wpDbId, wpEntId, nodeIdx, cdSec);
        WorkPoint_GetPos(wpSlot, wx, wy, wz, interior, vw);

        new line[192];
        format(line, sizeof(line),
            "Вузол #%d (DB #%d)\t(%.1f, %.1f, %.1f)\t%d сек [Клік - видалити]\n",
            nodeIdx, wpDbId, wx, wy, wz, cdSec);
        strcat(body, line, sizeof(body));
        sAdminEntWpMap[playerid][sAdminEntWpCount[playerid]++] = wpSlot;
    }

    new title[144];
    format(title, sizeof(title),
        "{FFC800}Робочі вузли {FFFFFF}| Підприємство #%d: %s (%d вузлів)",
        entDbId, sAdminEntEditor[playerid][E_AEE_NAME], orderIdx);

    ShowPlayerDialog(
        playerid,
        DIALOG_ENT_BUILDER_WORKPOINTS,
        DIALOG_STYLE_TABLIST_HEADERS,
        title,
        body,
        "Обрати",
        "Назад");
    return 1;
}

static stock Internal_DeleteEnterpriseOrders(enterprise_slot)
{
    if (!Enterprise_IsValid(enterprise_slot))
    {
        return 0;
    }
    new const entDbId = Enterprise_GetDbId(enterprise_slot);
    for (new i = 0; i < MAX_MARKET_ORDERS; i++)
    {
        if (sMarketOrders[i][E_ORDER_VALID] &&
            sMarketOrders[i][E_ORDER_ENTERPRISE_ID] == enterprise_slot)
        {
            Internal_ResetMarketOrder(i);
            Iter_Remove(MarketOrderIter, i);
        }
    }
    if (DB_IsConnected() && entDbId > 0)
    {
        new payload[96];
        format(payload, sizeof(payload), "{\"enterprise_id\":%d}", entDbId);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/economy/orders/delete", payload);
    }
    return 1;
}

static stock bool:Internal_DeleteEnterpriseBySlot(playerid, enterprise_slot)
{
    if (!Enterprise_IsValid(enterprise_slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Конструктор підприємств]: Підприємство не знайдено.");
        return false;
    }

    new const entDbId = Enterprise_GetDbId(enterprise_slot);
    new entName[64];
    Enterprise_GetName(enterprise_slot, entName, sizeof(entName));

    Internal_DeleteEnterpriseOrders(enterprise_slot);
    Enterprise_DeleteDynamic(enterprise_slot);

    if (sAdminEntEditor[playerid][E_AEE_ACTIVE] &&
        sAdminEntEditor[playerid][E_AEE_ENT_DB_ID] == entDbId)
    {
        Internal_ResetAdminEntEditor(playerid);
    }

    new msg[192], details[160];
    format(msg, sizeof(msg),
        "[Конструктор підприємств]: Видалено підприємство #%d (\"%s\"), його склад та всі робочі вузли.",
        entDbId, entName);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    format(details, sizeof(details), "Deleted enterprise #%d (%s)", entDbId, entName);
    Admin_AuditEnterpriseAction(playerid, entDbId, "ADMIN_ENT_DELETE", entDbId, details);
    return true;
}

stock bool:Economy_IsAdminPlacingWorkNodes(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return false;
    }
    return (sAdminEntEditor[playerid][E_AEE_ACTIVE] &&
            sAdminEntEditor[playerid][E_AEE_PLACEMENT_MODE] &&
            sAdminEntEditor[playerid][E_AEE_ENT_DB_ID] > 0);
}

stock Economy_PlaceWorkNodeAtPlayer(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        return 0;
    }
    if (!Admin_CheckEntEditPerm(playerid, "ADMIN_WORKPOINT_ADD"))
    {
        return 0;
    }

    new entDbId = 0;
    if (sAdminEntEditor[playerid][E_AEE_ACTIVE] && sAdminEntEditor[playerid][E_AEE_ENT_DB_ID] > 0)
    {
        entDbId = sAdminEntEditor[playerid][E_AEE_ENT_DB_ID];
    }
    else
    {
        new const nearEnt = Enterprise_FindNearest(playerid, 100.0);
        if (Enterprise_IsValid(nearEnt))
        {
            entDbId = Enterprise_GetDbId(nearEnt);
        }
    }

    if (entDbId <= 0 || Enterprise_FindByDbId(entDbId) == INVALID_ENTERPRISE_ID)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Редактор робочої зони]: Спершу відкрийте /editent [id] або підійдіть у межах 100 м до підприємства.");
        return 0;
    }

    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);

    new nodeCooldownSec = 30;
    if (sAdminEntEditor[playerid][E_AEE_ACTIVE] && sAdminEntEditor[playerid][E_AEE_NODE_COOLDOWN_SEC] >= 5)
    {
        nodeCooldownSec = sAdminEntEditor[playerid][E_AEE_NODE_COOLDOWN_SEC];
    }
    else
    {
        nodeCooldownSec = WorkPoint_GetEnterpriseCooldown(entDbId);
    }

    new const wpSlot = WorkPoint_AddNode(
        entDbId,
        px, py, pz,
        GetPlayerInterior(playerid),
        GetPlayerVirtualWorld(playerid),
        nodeCooldownSec);

    if (wpSlot == INVALID_WORK_POINT_SLOT)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Редактор робочої зони]: Не вдалося додати вузол (досягнуто ліміту MAX_ENTERPRISE_WORK_POINTS).");
        return 0;
    }

    new wpDbId, wpEntId, nodeIdx, cdSec;
    WorkPoint_GetInfo(wpSlot, wpDbId, wpEntId, nodeIdx, cdSec);

    new entName[64], msg[224], details[160];
    Enterprise_GetNameByDbId(entDbId, entName, sizeof(entName));
    format(msg, sizeof(msg),
        "[Редактор робочої зони]: Поставлено вузол #%d (DB #%d) для \"%s\" (#%d) у (%.2f, %.2f, %.2f). [Y] - далі, /enteditdone - готово.",
        nodeIdx, wpDbId, entName, entDbId, px, py, pz);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    GameTextForPlayer(playerid, "~g~+ РОБОЧИЙ ВУЗОЛ ДОДАНО", 1800, 3);

    format(details, sizeof(details), "Added work point #%d (node #%d) for enterprise #%d",
        wpDbId, nodeIdx, entDbId);
    Admin_AuditEnterpriseAction(playerid, entDbId, "ADMIN_WORKPOINT_ADD", nodeIdx, details);
    return 1;
}

stock Economy_OpenAdminCreateConstructor(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        return 0;
    }
    if (!Admin_CheckEntCreatePerm(playerid, "ADMIN_ENT_CREATE"))
    {
        return 0;
    }

    Internal_ResetAdminEntEditor(playerid);
    sAdminEntEditor[playerid][E_AEE_ACTIVE] = true;
    sAdminEntEditor[playerid][E_AEE_EDIT_MODE] = false;
    sAdminEntEditor[playerid][E_AEE_PLACEMENT_MODE] = false;
    GetPlayerPos(
        playerid,
        sAdminEntEditor[playerid][E_AEE_POS_X],
        sAdminEntEditor[playerid][E_AEE_POS_Y],
        sAdminEntEditor[playerid][E_AEE_POS_Z]);

    Internal_ShowEntBuilderDialog(playerid);
    return 1;
}

stock Economy_OpenAdminEditBrowser(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        return 0;
    }
    if (!Admin_CheckEntEditPerm(playerid, "ADMIN_ENT_EDIT"))
    {
        return 0;
    }

    sAdminEntListCount[playerid] = 0;
    static body[3584];
    body[0] = EOS;
    strcat(body, "ID та назва підприємства\tТип та режим\tВузли / Резерв\n", sizeof(body));

    sAdminEntListMap[playerid][sAdminEntListCount[playerid]++] = ENT_SELECT_ROW_CREATE_NEW;
    strcat(body, "{66CC66}[+] Створити нове підприємство тут (/createent)\t{FFFFFF}Конструктор на поточній позиції\t{66CC66}Новий об'єкт\n", sizeof(body));

    new const total = Enterprise_GetCount();
    for (new idx = 0; idx < total && sAdminEntListCount[playerid] < MAX_ECONOMY_DIALOG_ROWS; idx++)
    {
        new const dbId = Enterprise_GetDbIdByIndex(idx);
        new const slot = Enterprise_FindByDbId(dbId);
        if (!Enterprise_IsValid(slot))
        {
            continue;
        }

        new name[64], typeTitle[32], modeStr[20];
        Enterprise_GetName(slot, name, sizeof(name));
        Enterprise_GetTypeTitleRu(Enterprise_GetType(slot), typeTitle, sizeof(typeTitle));
        switch (Enterprise_GetWorkMode(slot))
        {
            case ENT_WORK_INVENTORY:  format(modeStr, sizeof(modeStr), "INVENTORY");
            case ENT_WORK_CARRY_PROP: format(modeStr, sizeof(modeStr), "CARRY_PROP");
            default:                  format(modeStr, sizeof(modeStr), "NONE");
        }

        new line[192];
        format(line, sizeof(line),
            "#%d %s\t%s (%s)\t%d вузл. | $%d\n",
            dbId, name, typeTitle, modeStr,
            WorkPoint_CountForEnterprise(dbId),
            Enterprise_GetReserve(slot));
        strcat(body, line, sizeof(body));
        sAdminEntListMap[playerid][sAdminEntListCount[playerid]++] = slot;
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_ENT_BUILDER_SELECT_ENT,
        DIALOG_STYLE_TABLIST_HEADERS,
        "{FFC800}Конструктор підприємств {FFFFFF}| Оберіть підприємство",
        body,
        "Відкрити",
        "Закрити");
    return 1;
}

CMD:createent(playerid, params[])
{
    #pragma unused params
    Economy_OpenAdminCreateConstructor(playerid);
    return 1;
}
alias:createent("newent", "addent");

CMD:editent(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Admin_CheckEntEditPerm(playerid, "ADMIN_ENT_EDIT"))
    {
        return 1;
    }

    if (sAdminEntEditor[playerid][E_AEE_ACTIVE] &&
        sAdminEntEditor[playerid][E_AEE_PLACEMENT_MODE] &&
        params[0] == EOS)
    {
        sAdminEntEditor[playerid][E_AEE_PLACEMENT_MODE] = false;
        Internal_ShowEntBuilderDialog(playerid);
        return 1;
    }

    new entDbId = strval(params);
    new entSlot = INVALID_ENTERPRISE_ID;
    if (entDbId > 0)
    {
        entSlot = Enterprise_FindByDbId(entDbId);
        if (!Enterprise_IsValid(entSlot))
        {
            SendClientMessage(playerid, COLOR_UI_ERROR, "[Конструктор підприємств]: Підприємство з таким DB ID не знайдено.");
            return 1;
        }
    }
    else
    {
        entSlot = Enterprise_FindNearest(playerid, 25.0);
        if (entSlot == INVALID_ENTERPRISE_ID)
        {
            Economy_OpenAdminEditBrowser(playerid);
            return 1;
        }
    }

    Internal_LoadEnterpriseIntoEditor(playerid, entSlot);
    Internal_ShowEntBuilderDialog(playerid);
    return 1;
}
alias:editent("entedit");

CMD:delent(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Admin_CheckEntEditPerm(playerid, "ADMIN_ENT_DELETE"))
    {
        return 1;
    }

    new const entDbId = strval(params);
    new entSlot = INVALID_ENTERPRISE_ID;
    if (entDbId > 0)
    {
        entSlot = Enterprise_FindByDbId(entDbId);
    }
    else
    {
        entSlot = Enterprise_FindNearest(playerid, 10.0);
    }

    if (!Enterprise_IsValid(entSlot))
    {
        SendClientMessage(playerid, COLOR_UI_INFO,
            "Використання: /delent [id_підприємства] (або підійдіть у межах 10 м до точки складу).");
        return 1;
    }

    Internal_DeleteEnterpriseBySlot(playerid, entSlot);
    return 1;
}
alias:delent("removeent", "deleteent");

CMD:addworkpoint(playerid, params[])
{
    #pragma unused params
    Economy_PlaceWorkNodeAtPlayer(playerid);
    return 1;
}
alias:addworkpoint("addwp", "addworknode");

CMD:delworkpoint(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Admin_CheckEntEditPerm(playerid, "ADMIN_WORKPOINT_DELETE"))
    {
        return 1;
    }

    new wpSlot = INVALID_WORK_POINT_SLOT;
    new const argId = strval(params);
    if (argId > 0)
    {
        for (new i = 0; i < MAX_ENTERPRISE_WORK_POINTS; i++)
        {
            new dbId, entId, nodeIdx, cdSec;
            if (WorkPoint_GetInfo(i, dbId, entId, nodeIdx, cdSec) && dbId == argId)
            {
                wpSlot = i;
                break;
            }
        }
    }
    else
    {
        wpSlot = WorkPoint_FindNearest(playerid, 6.0);
    }

    if (wpSlot == INVALID_WORK_POINT_SLOT)
    {
        SendClientMessage(playerid, COLOR_UI_INFO,
            "Використання: /delworkpoint [id_вузла] (або підійдіть у межах 6 м до робочого вузла).");
        return 1;
    }

    new dbId, entDbId, nodeIdx, cdSec;
    WorkPoint_GetInfo(wpSlot, dbId, entDbId, nodeIdx, cdSec);
    if (WorkPoint_DeleteNode(wpSlot))
    {
        new msg[160], details[144];
        format(msg, sizeof(msg),
            "[Редактор робочої зони]: Видалено робочий вузол #%d (DB #%d) з підприємства #%d.",
            nodeIdx, dbId, entDbId);
        SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

        format(details, sizeof(details), "Deleted work point #%d (node #%d) from enterprise #%d",
            dbId, nodeIdx, entDbId);
        Admin_AuditEnterpriseAction(playerid, entDbId, "ADMIN_WORKPOINT_DELETE", nodeIdx, details);
    }
    return 1;
}
alias:delworkpoint("delwp", "removeworkpoint");

CMD:enteditdone(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!sAdminEntEditor[playerid][E_AEE_ACTIVE])
    {
        SendClientMessage(playerid, COLOR_UI_INFO,
            "[Редактор робочої зони]: У вас немає активної сесії редактора. Використовуйте /editent або /createent.");
        return 1;
    }
    sAdminEntEditor[playerid][E_AEE_PLACEMENT_MODE] = false;
    Internal_ShowEntBuilderDialog(playerid);
    return 1;
}
alias:enteditdone("doneworkpoints", "wpfinish");

static stock Internal_HandleEntBuilderDialog(playerid, dialogid, response, listitem, const inputtext[])
{

    switch (dialogid)
    {
        case DIALOG_ENT_BUILDER_SELECT_ENT:
        {
            if (!response || listitem < 0 || listitem >= sAdminEntListCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new const mapped = sAdminEntListMap[playerid][listitem];
            if (mapped == ENT_SELECT_ROW_CREATE_NEW)
            {
                Economy_OpenAdminCreateConstructor(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!Enterprise_IsValid(mapped))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            Internal_LoadEnterpriseIntoEditor(playerid, mapped);
            Internal_ShowEntBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ENT_BUILDER_INSPECTOR:
        {
            if (!response)
            {
                if (!sAdminEntEditor[playerid][E_AEE_PLACEMENT_MODE])
                {
                    Internal_ResetAdminEntEditor(playerid);
                }
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sAdminEntInspectorRowCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            switch (sAdminEntInspectorRowMap[playerid][listitem])
            {
                case ENT_ROW_COMMIT:
                {
                    Internal_FinalizeCreateEnterprise(playerid, true);
                }
                case ENT_ROW_NAME:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_NAME,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Назва підприємства",
                        "Введіть відображувану назву підприємства (3..60 символів, напр. \"Кар'єр Гантер\"):",
                        "Зберегти",
                        "Назад");
                }
                case ENT_ROW_TYPE:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_TYPE,
                        DIALOG_STYLE_LIST,
                        "{FFC800}Оберіть тип підприємства",
                        "1. MINE_ORE (Залізорудний кар'єр)\n" \
                        "2. OIL_RIG (Нафтова свердловина)\n" \
                        "3. SAWMILL (Лісопилка та лісозаготівля)\n" \
                        "4. FARM (Ферма та зернові культури)\n" \
                        "5. REFINERY (Нафтопереробний завод)\n" \
                        "6. METALLURGY (Металургійний комбінат)\n" \
                        "7. FACTORY (Промисловий завод)\n" \
                        "8. RETAIL_SHOP (Магазин 24/7 / Супермаркет)\n" \
                        "9. GAS_STATION (Автозаправна станція)\n" \
                        "10. CHOP_SHOP (Підпільна розбірка авто)\n" \
                        "11. WORKBENCH_CHEM (Хімічна лабораторія)",
                        "Обрати",
                        "Назад");
                }
                case ENT_ROW_OWNERSHIP:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_OWNERSHIP,
                        DIALOG_STYLE_LIST,
                        "{FFC800}Оберіть форму власності",
                        "1. STATE (Державна власність)\n" \
                        "2. UNOWNED (Доступне на державному аукціоні)\n" \
                        "3. PRIVATE (Приватна власність за ID персонажа)\n" \
                        "4. ORG_OWNED (Власність організації за ID)",
                        "Обрати",
                        "Назад");
                }
                case ENT_ROW_FINANCE:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_FINANCE,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Резерв та ціна аукціону ($ USD)",
                        "Введіть початковий резерв (USD) і за бажанням ціну аукціону через пробіл\n(Приклад: 50000 250000):",
                        "Зберегти",
                        "Назад");
                }
                case ENT_ROW_WAGE:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_WAGE,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Оплата працівнику за 1 кг ($ USD)",
                        "Введіть відрядну оплату в цілих USD за 1 кг зданої сировини (1..1000, за замовч.: 8):",
                        "Зберегти",
                        "Назад");
                }
                case ENT_ROW_WAREHOUSE:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_WAREHOUSE,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Макс. вага (кг) та об'єм (л) складу",
                        "Введіть макс. вагу в кг та макс. об'єм у л через пробіл\n(Приклад: 500000 500000):",
                        "Зберегти",
                        "Назад");
                }
                case ENT_ROW_WORK_MODE:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_WORK_MODE,
                        DIALOG_STYLE_LIST,
                        "{FFC800}Оберіть режим видобутку",
                        "1. NONE (Без ручних вузлів видобутку)\n" \
                        "2. INVENTORY (Видобуток одразу в інвентар з урахуванням ваги)\n" \
                        "3. CARRY_PROP (Перенесення 3D-вантажу в руках без спринту/стрибків до чекпоїнта)",
                        "Обрати",
                        "Назад");
                }
                case ENT_ROW_VISUAL_PRESET:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_PRESET,
                        DIALOG_STYLE_LIST,
                        "{FFC800}Оберіть маркер та пресет анімації",
                        "1. Руда / Камінь (Анімація кайла + об'єкт каменя)\n" \
                        "2. Ліс / Колода (Анімація рубки + об'єкт колоди)\n" \
                        "3. Сіно / Зерно (Анімація жнив + мішок зерна)\n" \
                        "4. Нафта / Каністра (Анімація обслуговування + каністра)\n" \
                        "5. Промисловий ящик / Деталі (Анімація вантажу + ящик)",
                        "Обрати",
                        "Назад");
                }
                case ENT_ROW_YIELD:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_YIELD,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}ID продукції та обсяг видобутку (мін макс)",
                        "Введіть ID товару (1..114, напр. 77=Залізна руда, 76=Сира нафта, 78=Колода, 80=Зерно)\nта мін і макс кількість через пробіл (Приклад: 77 10 20):",
                        "Зберегти",
                        "Назад");
                }
                case ENT_ROW_DURATION:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_DURATION,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Тривалість роботи (2..30 сек)",
                        "Введіть тривалість робочої анімації в секундах (2..30, за замовч.: 5):",
                        "Зберегти",
                        "Назад");
                }
                case ENT_ROW_NODE_COOLDOWN:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_COOLDOWN,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Кулдаун робочого вузла (5..600 сек)",
                        "Введіть час відновлення вузла в секундах після видобутку (5..600, за замовч.: 30 або 60):",
                        "Зберегти",
                        "Назад");
                }
                case ENT_ROW_REQUIRE_TOOL:
                {
                    sAdminEntEditor[playerid][E_AEE_REQUIRE_TOOL] = !sAdminEntEditor[playerid][E_AEE_REQUIRE_TOOL];
                    Internal_SyncEditSessionToEnterprise(playerid);
                    Internal_ShowEntBuilderDialog(playerid);
                }
                case ENT_ROW_WORKPOINTS:
                {
                    Internal_ShowWorkPointsManager(playerid);
                }
                case ENT_ROW_STOCK_GOODS:
                {
                    if (sAdminEntEditor[playerid][E_AEE_EDIT_MODE])
                    {
                        Internal_StockInitialEnterpriseGoods(playerid, sAdminEntEditor[playerid][E_AEE_ENT_SLOT]);
                    }
                    else
                    {
                        sAdminEntEditor[playerid][E_AEE_STOCK_INITIAL] = !sAdminEntEditor[playerid][E_AEE_STOCK_INITIAL];
                    }
                    Internal_ShowEntBuilderDialog(playerid);
                }
                case ENT_ROW_RELOCATE_POS:
                {
                    GetPlayerPos(
                        playerid,
                        sAdminEntEditor[playerid][E_AEE_POS_X],
                        sAdminEntEditor[playerid][E_AEE_POS_Y],
                        sAdminEntEditor[playerid][E_AEE_POS_Z]);
                    Internal_SyncEditSessionToEnterprise(playerid);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS,
                        "[Конструктор підприємств]: Головну точку складу/здачі перенесено на вашу позицію.");
                    Internal_ShowEntBuilderDialog(playerid);
                }
                case ENT_ROW_DELETE_ENT:
                {
                    if (sAdminEntEditor[playerid][E_AEE_EDIT_MODE])
                    {
                        Internal_DeleteEnterpriseBySlot(playerid, sAdminEntEditor[playerid][E_AEE_ENT_SLOT]);
                    }
                }
                default:
                {
                    Internal_ShowEntBuilderDialog(playerid);
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ENT_BUILDER_NAME:
        {
            if (response)
            {
                new const len = strlen(inputtext);
                if (len < 3 || len > 60)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Назва підприємства має містити від 3 до 60 символів.");
                }
                else
                {
                    format(sAdminEntEditor[playerid][E_AEE_NAME], 64, "%s", inputtext);
                    Internal_SyncEditSessionToEnterprise(playerid);
                }
            }
            Internal_ShowEntBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ENT_BUILDER_TYPE:
        {
            if (response && listitem >= 0 && listitem < 11)
            {
                new const E_ENTERPRISE_TYPE:newType = E_ENTERPRISE_TYPE:(listitem + 1);
                Internal_ApplyTypeDefaultsToEditor(playerid, newType);
                Internal_SyncEditSessionToEnterprise(playerid);
            }
            Internal_ShowEntBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ENT_BUILDER_OWNERSHIP:
        {
            if (!response)
            {
                Internal_ShowEntBuilderDialog(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            switch (listitem)
            {
                case 0:
                {
                    sAdminEntEditor[playerid][E_AEE_OWNERSHIP] = ENTERPRISE_OWN_STATE;
                    sAdminEntEditor[playerid][E_AEE_OWNER_CHAR_ID] = 0;
                    sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID] = 1;
                    Internal_SyncEditSessionToEnterprise(playerid);
                    Internal_ShowEntBuilderDialog(playerid);
                }
                case 1:
                {
                    sAdminEntEditor[playerid][E_AEE_OWNERSHIP] = ENTERPRISE_OWN_UNOWNED;
                    sAdminEntEditor[playerid][E_AEE_OWNER_CHAR_ID] = 0;
                    sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID] = 0;
                    if (sAdminEntEditor[playerid][E_AEE_AUCTION_PRICE_USD] <= 0)
                    {
                        sAdminEntEditor[playerid][E_AEE_AUCTION_PRICE_USD] = 250000;
                    }
                    Internal_SyncEditSessionToEnterprise(playerid);
                    Internal_ShowEntBuilderDialog(playerid);
                }
                case 2:
                {
                    sAdminEntEditor[playerid][E_AEE_OWNERSHIP] = ENTERPRISE_OWN_PRIVATE;
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_OWNER_ID,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Призначити приватного власника (ID гравця)",
                        "Введіть ID гравця в мережі (від 0), якому передається бізнес:",
                        "Призначити",
                        "Назад");
                }
                case 3:
                {
                    sAdminEntEditor[playerid][E_AEE_OWNERSHIP] = ENTERPRISE_OWN_ORG_OWNED;
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_OWNER_ID,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Призначити організацію-власника (Org DB ID)",
                        "Введіть ID організації (1=GOV, 2=LSPD, 16=Grove, 17=Ballas, 20=Triads, 21=Mafia тощо):",
                        "Призначити",
                        "Назад");
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ENT_BUILDER_OWNER_ID:
        {
            if (response)
            {
                new const targetId = strval(inputtext);
                if (sAdminEntEditor[playerid][E_AEE_OWNERSHIP] == ENTERPRISE_OWN_ORG_OWNED)
                {
                    if (targetId <= 0 || !Organizations_IsValidId(targetId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Невірний ID організації.");
                        sAdminEntEditor[playerid][E_AEE_OWNERSHIP] = ENTERPRISE_OWN_STATE;
                        sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID] = 1;
                    }
                    else
                    {
                        sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID] = targetId;
                        sAdminEntEditor[playerid][E_AEE_OWNER_CHAR_ID] = 0;
                        Internal_SyncEditSessionToEnterprise(playerid);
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
                            "ENTERPRISE_OWNER",
                            sAdminEntEditor[playerid][E_AEE_ENT_DB_ID],
                            targetId,
                            "Rejected invalid/offline private owner ID in /editent");
                        sAdminEntEditor[playerid][E_AEE_OWNERSHIP] = ENTERPRISE_OWN_STATE;
                    }
                    else
                    {
                        new const resolvedCharId = Character_GetId(targetId);
                        sAdminEntEditor[playerid][E_AEE_OWNER_CHAR_ID] = resolvedCharId;
                        sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID] = 0;
                        Internal_SyncEditSessionToEnterprise(playerid);
                        Audit_Log(
                            Character_GetId(playerid),
                            "PROP_SET_OWNER",
                            "ADMIN",
                            "ENTERPRISE_OWNER",
                            sAdminEntEditor[playerid][E_AEE_ENT_DB_ID],
                            resolvedCharId,
                            "Assigned private enterprise owner via /editent");
                        new okMsg[144], targetName[MAX_PLAYER_NAME];
                        GetPlayerName(targetId, targetName, sizeof(targetName));
                        format(okMsg, sizeof(okMsg),
                            "[Конструктор підприємств]: Приватним власником призначено %s [ID %d, Перс #%d].",
                            targetName, targetId, resolvedCharId);
                        SendClientMessage(playerid, COLOR_UI_SUCCESS, okMsg);
                    }
                }
            }
            Internal_ShowEntBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ENT_BUILDER_FINANCE:
        {
            if (response)
            {
                new reserveUsd = 0, auctionUsd = sAdminEntEditor[playerid][E_AEE_AUCTION_PRICE_USD];
                new spaceIdx = -1;
                for (new i = 0, len = strlen(inputtext); i < len; i++)
                {
                    if (inputtext[i] == ' ')
                    {
                        spaceIdx = i;
                        break;
                    }
                }
                reserveUsd = strval(inputtext);
                if (spaceIdx > 0)
                {
                    auctionUsd = strval(inputtext[spaceIdx + 1]);
                }
                if (reserveUsd < 0 || reserveUsd > 500000000 || auctionUsd < 0 || auctionUsd > 500000000)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Резерв та ціна аукціону мають бути від 0 до $500,000,000.");
                }
                else
                {
                    sAdminEntEditor[playerid][E_AEE_RESERVE_USD] = reserveUsd;
                    sAdminEntEditor[playerid][E_AEE_AUCTION_PRICE_USD] = auctionUsd;
                    Internal_SyncEditSessionToEnterprise(playerid);
                }
            }
            Internal_ShowEntBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ENT_BUILDER_WAGE:
        {
            if (response)
            {
                new const wage = strval(inputtext);
                if (wage < 1 || wage > 1000)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Оплата за 1 кг має бути від $1 до $1,000.");
                }
                else
                {
                    sAdminEntEditor[playerid][E_AEE_WAGE_PER_KG_USD] = wage;
                    Internal_SyncEditSessionToEnterprise(playerid);
                }
            }
            Internal_ShowEntBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ENT_BUILDER_WAREHOUSE:
        {
            if (response)
            {
                new weightKg = 0, volumeL = 0;
                new spaceIdx = -1;
                for (new i = 0, len = strlen(inputtext); i < len; i++)
                {
                    if (inputtext[i] == ' ')
                    {
                        spaceIdx = i;
                        break;
                    }
                }
                weightKg = strval(inputtext);
                if (spaceIdx > 0)
                {
                    volumeL = strval(inputtext[spaceIdx + 1]);
                }
                else
                {
                    volumeL = weightKg;
                }
                if (weightKg < 100 || weightKg > 2000000 || volumeL < 100 || volumeL > 2000000)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Ліміти складу мають бути від 100 до 2,000,000 кг/л.");
                }
                else
                {
                    sAdminEntEditor[playerid][E_AEE_MAX_WEIGHT_G] = weightKg * 1000;
                    sAdminEntEditor[playerid][E_AEE_MAX_VOLUME_ML] = volumeL * 1000;
                    Internal_SyncEditSessionToEnterprise(playerid);
                }
            }
            Internal_ShowEntBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ENT_BUILDER_WORK_MODE:
        {
            if (response && listitem >= 0 && listitem <= 2)
            {
                sAdminEntEditor[playerid][E_AEE_WORK_MODE] = E_ENTERPRISE_WORK_MODE:listitem;
                Internal_SyncEditSessionToEnterprise(playerid);
            }
            Internal_ShowEntBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ENT_BUILDER_PRESET:
        {
            if (response && listitem >= 0 && listitem < 5)
            {
                sAdminEntEditor[playerid][E_AEE_VISUAL_PRESET] = listitem + 1;
                Internal_SyncEditSessionToEnterprise(playerid);
            }
            Internal_ShowEntBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ENT_BUILDER_YIELD:
        {
            if (response)
            {
                new itemDef = 0, minG = sAdminEntEditor[playerid][E_AEE_YIELD_MIN_G], maxG = sAdminEntEditor[playerid][E_AEE_YIELD_MAX_G];
                new s1 = -1, s2 = -1;
                for (new i = 0, len = strlen(inputtext); i < len; i++)
                {
                    if (inputtext[i] == ' ')
                    {
                        if (s1 < 0) s1 = i;
                        else if (s2 < 0) { s2 = i; break; }
                    }
                }
                itemDef = strval(inputtext);
                if (s1 > 0)
                {
                    minG = strval(inputtext[s1 + 1]);
                    if (s2 > 0)
                    {
                        maxG = strval(inputtext[s2 + 1]);
                    }
                    else
                    {
                        maxG = minG;
                    }
                }

                if (!Item_IsValid(itemDef) || minG < 1 || maxG < minG || maxG > 500)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR,
                        "Невірний ID товару або діапазон видобутку. Формат: [item_def_id 1..114] [мін 1..500] [макс >= мін].");
                }
                else
                {
                    sAdminEntEditor[playerid][E_AEE_YIELD_ITEM_DEF_ID] = itemDef;
                    sAdminEntEditor[playerid][E_AEE_YIELD_MIN_G] = minG;
                    sAdminEntEditor[playerid][E_AEE_YIELD_MAX_G] = maxG;
                    Internal_SyncEditSessionToEnterprise(playerid);
                }
            }
            Internal_ShowEntBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ENT_BUILDER_DURATION:
        {
            if (response)
            {
                new const dur = strval(inputtext);
                if (dur < 2 || dur > 30)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Тривалість роботи має бути від 2 до 30 секунд.");
                }
                else
                {
                    sAdminEntEditor[playerid][E_AEE_WORK_DURATION_SEC] = dur;
                    Internal_SyncEditSessionToEnterprise(playerid);
                }
            }
            Internal_ShowEntBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ENT_BUILDER_COOLDOWN:
        {
            if (response)
            {
                new const cd = strval(inputtext);
                if (cd < 5 || cd > 600)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Кулдаун робочого вузла має бути від 5 до 600 секунд.");
                }
                else
                {
                    sAdminEntEditor[playerid][E_AEE_NODE_COOLDOWN_SEC] = cd;
                    if (sAdminEntEditor[playerid][E_AEE_EDIT_MODE] && sAdminEntEditor[playerid][E_AEE_ENT_DB_ID] > 0)
                    {
                        new const updatedNodes = WorkPoint_SetCooldownForEnterprise(sAdminEntEditor[playerid][E_AEE_ENT_DB_ID], cd);
                        new msg[160], details[144];
                        format(msg, sizeof(msg),
                            "[Редактор робочої зони]: Кулдаун вузлів встановлено на %d сек (оновлено %d вузлів).",
                            cd, updatedNodes);
                        SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
                        format(details, sizeof(details),
                            "Updated work node cooldown to %d sec for enterprise #%d (%d nodes)",
                            cd, sAdminEntEditor[playerid][E_AEE_ENT_DB_ID], updatedNodes);
                        Admin_AuditEnterpriseAction(playerid, sAdminEntEditor[playerid][E_AEE_ENT_DB_ID], "ADMIN_WORKPOINT_COOLDOWN", cd, details);
                    }
                }
            }
            Internal_ShowEntBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ENT_BUILDER_WORKPOINTS:
        {
            if (!response)
            {
                Internal_ShowEntBuilderDialog(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sAdminEntWpCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const mapped = sAdminEntWpMap[playerid][listitem];
            new const entDbId = sAdminEntEditor[playerid][E_AEE_ENT_DB_ID];

            if (mapped == ENT_WP_ROW_INTERACTIVE_MODE)
            {
                sAdminEntEditor[playerid][E_AEE_PLACEMENT_MODE] = true;
                new msg[240];
                format(msg, sizeof(msg),
                    "[Редактор робочої зони]: Інтерактивне розміщення для \"%s\" (#%d) увімкнено. Станьте на точку та тисніть [Y] (/act) або /addworkpoint. Завершити: /enteditdone.",
                    sAdminEntEditor[playerid][E_AEE_NAME], entDbId);
                SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
                GameTextForPlayer(playerid, "~y~ТИСНІТЬ ~w~[Y] ~y~ЩОБ СТАВИТИ ВУЗЛИ", 4000, 3);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (mapped == ENT_WP_ROW_ADD_HERE)
            {
                Economy_PlaceWorkNodeAtPlayer(playerid);
                Internal_ShowWorkPointsManager(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (mapped == ENT_WP_ROW_DEL_NEAREST)
            {
                new const nearWp = WorkPoint_FindNearest(playerid, 6.0);
                if (nearWp == INVALID_WORK_POINT_SLOT)
                {
                    SendClientMessage(playerid, COLOR_UI_WARNING,
                        "[Редактор робочої зони]: У межах 6 м не знайдено робочого вузла.");
                }
                else
                {
                    new dbId, wpEntId, nodeIdx, cdSec;
                    WorkPoint_GetInfo(nearWp, dbId, wpEntId, nodeIdx, cdSec);
                    WorkPoint_DeleteNode(nearWp);
                    new details[144];
                    format(details, sizeof(details), "Deleted nearest work point #%d (node #%d)", dbId, nodeIdx);
                    Admin_AuditEnterpriseAction(playerid, wpEntId, "ADMIN_WORKPOINT_DELETE", nodeIdx, details);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Редактор робочої зони]: Найближчий робочий вузол видалено.");
                }
                Internal_ShowWorkPointsManager(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (mapped == ENT_WP_ROW_SET_COOLDOWN)
            {
                ShowPlayerDialog(
                    playerid,
                    DIALOG_ENT_BUILDER_COOLDOWN,
                    DIALOG_STYLE_INPUT,
                    "{FFC800}Кулдаун робочого вузла (5..600 сек)",
                    "Введіть час відновлення вузла в секундах після видобутку (5..600, за замовч.: 30 або 60):",
                    "Зберегти",
                    "Назад");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (mapped == ENT_WP_ROW_CLEAR_ALL)
            {
                new const removed = WorkPoint_DeleteAllForEnterprise(entDbId);
                new msg[160], details[144];
                format(msg, sizeof(msg), "[Редактор робочої зони]: Очищено %d робочих вузлів підприємства #%d.",
                    removed, entDbId);
                SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
                format(details, sizeof(details), "Cleared all (%d) work points for enterprise #%d", removed, entDbId);
                Admin_AuditEnterpriseAction(playerid, entDbId, "ADMIN_WORKPOINT_CLEAR", removed, details);
                Internal_ShowWorkPointsManager(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (mapped >= 0 && mapped < MAX_ENTERPRISE_WORK_POINTS)
            {
                new dbId, wpEntId, nodeIdx, cdSec;
                if (WorkPoint_GetInfo(mapped, dbId, wpEntId, nodeIdx, cdSec) && WorkPoint_DeleteNode(mapped))
                {
                    new msg[160], details[144];
                    format(msg, sizeof(msg), "[Редактор робочої зони]: Видалено вузол #%d (DB #%d).", nodeIdx, dbId);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
                    format(details, sizeof(details), "Deleted work point #%d (node #%d)", dbId, nodeIdx);
                    Admin_AuditEnterpriseAction(playerid, wpEntId, "ADMIN_WORKPOINT_DELETE", nodeIdx, details);
                }
                Internal_ShowWorkPointsManager(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
        }
    }
    return Y_HOOKS_BREAK_RETURN_1;
}


// =============================================================================
//  8.2. PLAYER-DRIVEN ENTERPRISE CONSTRUCTOR (/foundbiz), EDITOR (/editbiz) & RAID (/raidbiz)
// =============================================================================

static stock const Float:sSensitiveCivPoints[15][3] =
{
    { 1481.0,  -1771.0, 18.8 }, // State Capitol & City Hall (Los Santos)
    { 1554.9,  -1675.6, 16.2 }, // Los Santos Police Department (LSPD HQ)
    { -1605.5,   710.8, 13.9 }, // San Fierro Police Department (SFPD HQ)
    { 2287.0,   2431.8, 10.8 }, // Las Venturas Police Department (LVPD HQ)
    {  627.6,   -571.8, 17.9 }, // County Sheriff Department (SASD HQ)
    { -2442.2,   502.3, 30.1 }, // FBI Field Office (San Fierro)
    { 1245.5,   -764.2, 92.1 }, // CIA Regional Facility
    {   55.6,  -1531.9,  5.1 }, // ICE Border Control
    { 1172.8,  -1323.4, 15.4 }, // All Saints General Hospital (EMS LS)
    { 1461.5,  -1012.5, 26.8 }, // Central Bank of Los Santos
    { -1981.5,   137.3, 27.7 }, // Bank of San Fierro
    { 2134.2,   1990.1, 10.8 }, // Bank of Las Venturas
    { 2746.1,  -2437.2, 13.6 }, // Port of Los Santos (Ocean Docks)
    { -1704.5,   136.0,  3.55 }, // Port of San Fierro (Dockside Terminal)
    { 2115.2,    920.1, 10.8 }  // Las Venturas Freight Terminal
};

static stock const Float:sCityCenterHubs[9][3] =
{
    { 1481.0,  -1771.0, 18.8 }, // LS Pershing Square
    { 1461.5,  -1012.5, 26.8 }, // LS Market / Bank
    { 1832.0,  -1682.0, 13.5 }, // LS Idlewood / Ganton Hub
    { 1172.8,  -1323.4, 15.4 }, // LS Hospital Hub
    { -1981.5,   137.3, 27.7 }, // SF Cranberry Station / Financial
    { -1605.5,   710.8, 13.9 }, // SF Downtown / Police
    { -2442.2,   502.3, 30.1 }, // SF Queens / Federal Hub
    { 2134.2,   1990.1, 10.8 }, // LV The Strip
    { 2287.0,   2431.8, 10.8 }  // LV Roca Escalante
};

static stock const sCuratedEntPickupModels[6] =
{
    1274, // Dollar ($)
    1271, // Crate
    1210, // Briefcase
    3096, // Wrench
    1225, // Barrel
    804   // Plant / Bush
};

static stock Internal_GetPickupModelTitle(model_id, output[], len = sizeof(output))
{
    switch (model_id)
    {
        case 1274: format(output, len, "Dollar Icon ($ - Model 1274)");
        case 1271: format(output, len, "Industrial Crate (Model 1271)");
        case 1210: format(output, len, "Executive Briefcase (Model 1210)");
        case 3096: format(output, len, "Mechanic Wrench (Model 3096)");
        case 1225: format(output, len, "Industrial Barrel (Model 1225)");
        case 804:  format(output, len, "Plant / Bush (Model 804)");
        default:   format(output, len, "Custom Model (%d)", model_id);
    }
    return 1;
}

static stock Internal_GetNodeModelTitle(model_id, output[], len = sizeof(output))
{
    switch (model_id)
    {
        case 0:    format(output, len, "Enterprise Default Preset");
        case 1279: format(output, len, "Ore / Mineral Package (Model 1279)");
        case 1463: format(output, len, "Timber / Wood Logs (Model 1463)");
        case 1454: format(output, len, "Agricultural Hay Bale (Model 1454)");
        case 1650: format(output, len, "Fuel / Oil Canister (Model 1650)");
        case 1271: format(output, len, "Industrial Crate (Model 1271)");
        case 804:  format(output, len, "Botanical Plant / Bush (Model 804)");
        case 1225: format(output, len, "Chemical / Oil Barrel (Model 1225)");
        default:   format(output, len, "Prop Model #%d", model_id);
    }
    return 1;
}

static stock Internal_ResetFoundBizBuilder(playerid)
{
    sFoundBizBuilder[playerid][E_FBB_ACTIVE] = false;
    sFoundBizBuilder[playerid][E_FBB_IS_REGISTERED] = (Character_GetCitizenship(playerid) == CITIZENSHIP_CITIZEN);
    sFoundBizBuilder[playerid][E_FBB_FOR_ORG] = false;
    sFoundBizBuilder[playerid][E_FBB_TYPE] = ENTERPRISE_FACTORY;
    format(sFoundBizBuilder[playerid][E_FBB_NAME], 64, "San Andreas Enterprise");
    sFoundBizBuilder[playerid][E_FBB_PICKUP_MODEL] = 1274;
    sFoundBizBuilder[playerid][E_FBB_WORK_MODE] = ENT_WORK_INVENTORY;
    sFoundBizBuilder[playerid][E_FBB_RESERVE_USD] = 1000;
    sFoundBizTypeCount[playerid] = 0;

    sEditBizEntSlot[playerid] = INVALID_ENTERPRISE_ID;
    sEditBizNodeOp[playerid] = EDITBIZ_NODE_OP_NONE;
    sEditBizSelectedWpSlot[playerid] = INVALID_WORK_POINT_SLOT;
    sEditBizPendingNodeModel[playerid] = 0;
    sEditBizNodeCount[playerid] = 0;
    sEditBizOutputCount[playerid] = 0;
}

static stock Internal_GetLegalRegFeeUsd(playerid)
{
    if (Roles_HasPerk(Character_GetRoleId(playerid), PERK_CORP_DISCOUNT_25))
    {
        return PLAYER_ENT_OLIGARCH_REG_FEE_USD; // $7,500 USD (-25% Oligarch Exile discount)
    }
    return PLAYER_ENT_LEGAL_REG_FEE_USD; // $10,000 USD
}

static stock bool:Internal_IsNearSensitivePoint(Float:x, Float:y, Float:z, Float:min_dist)
{
    for (new i = 0; i < sizeof(sSensitiveCivPoints); i++)
    {
        new const Float:d = Utils_GetDistance3D(
            x, y, z,
            sSensitiveCivPoints[i][0],
            sSensitiveCivPoints[i][1],
            sSensitiveCivPoints[i][2]);
        if (d < min_dist)
        {
            return true;
        }
    }
    return false;
}

static stock bool:Internal_IsNearCityCenterHub(Float:x, Float:y, Float:z, Float:min_dist)
{
    for (new i = 0; i < sizeof(sCityCenterHubs); i++)
    {
        new const Float:d = Utils_GetDistance3D(
            x, y, z,
            sCityCenterHubs[i][0],
            sCityCenterHubs[i][1],
            sCityCenterHubs[i][2]);
        if (d < min_dist)
        {
            return true;
        }
    }
    return false;
}

static stock Internal_GetDefaultOutputForType(E_ENTERPRISE_TYPE:type, bool:is_registered)
{
    switch (type)
    {
        case ENTERPRISE_MINE_ORE:       return 77; // Iron Ore
        case ENTERPRISE_OIL_RIG:        return 76; // Crude Oil
        case ENTERPRISE_SAWMILL:        return 78; // Raw Log
        case ENTERPRISE_FARM:           return is_registered ? 80 : 67; // Grain and Flour vs Marijuana Brick
        case ENTERPRISE_WORKBENCH_CHEM: return 81; // Chemical Precursors
        case ENTERPRISE_REFINERY:       return is_registered ? 76 : 81; // Crude Oil vs Chemical Precursors
        case ENTERPRISE_METALLURGY:     return 77; // Iron Ore
        case ENTERPRISE_FACTORY:        return is_registered ? 82 : 81; // Steel Sheet vs Chemical Precursors
        case ENTERPRISE_CHOP_SHOP:      return 82; // Steel Sheet
    }
    return 0;
}

static stock Internal_GetDefaultPresetForType(E_ENTERPRISE_TYPE:type, bool:is_registered)
{
    switch (type)
    {
        case ENTERPRISE_MINE_ORE:       return ENT_VISUAL_PRESET_ORE;
        case ENTERPRISE_SAWMILL:        return ENT_VISUAL_PRESET_TIMBER;
        case ENTERPRISE_FARM:           return ENT_VISUAL_PRESET_HAY;
        case ENTERPRISE_OIL_RIG,
             ENTERPRISE_REFINERY,
             ENTERPRISE_GAS_STATION,
             ENTERPRISE_WORKBENCH_CHEM: return is_registered ? ENT_VISUAL_PRESET_OIL : ENT_VISUAL_PRESET_CRATE;
        default:                        return ENT_VISUAL_PRESET_CRATE;
    }
    return ENT_VISUAL_PRESET_CRATE;
}

static stock Internal_ShowFoundBizDialog(playerid)
{
    if (!sFoundBizBuilder[playerid][E_FBB_ACTIVE])
    {
        return 0;
    }

    new const bool:isReg = sFoundBizBuilder[playerid][E_FBB_IS_REGISTERED];
    new const bool:forOrg = sFoundBizBuilder[playerid][E_FBB_FOR_ORG];
    new const E_ENTERPRISE_TYPE:eType = sFoundBizBuilder[playerid][E_FBB_TYPE];
    new const E_ENTERPRISE_WORK_MODE:wMode = sFoundBizBuilder[playerid][E_FBB_WORK_MODE];

    new typeTitle[32], pickupTitle[48], modeTitle[48], ownerLabel[64], costLabel[128];
    Enterprise_GetTypeTitleRu(eType, typeTitle, sizeof(typeTitle));
    Internal_GetPickupModelTitle(sFoundBizBuilder[playerid][E_FBB_PICKUP_MODEL], pickupTitle, sizeof(pickupTitle));

    if (wMode == ENT_WORK_CARRY_PROP)
    {
        format(modeTitle, sizeof(modeTitle), "CARRY_PROP (3D-перенесення на склад)");
    }
    else
    {
        format(modeTitle, sizeof(modeTitle), "MANUAL_EXTRACT (У Шар 1)");
    }

    if (forOrg && Character_GetOrgId(playerid) > 0)
    {
        new orgName[40];
        Organizations_CopyName(Character_GetOrgId(playerid), orgName, sizeof(orgName));
        format(ownerLabel, sizeof(ownerLabel), "Організація (%s #%d) [Макс. 3]", orgName, Character_GetOrgId(playerid));
    }
    else
    {
        format(ownerLabel, sizeof(ownerLabel), "Особистий персонаж (#%d) [Макс. 2]", Character_GetId(playerid));
    }

    new const feeUsd = isReg ? Internal_GetLegalRegFeeUsd(playerid) : PLAYER_ENT_CLANDESTINE_FEE_USD;
    new const totalCash = feeUsd + sFoundBizBuilder[playerid][E_FBB_RESERVE_USD];

    if (isReg)
    {
        format(costLabel, sizeof(costLabel), "$%d збір + $%d резерв = $%d USD",
            feeUsd, sFoundBizBuilder[playerid][E_FBB_RESERVE_USD], totalCash);
    }
    else
    {
        new const bool:isOutdoorType = (eType == ENTERPRISE_FARM || eType == ENTERPRISE_SAWMILL);
        format(costLabel, sizeof(costLabel), "$%d + %s + $%d резерв",
            feeUsd,
            isOutdoorType ? ("2x Дошки + 2x Сира вода") : ("2x Лист сталі + 2x Синтетичний пластик"),
            sFoundBizBuilder[playerid][E_FBB_RESERVE_USD]);
    }

    static body[2048];
    body[0] = EOS;
    strcat(body, "Параметр\tНалаштоване значення\tВимога / Правило\n", sizeof(body));

    new row[224];
    format(row, sizeof(row),
        "{66CC66}[>>] ЗАСНУВАТИ ПІДПРИЄМСТВО\t{66CC66}%s\t{FFFFFF}Створити склад і зберегти в БД\n",
        costLabel);
    strcat(body, row, sizeof(body));

    format(row, sizeof(row),
        "1. Статус реєстрації\t%s\t%s\n",
        isReg ? ("{66CC66}Легальне з держреєстрацією (Режим 1)") : ("{FF6666}Підпільне / Нелегальне (Режим 2)"),
        isReg ? ("Потрібно CITIZEN + SSN, сповіщає Уряд/FBI") : ("Доступно IMMIGRANT, поза держреєстром"));
    strcat(body, row, sizeof(body));

    format(row, sizeof(row),
        "2. Форма власності\t%s\t%s\n",
        ownerLabel,
        "Натисніть для перемикання: Персонаж / Організація");
    strcat(body, row, sizeof(body));

    format(row, sizeof(row),
        "3. Тип підприємства\t%s\t%s\n",
        typeTitle,
        isReg ? ("FARM/SAWMILL/MINE/OIL/FACTORY/SHOP/etc.") : ("FACTORY/REFINERY/CHEM/CHOP/FARM/SAWMILL"));
    strcat(body, row, sizeof(body));

    format(row, sizeof(row),
        "4. Назва підприємства\t%s\tНазва для 3D-мітки (3..60 символів)\n",
        sFoundBizBuilder[playerid][E_FBB_NAME]);
    strcat(body, row, sizeof(body));

    format(row, sizeof(row),
        "5. Модель головного пікапу\t%s\tІконка пікапу GTA SA\n",
        pickupTitle);
    strcat(body, row, sizeof(body));

    format(row, sizeof(row),
        "6. Початковий режим роботи\t%s\tMANUAL_EXTRACT або CARRY_PROP\n",
        modeTitle);
    strcat(body, row, sizeof(body));

    format(row, sizeof(row),
        "7. Стартовий обіговий резерв ($ USD)\t$%d USD\tВноситься з вашої готівки в кишенях\n",
        sFoundBizBuilder[playerid][E_FBB_RESERVE_USD]);
    strcat(body, row, sizeof(body));

    ShowPlayerDialog(
        playerid,
        DIALOG_FOUNDBIZ_MAIN,
        DIALOG_STYLE_TABLIST_HEADERS,
        "{FFC800}Конструктор підприємств {FFFFFF}| Заснувати бізнес (/foundbiz)",
        body,
        "Обрати",
        "Закрити");
    return 1;
}

static stock Internal_ValidateAndCommitFoundBiz(playerid)
{
    if (!Character_IsLoaded(playerid) || !Character_IsAlive(playerid))
    {
        return 0;
    }
    if (IsPlayerInAnyVehicle(playerid) || Survival_IsCuffed(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Заснування бізнесу]: Вийдіть із транспорту та звільніть руки.");
        return 0;
    }

    new const bool:isReg = sFoundBizBuilder[playerid][E_FBB_IS_REGISTERED];
    new const bool:forOrg = sFoundBizBuilder[playerid][E_FBB_FOR_ORG];
    new const E_ENTERPRISE_TYPE:eType = sFoundBizBuilder[playerid][E_FBB_TYPE];
    new const E_ENTERPRISE_WORK_MODE:wMode = sFoundBizBuilder[playerid][E_FBB_WORK_MODE];
    new const reserveUsd = (sFoundBizBuilder[playerid][E_FBB_RESERVE_USD] >= 0) ? sFoundBizBuilder[playerid][E_FBB_RESERVE_USD] : 0;
    new const pickupModel = (sFoundBizBuilder[playerid][E_FBB_PICKUP_MODEL] > 0) ? sFoundBizBuilder[playerid][E_FBB_PICKUP_MODEL] : 1274;

    new const charId = Character_GetId(playerid);
    new const orgId = Character_GetOrgId(playerid);

    // 1. Ownership & Anti-Spam Caps (MAX_PLAYER_ENTERPRISES = 2 per char, 3 per org)
    new E_ENTERPRISE_OWNERSHIP:ownership = ENTERPRISE_OWN_PRIVATE;
    new ownerCharId = charId;
    new ownerOrgId = 0;

    if (forOrg)
    {
        if (orgId <= 0 || !Organizations_CanManageEnterprise(playerid, orgId))
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Заснування бізнесу]: Ви маєте бути уповноваженим лідером/офіцером фракції, щоб заснувати бізнес організації.");
            return 0;
        }
        if (Enterprise_CountOwnedByOrg(orgId) >= MAX_ORG_ENTERPRISES)
        {
            new msg[160];
            format(msg, sizeof(msg),
                "[Заснування бізнесу]: Ваша організація досягла ліміту в %d підприємств.",
                MAX_ORG_ENTERPRISES);
            SendClientMessage(playerid, COLOR_UI_ERROR, msg);
            return 0;
        }
        ownership = ENTERPRISE_OWN_ORG_OWNED;
        ownerCharId = 0;
        ownerOrgId = orgId;
    }
    else
    {
        if (Enterprise_CountOwnedByChar(charId) >= MAX_PLAYER_ENTERPRISES)
        {
            new msg[160];
            format(msg, sizeof(msg),
                "[Заснування бізнесу]: Ви досягли особистого ліміту в %d підприємств на персонажа.",
                MAX_PLAYER_ENTERPRISES);
            SendClientMessage(playerid, COLOR_UI_ERROR, msg);
            return 0;
        }
    }

    // 2. Minimum 25.0m clearance from any existing enterprise main pickup or work node
    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);
    new const pInt = GetPlayerInterior(playerid);
    new const pVw = GetPlayerVirtualWorld(playerid);

    if (!Enterprise_CheckClearance(px, py, pz, pInt, pVw, PLAYER_ENT_MIN_CLEARANCE_M, INVALID_ENTERPRISE_ID))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Заснування бізнесу]: Занадто близько до іншого підприємства або робочої точки (мін. 25.0 м).");
        return 0;
    }

    new const insidePropDbId = Properties_GetInsideDbId(playerid);
    new linkedPropId = 0;

    // 3. Mode 1 (Legal State-Registered) vs Mode 2 (Clandestine / Underground) rules
    if (isReg)
    {
        new ssnBuf[16];
        Character_GetSSN(playerid, ssnBuf, sizeof(ssnBuf));
        if (Character_GetCitizenship(playerid) != CITIZENSHIP_CITIZEN || ssnBuf[0] == EOS || !strcmp(ssnBuf, "NONE", true))
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Заснування бізнесу]: Легальна реєстрація вимагає статус CITIZEN та SSN. Без документів оберіть підпільний режим.");
            return 0;
        }

        if (eType == ENTERPRISE_CHOP_SHOP || eType == ENTERPRISE_WORKBENCH_CHEM)
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Заснування бізнесу]: Розбірки авто та підпільні хімлабораторії не можна зареєструвати легально.");
            return 0;
        }

        new const bool:isRuralType = (eType == ENTERPRISE_FARM || eType == ENTERPRISE_SAWMILL ||
                                      eType == ENTERPRISE_MINE_ORE || eType == ENTERPRISE_OIL_RIG);

        if (insidePropDbId > 0)
        {
            if (!Properties_IsOwner(playerid, insidePropDbId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Заснування бізнесу]: Ви маєте володіти або орендувати цю нерухомість (або керувати нею для фракції).");
                return 0;
            }
            new const E_PROPERTY_TYPE:pType = Properties_GetType(insidePropDbId);
            if (pType != PROPERTY_TYPE_COMMERCIAL && pType != PROPERTY_TYPE_WAREHOUSE &&
                pType != PROPERTY_TYPE_GARAGE && pType != PROPERTY_TYPE_ORG_HQ)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Заснування бізнесу]: Легальні внутрішні бізнеси розміщуються у власному/орендованому COMMERCIAL, WAREHOUSE, GARAGE або ORG_HQ.");
                return 0;
            }
            linkedPropId = insidePropDbId;
        }
        else
        {
            if (!isRuralType)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Заснування бізнесу]: Легальні заводи, НПЗ, крамниці й станції розміщуються у COMMERCIAL, WAREHOUSE, GARAGE або ORG_HQ.");
                return 0;
            }
            if (pInt != 0 || pVw != 0 ||
                Internal_IsNearCityCenterHub(px, py, pz, PLAYER_ENT_RURAL_CLEARANCE_M) ||
                Internal_IsNearSensitivePoint(px, py, pz, PLAYER_ENT_RURAL_CLEARANCE_M))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Заснування бізнесу]: Сировинні підприємства (FARM, SAWMILL, MINE_ORE, OIL_RIG) мають бути за 60.0 м від центрів міст.");
                return 0;
            }
        }
    }
    else
    {
        // Mode 2: Clandestine / Underground Operation (is_registered = 0)
        new const bool:isIndoorLab = (eType == ENTERPRISE_FACTORY || eType == ENTERPRISE_REFINERY ||
                                      eType == ENTERPRISE_WORKBENCH_CHEM || eType == ENTERPRISE_CHOP_SHOP);
        new const bool:isOutdoorPlant = (eType == ENTERPRISE_FARM || eType == ENTERPRISE_SAWMILL);

        if (!isIndoorLab && !isOutdoorPlant)
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "[Заснування бізнесу]: Підпільні об'єкти підтримують лише лабораторії/розбірки в приміщенні або відкриті плантації (FARM, SAWMILL).");
            return 0;
        }

        if (isIndoorLab)
        {
            if (insidePropDbId <= 0 || pVw <= 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Заснування бізнесу]: Підпільні лабораторії/розбірки мають бути у GARAGE, TRAILER, HOUSE, WAREHOUSE або APARTMENT (virtual_world > 0).");
                return 0;
            }
            if (!Properties_IsOwner(playerid, insidePropDbId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Заснування бізнесу]: Ви маєте володіти або орендувати це приміщення, щоб облаштувати підпільну лабораторію.");
                return 0;
            }
            new const E_PROPERTY_TYPE:pType = Properties_GetType(insidePropDbId);
            if (pType != PROPERTY_TYPE_GARAGE && pType != PROPERTY_TYPE_TRAILER &&
                pType != PROPERTY_TYPE_HOUSE && pType != PROPERTY_TYPE_WAREHOUSE &&
                pType != PROPERTY_TYPE_APARTMENT && pType != PROPERTY_TYPE_ORG_HQ)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Заснування бізнесу]: Підпільні лабораторії мають розташовуватися у GARAGE, TRAILER, HOUSE, WAREHOUSE або APARTMENT.");
                return 0;
            }
            linkedPropId = insidePropDbId;
        }
        else
        {
            // Outdoor Street / Wilderness Plantation (FARM / SAWMILL)
            if (pInt != 0 || pVw != 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Заснування бізнесу]: Підпільні плантації (FARM / SAWMILL) мають бути просто неба (interior 0, virtual_world 0).");
                return 0;
            }
            if (Internal_IsNearSensitivePoint(px, py, pz, PLAYER_ENT_CLANDESTINE_SAFE_M))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Заснування бізнесу]: Підпільні відкриті об'єкти мають бути щонайменше за 80.0 м від держустанов, поліції, лікарень, банків і портів.");
                return 0;
            }
        }
    }

    // 4. Verify & Atomically Consume Zero-Faucet Setup Costs
    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot) || !Storage_AreItemsReady(layer1Slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Заснування бізнесу]: Ваш інвентар Шару 1 ще не готовий.");
        return 0;
    }

    new const feeUsd = isReg ? Internal_GetLegalRegFeeUsd(playerid) : PLAYER_ENT_CLANDESTINE_FEE_USD;
    new const totalCashRequired = feeUsd + reserveUsd;

    if (Character_GetPhysicalCashUsd(playerid) < totalCashRequired)
    {
        new msg[192];
        format(msg, sizeof(msg),
            "[Заснування бізнесу]: Недостатньо готівки. Потрібно: $%d USD ($%d збір + $%d стартовий резерв).",
            totalCashRequired, feeUsd, reserveUsd);
        SendClientMessage(playerid, COLOR_UI_ERROR, msg);
        return 0;
    }

    new matItem1 = 0, matQty1 = 0, matItem2 = 0, matQty2 = 0;
    if (!isReg)
    {
        if (eType == ENTERPRISE_FARM || eType == ENTERPRISE_SAWMILL)
        {
            matItem1 = ITEM_ID_PLANKS;    // Planks (ID 88)
            matQty1 = 2;
            matItem2 = ITEM_ID_RAW_WATER; // Raw Water (ID 79)
            matQty2 = 2;
        }
        else
        {
            matItem1 = ITEM_ID_STEEL_SHEET;       // Steel Sheet (ID 82)
            matQty1 = 2;
            matItem2 = ITEM_ID_SYNTHETIC_PLASTIC; // Synthetic Plastic (ID 86)
            matQty2 = 2;
        }

        if (Storage_CountItemInTree(layer1Slot, matItem1) < matQty1 ||
            Storage_CountItemInTree(layer1Slot, matItem2) < matQty2)
        {
            new matName1[48], matName2[48], msg[224];
            Item_GetName(matItem1, matName1, sizeof(matName1));
            Item_GetName(matItem2, matName2, sizeof(matName2));
            format(msg, sizeof(msg),
                "[Заснування бізнесу]: Не вистачає будматеріалів у Шарі 1: потрібно %dx %s (#%d) та %dx %s (#%d).",
                matQty1, matName1, matItem1, matQty2, matName2, matItem2);
            SendClientMessage(playerid, COLOR_UI_ERROR, msg);
            return 0;
        }
    }

    if (!Storage_AcquireMutex(layer1Slot, playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Заснування бізнесу]: Ваш інвентар зараз зайнятий іншою операцією.");
        return 0;
    }

    if (!isReg)
    {
        if (Storage_CountItemInTree(layer1Slot, matItem1) < matQty1 ||
            Storage_CountItemInTree(layer1Slot, matItem2) < matQty2)
        {
            Storage_ReleaseMutex(layer1Slot);
            SendClientMessage(playerid, COLOR_UI_ERROR, "[Заснування бізнесу]: Будматеріали зникли з вашого інвентарю Шару 1.");
            return 0;
        }
    }

    if (!Character_RemovePhysicalCashUsd(playerid, totalCashRequired))
    {
        Storage_ReleaseMutex(layer1Slot);
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Заснування бізнесу]: Не вдалося списати готівку з вашого інвентарю.");
        return 0;
    }

    if (!isReg)
    {
        Storage_RemoveItemInTree(layer1Slot, matItem1, matQty1);
        Storage_RemoveItemInTree(layer1Slot, matItem2, matQty2);
    }

    Storage_ReleaseMutex(layer1Slot);
    Survival_RecalculateEncumbrance(playerid);

    if (isReg)
    {
        new taxDetails[160];
        format(taxDetails, sizeof(taxDetails),
            "State enterprise registration fee from Char #%d for '%s'",
            charId, sFoundBizBuilder[playerid][E_FBB_NAME]);
        Organizations_AddGovernmentFunds(feeUsd, taxDetails);
    }

    new const defaultYieldItem = Internal_GetDefaultOutputForType(eType, isReg);
    new const defaultPreset = Internal_GetDefaultPresetForType(eType, isReg);
    new const bool:reqTool = (eType == ENTERPRISE_MINE_ORE || eType == ENTERPRISE_OIL_RIG || eType == ENTERPRISE_SAWMILL);

    // Player-founded enterprises start with 1,000 kg / 1,000 L warehouse capacity (upgradeable up to 5,000 kg via /editbiz)
    new const initWeightG = 1000000;
    new const initVolumeMl = 1000000;

    new const entSlot = Enterprise_CreateDynamic(
        sFoundBizBuilder[playerid][E_FBB_NAME],
        eType,
        ownership,
        ownerCharId,
        ownerOrgId,
        reserveUsd,
        8,
        0,
        initWeightG,
        initVolumeMl,
        px, py, pz,
        wMode,
        defaultPreset,
        reqTool,
        5,
        defaultYieldItem,
        8,
        14,
        isReg,
        linkedPropId,
        DEFAULT_PLAYER_ENT_MAX_NODES,
        pInt,
        pVw,
        pickupModel);

    if (entSlot == INVALID_ENTERPRISE_ID)
    {
        Character_AddPhysicalCashUsd(playerid, totalCashRequired, CASH_FLAG_CLEAN);
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Found Business]: Failed to allocate enterprise slot (server pool full). Cash refunded.");
        return 0;
    }

    new const entDbId = Enterprise_GetDbId(entSlot);
    new typeTitle[32], rpName[MAX_PLAYER_NAME + 1];
    Enterprise_GetTypeTitleRu(eType, typeTitle, sizeof(typeTitle));
    Character_GetRpName(playerid, rpName, sizeof(rpName));

    if (isReg)
    {
        // Broadcast State Registry dispatch to online Government (Org #1) and FBI (Org #9) members
        new dispatchMsg[224];
        format(dispatchMsg, sizeof(dispatchMsg),
            "[State Registry]: Citizen %s registered enterprise '%s' (%s) [ID #%d].",
            rpName,
            sFoundBizBuilder[playerid][E_FBB_NAME],
            typeTitle,
            entDbId);

        foreach (new p : Player)
        {
            if (Character_IsLoaded(p))
            {
                new const pOrg = Character_GetOrgId(p);
                if (pOrg == 1 || pOrg == 9)
                {
                    SendClientMessage(p, COLOR_UI_INFO, dispatchMsg);
                }
            }
        }

        Audit_Log(
            charId,
            "ENTERPRISE_FOUND_LEGAL",
            "CHARACTER",
            "STATE_REGISTRY",
            0,
            totalCashRequired,
            dispatchMsg);
    }
    else
    {
        // Zero notification to Government or FBI
        new auditDetails[224];
        format(auditDetails, sizeof(auditDetails),
            "Founded clandestine enterprise '%s' (%s) [ID #%d] at (%.1f, %.1f, %.1f) vw=%d.",
            sFoundBizBuilder[playerid][E_FBB_NAME],
            typeTitle,
            entDbId,
            px, py, pz, pVw);
        Audit_Log(
            charId,
            "ENTERPRISE_FOUND_ILLEGAL",
            "CHARACTER",
            "CLANDESTINE_BIZ",
            matItem1,
            totalCashRequired,
            auditDetails);
    }

    new confirmMsg[240];
    format(confirmMsg, sizeof(confirmMsg),
        "[Заснування бізнесу]: Створено %s підприємство \"%s\" (#%d | Тип: %s | Резерв: $%d USD). Використовуйте /editbiz та /biz.",
        isReg ? ("легальне") : ("підпільне"),
        sFoundBizBuilder[playerid][E_FBB_NAME],
        entDbId,
        typeTitle,
        reserveUsd);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, confirmMsg);

    sFoundBizBuilder[playerid][E_FBB_ACTIVE] = false;
    return 1;
}

stock Economy_OpenFoundBizConstructor(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Заснування бізнесу]: Спочатку завершіть вхід за персонажа.");
        return 0;
    }
    if (!Character_IsAlive(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Заснування бізнесу]: Мертвий персонаж не може заснувати підприємство.");
        return 0;
    }
    if (IsPlayerInAnyVehicle(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Заснування бізнесу]: Вийдіть із транспорту перед заснуванням підприємства.");
        return 0;
    }
    if (Survival_IsCuffed(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Заснування бізнесу]: Ви не можете заснувати підприємство в кайданках.");
        return 0;
    }

    Internal_ResetFoundBizBuilder(playerid);
    sFoundBizBuilder[playerid][E_FBB_ACTIVE] = true;
    if (Character_GetCitizenship(playerid) != CITIZENSHIP_CITIZEN)
    {
        sFoundBizBuilder[playerid][E_FBB_IS_REGISTERED] = false;
        sFoundBizBuilder[playerid][E_FBB_TYPE] = ENTERPRISE_WORKBENCH_CHEM;
        format(sFoundBizBuilder[playerid][E_FBB_NAME], 64, "Підпільна майстерня");
    }
    else
    {
        sFoundBizBuilder[playerid][E_FBB_IS_REGISTERED] = true;
        sFoundBizBuilder[playerid][E_FBB_TYPE] = ENTERPRISE_FACTORY;
        format(sFoundBizBuilder[playerid][E_FBB_NAME], 64, "Промислова компанія Сан-Андреас");
    }

    Internal_ShowFoundBizDialog(playerid);
    return 1;
}

static stock Internal_ShowEditBizMainDialog(playerid, enterprise_slot)
{
    if (!Enterprise_IsValid(enterprise_slot))
    {
        return 0;
    }
    if (!Enterprise_IsOwnedByPlayer(playerid, enterprise_slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Редактор бізнесу]: Лише власник або уповноважений лідер фракції може налаштовувати це підприємство.");
        return 0;
    }

    sEditBizEntSlot[playerid] = enterprise_slot;
    new const entDbId = Enterprise_GetDbId(enterprise_slot);
    new entName[64], pickupTitle[48], modeTitle[48];
    Enterprise_GetName(enterprise_slot, entName, sizeof(entName));
    Internal_GetPickupModelTitle(Enterprise_GetPickupModel(enterprise_slot), pickupTitle, sizeof(pickupTitle));

    new const E_ENTERPRISE_WORK_MODE:wMode = Enterprise_GetWorkMode(enterprise_slot);
    if (wMode == ENT_WORK_CARRY_PROP)
    {
        format(modeTitle, sizeof(modeTitle), "CARRY_PROP (3D-перенесення на склад)");
    }
    else
    {
        format(modeTitle, sizeof(modeTitle), "MANUAL_EXTRACT (У Шар 1)");
    }

    new const nodeCount = WorkPoint_CountForEnterprise(entDbId);
    new const maxNodes = Enterprise_GetMaxWorkNodes(enterprise_slot);

    new const whSlot = Enterprise_GetWarehouseSlot(enterprise_slot);
    new const curMaxKg = Storage_IsValidSlot(whSlot) ? (Storage_GetMaxWeight(whSlot) / 1000) : 1000;
    new const curMaxL = Storage_IsValidSlot(whSlot) ? (Storage_GetMaxVolume(whSlot) / 1000) : 1000;

    new body[1024];
    format(body, sizeof(body),
        "1. Перейменувати підприємство (Зараз: %s)\n" \
        "2. Перемістити головний пікап на мою позицію (>= 25.0 м дистанції)\n" \
        "3. Змінити модель головного пікапу (Зараз: %s)\n" \
        "4. Налаштувати режим роботи (Зараз: %s)\n" \
        "5. Керування робочими точками (%d / %d активних)\n" \
        "6. Розширити склад (%d кг / %d л -> +250 кг / +250 л за $2,500 + 2x Лист сталі)",
        entName,
        pickupTitle,
        modeTitle,
        nodeCount,
        maxNodes,
        curMaxKg,
        curMaxL);

    new title[128];
    format(title, sizeof(title),
        "{FFC800}Конфігуратор підприємства {FFFFFF}| %s (#%d) [%s]",
        entName,
        entDbId,
        Enterprise_IsRegistered(enterprise_slot) ? ("Легальне") : ("Підпільне"));

    ShowPlayerDialog(
        playerid,
        DIALOG_EDITBIZ_MAIN,
        DIALOG_STYLE_LIST,
        title,
        body,
        "Обрати",
        "Закрити");
    return 1;
}

static stock Internal_ShowEditBizNodesSubMenu(playerid, enterprise_slot)
{
    if (!Enterprise_IsValid(enterprise_slot) || !Enterprise_IsOwnedByPlayer(playerid, enterprise_slot))
    {
        return 0;
    }

    sEditBizEntSlot[playerid] = enterprise_slot;
    new const entDbId = Enterprise_GetDbId(enterprise_slot);
    new const nodeCount = WorkPoint_CountForEnterprise(entDbId);
    new const maxNodes = Enterprise_GetMaxWorkNodes(enterprise_slot);
    new entName[64];
    Enterprise_GetName(enterprise_slot, entName, sizeof(entName));

    new body[640];
    format(body, sizeof(body),
        "1. Додати робочу точку на моїй позиції (%d / %d точок | До 45.0 м | $250 USD)\n" \
        "2. Перемістити наявну точку на мою позицію\n" \
        "3. Змінити 3D-модель та ресурс видобутку\n" \
        "4. Задати час відновлення точки (15..300 сек)\n" \
        "5. Видалити робочу точку",
        nodeCount,
        maxNodes);

    new title[128];
    format(title, sizeof(title),
        "{FFC800}Робочі точки {FFFFFF}| %s (#%d) [%d/%d]",
        entName, entDbId, nodeCount, maxNodes);

    ShowPlayerDialog(
        playerid,
        DIALOG_EDITBIZ_NODES_MENU,
        DIALOG_STYLE_LIST,
        title,
        body,
        "Обрати",
        "Назад");
    return 1;
}

static stock Internal_ShowEditBizNodeSelector(playerid, enterprise_slot, E_EDITBIZ_NODE_OP:op)
{
    if (!Enterprise_IsValid(enterprise_slot) || !Enterprise_IsOwnedByPlayer(playerid, enterprise_slot))
    {
        return 0;
    }

    new const entDbId = Enterprise_GetDbId(enterprise_slot);
    sEditBizNodeCount[playerid] = 0;
    sEditBizNodeOp[playerid] = op;

    static body[1536];
    body[0] = EOS;
    strcat(body, "Точка\tКоординати\tРесурс та модель\tПерезарядка\n", sizeof(body));

    new orderIdx = 0;
    while (sEditBizNodeCount[playerid] < 16)
    {
        new const wpSlot = WorkPoint_GetSlotByEnterpriseAndOrder(entDbId, orderIdx);
        if (wpSlot == INVALID_WORK_POINT_SLOT)
        {
            break;
        }
        orderIdx++;

        new wpDbId, wpEntId, nodeIdx, cdSec, interior, vw;
        new Float:wx, Float:wy, Float:wz;
        WorkPoint_GetInfo(wpSlot, wpDbId, wpEntId, nodeIdx, cdSec);
        WorkPoint_GetPos(wpSlot, wx, wy, wz, interior, vw);

        new outItem = WorkPoint_GetOutputItemId(wpSlot);
        if (outItem <= 0)
        {
            outItem = Enterprise_GetResolvedYieldItem(enterprise_slot);
        }
        new itemName[48];
        if (outItem > 0 && Item_IsValid(outItem))
        {
            Item_GetName(outItem, itemName, sizeof(itemName));
        }
        else
        {
            format(itemName, sizeof(itemName), "Базовий ресурс");
        }

        new const objModel = WorkPoint_GetObjectModel(wpSlot);
        new line[192];
        format(line, sizeof(line),
            "Точка #%d (БД #%d)\t(%.1f, %.1f, %.1f)\t%s (Модель %d)\t%d сек\n",
            nodeIdx, wpDbId, wx, wy, wz, itemName, objModel, cdSec);
        strcat(body, line, sizeof(body));

        sEditBizNodeMap[playerid][sEditBizNodeCount[playerid]++] = wpSlot;
    }

    if (sEditBizNodeCount[playerid] == 0)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "[Редактор бізнесу]: У підприємства ще немає робочих точок. Спочатку додайте точку.");
        Internal_ShowEditBizNodesSubMenu(playerid, enterprise_slot);
        return 0;
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_EDITBIZ_NODE_SELECT,
        DIALOG_STYLE_TABLIST_HEADERS,
        "{FFC800}Оберіть робочу точку",
        body,
        "Обрати",
        "Назад");
    return 1;
}

static stock Internal_ShowEditBizNodeOutputSelect(playerid, enterprise_slot)
{
    if (!Enterprise_IsValid(enterprise_slot))
    {
        return 0;
    }

    new const E_ENTERPRISE_TYPE:eType = Enterprise_GetType(enterprise_slot);
    new const bool:isReg = Enterprise_IsRegistered(enterprise_slot);
    sEditBizOutputCount[playerid] = 0;

    new body[512];
    body[0] = EOS;

    new candidateItems[8];
    new candidateCount = 0;

    switch (eType)
    {
        case ENTERPRISE_MINE_ORE, ENTERPRISE_METALLURGY:
        {
            candidateItems[candidateCount++] = 77; // Iron Ore
            candidateItems[candidateCount++] = 79; // Raw Water
        }
        case ENTERPRISE_OIL_RIG, ENTERPRISE_GAS_STATION:
        {
            candidateItems[candidateCount++] = 76; // Crude Oil
            candidateItems[candidateCount++] = 79; // Raw Water
        }
        case ENTERPRISE_SAWMILL:
        {
            candidateItems[candidateCount++] = 78; // Raw Log
            candidateItems[candidateCount++] = 88; // Planks
            if (!isReg)
            {
                candidateItems[candidateCount++] = 67; // Marijuana Brick
            }
        }
        case ENTERPRISE_FARM:
        {
            candidateItems[candidateCount++] = 80; // Grain and Flour
            candidateItems[candidateCount++] = 79; // Raw Water
            candidateItems[candidateCount++] = 78; // Raw Log
            if (!isReg)
            {
                candidateItems[candidateCount++] = 67; // Marijuana Brick
                candidateItems[candidateCount++] = 81; // Chemical Precursors
            }
        }
        case ENTERPRISE_REFINERY, ENTERPRISE_WORKBENCH_CHEM, ENTERPRISE_FACTORY, ENTERPRISE_CHOP_SHOP:
        {
            candidateItems[candidateCount++] = 76; // Crude Oil
            candidateItems[candidateCount++] = 81; // Chemical Precursors
            candidateItems[candidateCount++] = 79; // Raw Water
            if (!isReg)
            {
                candidateItems[candidateCount++] = 67; // Marijuana Brick
            }
        }
        default:
        {
            candidateItems[candidateCount++] = 80; // Grain and Flour
            candidateItems[candidateCount++] = 79; // Raw Water
            candidateItems[candidateCount++] = 77; // Iron Ore
            candidateItems[candidateCount++] = 78; // Raw Log
            candidateItems[candidateCount++] = 76; // Crude Oil
        }
    }

    for (new i = 0; i < candidateCount && sEditBizOutputCount[playerid] < 16; i++)
    {
        new const defId = candidateItems[i];
        if (!Item_IsValid(defId))
        {
            continue;
        }
        new itemName[64], line[96];
        Item_GetName(defId, itemName, sizeof(itemName));
        format(line, sizeof(line), "%d. %s (ID предмета #%d)\n", sEditBizOutputCount[playerid] + 1, itemName, defId);
        strcat(body, line, sizeof(body));
        sEditBizOutputMap[playerid][sEditBizOutputCount[playerid]++] = defId;
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_EDITBIZ_NODE_OUTPUT,
        DIALOG_STYLE_LIST,
        "{FFC800}Оберіть ресурс видобутку",
        body,
        "Застосувати",
        "Назад");
    return 1;
}

stock Economy_OpenPlayerEditBiz(playerid, enterprise_slot = INVALID_ENTERPRISE_ID)
{
    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Редактор бізнесу]: Спочатку завершіть вхід за персонажа.");
        return 0;
    }
    if (!Character_IsAlive(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Редактор бізнесу]: Мертвий персонаж не може налаштовувати підприємство.");
        return 0;
    }

    if (!Enterprise_IsValid(enterprise_slot))
    {
        enterprise_slot = Enterprise_FindNearest(playerid, ENTERPRISE_WORK_RADIUS);
    }
    if (!Enterprise_IsValid(enterprise_slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Редактор бізнесу]: Підійдіть на відстань до 45.0 м від пікапу підприємства для /editbiz.");
        return 0;
    }
    if (!Enterprise_IsOwnedByPlayer(playerid, enterprise_slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Редактор бізнесу]: Ви не є власником цього підприємства (або немає права ORG_PERM_MANAGE_POINTS).");
        return 0;
    }

    Internal_ShowEditBizMainDialog(playerid, enterprise_slot);
    return 1;
}

static stock bool:Internal_IsAuthorizedLawRaidOfficer(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        return false;
    }
    new const orgId = Character_GetOrgId(playerid);
    // LSPD (2), SFPD (3), LVPD (4), SASD (5), FBI (9)
    if (orgId == 2 || orgId == 3 || orgId == 4 || orgId == 5 || orgId == 9)
    {
        return true;
    }
    return false;
}

stock Economy_RaidClandestineEnterprise(playerid)
{
    if (!Character_IsLoaded(playerid) || !Character_IsAlive(playerid))
    {
        return 0;
    }
    if (IsPlayerInAnyVehicle(playerid) || Survival_IsCuffed(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Рейд]: Для проведення рейду ви маєте бути пішки та без кайданок.");
        return 0;
    }
    if (!Internal_IsAuthorizedLawRaidOfficer(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Рейд]: Лише уповноважені офіцери LSPD, SFPD, LVPD, SASD та FBI можуть виконати /raidbiz.");
        return 0;
    }

    new const entSlot = Enterprise_FindNearest(playerid, PLAYER_ENT_RAID_RADIUS_M);
    if (!Enterprise_IsValid(entSlot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Рейд]: Підійдіть на 4.0 м до пікапу незареєстрованого підпільного бізнесу для /raidbiz.");
        return 0;
    }
    if (Enterprise_IsRegistered(entSlot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Рейд]: Це підприємство легально зареєстроване і не може бути ліквідоване без рішення суду.");
        return 0;
    }

    new const entDbId = Enterprise_GetDbId(entSlot);
    new entName[64], typeTitle[32];
    Enterprise_GetName(entSlot, entName, sizeof(entName));
    Enterprise_GetTypeTitleRu(Enterprise_GetType(entSlot), typeTitle, sizeof(typeTitle));

    new const whSlot = Enterprise_GetWarehouseSlot(entSlot);
    new const officerOrgId = Character_GetOrgId(playerid);
    new const orgVaultSlot = Organizations_GetVaultStorage(officerOrgId);
    new const officerLayer1 = Character_GetLayer1Slot(playerid);

    new seizedTotalUnits = 0;
    new seizedStacks = 0;

    if (Storage_IsValidSlot(whSlot) && Storage_AreItemsReady(whSlot))
    {
        new const dstStorage = Storage_IsValidSlot(orgVaultSlot) ? orgVaultSlot : officerLayer1;
        if (Storage_IsValidSlot(dstStorage))
        {
            new itemSlot = Storage_GetFirstItemSlot(whSlot);
            while (itemSlot != INVALID_STORAGE_ITEM_SLOT)
            {
                new const nextSlot = Storage_GetNextItemSlot(itemSlot);
                new const defId = Storage_GetItemDefId(itemSlot);
                new const amt = Storage_GetItemAmount(itemSlot);
                if (defId > 0 && amt > 0)
                {
                    if (Storage_TransferItem(playerid, whSlot, itemSlot, dstStorage, amt, Character_GetId(playerid)) == STORAGE_RES_OK)
                    {
                        seizedTotalUnits += amt;
                        seizedStacks++;
                    }
                }
                itemSlot = nextSlot;
            }
        }
    }

    new const seizedReserveUsd = Enterprise_GetReserve(entSlot);
    if (seizedReserveUsd > 0)
    {
        new raidDetails[160];
        format(raidDetails, sizeof(raidDetails),
            "Seized $%d USD reserve during law enforcement raid on clandestine enterprise #%d (%s)",
            seizedReserveUsd, entDbId, entName);
        Organizations_AddGovernmentFunds(seizedReserveUsd, raidDetails);
    }

    Internal_DeleteEnterpriseOrders(entSlot);
    Enterprise_DeleteDynamic(entSlot);
    Survival_RecalculateEncumbrance(playerid);

    new officerName[MAX_PLAYER_NAME + 1], orgTag[16];
    Character_GetRpName(playerid, officerName, sizeof(officerName));
    Organizations_GetTag(officerOrgId, orgTag, sizeof(orgTag));

    new dispatchMsg[240];
    format(dispatchMsg, sizeof(dispatchMsg),
        "[Рейд правоохоронців]: Офіцер %s %s ліквідував підпільний об'єкт '%s' (%s #%d) — вилучено %d од. контрабанди (%d пакунків) та $%d USD.",
        orgTag, officerName, entName, typeTitle, entDbId, seizedTotalUnits, seizedStacks, seizedReserveUsd);

    foreach (new p : Player)
    {
        if (Character_IsLoaded(p))
        {
            new const pOrg = Character_GetOrgId(p);
            if (pOrg == 1 || pOrg == 2 || pOrg == 3 || pOrg == 4 || pOrg == 5 || pOrg == 9)
            {
                SendClientMessage(p, COLOR_UI_SUCCESS, dispatchMsg);
            }
        }
    }
    if (Character_GetOrgId(playerid) != 1 && !Internal_IsAuthorizedLawRaidOfficer(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_SUCCESS, dispatchMsg);
    }

    Audit_Log(
        Character_GetId(playerid),
        "ENTERPRISE_RAID_DISMANTLE",
        "CLANDESTINE_BIZ",
        "LAW_ENFORCEMENT",
        0,
        seizedTotalUnits,
        dispatchMsg);
    return 1;
}

CMD:foundbiz(playerid, params[])
{
    #pragma unused params
    Economy_OpenFoundBizConstructor(playerid);
    return 1;
}
alias:foundbiz("createbiz", "establishbiz");

CMD:editbiz(playerid, params[])
{
    new entSlot = INVALID_ENTERPRISE_ID;
    new const argDbId = strval(params);
    if (argDbId > 0)
    {
        entSlot = Enterprise_FindByDbId(argDbId);
    }
    Economy_OpenPlayerEditBiz(playerid, entSlot);
    return 1;
}
alias:editbiz("bizconfig", "bizedit");

CMD:raidbiz(playerid, params[])
{
    #pragma unused params
    Economy_RaidClandestineEnterprise(playerid);
    return 1;
}
alias:raidbiz("seizebiz", "dismantlebiz");

static stock Internal_HandleFoundAndEditBizDialog(playerid, dialogid, response, listitem, const inputtext[])
{
    switch (dialogid)
    {
        case DIALOG_FOUNDBIZ_MAIN:
        {
            if (!response)
            {
                sFoundBizBuilder[playerid][E_FBB_ACTIVE] = false;
                return Y_HOOKS_BREAK_RETURN_1;
            }
            switch (listitem)
            {
                case 0: // Found & Establish Enterprise
                {
                    if (!Internal_ValidateAndCommitFoundBiz(playerid))
                    {
                        Internal_ShowFoundBizDialog(playerid);
                    }
                }
                case 1: // Registration Status
                {
                    new const feeUsd = Internal_GetLegalRegFeeUsd(playerid);
                    new body[512];
                    format(body, sizeof(body),
                        "1. {66CC66}Режим 1: Легальне підприємство{FFFFFF} (Збір: $%d USD | Citizen + SSN | Сповіщає Уряд/FBI)\n" \
                        "2. {FF6666}Режим 2: Підпільний об'єкт{FFFFFF} (Збір: $2,500 + Матеріали | Доступно іммігрантам | Поза реєстром)",
                        feeUsd);
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_FOUNDBIZ_REG_MODE,
                        DIALOG_STYLE_LIST,
                        "{FFC800}Оберіть режим реєстрації підприємства",
                        body,
                        "Обрати",
                        "Назад");
                }
                case 2: // Ownership Mode
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_FOUNDBIZ_OWNER_MODE,
                        DIALOG_STYLE_LIST,
                        "{FFC800}Оберіть форму власності",
                        "1. Особиста власність персонажа (Макс. 2 підприємства на персонажа)\n" \
                        "2. Власність організації / фракції (Макс. 3 підприємства — потрібен лідер/офіцер)",
                        "Обрати",
                        "Назад");
                }
                case 3: // Enterprise Type
                {
                    sFoundBizTypeCount[playerid] = 0;
                    new body[640];
                    body[0] = EOS;

                    if (sFoundBizBuilder[playerid][E_FBB_IS_REGISTERED])
                    {
                        new const E_ENTERPRISE_TYPE:legalTypes[9] =
                        {
                            ENTERPRISE_FARM,
                            ENTERPRISE_SAWMILL,
                            ENTERPRISE_MINE_ORE,
                            ENTERPRISE_OIL_RIG,
                            ENTERPRISE_REFINERY,
                            ENTERPRISE_METALLURGY,
                            ENTERPRISE_FACTORY,
                            ENTERPRISE_RETAIL_SHOP,
                            ENTERPRISE_GAS_STATION
                        };
                        for (new i = 0; i < sizeof(legalTypes); i++)
                        {
                            new tTitle[32], line[96];
                            Enterprise_GetTypeTitleRu(legalTypes[i], tTitle, sizeof(tTitle));
                            format(line, sizeof(line), "%d. %s\n", i + 1, tTitle);
                            strcat(body, line, sizeof(body));
                            sFoundBizTypeMap[playerid][sFoundBizTypeCount[playerid]++] = legalTypes[i];
                        }
                    }
                    else
                    {
                        new const E_ENTERPRISE_TYPE:illegalTypes[6] =
                        {
                            ENTERPRISE_WORKBENCH_CHEM,
                            ENTERPRISE_FACTORY,
                            ENTERPRISE_REFINERY,
                            ENTERPRISE_CHOP_SHOP,
                            ENTERPRISE_FARM,
                            ENTERPRISE_SAWMILL
                        };
                        for (new i = 0; i < sizeof(illegalTypes); i++)
                        {
                            new tTitle[32], line[96];
                            Enterprise_GetTypeTitleRu(illegalTypes[i], tTitle, sizeof(tTitle));
                            format(line, sizeof(line), "%d. %s (%s)\n",
                                i + 1,
                                tTitle,
                                (illegalTypes[i] == ENTERPRISE_FARM || illegalTypes[i] == ENTERPRISE_SAWMILL)
                                    ? ("Відкрита плантація")
                                    : ("Лабораторія в гаражі/приміщенні"));
                            strcat(body, line, sizeof(body));
                            sFoundBizTypeMap[playerid][sFoundBizTypeCount[playerid]++] = illegalTypes[i];
                        }
                    }

                    ShowPlayerDialog(
                        playerid,
                        DIALOG_FOUNDBIZ_TYPE,
                        DIALOG_STYLE_LIST,
                        "{FFC800}Оберіть тип підприємства",
                        body,
                        "Обрати",
                        "Назад");
                }
                case 4: // Enterprise Name
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_FOUNDBIZ_NAME,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Вкажіть назву підприємства",
                        "Введіть відображувану назву підприємства (3..60 символів):",
                        "Зберегти",
                        "Назад");
                }
                case 5: // Pickup Model
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_FOUNDBIZ_PICKUP,
                        DIALOG_STYLE_LIST,
                        "{FFC800}Оберіть модель головного пікапу",
                        "1. Знак долара ($ - Модель 1274)\n" \
                        "2. Промисловий ящик (Модель 1271)\n" \
                        "3. Діловий кейс (Модель 1210)\n" \
                        "4. Гайковий ключ (Модель 3096)\n" \
                        "5. Промислова бочка (Модель 1225)\n" \
                        "6. Рослина / Кущ (Модель 804)",
                        "Обрати",
                        "Назад");
                }
                case 6: // Work Mode
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_FOUNDBIZ_WORK_MODE,
                        DIALOG_STYLE_LIST,
                        "{FFC800}Оберіть початковий режим роботи",
                        "1. MANUAL_EXTRACT (Видобуток ресурсів одразу в інвентар Шару 1)\n" \
                        "2. CARRY_PROP (Перенесення 3D-вантажу в руках до чекпойнта складу)",
                        "Обрати",
                        "Назад");
                }
                case 7: // Initial Reserve
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_FOUNDBIZ_RESERVE,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Стартовий обіговий резерв ($ USD)",
                        "Введіть стартовий обіговий капітал (reserve_usd) з готівки в кишенях (0..5000000):",
                        "Зберегти",
                        "Назад");
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_FOUNDBIZ_REG_MODE:
        {
            if (response)
            {
                if (listitem == 0)
                {
                    sFoundBizBuilder[playerid][E_FBB_IS_REGISTERED] = true;
                    if (sFoundBizBuilder[playerid][E_FBB_TYPE] == ENTERPRISE_CHOP_SHOP ||
                        sFoundBizBuilder[playerid][E_FBB_TYPE] == ENTERPRISE_WORKBENCH_CHEM)
                    {
                        sFoundBizBuilder[playerid][E_FBB_TYPE] = ENTERPRISE_FACTORY;
                    }
                }
                else
                {
                    sFoundBizBuilder[playerid][E_FBB_IS_REGISTERED] = false;
                    if (sFoundBizBuilder[playerid][E_FBB_TYPE] != ENTERPRISE_FACTORY &&
                        sFoundBizBuilder[playerid][E_FBB_TYPE] != ENTERPRISE_REFINERY &&
                        sFoundBizBuilder[playerid][E_FBB_TYPE] != ENTERPRISE_WORKBENCH_CHEM &&
                        sFoundBizBuilder[playerid][E_FBB_TYPE] != ENTERPRISE_CHOP_SHOP &&
                        sFoundBizBuilder[playerid][E_FBB_TYPE] != ENTERPRISE_FARM &&
                        sFoundBizBuilder[playerid][E_FBB_TYPE] != ENTERPRISE_SAWMILL)
                    {
                        sFoundBizBuilder[playerid][E_FBB_TYPE] = ENTERPRISE_WORKBENCH_CHEM;
                    }
                }
            }
            Internal_ShowFoundBizDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_FOUNDBIZ_OWNER_MODE:
        {
            if (response)
            {
                if (listitem == 1)
                {
                    new const orgId = Character_GetOrgId(playerid);
                    if (orgId <= 0 || !Organizations_CanManageEnterprise(playerid, orgId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR,
                            "[Заснування бізнесу]: У вас немає прав керівника організації для заснування фракційного бізнесу.");
                    }
                    else
                    {
                        sFoundBizBuilder[playerid][E_FBB_FOR_ORG] = true;
                    }
                }
                else
                {
                    sFoundBizBuilder[playerid][E_FBB_FOR_ORG] = false;
                }
            }
            Internal_ShowFoundBizDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_FOUNDBIZ_TYPE:
        {
            if (response && listitem >= 0 && listitem < sFoundBizTypeCount[playerid])
            {
                sFoundBizBuilder[playerid][E_FBB_TYPE] = sFoundBizTypeMap[playerid][listitem];
            }
            Internal_ShowFoundBizDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_FOUNDBIZ_NAME:
        {
            if (response)
            {
                new const len = strlen(inputtext);
                if (len < 3 || len > 60)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR,
                        "[Заснування бізнесу]: Назва підприємства має містити від 3 до 60 символів.");
                }
                else
                {
                    format(sFoundBizBuilder[playerid][E_FBB_NAME], 64, "%s", inputtext);
                }
            }
            Internal_ShowFoundBizDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_FOUNDBIZ_PICKUP:
        {
            if (response && listitem >= 0 && listitem < sizeof(sCuratedEntPickupModels))
            {
                sFoundBizBuilder[playerid][E_FBB_PICKUP_MODEL] = sCuratedEntPickupModels[listitem];
            }
            Internal_ShowFoundBizDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_FOUNDBIZ_WORK_MODE:
        {
            if (response)
            {
                sFoundBizBuilder[playerid][E_FBB_WORK_MODE] =
                    (listitem == 1) ? ENT_WORK_CARRY_PROP : ENT_WORK_INVENTORY;
            }
            Internal_ShowFoundBizDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_FOUNDBIZ_RESERVE:
        {
            if (response)
            {
                new const val = strval(inputtext);
                if (val < 0 || val > 5000000)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR,
                        "[Заснування бізнесу]: Сума резерву має бути від $0 до $5,000,000 USD.");
                }
                else
                {
                    sFoundBizBuilder[playerid][E_FBB_RESERVE_USD] = val;
                }
            }
            Internal_ShowFoundBizDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_EDITBIZ_MAIN:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new const entSlot = sEditBizEntSlot[playerid];
            if (!Enterprise_IsValid(entSlot) || !Enterprise_IsOwnedByPlayer(playerid, entSlot))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Редактор бізнесу]: У вас більше немає доступу до цього підприємства.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            switch (listitem)
            {
                case 0: // 1. Rename Enterprise
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_EDITBIZ_RENAME,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Перейменувати підприємство",
                        "Введіть нову назву для вашого підприємства (3..60 символів):",
                        "Зберегти",
                        "Назад");
                }
                case 1: // 2. Relocate Main Pickup to My Position
                {
                    new const pInt = GetPlayerInterior(playerid);
                    new const pVw = GetPlayerVirtualWorld(playerid);
                    if (pInt != Enterprise_GetInterior(entSlot) || pVw != Enterprise_GetVirtualWorld(entSlot))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR,
                            "[Редактор бізнесу]: Ви маєте перебувати в тому самому приміщенні/світі для переміщення пікапу.");
                        Internal_ShowEditBizMainDialog(playerid, entSlot);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }

                    new Float:px, Float:py, Float:pz;
                    GetPlayerPos(playerid, px, py, pz);

                    if (!Enterprise_CheckClearance(px, py, pz, pInt, pVw, PLAYER_ENT_MIN_CLEARANCE_M, entSlot))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR,
                            "[Редактор бізнесу]: Неможливо перемістити сюди: мінімальна дистанція до інших підприємств — 25.0 м.");
                        Internal_ShowEditBizMainDialog(playerid, entSlot);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }

                    if (!Enterprise_IsRegistered(entSlot) && pInt == 0 && pVw == 0 &&
                        Internal_IsNearSensitivePoint(px, py, pz, PLAYER_ENT_CLANDESTINE_SAFE_M))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR,
                            "[Редактор бізнесу]: Підпільний пікап має бути щонайменше за 80.0 м від держустанов, поліції та портів.");
                        Internal_ShowEditBizMainDialog(playerid, entSlot);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }

                    Enterprise_SetPosition(entSlot, px, py, pz, pInt, pVw);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS,
                        "[Редактор бізнесу]: Головний пікап та 3D-мітку переміщено на вашу поточну позицію.");

                    new auditDetails[160];
                    format(auditDetails, sizeof(auditDetails),
                        "Relocated Enterprise #%d main pickup to (%.2f, %.2f, %.2f)",
                        Enterprise_GetDbId(entSlot), px, py, pz);
                    Audit_Log(Character_GetId(playerid), "ENTERPRISE_RELOCATE", "CHARACTER", "ENTERPRISE",
                        0, Enterprise_GetDbId(entSlot), auditDetails);

                    Internal_ShowEditBizMainDialog(playerid, entSlot);
                }
                case 2: // 3. Change Main Pickup Model
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_EDITBIZ_PICKUP_MODEL,
                        DIALOG_STYLE_LIST,
                        "{FFC800}Змінити модель головного пікапу",
                        "1. Знак долара ($ - Модель 1274)\n" \
                        "2. Промисловий ящик (Модель 1271)\n" \
                        "3. Діловий кейс (Модель 1210)\n" \
                        "4. Гайковий ключ (Модель 3096)\n" \
                        "5. Промислова бочка (Модель 1225)\n" \
                        "6. Рослина / Кущ (Модель 804)",
                        "Застосувати",
                        "Назад");
                }
                case 3: // 4. Configure Work Mode
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_EDITBIZ_WORK_MODE,
                        DIALOG_STYLE_LIST,
                        "{FFC800}Налаштування режиму роботи",
                        "1. MANUAL_EXTRACT (Працівники добувають ресурси одразу в Шар 1)\n" \
                        "2. CARRY_PROP (Працівники переносять 3D-вантаж до чекпойнта складу)",
                        "Застосувати",
                        "Назад");
                }
                case 4: // 5. Manage Work Nodes
                {
                    Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
                }
                case 5: // 6. Upgrade Warehouse Storage Capacity
                {
                    new const whSlot = Enterprise_GetWarehouseSlot(entSlot);
                    if (!Storage_IsValidSlot(whSlot))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "[Редактор бізнесу]: Складське сховище недоступне.");
                        Internal_ShowEditBizMainDialog(playerid, entSlot);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    new const curMaxW = Storage_GetMaxWeight(whSlot);
                    new const curMaxV = Storage_GetMaxVolume(whSlot);
                    if (curMaxW >= PLAYER_ENT_UPGRADE_MAX_WEIGHT_G)
                    {
                        SendClientMessage(playerid, COLOR_UI_INFO,
                            "[Редактор бізнесу]: Склад цього підприємства вже досяг максимуму 5,000 кг / 5,000 л.");
                        Internal_ShowEditBizMainDialog(playerid, entSlot);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }

                    new body[384];
                    format(body, sizeof(body),
                        "Розширити місткість складу для підприємства #%d?\n\n" \
                        "Поточна місткість: %d кг / %d л\n" \
                        "Нова місткість: %d кг / %d л (+250 кг / +250 л)\n\n" \
                        "Вартість покращення (Zero-Faucet):\n" \
                        "- $2,500 USD (із резерву підприємства або готівкою)\n" \
                        "- 2x Лист сталі (ID #82 у Шарі 1)",
                        Enterprise_GetDbId(entSlot),
                        curMaxW / 1000, curMaxV / 1000,
                        (curMaxW + PLAYER_ENT_UPGRADE_STEP_WEIGHT_G) / 1000,
                        (curMaxV + PLAYER_ENT_UPGRADE_STEP_VOLUME_ML) / 1000);

                    ShowPlayerDialog(
                        playerid,
                        DIALOG_EDITBIZ_UPGRADE_CONFIRM,
                        DIALOG_STYLE_MSGBOX,
                        "{FFC800}Розширення місткості складу",
                        body,
                        "Покращити",
                        "Назад");
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_EDITBIZ_RENAME:
        {
            new const entSlot = sEditBizEntSlot[playerid];
            if (!Enterprise_IsValid(entSlot) || !Enterprise_IsOwnedByPlayer(playerid, entSlot))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (response)
            {
                new const len = strlen(inputtext);
                if (len < 3 || len > 60)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR,
                        "[Редактор бізнесу]: Назва підприємства має містити від 3 до 60 символів.");
                }
                else
                {
                    Enterprise_SetName(entSlot, inputtext);
                    new msg[160];
                    format(msg, sizeof(msg), "[Редактор бізнесу]: Підприємство перейменовано на \"%s\".", inputtext);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

                    new auditDetails[160];
                    format(auditDetails, sizeof(auditDetails),
                        "Renamed Enterprise #%d to '%s'", Enterprise_GetDbId(entSlot), inputtext);
                    Audit_Log(Character_GetId(playerid), "ENTERPRISE_RENAME", "CHARACTER", "ENTERPRISE",
                        0, Enterprise_GetDbId(entSlot), auditDetails);
                }
            }
            Internal_ShowEditBizMainDialog(playerid, entSlot);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_EDITBIZ_PICKUP_MODEL:
        {
            new const entSlot = sEditBizEntSlot[playerid];
            if (!Enterprise_IsValid(entSlot) || !Enterprise_IsOwnedByPlayer(playerid, entSlot))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (response && listitem >= 0 && listitem < sizeof(sCuratedEntPickupModels))
            {
                new const modelId = sCuratedEntPickupModels[listitem];
                Enterprise_SetPickupModel(entSlot, modelId);

                new modelTitle[48], msg[160];
                Internal_GetPickupModelTitle(modelId, modelTitle, sizeof(modelTitle));
                format(msg, sizeof(msg), "[Редактор бізнесу]: Модель головного пікапу змінено на %s.", modelTitle);
                SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
            }
            Internal_ShowEditBizMainDialog(playerid, entSlot);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_EDITBIZ_WORK_MODE:
        {
            new const entSlot = sEditBizEntSlot[playerid];
            if (!Enterprise_IsValid(entSlot) || !Enterprise_IsOwnedByPlayer(playerid, entSlot))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (response)
            {
                new const E_ENTERPRISE_WORK_MODE:newMode =
                    (listitem == 1) ? ENT_WORK_CARRY_PROP : ENT_WORK_INVENTORY;
                Enterprise_SetWorkMode(entSlot, newMode);
                SendClientMessage(playerid, COLOR_UI_SUCCESS,
                    (newMode == ENT_WORK_CARRY_PROP)
                        ? ("[Редактор бізнесу]: Режим роботи змінено на CARRY_PROP (перенесення 3D-вантажу).")
                        : ("[Редактор бізнесу]: Режим роботи змінено на MANUAL_EXTRACT (видобуток у Шар 1)."));
            }
            Internal_ShowEditBizMainDialog(playerid, entSlot);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_EDITBIZ_NODES_MENU:
        {
            new const entSlot = sEditBizEntSlot[playerid];
            if (!Enterprise_IsValid(entSlot) || !Enterprise_IsOwnedByPlayer(playerid, entSlot))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!response)
            {
                Internal_ShowEditBizMainDialog(playerid, entSlot);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            switch (listitem)
            {
                case 0: // 1. Add Work Node at My Position
                {
                    new const entDbId = Enterprise_GetDbId(entSlot);
                    new const currentNodes = WorkPoint_CountForEnterprise(entDbId);
                    new const maxNodes = Enterprise_GetMaxWorkNodes(entSlot);
                    if (currentNodes >= maxNodes)
                    {
                        new msg[160];
                        format(msg, sizeof(msg),
                            "[Редактор бізнесу]: Досягнуто максимум робочих точок (%d / %d).",
                            currentNodes, maxNodes);
                        SendClientMessage(playerid, COLOR_UI_ERROR, msg);
                        Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }

                    new const pInt = GetPlayerInterior(playerid);
                    new const pVw = GetPlayerVirtualWorld(playerid);
                    if (pInt != Enterprise_GetInterior(entSlot) || pVw != Enterprise_GetVirtualWorld(entSlot))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR,
                            "[Редактор бізнесу]: Робочі точки мають бути в тому самому інтер'єрі та віртуальному світі.");
                        Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }

                    new Float:px, Float:py, Float:pz, Float:ex, Float:ey, Float:ez;
                    GetPlayerPos(playerid, px, py, pz);
                    Enterprise_GetPos(entSlot, ex, ey, ez);

                    if (Utils_GetDistance3D(px, py, pz, ex, ey, ez) > PLAYER_ENT_NODE_MAX_RADIUS_M)
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR,
                            "[Редактор бізнесу]: Робочі точки мають розташовуватися в радіусі 45.0 м від головного пікапу.");
                        Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }

                    // Deduct $250 USD from reserve_usd or player pocket cash
                    new bool:paidFromReserve = false;
                    if (Enterprise_GetReserve(entSlot) >= PLAYER_ENT_NODE_ADD_COST_USD)
                    {
                        Enterprise_TakeReserve(entSlot, PLAYER_ENT_NODE_ADD_COST_USD);
                        paidFromReserve = true;
                    }
                    else if (Character_GetPhysicalCashUsd(playerid) >= PLAYER_ENT_NODE_ADD_COST_USD &&
                             Character_RemovePhysicalCashUsd(playerid, PLAYER_ENT_NODE_ADD_COST_USD))
                    {
                        paidFromReserve = false;
                    }
                    else
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR,
                            "[Редактор бізнесу]: Додавання робочої точки коштує $250 USD (з резерву або готівкою).");
                        Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }

                    if (!paidFromReserve)
                    {
                        Survival_RecalculateEncumbrance(playerid);
                    }

                    new const defaultOut = Enterprise_GetResolvedYieldItem(entSlot);
                    new const wpSlot = WorkPoint_AddNode(entDbId, px, py, pz, pInt, pVw, 30, 0, defaultOut);
                    if (wpSlot == INVALID_WORK_POINT_SLOT)
                    {
                        if (paidFromReserve)
                        {
                            Enterprise_AddReserve(entSlot, PLAYER_ENT_NODE_ADD_COST_USD);
                        }
                        else
                        {
                            Character_AddPhysicalCashUsd(playerid, PLAYER_ENT_NODE_ADD_COST_USD, CASH_FLAG_CLEAN);
                        }
                        SendClientMessage(playerid, COLOR_UI_ERROR,
                            "[Редактор бізнесу]: Не вдалося створити робочу точку (пул робочих точок заповнено).");
                        Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }

                    new wpDbId, wpEntId, nodeIdx, cdSec;
                    WorkPoint_GetInfo(wpSlot, wpDbId, wpEntId, nodeIdx, cdSec);

                    new msg[224];
                    format(msg, sizeof(msg),
                        "[Редактор бізнесу]: Додано робочу точку #%d у (%.1f, %.1f, %.1f) за $%d USD (%s).",
                        nodeIdx, px, py, pz, PLAYER_ENT_NODE_ADD_COST_USD,
                        paidFromReserve ? ("оплачено з резерву підприємства") : ("оплачено готівкою"));
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

                    Audit_Log(
                        Character_GetId(playerid),
                        "ENTERPRISE_NODE_ADD",
                        paidFromReserve ? "ENTERPRISE_RESERVE" : "PLAYER_CASH",
                        "WORK_NODE",
                        defaultOut,
                        PLAYER_ENT_NODE_ADD_COST_USD,
                        msg);

                    Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
                }
                case 1: // 2. Move Existing Node to My Position
                {
                    Internal_ShowEditBizNodeSelector(playerid, entSlot, EDITBIZ_NODE_OP_MOVE);
                }
                case 2: // 3. Change Node Object Model & Output Item
                {
                    Internal_ShowEditBizNodeSelector(playerid, entSlot, EDITBIZ_NODE_OP_MODEL_OUTPUT);
                }
                case 3: // 4. Set Node Cooldown (15..300 sec)
                {
                    Internal_ShowEditBizNodeSelector(playerid, entSlot, EDITBIZ_NODE_OP_COOLDOWN);
                }
                case 4: // 5. Delete Work Node
                {
                    Internal_ShowEditBizNodeSelector(playerid, entSlot, EDITBIZ_NODE_OP_DELETE);
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_EDITBIZ_NODE_SELECT:
        {
            new const entSlot = sEditBizEntSlot[playerid];
            if (!Enterprise_IsValid(entSlot) || !Enterprise_IsOwnedByPlayer(playerid, entSlot))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!response || listitem < 0 || listitem >= sEditBizNodeCount[playerid])
            {
                Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const wpSlot = sEditBizNodeMap[playerid][listitem];
            new wpDbId, wpEntId, nodeIdx, cdSec;
            if (!WorkPoint_GetInfo(wpSlot, wpDbId, wpEntId, nodeIdx, cdSec) ||
                wpEntId != Enterprise_GetDbId(entSlot))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Редактор бізнесу]: Обрана робоча точка більше недійсна.");
                Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            sEditBizSelectedWpSlot[playerid] = wpSlot;

            switch (sEditBizNodeOp[playerid])
            {
                case EDITBIZ_NODE_OP_NONE:
                {
                    Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
                }
                case EDITBIZ_NODE_OP_MOVE:
                {
                    new const pInt = GetPlayerInterior(playerid);
                    new const pVw = GetPlayerVirtualWorld(playerid);
                    if (pInt != Enterprise_GetInterior(entSlot) || pVw != Enterprise_GetVirtualWorld(entSlot))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR,
                            "[Редактор бізнесу]: Ви маєте перебувати в тому самому інтер'єрі та віртуальному світі.");
                        Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }

                    new Float:px, Float:py, Float:pz, Float:ex, Float:ey, Float:ez;
                    GetPlayerPos(playerid, px, py, pz);
                    Enterprise_GetPos(entSlot, ex, ey, ez);

                    if (Utils_GetDistance3D(px, py, pz, ex, ey, ez) > PLAYER_ENT_NODE_MAX_RADIUS_M)
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR,
                            "[Редактор бізнесу]: Робочі точки мають залишатися в межах 45.0 м від головного пікапу.");
                        Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }

                    WorkPoint_MoveNode(wpSlot, px, py, pz, pInt, pVw);
                    new msg[160];
                    format(msg, sizeof(msg),
                        "[Редактор бізнесу]: Робочу точку #%d переміщено на вашу позицію (%.1f, %.1f, %.1f).",
                        nodeIdx, px, py, pz);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
                    Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
                }
                case EDITBIZ_NODE_OP_MODEL_OUTPUT:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_EDITBIZ_NODE_MODEL,
                        DIALOG_STYLE_LIST,
                        "{FFC800}Оберіть 3D-модель робочої точки",
                        "1. Руда / Пакунок мінералів (Модель 1279)\n" \
                        "2. Колоди / Деревина (Модель 1463)\n" \
                        "3. Тюк сіна (Модель 1454)\n" \
                        "4. Каністра пального/нафти (Модель 1650)\n" \
                        "5. Промисловий ящик (Модель 1271)\n" \
                        "6. Ботанічна рослина / Кущ (Модель 804)\n" \
                        "7. Хімічна / Нафтова бочка (Модель 1225)",
                        "Далі",
                        "Назад");
                }
                case EDITBIZ_NODE_OP_COOLDOWN:
                {
                    new prompt[192];
                    format(prompt, sizeof(prompt),
                        "Введіть час відновлення в секундах для робочої точки #%d (15..300 сек, зараз: %d сек):",
                        nodeIdx, cdSec);
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_EDITBIZ_NODE_COOLDOWN,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Час відновлення точки (15..300 сек)",
                        prompt,
                        "Зберегти",
                        "Назад");
                }
                case EDITBIZ_NODE_OP_DELETE:
                {
                    if (WorkPoint_DeleteNode(wpSlot))
                    {
                        new msg[160];
                        format(msg, sizeof(msg),
                            "[Редактор бізнесу]: Видалено робочу точку #%d (БД #%d).",
                            nodeIdx, wpDbId);
                        SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

                        Audit_Log(
                            Character_GetId(playerid),
                            "ENTERPRISE_NODE_DELETE",
                            "CHARACTER",
                            "WORK_NODE",
                            0,
                            wpDbId,
                            msg);
                    }
                    Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_EDITBIZ_NODE_MODEL:
        {
            new const entSlot = sEditBizEntSlot[playerid];
            if (!Enterprise_IsValid(entSlot) || !Enterprise_IsOwnedByPlayer(playerid, entSlot))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!response)
            {
                Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const nodeModels[7] = { 1279, 1463, 1454, 1650, 1271, 804, 1225 };
            if (listitem >= 0 && listitem < sizeof(nodeModels))
            {
                sEditBizPendingNodeModel[playerid] = nodeModels[listitem];
                Internal_ShowEditBizNodeOutputSelect(playerid, entSlot);
            }
            else
            {
                Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_EDITBIZ_NODE_OUTPUT:
        {
            new const entSlot = sEditBizEntSlot[playerid];
            if (!Enterprise_IsValid(entSlot) || !Enterprise_IsOwnedByPlayer(playerid, entSlot))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!response || listitem < 0 || listitem >= sEditBizOutputCount[playerid])
            {
                Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const wpSlot = sEditBizSelectedWpSlot[playerid];
            new const outDefId = sEditBizOutputMap[playerid][listitem];
            new const objModel = sEditBizPendingNodeModel[playerid];

            if (WorkPoint_SetNodeModelAndOutput(wpSlot, objModel, outDefId))
            {
                new preset = ENT_VISUAL_PRESET_CRATE;
                switch (objModel)
                {
                    case 1279: preset = ENT_VISUAL_PRESET_ORE;
                    case 1463: preset = ENT_VISUAL_PRESET_TIMBER;
                    case 1454: preset = ENT_VISUAL_PRESET_HAY;
                    case 1650, 1225: preset = ENT_VISUAL_PRESET_OIL;
                    case 804: preset = ENT_VISUAL_PRESET_HAY;
                }
                Enterprise_SetYieldAndPreset(entSlot, outDefId, preset);

                new itemName[64], modelTitle[48], msg[224];
                Item_GetName(outDefId, itemName, sizeof(itemName));
                Internal_GetNodeModelTitle(objModel, modelTitle, sizeof(modelTitle));
                format(msg, sizeof(msg),
                    "[Редактор бізнесу]: Робочу точку оновлено: ресурс %s (#%d), об'єкт %s.",
                    itemName, outDefId, modelTitle);
                SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
            }
            Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_EDITBIZ_NODE_COOLDOWN:
        {
            new const entSlot = sEditBizEntSlot[playerid];
            if (!Enterprise_IsValid(entSlot) || !Enterprise_IsOwnedByPlayer(playerid, entSlot))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (response)
            {
                new const cdSec = strval(inputtext);
                if (cdSec < 15 || cdSec > 300)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR,
                        "[Редактор бізнесу]: Час відновлення точки має бути від 15 до 300 секунд.");
                }
                else
                {
                    new const wpSlot = sEditBizSelectedWpSlot[playerid];
                    if (WorkPoint_SetNodeCooldown(wpSlot, cdSec))
                    {
                        new msg[160];
                        format(msg, sizeof(msg),
                            "[Редактор бізнесу]: Час відновлення робочої точки змінено на %d сек.",
                            cdSec);
                        SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
                    }
                }
            }
            Internal_ShowEditBizNodesSubMenu(playerid, entSlot);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_EDITBIZ_UPGRADE_CONFIRM:
        {
            new const entSlot = sEditBizEntSlot[playerid];
            if (!Enterprise_IsValid(entSlot) || !Enterprise_IsOwnedByPlayer(playerid, entSlot))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!response)
            {
                Internal_ShowEditBizMainDialog(playerid, entSlot);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const whSlot = Enterprise_GetWarehouseSlot(entSlot);
            new const layer1Slot = Character_GetLayer1Slot(playerid);
            if (!Storage_IsValidSlot(whSlot) || !Storage_IsValidSlot(layer1Slot))
            {
                Internal_ShowEditBizMainDialog(playerid, entSlot);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const curMaxW = Storage_GetMaxWeight(whSlot);
            new const curMaxV = Storage_GetMaxVolume(whSlot);
            if (curMaxW >= PLAYER_ENT_UPGRADE_MAX_WEIGHT_G)
            {
                SendClientMessage(playerid, COLOR_UI_INFO,
                    "[Редактор бізнесу]: Місткість складу вже на максимумі 5,000 кг.");
                Internal_ShowEditBizMainDialog(playerid, entSlot);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (Storage_CountItemInTree(layer1Slot, ITEM_ID_STEEL_SHEET) < 2)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Редактор бізнесу]: Для розширення складу потрібно 2x Лист сталі (ID #82) у Шарі 1.");
                Internal_ShowEditBizMainDialog(playerid, entSlot);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (!Storage_AcquireMutex(layer1Slot, playerid))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Редактор бізнесу]: Ваш інвентар зараз зайнятий.");
                Internal_ShowEditBizMainDialog(playerid, entSlot);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (Storage_CountItemInTree(layer1Slot, ITEM_ID_STEEL_SHEET) < 2)
            {
                Storage_ReleaseMutex(layer1Slot);
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Редактор бізнесу]: Відсутні 2x Лист сталі у Шарі 1.");
                Internal_ShowEditBizMainDialog(playerid, entSlot);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new bool:paidReserve = false;
            if (Enterprise_GetReserve(entSlot) >= PLAYER_ENT_UPGRADE_COST_USD)
            {
                Enterprise_TakeReserve(entSlot, PLAYER_ENT_UPGRADE_COST_USD);
                paidReserve = true;
            }
            else if (Character_GetPhysicalCashUsd(playerid) >= PLAYER_ENT_UPGRADE_COST_USD &&
                     Character_RemovePhysicalCashUsd(playerid, PLAYER_ENT_UPGRADE_COST_USD))
            {
                paidReserve = false;
            }
            else
            {
                Storage_ReleaseMutex(layer1Slot);
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Редактор бізнесу]: Розширення складу коштує $2,500 USD (у резерві або готівкою).");
                Internal_ShowEditBizMainDialog(playerid, entSlot);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            Storage_RemoveItemInTree(layer1Slot, ITEM_ID_STEEL_SHEET, 2);
            Storage_ReleaseMutex(layer1Slot);
            Survival_RecalculateEncumbrance(playerid);

            new newMaxW = curMaxW + PLAYER_ENT_UPGRADE_STEP_WEIGHT_G;
            new newMaxV = curMaxV + PLAYER_ENT_UPGRADE_STEP_VOLUME_ML;
            if (newMaxW > PLAYER_ENT_UPGRADE_MAX_WEIGHT_G) newMaxW = PLAYER_ENT_UPGRADE_MAX_WEIGHT_G;
            if (newMaxV > PLAYER_ENT_UPGRADE_MAX_VOLUME_ML) newMaxV = PLAYER_ENT_UPGRADE_MAX_VOLUME_ML;

            Storage_SetMaxLimits(whSlot, newMaxW, newMaxV);

            new msg[224];
            format(msg, sizeof(msg),
                "[Редактор бізнесу]: Місткість складу збільшено до %d кг / %d л (витрачено $2,500 USD %s + 2x Лист сталі).",
                newMaxW / 1000, newMaxV / 1000,
                paidReserve ? ("з резерву") : ("готівкою"));
            SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

            Audit_Log(
                Character_GetId(playerid),
                "ENTERPRISE_WH_UPGRADE",
                paidReserve ? "ENTERPRISE_RESERVE" : "PLAYER_CASH",
                "ENTERPRISE_WAREHOUSE",
                ITEM_ID_STEEL_SHEET,
                PLAYER_ENT_UPGRADE_COST_USD,
                msg);

            Internal_ShowEditBizMainDialog(playerid, entSlot);
            return Y_HOOKS_BREAK_RETURN_1;
        }
    }
    return Y_HOOKS_CONTINUE_RETURN_0;
}

hook OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    if (dialogid >= DIALOG_ECONOMY_MENU && dialogid <= DIALOG_ECONOMY_SELL_CONFIRM &&
        !Character_IsAlive(playerid))
    {
        return Y_HOOKS_BREAK_RETURN_1;
    }

    switch (dialogid)
    {
        case DIALOG_ECONOMY_INFO:
        {
            if (response && Enterprise_IsValid(sEconomyPendingEnterprise[playerid]))
            {
                Internal_ShowEnterpriseMenu(playerid, sEconomyPendingEnterprise[playerid]);
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ECONOMY_MENU:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sEconomyMenuActionCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const E_ECONOMY_ACTION:action = sEconomyMenuAction[playerid][listitem];
            new const enterpriseId = sEconomyPendingEnterprise[playerid];
            if (!Enterprise_IsValid(enterpriseId))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            switch (action)
            {
                case ECON_ACTION_INFO:
                {
                    Internal_ShowEnterpriseInfo(playerid, enterpriseId);
                }
                case ECON_ACTION_OBTAIN_WORK_TOOL:
                {
                    Enterprise_IssueWorkTool(playerid, enterpriseId);
                }
                case ECON_ACTION_AUCTION:
                {
                    if (Enterprise_GetOwnership(enterpriseId) != ENTERPRISE_OWN_UNOWNED)
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "[Аукціон]: У цього підприємства вже є власник.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    new const price = Enterprise_GetAuctionPrice(enterpriseId);
                    if (price <= 0)
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "[Аукціон]: Це підприємство не виставлено на аукціон.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    new enterpriseName[64], body[512];
                    Enterprise_GetName(enterpriseId, enterpriseName);
                    format(body, sizeof(body),
                        "Підприємство: %s\nЦіна викупу: $%d\nВаша готівка: $%d\n\nПідтвердьте купівлю. Кошти надійдуть до державної скарбниці.",
                        enterpriseName,
                        price,
                        Character_GetPhysicalCashUsd(playerid));
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ECONOMY_AUCTION,
                        DIALOG_STYLE_MSGBOX,
                        "Аукціон підприємств",
                        body,
                        "Викупити",
                        "Скасувати");
                }
                case ECON_ACTION_MARKET_TRADE:
                {
                    if (!Enterprise_IsPlayerNearWarehouse(playerid, enterpriseId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR,
                            "[Торговий зал]: Підійдіть ближче до складу підприємства.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    Internal_ShowMarket(playerid, enterpriseId);
                }
                case ECON_ACTION_SET_BUY_ORDER, ECON_ACTION_SET_SELL_ORDER, ECON_ACTION_CREATE_CONTRACT, ECON_ACTION_WITHDRAW_GOODS, ECON_ACTION_DEPOSIT_GOODS:
                {
                    if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    if ((action == ECON_ACTION_WITHDRAW_GOODS || action == ECON_ACTION_DEPOSIT_GOODS) &&
                        !Enterprise_IsPlayerNearWarehouse(playerid, enterpriseId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR,
                            "[Підприємство]: Підійдіть ближче до складу для передачі товарів.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    Internal_ShowItemSelection(playerid, enterpriseId, action);
                }
                case ECON_ACTION_DEPOSIT, ECON_ACTION_WITHDRAW, ECON_ACTION_SET_WAGE:
                {
                    if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    sEconomyPendingAction[playerid] = action;

                    new title[96];
                    if (action == ECON_ACTION_DEPOSIT)
                    {
                        format(title, sizeof(title), "Поповнити обіговий капітал ($ USD)");
                    }
                    else if (action == ECON_ACTION_WITHDRAW)
                    {
                        format(title, sizeof(title), "Зняти обіговий капітал ($ USD)");
                    }
                    else
                    {
                        format(title, sizeof(title), "Зарплата працівникам за 1 кг ($ USD)");
                    }

                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ECONOMY_INPUT_AMOUNT,
                        DIALOG_STYLE_INPUT,
                        title,
                        "Введіть додатне ціле число:",
                        "Підтвердити",
                        "Скасувати");
                }
                case ECON_ACTION_MANAGE_ORDERS:
                {
                    if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    Internal_ShowOrdersManagement(playerid, enterpriseId);
                }
                case ECON_ACTION_TRANSFER_BIZ:
                {
                    if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ECONOMY_TRANSFER_INPUT,
                        DIALOG_STYLE_INPUT,
                        "Передати право власності",
                        "Введіть ID гравця, що стоїть поруч із вами (до 8.0 м), для передачі права власності:",
                        "Передати",
                        "Скасувати");
                }
                case ECON_ACTION_EDIT_BIZ:
                {
                    if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "[Бізнес]: Ви не є власником цього підприємства.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    Economy_OpenPlayerEditBiz(playerid, enterpriseId);
                }
                case ECON_ACTION_SELL_BIZ:
                {
                    if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    new const reserveUsd = Enterprise_GetReserve(enterpriseId);
                    new basePrice = Enterprise_GetAuctionPrice(enterpriseId);
                    if (basePrice <= 0) basePrice = 250000;
                    new const payout = (basePrice / 2) + reserveUsd;
                    new body[320];
                    format(body, sizeof(body),
                        "Ви впевнені, що хочете ліквідувати та продати підприємство державі?\n\nБазова вартість: $%d USD\n50%% ліквідаційної вартості: $%d USD\nПоточний обіговий резерв: $%d USD\nЗагальна виплата вам: $%d USD",
                        basePrice, (basePrice / 2), reserveUsd, payout);
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ECONOMY_SELL_CONFIRM,
                        DIALOG_STYLE_MSGBOX,
                        "Продати підприємство на держаукціон",
                        body,
                        "Ліквідувати",
                        "Скасувати");
                }
                case ECON_ACTION_NONE:
                {
                    return Y_HOOKS_BREAK_RETURN_1;
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ECONOMY_ITEM_SELECT:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sEconomyRowCount[playerid])
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Некоректний вибір товару.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const enterpriseId = sEconomyPendingEnterprise[playerid];
            if (!Enterprise_IsValid(enterpriseId) || !Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const itemDefId = sEconomyItemRowMap[playerid][listitem];
            if (!Item_IsValid(itemDefId))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            sEconomyPendingItem[playerid] = itemDefId;

            if (sEconomyPendingAction[playerid] == ECON_ACTION_CREATE_CONTRACT)
            {
                ShowPlayerDialog(
                    playerid,
                    DIALOG_ECONOMY_INPUT_AMOUNT,
                    DIALOG_STYLE_INPUT,
                    "Контракт перевезення",
                    "Введіть кількість одиниць вантажу для перевезення:",
                    "Далі",
                    "Скасувати");
            }
            else if (sEconomyPendingAction[playerid] == ECON_ACTION_WITHDRAW_GOODS)
            {
                ShowPlayerDialog(
                    playerid,
                    DIALOG_ECONOMY_INPUT_AMOUNT,
                    DIALOG_STYLE_INPUT,
                    "Забрати товар зі складу",
                    "Введіть кількість одиниць товару для зняття:",
                    "Забрати",
                    "Скасувати");
            }
            else if (sEconomyPendingAction[playerid] == ECON_ACTION_DEPOSIT_GOODS)
            {
                ShowPlayerDialog(
                    playerid,
                    DIALOG_ECONOMY_INPUT_AMOUNT,
                    DIALOG_STYLE_INPUT,
                    "Покласти товар на склад",
                    "Введіть кількість одиниць товару для перенесення з кишень:",
                    "Покласти",
                    "Скасувати");
            }
            else
            {
                new itemName[64], title[128];
                Item_GetName(itemDefId, itemName);
                format(title, sizeof(title), "%s: ціна за одиницю", itemName);
                ShowPlayerDialog(
                    playerid,
                    DIALOG_ECONOMY_INPUT_PRICE,
                    DIALOG_STYLE_INPUT,
                    title,
                    "Введіть ціну за одиницю в USD:",
                    "Далі",
                    "Скасувати");
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ECONOMY_INPUT_PRICE:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new price = 0;
            if (!Internal_ParsePositiveInt(inputtext, price) || price <= 0 || price > 1000000)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ціна має бути цілим числом від 1 до 1,000,000.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            sEconomyPendingPrice[playerid] = price;
            ShowPlayerDialog(
                playerid,
                DIALOG_ECONOMY_INPUT_TARGET,
                DIALOG_STYLE_INPUT,
                "Цільова кількість",
                "Введіть кількість одиниць товару для купівлі або продажу:",
                "Створити ордер",
                "Cancel");
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ECONOMY_INPUT_TARGET:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new target = 0;
            if (!Internal_ParsePositiveInt(inputtext, target) || target <= 0 || target > 1000000)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Кількість має бути від 1 до 1,000,000.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            Internal_FinishOrderCreation(playerid, target);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ECONOMY_INPUT_AMOUNT:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new amount = 0;
            if (!Internal_ParsePositiveInt(inputtext, amount) || amount <= 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Введіть додатне ціле число.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            Internal_HandleInputAmount(playerid, amount);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ECONOMY_ORDERS:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sEconomyRowCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const enterpriseId = sEconomyPendingEnterprise[playerid];
            if (!Enterprise_IsValid(enterpriseId) || !Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const orderSlot = sEconomyOrderRowMap[playerid][listitem];
            if (orderSlot < 0 || orderSlot >= MAX_MARKET_ORDERS || !sMarketOrders[orderSlot][E_ORDER_VALID])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (sMarketOrders[orderSlot][E_ORDER_ENTERPRISE_ID] != enterpriseId)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Цей ордер належить іншому підприємству.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            sEconomyPendingOrderSlot[playerid] = orderSlot;
            new itemName[64], title[128];
            Item_GetName(sMarketOrders[orderSlot][E_ORDER_ITEM_DEF_ID], itemName);
            format(title, sizeof(title), "Ордер #%d: %s ($%d | %d/%d)",
                sMarketOrders[orderSlot][E_ORDER_DB_ID],
                itemName,
                sMarketOrders[orderSlot][E_ORDER_PRICE_PER_UNIT_USD],
                sMarketOrders[orderSlot][E_ORDER_FULFILLED_AMOUNT],
                sMarketOrders[orderSlot][E_ORDER_TARGET_AMOUNT]);

            ShowPlayerDialog(
                playerid,
                DIALOG_ECONOMY_ORDER_ACTION,
                DIALOG_STYLE_LIST,
                title,
                "1. Змінити ціну та цільову кількість\n2. {FF6666}Скасувати / Видалити ордер",
                "Обрати",
                "Назад");
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ECONOMY_ORDER_ACTION:
        {
            new const enterpriseId = sEconomyPendingEnterprise[playerid];
            if (!response)
            {
                if (Enterprise_IsValid(enterpriseId) && Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
                {
                    Internal_ShowOrdersManagement(playerid, enterpriseId);
                }
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!Enterprise_IsValid(enterpriseId) || !Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const orderSlot = sEconomyPendingOrderSlot[playerid];
            if (orderSlot < 0 || orderSlot >= MAX_MARKET_ORDERS ||
                !sMarketOrders[orderSlot][E_ORDER_VALID] ||
                sMarketOrders[orderSlot][E_ORDER_ENTERPRISE_ID] != enterpriseId)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ордер більше не активний.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (listitem == 0)
            {
                sEconomyPendingItem[playerid] = sMarketOrders[orderSlot][E_ORDER_ITEM_DEF_ID];
                sEconomyPendingAction[playerid] = (sMarketOrders[orderSlot][E_ORDER_TYPE] == MARKET_ORDER_BUY_RAW)
                    ? ECON_ACTION_SET_BUY_ORDER
                    : ECON_ACTION_SET_SELL_ORDER;

                new itemName[64], title[128];
                Item_GetName(sEconomyPendingItem[playerid], itemName);
                format(title, sizeof(title), "%s: Нова ціна за одиницю (Зараз: $%d)",
                    itemName, sMarketOrders[orderSlot][E_ORDER_PRICE_PER_UNIT_USD]);
                ShowPlayerDialog(
                    playerid,
                    DIALOG_ECONOMY_INPUT_PRICE,
                    DIALOG_STYLE_INPUT,
                    title,
                    "Введіть оновлену ціну за одиницю в USD:",
                    "Далі",
                    "Скасувати");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (DB_IsConnected())
            {
                new payload[96];
                format(payload, sizeof(payload),
                    "{\"id\":%d}",
                    sMarketOrders[orderSlot][E_ORDER_DB_ID]);
                Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/economy/orders/delete", payload);
            }

            new auditDetails[160];
            format(auditDetails, sizeof(auditDetails),
                "Order #%d of enterprise #%d has been removed.",
                sMarketOrders[orderSlot][E_ORDER_DB_ID],
                Enterprise_GetDbId(enterpriseId));
            Audit_Log(
                Character_GetId(playerid),
                "ORDER_DELETE",
                "MARKET_ORDER",
                "ENTERPRISE",
                sMarketOrders[orderSlot][E_ORDER_ITEM_DEF_ID],
                sMarketOrders[orderSlot][E_ORDER_TARGET_AMOUNT],
                auditDetails);

            Iter_Remove(MarketOrderIter, orderSlot);
            Internal_ResetMarketOrder(orderSlot);
            SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Підприємство]: Ордер скасовано та видалено.");
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ECONOMY_TRANSFER_INPUT:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new const enterpriseId = sEconomyPendingEnterprise[playerid];
            if (!Enterprise_IsValid(enterpriseId) || !Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new targetId = -1;
            if (!Internal_ParsePositiveInt(inputtext, targetId) && strcmp(inputtext, "0", true) != 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Введіть коректний ID гравця (0..999).");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!strcmp(inputtext, "0", true))
            {
                targetId = 0;
            }
            Internal_ExecuteTransferEnterprise(playerid, enterpriseId, targetId);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ECONOMY_SELL_CONFIRM:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new const enterpriseId = sEconomyPendingEnterprise[playerid];
            if (!Enterprise_IsValid(enterpriseId) || !Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            Internal_ExecuteSellEnterpriseToState(playerid, enterpriseId);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ECONOMY_MARKET:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sEconomyRowCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const enterpriseId = sEconomyPendingEnterprise[playerid];
            new const orderSlot = sEconomyOrderRowMap[playerid][listitem];
            if (!Enterprise_IsValid(enterpriseId) ||
                orderSlot < 0 || orderSlot >= MAX_MARKET_ORDERS ||
                !sMarketOrders[orderSlot][E_ORDER_VALID] ||
                sMarketOrders[orderSlot][E_ORDER_ENTERPRISE_ID] != enterpriseId)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!Enterprise_IsPlayerNearWarehouse(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Торговий майданчик]: Ви занадто далеко від складу.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            sEconomyPendingAction[playerid] = ECON_ACTION_MARKET_TRADE;
            sEconomyPendingOrderSlot[playerid] = orderSlot;

            new itemName[64], body[256];
            Item_GetName(sMarketOrders[orderSlot][E_ORDER_ITEM_DEF_ID], itemName);
            format(body, sizeof(body),
                "Товар: %s\nЦіна: $%d за од.\nВведіть кількість:",
                itemName,
                sMarketOrders[orderSlot][E_ORDER_PRICE_PER_UNIT_USD]);

            ShowPlayerDialog(
                playerid,
                DIALOG_ECONOMY_INPUT_AMOUNT,
                DIALOG_STYLE_INPUT,
                "Торговий майданчик",
                body,
                "Підтвердити",
                "Скасувати");
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ECONOMY_CONTRACT_DEST:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sEconomyContractDestCount[playerid] ||
                listitem >= ECONOMY_CONTRACT_MAX_DESTS)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const enterpriseId = sEconomyPendingEnterprise[playerid];
            if (!Enterprise_IsValid(enterpriseId) || !Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Підприємство]: Ви не є власником цього підприємства.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            Internal_CreateContractToDestination(
                playerid,
                enterpriseId,
                sEconomyPendingItem[playerid],
                sEconomyPendingAmount[playerid],
                sEconomyContractDestType[playerid][listitem],
                sEconomyContractDestId[playerid][listitem]);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ECONOMY_AUCTION:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!Enterprise_IsValid(sEconomyPendingEnterprise[playerid]))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            Internal_ExecuteAuctionBuyout(playerid, sEconomyPendingEnterprise[playerid]);
            return Y_HOOKS_BREAK_RETURN_1;
        }
    }
    if (dialogid >= DIALOG_ENT_BUILDER_INSPECTOR && dialogid <= DIALOG_ENT_BUILDER_COOLDOWN)
    {
        return Internal_HandleEntBuilderDialog(playerid, dialogid, response, listitem, inputtext);
    }
    if (dialogid >= DIALOG_FOUNDBIZ_MAIN && dialogid <= DIALOG_EDITBIZ_UPGRADE_CONFIRM)
    {
        return Internal_HandleFoundAndEditBizDialog(playerid, dialogid, response, listitem, inputtext);
    }
    return Y_HOOKS_CONTINUE_RETURN_0;
}


// =============================================================================
//  9. СИСТЕМНЫЕ ХУКИ (y_hooks)
// =============================================================================

hook OnGameModeInit()
{
    new const loadedOrders = Internal_LoadMarketOrdersSync();

    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        sEconomyPendingEnterprise[i] = INVALID_ENTERPRISE_ID;
        sEconomyPendingAction[i] = ECON_ACTION_NONE;
        sEconomyPendingItem[i] = 0;
        sEconomyPendingPrice[i] = 0;
        sEconomyPendingOrderSlot[i] = -1;
        sEconomyPendingAmount[i] = 0;
        sEconomyContractDestCount[i] = 0;
        sEconomyRowCount[i] = 0;
        sEconomyMenuActionCount[i] = 0;
        sLastEconomyCommandTick[i] = 0;
        Internal_ResetAdminEntEditor(i);
        Internal_ResetFoundBizBuilder(i);
    }

    printf("%s [Systems/Economy] Economy module launched (orders: %d).",
        SERVER_LOG_PREFIX, loadedOrders);
    return 1;
}

hook OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason

    sEconomyPendingEnterprise[playerid] = INVALID_ENTERPRISE_ID;
    sEconomyPendingAction[playerid] = ECON_ACTION_NONE;
    sEconomyPendingItem[playerid] = 0;
    sEconomyPendingPrice[playerid] = 0;
    sEconomyPendingOrderSlot[playerid] = -1;
    sEconomyPendingAmount[playerid] = 0;
    sEconomyContractDestCount[playerid] = 0;
    sEconomyRowCount[playerid] = 0;
    sEconomyMenuActionCount[playerid] = 0;
    sLastEconomyCommandTick[playerid] = 0;
    Internal_ResetAdminEntEditor(playerid);
    Internal_ResetFoundBizBuilder(playerid);
    return 1;
}
