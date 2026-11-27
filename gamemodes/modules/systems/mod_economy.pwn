/*
 * =============================================================================
 *  SAN ANDREAS RP ó ”Ô‡‚ÎÂÌËÂ ÔÂ‰ÔËˇÚËˇÏË, Ï‡„‡ÁËÌ‡ÏË Ë ‡ÛÍˆËÓÌ‡ÏË
 *  ‘‡ÈÎ:      gamemodes/modules/systems/mod_economy.pwn
 *  œÛÌÍÚ:     ROADMAP [6.2] ó ”Ô‡‚ÎÂÌËÂ ÔÂ‰ÔËˇÚËˇÏË Ë ‡ÛÍˆËÓÌ‡ÏË (systems/mod_economy.pwn)
 *   Ó‰ËÓ‚Í‡: Windows-1251 (CP1251) ·ÂÁ BOM
 * =============================================================================
 */

#if defined _mod_economy_included
    #endinput
#endif
#define _mod_economy_included

#include <YSI_Coding\y_hooks>

// =============================================================================
//  1.  ŒÕ—“¿Õ“€, ƒ»¿ÀŒ√» » Œ¡Ÿ»≈ »ƒ≈Õ“»‘» ¿“Œ–€ ÀŒ√»—“» »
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

// =============================================================================
//  2. —“–” “”–€ Œ–ƒ≈–Œ¬ » —Œ—“ŒﬂÕ»≈ ƒ»¿ÀŒ√Œ¬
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
    ECON_ACTION_AUCTION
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
//  3. »Õ ¿œ—”À»–Œ¬¿ÕÕ€≈ œ”À€ » —Œ—“ŒﬂÕ»≈ »√–Œ Œ¬ (static stock)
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

// ÃÓ‰ÛÎ¸ ÎÓ„ËÒÚËÍË ÔÓ‰ÍÎ˛˜‡ÂÚÒˇ ÔÓÁÊÂ: Ó·˙ˇ‚ÎˇÂÏ ÔÛ·ÎË˜Ì˚È API Á‡‡ÌÂÂ.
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
//  4. ¬Õ”“–≈ÕÕ»≈ ‘”Õ ÷»» «¿√–”« » Œ–ƒ≈–Œ¬ (static stock)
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

    if (!DB_IsConnected())
    {
        Internal_SeedBuiltinMarketOrders();
        printf("%s [Systems/Economy] MySQL is unavailable: the built-in order set (%d records) is loaded.",
            SERVER_LOG_PREFIX, TOTAL_BUILTIN_MARKET_ORDERS);
        return TOTAL_BUILTIN_MARKET_ORDERS;
    }

    // –‡ÁÂ¯ÂÌÌ˚È ÒËÌıÓÌÌ˚È Á‡ÔÓÒ ÒÚÓ„Ó ‚ÌÛÚË OnGameModeInit
    new const Cache:cache = mysql_query(gMySQL,
        "SELECT `id`, `enterprise_id`, `order_type`, `item_def_id`, `price_per_unit_usd`, `target_amount`, `fulfilled_amount` FROM `enterprise_market_orders` ORDER BY `id` ASC;",
        true);

    if (!cache_is_valid(cache))
    {
        Internal_SeedBuiltinMarketOrders();
        printf("%s [Systems/Economy] [WARN] Failed to read enterprise_market_orders: built-in set loaded.",
            SERVER_LOG_PREFIX);
        return TOTAL_BUILTIN_MARKET_ORDERS;
    }

    new rowCount = 0;
    cache_get_row_count(rowCount);
    new loadedOrders = 0;

    for (new row = 0; row < rowCount; row++)
    {
        new dbId, enterpriseId, itemDefId, price, target, fulfilled;
        new typeStr[20];

        cache_get_value_name_int(row, "id", dbId);
        cache_get_value_name_int(row, "enterprise_id", enterpriseId);
        cache_get_value_name(row, "order_type", typeStr, sizeof(typeStr));
        cache_get_value_name_int(row, "item_def_id", itemDefId);
        cache_get_value_name_int(row, "price_per_unit_usd", price);
        cache_get_value_name_int(row, "target_amount", target);
        cache_get_value_name_int(row, "fulfilled_amount", fulfilled);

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
    cache_delete(cache);

    printf("%s [Systems/Economy] Exchange orders loaded from MySQL (records: %d).",
        SERVER_LOG_PREFIX, loadedOrders);
    return loadedOrders;
}

// =============================================================================
//  5. ¬Õ”“–≈ÕÕ»≈ ¬—œŒÃŒ√¿“≈À‹Õ€≈ ‘”Õ ÷»» › ŒÕŒÃ» » (static stock)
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
        "The cash did not fit into inventory and was issued in a separate bundle on the ground.");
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
        case ITEM_CAT_RAW:              format(output, len, "Raw materials");
        case ITEM_CAT_INTERMEDIATE:     format(output, len, "Industry");
        case ITEM_CAT_MELEE:            format(output, len, "Melee");
        case ITEM_CAT_FIREARM:          format(output, len, "Weapons");
        case ITEM_CAT_HEAVY_THROWABLE:  format(output, len, "Heavy Ordnance");
        case ITEM_CAT_GEAR_ELECTRONICS: format(output, len, "Equipment");
        case ITEM_CAT_MEDICAL_FOOD:     format(output, len, "Medicine and food");
        case ITEM_CAT_ILLEGAL:          format(output, len, "Illegal goods");
        default:                        format(output, len, "Product");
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
        new query[192];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `enterprise_market_orders` SET `fulfilled_amount` = `fulfilled_amount` + %d WHERE `id` = %d;",
            deltaAmount,
            sMarketOrders[order_slot][E_ORDER_DB_ID]);
        mysql_tquery(gMySQL, query);
    }
    return 1;
}

static stock Internal_ShowEnterpriseInfo(playerid, enterprise_id)
{
    if (!Enterprise_IsValid(enterprise_id))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Object not found.");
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
        format(stockInfo, sizeof(stockInfo), "Warehouse Capacity: %s / %s | %s / %s",
            weightStr, maxWeightStr, volumeStr, maxVolumeStr);

        new listedItems = 0;
        for (new defId = 1; defId < MAX_ITEM_DEFS && listedItems < 16; defId++)
        {
            if (!Item_IsValid(defId)) continue;
            new const qty = Storage_CountItemInTree(warehouseSlot, defId);
            if (qty <= 0) continue;

            new itemName[64], itemLine[96];
            Item_GetName(defId, itemName, sizeof(itemName));
            format(itemLine, sizeof(itemLine), "\n  - %s (#%d): %d pcs.", itemName, defId, qty);
            strcat(stockContents, itemLine, sizeof(stockContents));
            listedItems++;
        }
        if (listedItems == 0)
        {
            strcat(stockContents, "\n  - Warehouse is currently empty.", sizeof(stockContents));
        }
    }
    else
    {
        format(stockInfo, sizeof(stockInfo), "Warehouse: initializing");
    }

    format(body, sizeof(body),
        "Enterprise: %s (#%d)\nType: %s\nOwnership: %s\nWorking Capital Reserve: $%d USD\nWorker Wage per 1 kg: $%d USD\nActive Market Orders: %d\n%s\n\nLive Warehouse Inventory:%s",
        name,
        Enterprise_GetDbId(enterprise_id),
        typeTitle,
        ownerTitle,
        Enterprise_GetReserve(enterprise_id),
        Enterprise_GetWagePerKg(enterprise_id),
        Internal_CountActiveOrdersForEnterprise(enterprise_id),
        stockInfo,
        stockContents);

    if (Enterprise_GetOwnership(enterprise_id) == ENTERPRISE_OWN_UNOWNED &&
        Enterprise_GetAuctionPrice(enterprise_id) > 0)
    {
        new auctionLine[96];
        format(auctionLine, sizeof(auctionLine), "\n\n{66CC66}Auction Buyout Price: $%d USD (/biz buy or /auction)",
            Enterprise_GetAuctionPrice(enterprise_id));
        strcat(body, auctionLine, sizeof(body));
    }

    ShowPlayerDialog(playerid, DIALOG_ECONOMY_INFO, DIALOG_STYLE_MSGBOX, "Enterprise Information", body, "Back", "Close");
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

    strcat(menu, "1. Enterprise Information & Live Warehouse Stock (/biz info)\n", sizeof(menu));
    sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_INFO;

    strcat(menu, "2. Open Trading Floor & Market Orders (/market)\n", sizeof(menu));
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
            format(toolName, sizeof(toolName), "Work Tool");
        }
        format(toolRow, sizeof(toolRow),
            "{66CC66}Obtain Work Tool: %s (%s) (/worktool){FFFFFF}\n",
            toolName,
            Character_HasClaimedFreeTool(playerid) ? ("$50 USD") : ("FREE 1st-Time Issue"));
        strcat(menu, toolRow, sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_OBTAIN_WORK_TOOL;
    }

    if (Enterprise_GetOwnership(enterprise_id) == ENTERPRISE_OWN_UNOWNED &&
        Enterprise_GetAuctionPrice(enterprise_id) > 0)
    {
        new buyRow[128];
        format(buyRow, sizeof(buyRow),
            "{FFC800}Purchase Enterprise at State Auction ($%d USD) (/auction){FFFFFF}\n",
            Enterprise_GetAuctionPrice(enterprise_id));
        strcat(menu, buyRow, sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_AUCTION;
    }

    if (Enterprise_IsOwnedByPlayer(playerid, enterprise_id))
    {
        strcat(menu, "Create / Edit Raw Material Buy Order (BUY_RAW)\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_SET_BUY_ORDER;

        strcat(menu, "Create / Edit Product Sell Order (SELL_PRODUCT)\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_SET_SELL_ORDER;

        strcat(menu, "Deposit Working Capital Reserve (/biz deposit)\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_DEPOSIT;

        strcat(menu, "Withdraw Working Capital Reserve (/biz withdraw)\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_WITHDRAW;

        strcat(menu, "Set Worker Wage per 1 kg (/biz wage)\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_SET_WAGE;

        strcat(menu, "Manage / Edit / Cancel Market Orders (/biz orders)\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_MANAGE_ORDERS;

        strcat(menu, "Create Freight Hauling Contract\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_CREATE_CONTRACT;

        strcat(menu, "Withdraw Goods from Enterprise Warehouse\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_WITHDRAW_GOODS;

        strcat(menu, "Deposit Goods from Layer 1 into Warehouse\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_DEPOSIT_GOODS;

        strcat(menu, "Transfer Enterprise Ownership to Player (/biz transfer)\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_TRANSFER_BIZ;

        strcat(menu, "{FF6666}Sell Enterprise to State Treasury (/biz sell){FFFFFF}\n", sizeof(menu));
        sEconomyMenuAction[playerid][sEconomyMenuActionCount[playerid]++] = ECON_ACTION_SELL_BIZ;
    }

    new title[96];
    format(title, sizeof(title), "Enterprise Management: %s (#%d)", name, Enterprise_GetDbId(enterprise_id));
    ShowPlayerDialog(
        playerid,
        DIALOG_ECONOMY_MENU,
        DIALOG_STYLE_LIST,
        title,
        menu,
        "Select",
        "Close");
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
            format(rowLine, sizeof(rowLine), "%s (#%d) | %s | in stock: %d pcs.",
                itemName, defId, categoryTitle, Storage_CountItemInTree(warehouseSlot, defId));
        }
        else if (action == ECON_ACTION_DEPOSIT_GOODS)
        {
            new const layer1Slot = Character_GetLayer1Slot(playerid);
            format(rowLine, sizeof(rowLine), "%s (#%d) | %s | in Layer 1: %d pcs.",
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
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Business]: There are no products available for this action.");
        return 0;
    }

    sEconomyPendingEnterprise[playerid] = enterprise_id;
    sEconomyPendingAction[playerid] = action;

    new title[96];
    switch (action)
    {
        case ECON_ACTION_SET_BUY_ORDER:      format(title, sizeof(title), "Purchasing raw materials: select product");
        case ECON_ACTION_SET_SELL_ORDER:     format(title, sizeof(title), "Selling products: select a product");
        case ECON_ACTION_CREATE_CONTRACT:    format(title, sizeof(title), "Contract: select cargo from warehouse");
        case ECON_ACTION_WITHDRAW_GOODS:     format(title, sizeof(title), "Warehouse: select the item to withdraw");
        case ECON_ACTION_DEPOSIT_GOODS:      format(title, sizeof(title), "Warehouse: select Layer 1 item to deposit");
        default:                             format(title, sizeof(title), "Select product");
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_ECONOMY_ITEM_SELECT,
        DIALOG_STYLE_LIST,
        title,
        sEconomyDialogBuffer,
        "Select",
        "Cancel");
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
            format(typeTitle, sizeof(typeTitle), "PURCHASE");
        }
        else
        {
            format(typeTitle, sizeof(typeTitle), "SALE");
        }

        format(rowLine, sizeof(rowLine),
            "#%d [%s] %s (#%d) | $%d/unit | Fulfilled: %d/%d | [Edit / Cancel]",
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
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Enterprise]: This enterprise has no orders.");
        return 0;
    }

    sEconomyPendingEnterprise[playerid] = enterprise_id;
    ShowPlayerDialog(
        playerid,
        DIALOG_ECONOMY_ORDERS,
        DIALOG_STYLE_LIST,
        "Order Management (Select Order to Edit or Cancel)",
        sEconomyDialogBuffer,
        "Manage",
        "Back");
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
                "[BUY] %s | $%d/piece | in stock: %d | left: %d",
                itemName,
                sMarketOrders[orderSlot][E_ORDER_PRICE_PER_UNIT_USD],
                stockAmount,
                sMarketOrders[orderSlot][E_ORDER_TARGET_AMOUNT] -
                    sMarketOrders[orderSlot][E_ORDER_FULFILLED_AMOUNT]);
        }
        else
        {
            format(rowLine, sizeof(rowLine),
                "[SELL] %s | $%d/piece | needed: %d",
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
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Trading floor]: All orders are filled or missing.");
        return 0;
    }

    sEconomyPendingEnterprise[playerid] = enterprise_id;
    ShowPlayerDialog(
        playerid,
        DIALOG_ECONOMY_MARKET,
        DIALOG_STYLE_LIST,
        "Trading hall of the enterprise",
        sEconomyDialogBuffer,
        "Select",
        "Close");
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
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Incorrect order parameters.");
        return 0;
    }

    // ≈ÒÎË Ú‡ÍÓÈ Ó‰Â ÛÊÂ ÂÒÚ¸ ó Ó·ÌÓ‚ÎˇÂÏ ˆÂÌÛ Ë ˆÂÎ¸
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
                new query[224];
                mysql_format(gMySQL, query, sizeof(query),
                    "UPDATE `enterprise_market_orders` SET `price_per_unit_usd` = %d, `target_amount` = %d, `fulfilled_amount` = %d WHERE `id` = %d;",
                    pricePerUnit,
                    sMarketOrders[orderSlot][E_ORDER_TARGET_AMOUNT],
                    sMarketOrders[orderSlot][E_ORDER_FULFILLED_AMOUNT],
                    sMarketOrders[orderSlot][E_ORDER_DB_ID]);
                mysql_tquery(gMySQL, query);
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

            SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Enterprise]: Order updated.");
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
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: The order pool is full.");
        return 0;
    }

    if (DB_IsConnected())
    {
        new query[320];
        mysql_format(gMySQL, query, sizeof(query),
            "INSERT INTO `enterprise_market_orders` (`id`, `enterprise_id`, `order_type`, `item_def_id`, `price_per_unit_usd`, `target_amount`, `fulfilled_amount`) VALUES (%d, %d, '%e', %d, %d, %d, 0);",
            dbId,
            Enterprise_GetDbId(enterprise_id),
            (orderType == MARKET_ORDER_BUY_RAW) ? ("BUY_RAW") : ("SELL_PRODUCT"),
            itemDefId,
            pricePerUnit,
            targetAmount);
        mysql_tquery(gMySQL, query);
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

    SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Enterprise]: A new order has been created.");
    return 1;
}

static stock Internal_ExecuteMarketPurchase(playerid, order_slot, requestedAmount)
{
    if (order_slot < 0 || order_slot >= MAX_MARKET_ORDERS || !sMarketOrders[order_slot][E_ORDER_VALID])
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Trading floor]: Order not found.");
        return 0;
    }

    new const enterpriseId = sMarketOrders[order_slot][E_ORDER_ENTERPRISE_ID];
    new const itemDefId = sMarketOrders[order_slot][E_ORDER_ITEM_DEF_ID];
    if (sMarketOrders[order_slot][E_ORDER_TYPE] != MARKET_ORDER_SELL_PRODUCT)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Trading Floor]: This order is not intended for the sale of goods.");
        return 0;
    }
    if (!Enterprise_IsPlayerNearWarehouse(playerid, enterpriseId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Shopping Hall]: Move close to the store's warehouse.");
        return 0;
    }

    new const warehouseSlot = Enterprise_GetWarehouseSlot(enterpriseId);
    if (!Storage_IsValidSlot(warehouseSlot) || !Storage_AreItemsReady(warehouseSlot))
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Trading floor]: The warehouse is still loading. Repeat in a second.");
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
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Trading area]: This item is out of stock.");
        return 0;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Trading Room]: Inventory unavailable.");
        return 0;
    }

    // Œ„‡ÌË˜ÂÌËÂ Ô‡ÚËË Ò‚Ó·Ó‰ÌÓÈ „ÛÁÓÔÓ‰˙ÂÏÌÓÒÚ¸˛ Ë Ó·˙ÂÏÓÏ ËÌ‚ÂÌÚ‡ˇ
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
            "[Shopping area]: The product does not fit into inventory. Make room.");
        return 0;
    }

    new const pricePerUnit = sMarketOrders[order_slot][E_ORDER_PRICE_PER_UNIT_USD];
    if (pricePerUnit <= 0 || amount > (2000000000 / pricePerUnit))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Trading room]: The transaction amount is too large.");
        return 0;
    }
    new const totalCost = pricePerUnit * amount;
    if (Character_GetPhysicalCashUsd(playerid) < totalCost)
    {
        new msg[160];
        format(msg, sizeof(msg), "[Trading floor]: Not enough cash. Need $%d.", totalCost);
        SendClientMessage(playerid, COLOR_UI_ERROR, msg);
        return 0;
    }

    new itemName[64];
    Item_GetName(itemDefId, itemName);

    new const bool:cashRemoved = Character_RemovePhysicalCashUsd(playerid, totalCost);
    if (!cashRemoved)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Trading room]: Failed to write off cash.");
        return 0;
    }

    new movedAmount = 0;
    Internal_MoveStorageItemToPlayer(playerid, warehouseSlot, itemDefId, amount, movedAmount);

    if (movedAmount <= 0)
    {
        Character_AddPhysicalCashUsd(playerid, totalCost, CASH_FLAG_CLEAN);
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Trading floor]: Failed to issue goods (inventory is full). The money has been returned.");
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
        "[Trading Room]: You bought %s (quantity: %d) for $%d.",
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
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Trading floor]: Order not found.");
        return 0;
    }

    new const enterpriseId = sMarketOrders[order_slot][E_ORDER_ENTERPRISE_ID];
    new const itemDefId = sMarketOrders[order_slot][E_ORDER_ITEM_DEF_ID];
    if (sMarketOrders[order_slot][E_ORDER_TYPE] != MARKET_ORDER_BUY_RAW)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Trading Floor]: This order does not accept raw materials.");
        return 0;
    }
    if (!Enterprise_IsPlayerNearWarehouse(playerid, enterpriseId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Trading floor]: Come close to the enterprise warehouse.");
        return 0;
    }

    new const warehouseSlot = Enterprise_GetWarehouseSlot(enterpriseId);
    if (!Storage_IsValidSlot(warehouseSlot) || !Storage_AreItemsReady(warehouseSlot))
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "[Trading floor]: The warehouse is still loading. Repeat in a second.");
        return 0;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Trading Room]: Inventory unavailable.");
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
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Trading room]: You do not have this product.");
        return 0;
    }

    new const pricePerUnit = sMarketOrders[order_slot][E_ORDER_PRICE_PER_UNIT_USD];
    if (pricePerUnit <= 0 || amount > (2000000000 / pricePerUnit))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Trading room]: The transaction amount is too large.");
        return 0;
    }
    new const payout = pricePerUnit * amount;
    if (Enterprise_GetReserve(enterpriseId) < payout)
    {
        new msg[160];
        format(msg, sizeof(msg),
            "[Trading floor]: There are not enough funds in the company's cash register. Need $%d, available $%d.",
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
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Trading floor]: Failed to transfer the goods to the warehouse.");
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
        "[Trading Room]: You sold %s (quantity: %d) for $%d.",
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
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Auction]: The enterprise already has an owner.");
        return 0;
    }

    new const price = Enterprise_GetAuctionPrice(enterprise_id);
    if (price <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Auction]: The redemption price has not been set.");
        return 0;
    }
    if (Character_GetPhysicalCashUsd(playerid) < price)
    {
        new msg[160];
        format(msg, sizeof(msg), "[Auction]: Not enough cash. Requires $%d.", price);
        SendClientMessage(playerid, COLOR_UI_ERROR, msg);
        return 0;
    }
    if (!Character_RemovePhysicalCashUsd(playerid, price))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Auction]: Cash debit failed.");
        return 0;
    }

    if (!Enterprise_SetPrivateOwner(enterprise_id, Character_GetId(playerid)))
    {
        Character_AddPhysicalCashUsd(playerid, price, CASH_FLAG_CLEAN);
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Auction]: Property registration error. The money has been returned.");
        return 0;
    }

    if (DB_IsConnected())
    {
        new query[192];
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `organizations` SET `bank_balance_usd` = `bank_balance_usd` + %d WHERE `id` = 1;",
            price);
        mysql_tquery(gMySQL, query);
    }

    new enterpriseName[64];
    Enterprise_GetName(enterprise_id, enterpriseName);

    new msg[192];
    format(msg, sizeof(msg),
        "[Auction]: Congratulations! You purchased the enterprise \"%s\" for $%d.",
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
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
        return 0;
    }
    if (!Item_IsValid(item_def_id) || amount <= 0 || amount > 100000)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Incorrect cargo for the contract.");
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
            "[Enterprise]: Failed to create contract (no cargo in warehouse or pool full).");
        return 0;
    }

    new itemName[64], destName[64], msg[192];
    Item_GetName(item_def_id, itemName);
    if (dest_type == LOGISTICS_DEST_PORT)
    {
        Ports_GetPortNameRu(dest_id, destName, sizeof(destName));
        format(msg, sizeof(msg),
            "[Enterprise]: Export contract created: %s (quantity: %d) -> %s.",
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
            format(destName, sizeof(destName), "Enterprise #%d", dest_id);
        }
        format(msg, sizeof(msg),
            "[Enterprise]: Contract created: %s (quantity: %d) -> %s.",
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
        format(rowLine, sizeof(rowLine), "Buying company: %s", destName);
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
        format(rowLine, sizeof(rowLine), "Port: %s", portName);
        strcat(sEconomyDialogBuffer, rowLine, sizeof(sEconomyDialogBuffer));
        strcat(sEconomyDialogBuffer, "\n", sizeof(sEconomyDialogBuffer));
        sEconomyContractDestCount[playerid]++;
    }

    if (sEconomyContractDestCount[playerid] <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Enterprise]: There is no purchase order or port quotation for this product.");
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
        "Where to deliver the goods?",
        sEconomyDialogBuffer,
        "Create a contract",
        "Cancel");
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
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
                return 0;
            }
            if (Character_GetPhysicalCashUsd(playerid) < amount)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: There is not enough cash to replenish the cash register.");
                return 0;
            }
            if (!Character_RemovePhysicalCashUsd(playerid, amount))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Cash debit failed.");
                return 0;
            }
            Enterprise_AddReserve(enterpriseId, amount);

            new msg[160];
            format(msg, sizeof(msg), "[Enterprise]: Working capital replenished by $%d. At the box office: $%d.",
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
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
                return 0;
            }
            if (Enterprise_GetReserve(enterpriseId) < amount)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: There are not enough funds in the cash register.");
                return 0;
            }
            if (!Character_AddPhysicalCashUsd(playerid, amount, CASH_FLAG_CLEAN))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Enterprise]: Cash is not placed in inventory. Withdraw a smaller amount.");
                return 0;
            }
            Enterprise_TakeReserve(enterpriseId, amount);

            new msg[160];
            format(msg, sizeof(msg), "[Enterprise]: You withdrew $%d from the cash register. Remaining: $%d.",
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
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
                return 0;
            }
            Enterprise_SetWagePerKg(enterpriseId, amount);

            new msg[160];
            format(msg, sizeof(msg), "[Enterprise]: Salary for 1 kg of production is set: $%d.",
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
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
                return 0;
            }
            new const itemDefId = sEconomyPendingItem[playerid];
            if (!Item_IsValid(itemDefId) || amount <= 0 || amount > 100000)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR,
                    "[Enterprise]: Incorrect cargo for the contract (valid from 1 to 100,000 units).");
                return 0;
            }

            return Internal_ShowContractDestinations(playerid, enterpriseId, itemDefId, amount);
        }

        case ECON_ACTION_WITHDRAW_GOODS:
        {
            if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
                return 0;
            }
            if (!Enterprise_IsPlayerNearWarehouse(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Get close to the warehouse.");
                return 0;
            }
            new const itemDefId = sEconomyPendingItem[playerid];
            new const warehouseSlot = Enterprise_GetWarehouseSlot(enterpriseId);
            if (!Item_IsValid(itemDefId) || !Storage_IsValidSlot(warehouseSlot) ||
                !Storage_AreItemsReady(warehouseSlot))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Warehouse unavailable.");
                return 0;
            }

            new stockAmount = Storage_CountItemInTree(warehouseSlot, itemDefId);
            if (amount > stockAmount)
            {
                amount = stockAmount;
            }
            if (amount <= 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: This item is out of stock.");
                return 0;
            }

            new const layer1Slot = Character_GetLayer1Slot(playerid);
            if (!Storage_IsValidSlot(layer1Slot))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Inventory unavailable.");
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
                    "[Enterprise]: Item does not fit into inventory. Make room.");
                return 0;
            }

            new movedAmount = 0;
            Internal_MoveStorageItemToPlayer(playerid, warehouseSlot, itemDefId, amount, movedAmount);
            if (movedAmount <= 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Failed to receive goods from warehouse.");
                return 0;
            }

            new itemName[64], msg[192];
            Item_GetName(itemDefId, itemName);
            format(msg, sizeof(msg),
                "[Enterprise]: Received from warehouse: %s (Quantity: %d).",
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
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
                return 0;
            }
            if (!Enterprise_IsPlayerNearWarehouse(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Move closer to the enterprise warehouse.");
                return 0;
            }
            new const itemDefId = sEconomyPendingItem[playerid];
            new const warehouseSlot = Enterprise_GetWarehouseSlot(enterpriseId);
            new const layer1Slot = Character_GetLayer1Slot(playerid);
            if (!Item_IsValid(itemDefId) || !Storage_IsValidSlot(warehouseSlot) ||
                !Storage_AreItemsReady(warehouseSlot) || !Storage_IsValidSlot(layer1Slot))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Warehouse or Layer 1 inventory is unavailable.");
                return 0;
            }

            new availAmount = Storage_CountItemInTree(layer1Slot, itemDefId);
            if (amount > availAmount)
            {
                amount = availAmount;
            }
            if (amount <= 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: You do not have that item in Layer 1.");
                return 0;
            }

            new const movedAmount = Internal_MovePlayerItemToStorage(
                playerid, layer1Slot, warehouseSlot, itemDefId, amount, 0);
            if (movedAmount <= 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Failed to deposit goods into warehouse (warehouse may be full).");
                return 0;
            }

            Survival_RecalculateEncumbrance(playerid);
            new itemName[64], msg[192], auditDetails[192];
            Item_GetName(itemDefId, itemName);
            format(msg, sizeof(msg),
                "[Enterprise]: Deposited %s (Quantity: %d) into the enterprise warehouse.",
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
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: You do not have owner authority over this enterprise.");
        return 0;
    }
    if (target_playerid < 0 || target_playerid >= MAX_PLAYERS ||
        !IsPlayerConnected(target_playerid) || !Character_IsLoaded(target_playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Target player is not online or has not loaded a character.");
        return 0;
    }
    if (target_playerid == playerid)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: You already own this enterprise.");
        return 0;
    }
    if (Utils_GetDistanceBetweenPlayers(playerid, target_playerid) > 8.0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: The recipient must be within 8.0m of you to sign transfer documents.");
        return 0;
    }

    new const targetCharId = Character_GetId(target_playerid);
    if (!Enterprise_TransferToChar(enterprise_id, targetCharId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Failed to transfer enterprise ownership.");
        return 0;
    }

    new entName[64], actorName[MAX_PLAYER_NAME + 1], targetName[MAX_PLAYER_NAME + 1];
    Enterprise_GetName(enterprise_id, entName, sizeof(entName));
    Character_GetRpName(playerid, actorName, sizeof(actorName));
    Character_GetRpName(target_playerid, targetName, sizeof(targetName));

    new msg[192], auditDetails[192];
    format(msg, sizeof(msg),
        "[Enterprise]: You transferred ownership of \"%s\" (#%d) to %s [ID %d].",
        entName, Enterprise_GetDbId(enterprise_id), targetName, target_playerid);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    format(msg, sizeof(msg),
        "[Enterprise]: %s [ID %d] transferred ownership of enterprise \"%s\" (#%d) to you.",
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
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: You do not have owner authority over this enterprise.");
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
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Failed to liquidate enterprise.");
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
        "[Enterprise]: Sold \"%s\" (#%d) back to the State Auction Fund. Liquidation payout received: $%d USD (including $%d reserve).",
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
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Incorrect order parameters or no owner rights.");
        return 0;
    }

    new const E_MARKET_ORDER_TYPE:orderType =
        (sEconomyPendingAction[playerid] == ECON_ACTION_SET_BUY_ORDER)
            ? MARKET_ORDER_BUY_RAW
            : MARKET_ORDER_SELL_PRODUCT;

    return Internal_CreateOrUpdateOrder(playerid, enterpriseId, orderType, itemDefId, price, targetAmount);
}

// =============================================================================
//  6. œ”¡À»◊Õ€… API Œ–ƒ≈–Œ¬ (Economy_*)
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
//  7.  ŒÃ¿Õƒ€ ”œ–¿¬À≈Õ»ﬂ » “Œ–√Œ¬À» (Pawn.CMD)
// =============================================================================

CMD:enterprise(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Your character has not yet been loaded.");
        return 1;
    }
    if (!Character_IsAlive(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: A dead character cannot run a business.");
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
            "[Enterprise]: Approach the enterprise building (within 25m) to open the control panel.");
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
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: You are not the owner or authorized manager of this enterprise.");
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
            "Deposit Working Capital ($ USD)",
            "Enter the amount in USD to deposit into enterprise reserve:",
            "Confirm",
            "Cancel");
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
            "Withdraw Working Capital ($ USD)",
            "Enter the amount in USD to withdraw from enterprise reserve:",
            "Confirm",
            "Cancel");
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
            "Worker Wage per 1 kg ($ USD)",
            "Enter the worker wage in USD per 1 kg of extracted resources (1..1000):",
            "Confirm",
            "Cancel");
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
            SendClientMessage(playerid, COLOR_UI_INFO, "Usage: /biz [buyorder|sellorder] [item_id] [unit_price_usd] [target_qty]");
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
                    new query[128];
                    mysql_format(gMySQL, query, sizeof(query),
                        "DELETE FROM `enterprise_market_orders` WHERE `id` = %d;",
                        orderDbId);
                    mysql_tquery(gMySQL, query);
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
                SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Enterprise]: Market order canceled and deleted.");
                return 1;
            }
        }
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Order with that ID was not found for this enterprise.");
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
            "Transfer Enterprise Ownership",
            "Enter the Server Player ID of the character standing near you (within 8.0m) to transfer ownership:",
            "Transfer",
            "Cancel");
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
            "Are you sure you want to liquidate and sell this enterprise back to the State Auction Fund?\n\nBase Auction Value: $%d USD\n50%% Liquidation Value: $%d USD\nCurrent Working Reserve: $%d USD\nTotal Payout to You: $%d USD",
            basePrice, (basePrice / 2), reserveUsd, payout);
        ShowPlayerDialog(
            playerid,
            DIALOG_ECONOMY_SELL_CONFIRM,
            DIALOG_STYLE_MSGBOX,
            "Sell Enterprise to State Auction",
            body,
            "Liquidate",
            "Cancel");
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
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Trading Room]: Your character has not yet been loaded.");
        return 1;
    }
    if (!Character_IsAlive(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Trading Hall]: A dead character cannot trade.");
        return 1;
    }

    new const enterpriseId = Enterprise_FindNearest(playerid, ECONOMY_TRADE_RADIUS);
    if (enterpriseId == INVALID_ENTERPRISE_ID)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Shopping Hall]: Move close to the warehouse of a store or business.");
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
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Auction]: Your character has not yet been uploaded.");
        return 1;
    }
    if (!Character_IsAlive(playerid))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Auction]: A dead character cannot participate in the auction.");
        return 1;
    }

    new const enterpriseId = Enterprise_FindNearest(playerid, ECONOMY_PANEL_RADIUS);
    if (enterpriseId == INVALID_ENTERPRISE_ID)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "[Auction]: Approach a business that is up for sale.");
        return 1;
    }

    if (Enterprise_GetOwnership(enterpriseId) != ENTERPRISE_OWN_UNOWNED)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Auction]: This business already has an owner.");
        return 1;
    }

    new const price = Enterprise_GetAuctionPrice(enterpriseId);
    if (price <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Auction]: This business is not up for auction.");
        return 1;
    }

    new enterpriseName[64], body[512];
    Enterprise_GetName(enterpriseId, enterpriseName);
    format(body, sizeof(body),
        "Enterprise: %s\nBuyout price: $%d\nYour cash: $%d\n\nConfirm your purchase. The funds will go to the state treasury.",
        enterpriseName,
        price,
        Character_GetPhysicalCashUsd(playerid));

    sEconomyPendingEnterprise[playerid] = enterpriseId;
    ShowPlayerDialog(
        playerid,
        DIALOG_ECONOMY_AUCTION,
        DIALOG_STYLE_MSGBOX,
        "Auction of enterprises",
        body,
        "Redeem",
        "Cancel");
    return 1;
}

// =============================================================================
//  8. Œ¡–¿¡Œ“ ¿ ƒ»¿ÀŒ√Œ¬ › ŒÕŒÃ» »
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
            "[Enterprise Constructor]: Initial retail/fuel goods stocking applies to RETAIL_SHOP and GAS_STATION.");
        return 0;
    }

    new const warehouseSlot = Enterprise_GetWarehouseSlot(enterprise_slot);
    if (!Storage_IsValidSlot(warehouseSlot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise Constructor]: Warehouse storage slot is not available.");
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
                "[Enterprise Constructor]: Non-state enterprise requires at least $%d in reserve_usd to fund initial wholesale stock.",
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
        "[Enterprise Constructor]: Stocked warehouse with initial retail/fuel goods and configured shelf sell orders.");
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
            format(ownerSummary, sizeof(ownerSummary), "STATE (Gov Org #%d)",
                (sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID] > 0) ? sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID] : 1);
        }
        case ENTERPRISE_OWN_PRIVATE:
        {
            format(ownerSummary, sizeof(ownerSummary), "PRIVATE (Char #%d)",
                sAdminEntEditor[playerid][E_AEE_OWNER_CHAR_ID]);
        }
        case ENTERPRISE_OWN_ORG_OWNED:
        {
            new orgName[40];
            Organizations_CopyName(sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID], orgName, sizeof(orgName));
            if (orgName[0] != EOS)
                format(ownerSummary, sizeof(ownerSummary), "ORG_OWNED (%s #%d)", orgName, sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID]);
            else
                format(ownerSummary, sizeof(ownerSummary), "ORG_OWNED (Org #%d)", sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID]);
        }
        default:
        {
            format(ownerSummary, sizeof(ownerSummary), "UNOWNED (Public Auction)");
        }
    }

    new const yieldDef = sAdminEntEditor[playerid][E_AEE_YIELD_ITEM_DEF_ID];
    if (yieldDef > 0 && Item_IsValid(yieldDef))
    {
        Item_GetName(yieldDef, itemTitle, sizeof(itemTitle));
    }
    else
    {
        format(itemTitle, sizeof(itemTitle), "None");
    }

    new financeVal[64], wageVal[32], whVal[64], yieldVal[96], durVal[48], cdVal[48], wpVal[48], posVal[64];
    format(financeVal, sizeof(financeVal), "Reserve: $%d | Auction: $%d",
        sAdminEntEditor[playerid][E_AEE_RESERVE_USD],
        sAdminEntEditor[playerid][E_AEE_AUCTION_PRICE_USD]);
    format(wageVal, sizeof(wageVal), "$%d / kg", sAdminEntEditor[playerid][E_AEE_WAGE_PER_KG_USD]);
    format(whVal, sizeof(whVal), "%d kg / %d L",
        sAdminEntEditor[playerid][E_AEE_MAX_WEIGHT_G] / 1000,
        sAdminEntEditor[playerid][E_AEE_MAX_VOLUME_ML] / 1000);
    format(yieldVal, sizeof(yieldVal), "%s (#%d) [%d..%d]",
        itemTitle, yieldDef,
        sAdminEntEditor[playerid][E_AEE_YIELD_MIN_G],
        sAdminEntEditor[playerid][E_AEE_YIELD_MAX_G]);
    format(durVal, sizeof(durVal), "%d sec", sAdminEntEditor[playerid][E_AEE_WORK_DURATION_SEC]);
    format(cdVal, sizeof(cdVal), "%d sec", sAdminEntEditor[playerid][E_AEE_NODE_COOLDOWN_SEC]);

    new const wpCount = sAdminEntEditor[playerid][E_AEE_EDIT_MODE]
        ? WorkPoint_CountForEnterprise(sAdminEntEditor[playerid][E_AEE_ENT_DB_ID])
        : 0;
    format(wpVal, sizeof(wpVal), "%d Active Node(s)", wpCount);
    format(posVal, sizeof(posVal), "(%.1f, %.1f, %.1f)",
        sAdminEntEditor[playerid][E_AEE_POS_X],
        sAdminEntEditor[playerid][E_AEE_POS_Y],
        sAdminEntEditor[playerid][E_AEE_POS_Z]);

    static body[3072];
    body[0] = EOS;
    strcat(body, "Parameter\tCurrent Value\tNotes / Action\n", sizeof(body));

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_COMMIT,
        "{66CC66}[>>] CREATE / SAVE ENTERPRISE",
        sAdminEntEditor[playerid][E_AEE_EDIT_MODE] ? ("{66CC66}Save Changes & Close") : ("{66CC66}Spawn Enterprise & Warehouse"),
        "Commit to World & MySQL");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_NAME,
        "Enterprise Name",
        sAdminEntEditor[playerid][E_AEE_NAME],
        "Click to set custom name");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_TYPE,
        "Enterprise Type",
        typeTitle,
        "MINE_ORE, OIL_RIG, SAWMILL, FARM, ...");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_OWNERSHIP,
        "Ownership Mode",
        ownerSummary,
        "STATE, UNOWNED, PRIVATE, ORG_OWNED");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_FINANCE,
        "Initial Reserve & Auction ($ USD)",
        financeVal,
        "Working capital & auction price");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_WAGE,
        "Wage per kg ($ USD)",
        wageVal,
        "Paid strictly from reserve_usd");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_WAREHOUSE,
        "Warehouse Max Weight / Volume",
        whVal,
        "ENTERPRISE_WAREHOUSE capacity");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_WORK_MODE,
        "Work Mode",
        workModeTitle,
        "NONE / INVENTORY / CARRY_PROP");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_VISUAL_PRESET,
        "Visual Marker & Animation Preset",
        presetTitle,
        "3D pickup, carry prop & GTA SA anim");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_YIELD,
        "Output Item & Yield Range",
        yieldVal,
        "Item ID (1..114) & min..max units");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_DURATION,
        "Harvest Duration (sec)",
        durVal,
        "Work animation time (2..30 sec)");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_NODE_COOLDOWN,
        "Set Work Node Cooldown (sec)",
        cdVal,
        "Per-node replenish timer (5..600 sec)");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_REQUIRE_TOOL,
        "Require Tool",
        sAdminEntEditor[playerid][E_AEE_REQUIRE_TOOL] ? ("{FFC800}Yes (Pickaxe/Chainsaw/etc.)") : ("{66CC66}No (Bare Hands)"),
        "Click to toggle Yes / No");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_WORKPOINTS,
        "{FFC800}[+] Place / Manage Work Checkpoints",
        wpVal,
        "Interactive [Y] / /addworkpoint mode");

    Internal_AddEntInspectorRow(
        playerid, body, sizeof(body), ENT_ROW_STOCK_GOODS,
        "{81D4FA}[+] Stock Initial Retail/Fuel Goods",
        sAdminEntEditor[playerid][E_AEE_EDIT_MODE]
            ? ("Click to Seed Now")
            : (sAdminEntEditor[playerid][E_AEE_STOCK_INITIAL] ? ("{66CC66}Enabled on Create") : ("Disabled")),
        "For RETAIL_SHOP / GAS_STATION");

    if (sAdminEntEditor[playerid][E_AEE_EDIT_MODE])
    {
        Internal_AddEntInspectorRow(
            playerid, body, sizeof(body), ENT_ROW_RELOCATE_POS,
            "{AED581}[+] Relocate Warehouse Point Here",
            posVal,
            "Move main delivery point to you");

        Internal_AddEntInspectorRow(
            playerid, body, sizeof(body), ENT_ROW_DELETE_ENT,
            "{FF6666}[X] Delete Enterprise (/delent)",
            "Permanent Removal",
            "Cascades work nodes & warehouse");
    }

    new caption[144];
    if (sAdminEntEditor[playerid][E_AEE_EDIT_MODE])
    {
        format(caption, sizeof(caption),
            "{FFC800}Enterprise Inspector {FFFFFF}| Editing #%d: %s",
            sAdminEntEditor[playerid][E_AEE_ENT_DB_ID],
            sAdminEntEditor[playerid][E_AEE_NAME]);
    }
    else
    {
        format(caption, sizeof(caption),
            "{FFC800}Enterprise & Work Constructor {FFFFFF}| New Enterprise (/createent)");
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_ENT_BUILDER_INSPECTOR,
        DIALOG_STYLE_TABLIST_HEADERS,
        caption,
        body,
        "Select",
        "Close");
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
                "[Enterprise Constructor]: Enterprise parameters and work zone settings saved.");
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
            "[Enterprise Constructor]: Failed to create enterprise (MAX_ENTERPRISES or storage pool full).");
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
        "[Enterprise Constructor]: Created %s #%d \"%s\" (Warehouse #%d | Reserve: $%d | Wage: $%d/kg).",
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
    strcat(body, "Action / Node\tCoordinates / Status\tCooldown / Hint\n", sizeof(body));

    sAdminEntWpMap[playerid][sAdminEntWpCount[playerid]++] = ENT_WP_ROW_INTERACTIVE_MODE;
    strcat(body, "{66CC66}[+] Enter Interactive Placement Mode\t{FFFFFF}Run around & press [Y] (/act)\t{66CC66}Or type /addworkpoint\n", sizeof(body));

    sAdminEntWpMap[playerid][sAdminEntWpCount[playerid]++] = ENT_WP_ROW_ADD_HERE;
    strcat(body, "{81D4FA}[+] Place Work Node at Current Position\t{FFFFFF}Add 1 node right here\t{81D4FA}Instant spawn\n", sizeof(body));

    sAdminEntWpMap[playerid][sAdminEntWpCount[playerid]++] = ENT_WP_ROW_DEL_NEAREST;
    strcat(body, "{FFB74D}[-] Delete Nearest Work Node\t{FFFFFF}Within 5.0m (/delworkpoint)\t{FFB74D}Removes closest node\n", sizeof(body));

    sAdminEntWpMap[playerid][sAdminEntWpCount[playerid]++] = ENT_WP_ROW_SET_COOLDOWN;
    new cdLine[192];
    format(cdLine, sizeof(cdLine),
        "{81D4FA}[~] Set Work Node Cooldown (sec)\t{FFFFFF}Current: %d sec\t{81D4FA}Applies to all nodes (5..600s)\n",
        sAdminEntEditor[playerid][E_AEE_NODE_COOLDOWN_SEC]);
    strcat(body, cdLine, sizeof(body));

    sAdminEntWpMap[playerid][sAdminEntWpCount[playerid]++] = ENT_WP_ROW_CLEAR_ALL;
    strcat(body, "{FF6666}[-] Clear All Work Nodes\t{FFFFFF}Delete all nodes for this site\t{FF6666}Reset work zone\n", sizeof(body));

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
            "Node #%d (DB #%d)\t(%.1f, %.1f, %.1f)\t%d sec [Click to Delete]\n",
            nodeIdx, wpDbId, wx, wy, wz, cdSec);
        strcat(body, line, sizeof(body));
        sAdminEntWpMap[playerid][sAdminEntWpCount[playerid]++] = wpSlot;
    }

    new title[144];
    format(title, sizeof(title),
        "{FFC800}Work Zone Nodes {FFFFFF}| Enterprise #%d: %s (%d nodes)",
        entDbId, sAdminEntEditor[playerid][E_AEE_NAME], orderIdx);

    ShowPlayerDialog(
        playerid,
        DIALOG_ENT_BUILDER_WORKPOINTS,
        DIALOG_STYLE_TABLIST_HEADERS,
        title,
        body,
        "Select",
        "Back");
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
        new query[160];
        mysql_format(gMySQL, query, sizeof(query),
            "DELETE FROM `enterprise_market_orders` WHERE `enterprise_id` = %d;",
            entDbId);
        mysql_tquery(gMySQL, query);
    }
    return 1;
}

static stock bool:Internal_DeleteEnterpriseBySlot(playerid, enterprise_slot)
{
    if (!Enterprise_IsValid(enterprise_slot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise Constructor]: Enterprise not found.");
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
        "[Enterprise Constructor]: Deleted Enterprise #%d (\"%s\"), its warehouse, and all work checkpoints.",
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
            "[Work Zone Editor]: Open /editent [ent_id] first or stand within 100m of an enterprise.");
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
            "[Work Zone Editor]: Failed to add work node (MAX_ENTERPRISE_WORK_POINTS reached).");
        return 0;
    }

    new wpDbId, wpEntId, nodeIdx, cdSec;
    WorkPoint_GetInfo(wpSlot, wpDbId, wpEntId, nodeIdx, cdSec);

    new entName[64], msg[224], details[160];
    Enterprise_GetNameByDbId(entDbId, entName, sizeof(entName));
    format(msg, sizeof(msg),
        "[Work Zone Editor]: Placed Node #%d (DB #%d) for \"%s\" (#%d) at (%.2f, %.2f, %.2f). Press [Y] for next or /enteditdone.",
        nodeIdx, wpDbId, entName, entDbId, px, py, pz);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    GameTextForPlayer(playerid, "~g~+ WORK NODE PLACED", 1800, 3);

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
    strcat(body, "ID & Enterprise Name\tType & Work Mode\tWork Nodes / Reserve\n", sizeof(body));

    sAdminEntListMap[playerid][sAdminEntListCount[playerid]++] = ENT_SELECT_ROW_CREATE_NEW;
    strcat(body, "{66CC66}[+] Create New Enterprise Here (/createent)\t{FFFFFF}Open Constructor at Current Pos\t{66CC66}New Site\n", sizeof(body));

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
            "#%d %s\t%s (%s)\t%d node(s) | $%d\n",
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
        "{FFC800}Enterprise & Work Zone Constructor {FFFFFF}| Select Enterprise",
        body,
        "Inspect",
        "Close");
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
            SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise Constructor]: Enterprise with that DB ID was not found.");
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
            "Usage: /delent [ent_id] (or stand within 10.0m of an enterprise warehouse point).");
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
            "Usage: /delworkpoint [workpoint_db_id] (or stand within 6.0m of a work checkpoint).");
        return 1;
    }

    new dbId, entDbId, nodeIdx, cdSec;
    WorkPoint_GetInfo(wpSlot, dbId, entDbId, nodeIdx, cdSec);
    if (WorkPoint_DeleteNode(wpSlot))
    {
        new msg[160], details[144];
        format(msg, sizeof(msg),
            "[Work Zone Editor]: Deleted Work Node #%d (DB #%d) from Enterprise #%d.",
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
            "[Work Zone Editor]: You do not have an active enterprise editor session. Use /editent or /createent.");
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
                        "{FFC800}Enterprise Name",
                        "Enter the display name for this enterprise (3..60 characters, e.g. \"Hunter Quarry\"):",
                        "Save",
                        "Back");
                }
                case ENT_ROW_TYPE:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_TYPE,
                        DIALOG_STYLE_LIST,
                        "{FFC800}Select Enterprise Type",
                        "1. MINE_ORE (Iron Ore Quarry)\n" \
                        "2. OIL_RIG (Crude Oil Field)\n" \
                        "3. SAWMILL (Timber & Logging Camp)\n" \
                        "4. FARM (Agricultural Grain Farm)\n" \
                        "5. REFINERY (Fuel & Plastic Refinery)\n" \
                        "6. METALLURGY (Steel & Metal Smelting Mill)\n" \
                        "7. FACTORY (Industrial Assembly Plant)\n" \
                        "8. RETAIL_SHOP (24/7 Supermarket / Store)\n" \
                        "9. GAS_STATION (Fuel Service Station)\n" \
                        "10. CHOP_SHOP (Underground Vehicle Dismantling)",
                        "Select",
                        "Back");
                }
                case ENT_ROW_OWNERSHIP:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_OWNERSHIP,
                        DIALOG_STYLE_LIST,
                        "{FFC800}Select Ownership Mode",
                        "1. STATE (State Government Owned)\n" \
                        "2. UNOWNED (Available for Public Auction)\n" \
                        "3. PRIVATE (Owned by Character DB ID)\n" \
                        "4. ORG_OWNED (Owned by Organization DB ID)",
                        "Select",
                        "Back");
                }
                case ENT_ROW_FINANCE:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_FINANCE,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Reserve & Auction Price ($ USD)",
                        "Enter Initial Reserve (USD) and optional Auction Price (USD) separated by a space\n(Example: 50000 250000):",
                        "Save",
                        "Back");
                }
                case ENT_ROW_WAGE:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_WAGE,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Worker Wage per kg ($ USD)",
                        "Enter piece-rate worker wage in whole USD per 1 kg delivered (1..1000, default: 8):",
                        "Save",
                        "Back");
                }
                case ENT_ROW_WAREHOUSE:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_WAREHOUSE,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Warehouse Max Weight (kg) & Volume (L)",
                        "Enter Max Weight in kg and Max Volume in L separated by a space\n(Example: 500000 500000):",
                        "Save",
                        "Back");
                }
                case ENT_ROW_WORK_MODE:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_WORK_MODE,
                        DIALOG_STYLE_LIST,
                        "{FFC800}Select Worker Extraction Mode",
                        "1. NONE (No manual harvesting nodes)\n" \
                        "2. INVENTORY (Harvest directly into PLAYER_LAYER1 with gram weight)\n" \
                        "3. CARRY_PROP (Attach 3D crate/sack/log to hands, block sprint/jump, deliver to checkpoint)",
                        "Select",
                        "Back");
                }
                case ENT_ROW_VISUAL_PRESET:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_PRESET,
                        DIALOG_STYLE_LIST,
                        "{FFC800}Select Visual Marker & Animation Preset",
                        "1. Ore / Rock (Pickaxe mining animation + rock prop)\n" \
                        "2. Timber / Log (Logging swing animation + wood log prop)\n" \
                        "3. Hay / Crop (Farm harvesting animation + grain sack prop)\n" \
                        "4. Oil Barrel / Canister (Rig maintenance animation + canister prop)\n" \
                        "5. Industrial Crate / Parts (Handling animation + industrial crate prop)",
                        "Select",
                        "Back");
                }
                case ENT_ROW_YIELD:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_YIELD,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Output Item ID & Yield Range (min max)",
                        "Enter Item Definition ID (1..114, e.g. 77=Iron Ore, 76=Crude Oil, 78=Raw Log, 80=Grain)\nfollowed by min and max yield units separated by spaces (Example: 77 10 20):",
                        "Save",
                        "Back");
                }
                case ENT_ROW_DURATION:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_DURATION,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Harvest Duration (2..30 sec)",
                        "Enter the work animation duration in seconds (2..30, default: 5):",
                        "Save",
                        "Back");
                }
                case ENT_ROW_NODE_COOLDOWN:
                {
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_COOLDOWN,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Set Work Node Cooldown (5..600 sec)",
                        "Enter the per-node replenishment cooldown in seconds after each harvest (5..600, default: 30 or 60):",
                        "Save",
                        "Back");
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
                        "[Enterprise Constructor]: Relocated main warehouse/delivery point to your current position.");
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
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Enterprise name must be between 3 and 60 characters.");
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
            if (response && listitem >= 0 && listitem < 10)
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
                        "{FFC800}Assign Private Character Owner (Char DB ID)",
                        "Enter the Character DB ID (characters.id) of the private owner:",
                        "Assign",
                        "Back");
                }
                case 3:
                {
                    sAdminEntEditor[playerid][E_AEE_OWNERSHIP] = ENTERPRISE_OWN_ORG_OWNED;
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ENT_BUILDER_OWNER_ID,
                        DIALOG_STYLE_INPUT,
                        "{FFC800}Assign Organization Owner (Org DB ID)",
                        "Enter the Organization ID (1=GOV, 2=LSPD, 16=Grove, 17=Ballas, 20=Triads, 21=Mafia, etc.):",
                        "Assign",
                        "Back");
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
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Invalid Organization ID.");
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
                    if (targetId <= 0)
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Character DB ID must be a positive integer.");
                        sAdminEntEditor[playerid][E_AEE_OWNERSHIP] = ENTERPRISE_OWN_STATE;
                    }
                    else
                    {
                        sAdminEntEditor[playerid][E_AEE_OWNER_CHAR_ID] = targetId;
                        sAdminEntEditor[playerid][E_AEE_OWNER_ORG_ID] = 0;
                        Internal_SyncEditSessionToEnterprise(playerid);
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
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Reserve and Auction Price must be between 0 and $500,000,000.");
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
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Wage per kg must be between $1 and $1,000.");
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
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Warehouse limits must be between 100 and 2,000,000 kg/L.");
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
                        "Invalid item ID or yield range. Format: [item_def_id 1..114] [min 1..500] [max >= min].");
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
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Harvest duration must be between 2 and 30 seconds.");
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
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Work node cooldown must be between 5 and 600 seconds.");
                }
                else
                {
                    sAdminEntEditor[playerid][E_AEE_NODE_COOLDOWN_SEC] = cd;
                    if (sAdminEntEditor[playerid][E_AEE_EDIT_MODE] && sAdminEntEditor[playerid][E_AEE_ENT_DB_ID] > 0)
                    {
                        new const updatedNodes = WorkPoint_SetCooldownForEnterprise(sAdminEntEditor[playerid][E_AEE_ENT_DB_ID], cd);
                        new msg[160], details[144];
                        format(msg, sizeof(msg),
                            "[Work Zone Editor]: Work node cooldown set to %d sec (%d active node(s) updated).",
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
                    "[Work Zone Editor]: Interactive placement enabled for \"%s\" (#%d). Run to each spot and press [Y] (/act) or /addworkpoint. Type /enteditdone when finished.",
                    sAdminEntEditor[playerid][E_AEE_NAME], entDbId);
                SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
                GameTextForPlayer(playerid, "~y~PRESS ~w~[Y] ~y~TO PLACE NODES", 4000, 3);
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
                        "[Work Zone Editor]: No work checkpoint found within 6.0m.");
                }
                else
                {
                    new dbId, wpEntId, nodeIdx, cdSec;
                    WorkPoint_GetInfo(nearWp, dbId, wpEntId, nodeIdx, cdSec);
                    WorkPoint_DeleteNode(nearWp);
                    new details[144];
                    format(details, sizeof(details), "Deleted nearest work point #%d (node #%d)", dbId, nodeIdx);
                    Admin_AuditEnterpriseAction(playerid, wpEntId, "ADMIN_WORKPOINT_DELETE", nodeIdx, details);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Work Zone Editor]: Nearest work checkpoint removed.");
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
                    "{FFC800}Set Work Node Cooldown (5..600 sec)",
                    "Enter the per-node replenishment cooldown in seconds after each harvest (5..600, default: 30 or 60):",
                    "Save",
                    "Back");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (mapped == ENT_WP_ROW_CLEAR_ALL)
            {
                new const removed = WorkPoint_DeleteAllForEnterprise(entDbId);
                new msg[160], details[144];
                format(msg, sizeof(msg), "[Work Zone Editor]: Cleared %d work checkpoint(s) for Enterprise #%d.",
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
                    format(msg, sizeof(msg), "[Work Zone Editor]: Deleted Node #%d (DB #%d).", nodeIdx, dbId);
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
                        SendClientMessage(playerid, COLOR_UI_ERROR, "[Auction]: This enterprise already has an owner.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    new const price = Enterprise_GetAuctionPrice(enterpriseId);
                    if (price <= 0)
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "[Auction]: This enterprise is not up for auction.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    new enterpriseName[64], body[512];
                    Enterprise_GetName(enterpriseId, enterpriseName);
                    format(body, sizeof(body),
                        "Enterprise: %s\nBuyout price: $%d\nYour cash: $%d\n\nConfirm your purchase. The funds will go to the state treasury.",
                        enterpriseName,
                        price,
                        Character_GetPhysicalCashUsd(playerid));
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ECONOMY_AUCTION,
                        DIALOG_STYLE_MSGBOX,
                        "Auction of enterprises",
                        body,
                        "Redeem",
                        "Cancel");
                }
                case ECON_ACTION_MARKET_TRADE:
                {
                    if (!Enterprise_IsPlayerNearWarehouse(playerid, enterpriseId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR,
                            "[Trading floor]: Come close to the enterprise warehouse.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    Internal_ShowMarket(playerid, enterpriseId);
                }
                case ECON_ACTION_SET_BUY_ORDER, ECON_ACTION_SET_SELL_ORDER, ECON_ACTION_CREATE_CONTRACT, ECON_ACTION_WITHDRAW_GOODS, ECON_ACTION_DEPOSIT_GOODS:
                {
                    if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    if ((action == ECON_ACTION_WITHDRAW_GOODS || action == ECON_ACTION_DEPOSIT_GOODS) &&
                        !Enterprise_IsPlayerNearWarehouse(playerid, enterpriseId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR,
                            "[Enterprise]: Move close to the warehouse to transfer goods.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    Internal_ShowItemSelection(playerid, enterpriseId, action);
                }
                case ECON_ACTION_DEPOSIT, ECON_ACTION_WITHDRAW, ECON_ACTION_SET_WAGE:
                {
                    if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    sEconomyPendingAction[playerid] = action;

                    new title[96];
                    if (action == ECON_ACTION_DEPOSIT)
                    {
                        format(title, sizeof(title), "Deposit Working Capital ($ USD)");
                    }
                    else if (action == ECON_ACTION_WITHDRAW)
                    {
                        format(title, sizeof(title), "Withdraw Working Capital ($ USD)");
                    }
                    else
                    {
                        format(title, sizeof(title), "Worker Wage per 1 kg ($ USD)");
                    }

                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ECONOMY_INPUT_AMOUNT,
                        DIALOG_STYLE_INPUT,
                        title,
                        "Enter a positive integer:",
                        "Confirm",
                        "Cancel");
                }
                case ECON_ACTION_MANAGE_ORDERS:
                {
                    if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    Internal_ShowOrdersManagement(playerid, enterpriseId);
                }
                case ECON_ACTION_TRANSFER_BIZ:
                {
                    if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ECONOMY_TRANSFER_INPUT,
                        DIALOG_STYLE_INPUT,
                        "Transfer Enterprise Ownership",
                        "Enter the Server Player ID of the character standing near you (within 8.0m) to transfer ownership:",
                        "Transfer",
                        "Cancel");
                }
                case ECON_ACTION_SELL_BIZ:
                {
                    if (!Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    new const reserveUsd = Enterprise_GetReserve(enterpriseId);
                    new basePrice = Enterprise_GetAuctionPrice(enterpriseId);
                    if (basePrice <= 0) basePrice = 250000;
                    new const payout = (basePrice / 2) + reserveUsd;
                    new body[320];
                    format(body, sizeof(body),
                        "Are you sure you want to liquidate and sell this enterprise back to the State Auction Fund?\n\nBase Auction Value: $%d USD\n50%% Liquidation Value: $%d USD\nCurrent Working Reserve: $%d USD\nTotal Payout to You: $%d USD",
                        basePrice, (basePrice / 2), reserveUsd, payout);
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ECONOMY_SELL_CONFIRM,
                        DIALOG_STYLE_MSGBOX,
                        "Sell Enterprise to State Auction",
                        body,
                        "Liquidate",
                        "Cancel");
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
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Incorrect product selection.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const enterpriseId = sEconomyPendingEnterprise[playerid];
            if (!Enterprise_IsValid(enterpriseId) || !Enterprise_IsOwnedByPlayer(playerid, enterpriseId))
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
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
                    "Contract of carriage",
                    "Enter the number of cargo units to be transported:",
                    "Next",
                    "Cancel");
            }
            else if (sEconomyPendingAction[playerid] == ECON_ACTION_WITHDRAW_GOODS)
            {
                ShowPlayerDialog(
                    playerid,
                    DIALOG_ECONOMY_INPUT_AMOUNT,
                    DIALOG_STYLE_INPUT,
                    "Withdraw Goods from Warehouse",
                    "Enter the number of product units to withdraw:",
                    "Withdraw",
                    "Cancel");
            }
            else if (sEconomyPendingAction[playerid] == ECON_ACTION_DEPOSIT_GOODS)
            {
                ShowPlayerDialog(
                    playerid,
                    DIALOG_ECONOMY_INPUT_AMOUNT,
                    DIALOG_STYLE_INPUT,
                    "Deposit Goods into Warehouse",
                    "Enter the number of product units to deposit from your pockets:",
                    "Deposit",
                    "Cancel");
            }
            else
            {
                new itemName[64], title[128];
                Item_GetName(itemDefId, itemName);
                format(title, sizeof(title), "%s: unit price", itemName);
                ShowPlayerDialog(
                    playerid,
                    DIALOG_ECONOMY_INPUT_PRICE,
                    DIALOG_STYLE_INPUT,
                    title,
                    "Enter the price per unit in USD:",
                    "Next",
                    "Cancel");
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
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Price must be an integer between 1 and 1,000,000.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            sEconomyPendingPrice[playerid] = price;
            ShowPlayerDialog(
                playerid,
                DIALOG_ECONOMY_INPUT_TARGET,
                DIALOG_STYLE_INPUT,
                "Target quantity",
                "Enter how many units of the product you want to buy or sell:",
                "Create order",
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
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Quantity must be between 1 and 1,000,000.");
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
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Enter a positive integer.");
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
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const orderSlot = sEconomyOrderRowMap[playerid][listitem];
            if (orderSlot < 0 || orderSlot >= MAX_MARKET_ORDERS || !sMarketOrders[orderSlot][E_ORDER_VALID])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (sMarketOrders[orderSlot][E_ORDER_ENTERPRISE_ID] != enterpriseId)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: This order belongs to another enterprise.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            sEconomyPendingOrderSlot[playerid] = orderSlot;
            new itemName[64], title[128];
            Item_GetName(sMarketOrders[orderSlot][E_ORDER_ITEM_DEF_ID], itemName);
            format(title, sizeof(title), "Order #%d: %s ($%d | %d/%d)",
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
                "1. Edit Order Price & Target Quantity\n2. {FF6666}Cancel / Delete Order",
                "Select",
                "Back");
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
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const orderSlot = sEconomyPendingOrderSlot[playerid];
            if (orderSlot < 0 || orderSlot >= MAX_MARKET_ORDERS ||
                !sMarketOrders[orderSlot][E_ORDER_VALID] ||
                sMarketOrders[orderSlot][E_ORDER_ENTERPRISE_ID] != enterpriseId)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Order is no longer active.");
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
                format(title, sizeof(title), "%s: New Unit Price (Current: $%d)",
                    itemName, sMarketOrders[orderSlot][E_ORDER_PRICE_PER_UNIT_USD]);
                ShowPlayerDialog(
                    playerid,
                    DIALOG_ECONOMY_INPUT_PRICE,
                    DIALOG_STYLE_INPUT,
                    title,
                    "Enter the updated price per unit in USD:",
                    "Next",
                    "Cancel");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (DB_IsConnected())
            {
                new query[128];
                mysql_format(gMySQL, query, sizeof(query),
                    "DELETE FROM `enterprise_market_orders` WHERE `id` = %d;",
                    sMarketOrders[orderSlot][E_ORDER_DB_ID]);
                mysql_tquery(gMySQL, query);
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
            SendClientMessage(playerid, COLOR_UI_SUCCESS, "[Enterprise]: The order has been canceled and deleted.");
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
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new targetId = -1;
            if (!Internal_ParsePositiveInt(inputtext, targetId) && strcmp(inputtext, "0", true) != 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Enterprise]: Enter a valid player ID (0..999).");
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
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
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
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Trading floor]: You are too far from the warehouse.");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            sEconomyPendingAction[playerid] = ECON_ACTION_MARKET_TRADE;
            sEconomyPendingOrderSlot[playerid] = orderSlot;

            new itemName[64], body[256];
            Item_GetName(sMarketOrders[orderSlot][E_ORDER_ITEM_DEF_ID], itemName);
            format(body, sizeof(body),
                "Product: %s\nPrice: $%d per unit\nEnter quantity:",
                itemName,
                sMarketOrders[orderSlot][E_ORDER_PRICE_PER_UNIT_USD]);

            ShowPlayerDialog(
                playerid,
                DIALOG_ECONOMY_INPUT_AMOUNT,
                DIALOG_STYLE_INPUT,
                "Trading room",
                body,
                "Confirm",
                "Cancel");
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
                SendClientMessage(playerid, COLOR_UI_ERROR, "[Business]: You are not the owner of this business.");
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
    return Y_HOOKS_CONTINUE_RETURN_0;
}


// =============================================================================
//  9. —»—“≈ÃÕ€≈ ’” » (y_hooks)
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
    return 1;
}
