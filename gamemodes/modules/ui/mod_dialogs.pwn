/*
 * =============================================================================
 *  SAN ANDREAS RP — Единый диалоговый маршрутизатор, инвентарь и клавиша Y
 *  Файл:      gamemodes/modules/ui/mod_dialogs.pwn
 *  Пункт:     ROADMAP [4.3] — Единый диалоговый маршрутизатор и инвентарь (ui/mod_dialogs.pwn)
 *  Кодировка: Windows-1251 (CP1251) без BOM
 * =============================================================================
 */

#if defined _mod_dialogs_included
    #endinput
#endif
#define _mod_dialogs_included

#include <YSI_Coding\y_hooks>

// =============================================================================
//  1. КОНСТАНТЫ ИДЕНТИФИКАТОРОВ ДИАЛОГОВ ИНВЕНТАРЯ И КОНТЕКСТНОГО МЕНЮ (1100..1119)
// =============================================================================

#define DIALOG_INV_MAIN_LIST                    (1100)
#define DIALOG_INV_ITEM_ACTIONS                 (1101)
#define DIALOG_INV_INPUT_AMOUNT                 (1102)
#define DIALOG_INV_EXTERNAL_CONTAINER           (1103)
#define DIALOG_INV_CONTEXT_MENU_Y               (1104)
#define DIALOG_INV_SEARCH_INSPECT               (1105)
#define DIALOG_ACT_PLAYER_CARD                  (1106)
#define DIALOG_ACT_PAY_INPUT                    (1107)
#define DIALOG_INV_FIREARM_SUBMENU              (1108)
#define DIALOG_INV_FIREARM_ATTACH_LIST          (1109)
#define DIALOG_INV_FIREARM_DETACH_LIST          (1110)
#define DIALOG_ACT_ROOT_CAT                     (1111)
#define DIALOG_ACT_SUBMENU                      (1112)

#define MAX_DIALOG_INV_ROWS                     (64)
#define MAX_ACT_MENU_ROWS                       (48)
#define CONTEXT_INTERACT_RADIUS_M               (3.0)
#define KEYBIND_INTERACT_COOLDOWN_MS            (350)

forward MainMenu_Open(playerid);
forward pc_cmd_inv(playerid, params[]);
forward pc_cmd_showpass(playerid, params[]);
forward pc_cmd_showlic(playerid, params[]);
forward pc_cmd_frisk(playerid, params[]);
forward pc_cmd_search(playerid, params[]);
forward pc_cmd_pickpocket(playerid, params[]);
forward pc_cmd_cuff(playerid, params[]);
forward pc_cmd_uncuff(playerid, params[]);
forward pc_cmd_pay(playerid, params[]);
forward pc_cmd_mm(playerid, params[]);
forward pc_cmd_worktool(playerid, params[]);
forward pc_cmd_apanel(playerid, params[]);
forward pc_cmd_clearjam(playerid, params[]);
forward pc_cmd_scope(playerid, params[]);
forward pc_cmd_unload(playerid, params[]);
forward pc_cmd_combine(playerid, params[]);
forward pc_cmd_plant(playerid, params[]);
forward pc_cmd_detonate(playerid, params[]);
forward pc_cmd_garage(playerid, params[]);
forward pc_cmd_editgarage(playerid, params[]);
forward pc_cmd_editbiz(playerid, params[]);
forward pc_cmd_raidbiz(playerid, params[]);

enum E_ACT_ENTRY_TYPE
{
    ACT_ENTRY_NONE = 0,
    ACT_ENTRY_PLAYER,
    ACT_ENTRY_VEH_ENGINE,
    ACT_ENTRY_VEH_LOCK,
    ACT_ENTRY_VEH_TRUNK,
    ACT_ENTRY_VEH_GLOVEBOX,
    ACT_ENTRY_VEH_REFUEL,
    ACT_ENTRY_VEH_REPAIR,
    ACT_ENTRY_VEH_LOCKPICK,
    ACT_ENTRY_VEH_BREAKWINDOW,
    ACT_ENTRY_VEH_HOTWIRE,
    ACT_ENTRY_VEH_CHOP,
    ACT_ENTRY_VEH_PARK,
    ACT_ENTRY_VEH_UNPARK,
    ACT_ENTRY_VEH_BUY,
    ACT_ENTRY_WORLD_CONTAINER,
    ACT_ENTRY_PROPERTY_MENU,
    ACT_ENTRY_PROPERTY_LOCK,
    ACT_ENTRY_PROPERTY_PAYBILLS,
    ACT_ENTRY_PROPERTY_LOCKPICK,
    ACT_ENTRY_PROPERTY_KICKDOOR,
    ACT_ENTRY_ENT_MINE,
    ACT_ENTRY_ENT_WORKTOOL,
    ACT_ENTRY_ENT_DELIVER,
    ACT_ENTRY_ENT_CRAFT,
    ACT_ENTRY_ENT_BIZ,
    ACT_ENTRY_ENT_EDITBIZ,
    ACT_ENTRY_ENT_RAIDBIZ,
    ACT_ENTRY_SELF_ANIM_SIT,
    ACT_ENTRY_SELF_ANIM_SLEEP,
    ACT_ENTRY_SELF_ANIM_HANDSUP,
    ACT_ENTRY_SELF_ANIM_CLEAR,
    ACT_ENTRY_SELF_STATUS,
    ACT_ENTRY_SELF_DOCS,
    ACT_ENTRY_VEH_LIGHTS,
    ACT_ENTRY_VEH_HOOD,
    ACT_ENTRY_WEAP_SYNC,
    ACT_ENTRY_WEAP_CLEARJAM,
    ACT_ENTRY_WEAP_SCOPE,
    ACT_ENTRY_WEAP_UNLOAD,
    ACT_ENTRY_WEAP_COMBINE,
    ACT_ENTRY_WEAP_PLANT,
    ACT_ENTRY_WEAP_DETONATE,
    ACT_ENTRY_PROP_GARAGE_ENTER,
    ACT_ENTRY_PROP_GARAGE_EDIT,
    ACT_ENTRY_PROP_GARAGE_PLACE,
    ACT_ENTRY_ADMIN_PANEL,
    ACT_ENTRY_ENT_MARKET,
    ACT_ENTRY_PORT_MENU,
    ACT_ENTRY_CONTRACTS,
    ACT_ENTRY_BANK_MENU,
    ACT_ENTRY_LAUNDER_MENU,
    ACT_ENTRY_ORG_VAULT,
    ACT_ENTRY_VAULT_BREACH,
    ACT_ENTRY_ORG_ARMORY,
    ACT_ENTRY_FORENSICS,
    ACT_ENTRY_SELF_INV,
    ACT_ENTRY_SELF_MM
};

enum E_ACT_PLAYER_OP
{
    ACT_PL_NONE = 0,
    ACT_PL_GIVE_ITEM,
    ACT_PL_PAY_CASH,
    ACT_PL_SHOW_PASS,
    ACT_PL_SHOW_LIC,
    ACT_PL_TRIAGE,
    ACT_PL_TREAT,
    ACT_PL_FRISK,
    ACT_PL_SEARCH,
    ACT_PL_PICKPOCKET,
    ACT_PL_CUFF,
    ACT_PL_UNCUFF,
    ACT_PL_ARREST
};

enum E_INV_VIEW_MODE
{
    INV_VIEW_LAYER_1 = 0,
    INV_VIEW_LAYER_2,
    INV_VIEW_NESTED_BAG
};

enum E_INV_PENDING_OP
{
    INV_OP_NONE = 0,
    INV_OP_SPLIT_STACK,
    INV_OP_MOVE_TO_OTHER_LAYER,
    INV_OP_MOVE_TO_EXTERNAL,
    INV_OP_DROP_TO_GROUND,
    INV_OP_TAKE_FROM_EXTERNAL
};

// =============================================================================
//  2. СОСТОЯНИЕ СЕССИИ ИНВЕНТАРЯ И ВНЕШНЕГО ХРАНИЛИЩА ИГРОКА (static stock)
// =============================================================================

static stock E_INV_VIEW_MODE:sPlayerInvViewMode[MAX_PLAYERS];
static stock sPlayerActiveStorageSlot[MAX_PLAYERS];
static stock sPlayerExternalStorageSlot[MAX_PLAYERS];
static stock sPlayerNestedBagSlot[MAX_PLAYERS];
static stock sPlayerSelectedItemSlot[MAX_PLAYERS];
static stock E_INV_PENDING_OP:sPlayerPendingOp[MAX_PLAYERS];

// Отображение строк таблицы диалога в слоты предметов (row -> item_slot или специальный код)
#define INV_ROW_SWITCH_LAYER_1                  (-10)
#define INV_ROW_SWITCH_LAYER_2                  (-11)
#define INV_ROW_OPEN_EXTERNAL                   (-12)

static stock sPlayerDialogRowMap[MAX_PLAYERS][MAX_DIALOG_INV_ROWS];
static stock sPlayerDialogRowCount[MAX_PLAYERS];

// Состояние обыска (/frisk и /search)
static stock sPlayerSearchTarget[MAX_PLAYERS];
static stock bool:sPlayerSearchAllowConfiscate[MAX_PLAYERS];
static stock bool:sPlayerSearchIncludeLayer2[MAX_PLAYERS];
static stock sPlayerSearchStorageMap[MAX_PLAYERS][MAX_DIALOG_INV_ROWS];

// Серверный маппинг контекстного меню /act (защита от подмены listitem)
static stock E_ACT_ENTRY_TYPE:sPlayerActTypeMap[MAX_PLAYERS][MAX_ACT_MENU_ROWS];
static stock sPlayerActCatMap[MAX_PLAYERS][10];
static stock sPlayerActCatCount[MAX_PLAYERS];
static stock sPlayerActTargetMap[MAX_PLAYERS][MAX_ACT_MENU_ROWS];
static stock sPlayerActRowCount[MAX_PLAYERS];
static stock sPlayerActSelectedPlayer[MAX_PLAYERS];
static stock E_ACT_PLAYER_OP:sPlayerActPlayerOpMap[MAX_PLAYERS][16];
static stock sPlayerActPlayerOpCount[MAX_PLAYERS];
static stock sPlayerLastKeybindTick[MAX_PLAYERS];
static stock sDialogEmptyCmdParams[4];

// Phase 14: Серверный маппинг диалогов модификаций оружия (защита от подмены listitem)
static stock sPlayerFirearmModSlotMap[MAX_PLAYERS][16];
static stock E_WEAPON_MOD_FLAGS:sPlayerFirearmDetachFlagMap[MAX_PLAYERS][16];
static stock sPlayerFirearmModRowCount[MAX_PLAYERS];

// =============================================================================
//  3. ВНУТРЕННИЕ ФУНКЦИИ СБРОСА И ОБЕСПЕЧЕНИЯ ВЛОЖЕННОГО КОНТЕЙНЕРА
// =============================================================================

static stock Dialogs_ResetPlayerState(playerid)
{
    if (sPlayerExternalStorageSlot[playerid] != INVALID_STORAGE_SLOT)
    {
        Storage_CloseForPlayer(playerid, sPlayerExternalStorageSlot[playerid]);
    }
    if (sPlayerNestedBagSlot[playerid] != INVALID_STORAGE_SLOT)
    {
        Storage_CloseForPlayer(playerid, sPlayerNestedBagSlot[playerid]);
    }

    sPlayerInvViewMode[playerid] = INV_VIEW_LAYER_1;
    sPlayerActiveStorageSlot[playerid] = INVALID_STORAGE_SLOT;
    sPlayerExternalStorageSlot[playerid] = INVALID_STORAGE_SLOT;
    sPlayerNestedBagSlot[playerid] = INVALID_STORAGE_SLOT;
    sPlayerSelectedItemSlot[playerid] = INVALID_ITEM_SLOT;
    sPlayerPendingOp[playerid] = INV_OP_NONE;
    sPlayerDialogRowCount[playerid] = 0;
    sPlayerSearchTarget[playerid] = INVALID_PLAYER_ID;
    sPlayerSearchAllowConfiscate[playerid] = false;
    sPlayerSearchIncludeLayer2[playerid] = false;
    sPlayerActRowCount[playerid] = 0;
    sPlayerActSelectedPlayer[playerid] = INVALID_PLAYER_ID;
    sPlayerActPlayerOpCount[playerid] = 0;
    sPlayerFirearmModRowCount[playerid] = 0;
}

static stock Internal_MergeSimilarStacks(storage_slot, item_slot)
{
    if (!Storage_IsValidSlot(storage_slot) || !Storage_IsValidItemSlot(item_slot))
    {
        return 0;
    }

    new defId = Storage_GetItemDefId(item_slot);
    if (!Item_IsStackable(defId))
    {
        return 0;
    }

    new maxStack = Item_GetMaxStack(defId);
    new curAmt = Storage_GetItemAmount(item_slot);
    if (curAmt >= maxStack)
    {
        return 0;
    }

    new mergedTotal = 0;
    new iter = Storage_GetFirstItemSlot(storage_slot);
    while (iter != INVALID_ITEM_SLOT)
    {
        new nextIter = Storage_GetNextItemSlot(iter);
        if (iter != item_slot && Storage_GetItemDefId(iter) == defId)
        {
            new otherAmt = Storage_GetItemAmount(iter);
            new spaceLeft = maxStack - curAmt;
            if (spaceLeft <= 0)
            {
                break;
            }
            new takeAmt = (otherAmt > spaceLeft) ? spaceLeft : otherAmt;
            if (takeAmt > 0)
            {
                new Float:dura = Storage_GetItemDurability(item_slot);
                new meta1 = Storage_GetItemMetaInt1(item_slot);
                new meta2 = Storage_GetItemMetaInt2(item_slot);
                new metaStr[ITEM_META_STR_LEN];
                Storage_GetItemMetaStr(item_slot, metaStr, sizeof(metaStr));

                if (Storage_RemoveItem(storage_slot, iter, takeAmt))
                {
                    Storage_AddItem(storage_slot, defId, takeAmt, 0, dura, meta1, meta2, metaStr);
                    curAmt += takeAmt;
                    mergedTotal += takeAmt;
                }
            }
        }
        iter = nextIter;
    }
    return mergedTotal;
}

// =============================================================================
//  4. ПУБЛИЧНЫЙ API ОТКРЫТИЯ ИНВЕНТАРЯ, ХРАНИЛИЩ И ОБЫСКА (stock)
// =============================================================================

/*
 * Открывает табличный диалог инвентаря игрока (/inv, /i).
 */
stock Dialogs_OpenInventory(playerid, E_INV_VIEW_MODE:viewMode = INV_VIEW_LAYER_1)
{
    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Ваш персонаж ще не завантажений.");
        return 0;
    }

    new layer1Slot = Character_GetLayer1Slot(playerid);
    new layer2Slot = Character_GetLayer2Slot(playerid);

    new targetStorage = layer1Slot;
    if (viewMode == INV_VIEW_LAYER_2)
    {
        targetStorage = layer2Slot;
    }
    else if (viewMode == INV_VIEW_NESTED_BAG && Storage_IsValidSlot(sPlayerNestedBagSlot[playerid]))
    {
        targetStorage = sPlayerNestedBagSlot[playerid];
    }
    else
    {
        viewMode = INV_VIEW_LAYER_1;
        targetStorage = layer1Slot;
    }

    if (!Storage_IsValidSlot(targetStorage))
    {
        SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Помилка доступу до контейнера інвентарю.");
        return 0;
    }

    if (!Storage_AreItemsReady(targetStorage))
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "[Інвентар]: Інвентар ще завантажується. Повторіть команду за мить.");
        return 0;
    }

    // Синхронизируем лимит веса Слоя 1 перед показом
    Survival_RecalculateEncumbrance(playerid);

    sPlayerInvViewMode[playerid] = viewMode;
    sPlayerActiveStorageSlot[playerid] = targetStorage;
    sPlayerDialogRowCount[playerid] = 0;

    new curWeightG  = Storage_GetCurrentWeight(targetStorage);
    new maxWeightG  = Storage_GetMaxWeight(targetStorage);
    new curVolumeMl = Storage_GetCurrentVolume(targetStorage);
    new maxVolumeMl = Storage_GetMaxVolume(targetStorage);

    new titleBuf[144];
    if (viewMode == INV_VIEW_LAYER_1)
    {
        format(
            titleBuf,
            sizeof(titleBuf),
            "Інвентар: Шар 1 (Зовнішній) | Вага: %d.%02d/%d.%02d кг | Об'єм: %d.%02d/%d.%02d л",
            curWeightG / 1000, (curWeightG % 1000) / 10,
            maxWeightG / 1000, (maxWeightG % 1000) / 10,
            curVolumeMl / 1000, (curVolumeMl % 1000) / 10,
            maxVolumeMl / 1000, (maxVolumeMl % 1000) / 10
        );
    }
    else if (viewMode == INV_VIEW_LAYER_2)
    {
        format(
            titleBuf,
            sizeof(titleBuf),
            "Інвентар: Шар 2 (Таємний) | Вага: %d.%02d/%d.%02d кг | Об'єм: %d.%02d/%d.%02d л",
            curWeightG / 1000, (curWeightG % 1000) / 10,
            maxWeightG / 1000, (maxWeightG % 1000) / 10,
            curVolumeMl / 1000, (curVolumeMl % 1000) / 10,
            maxVolumeMl / 1000, (maxVolumeMl % 1000) / 10
        );
    }
    else
    {
        format(
            titleBuf,
            sizeof(titleBuf),
            "Рюкзак/Сумка (Вкладений) | Вага: %d.%02d/%d.%02d кг | Об'єм: %d.%02d/%d.%02d л",
            curWeightG / 1000, (curWeightG % 1000) / 10,
            maxWeightG / 1000, (maxWeightG % 1000) / 10,
            curVolumeMl / 1000, (curVolumeMl % 1000) / 10,
            maxVolumeMl / 1000, (maxVolumeMl % 1000) / 10
        );
    }

    static dialogBody[3584];
    dialogBody[0] = '\0';
    strcat(dialogBody, "Предмет / Дія\tК-сть / Наб.\tСтан\tВага (кг)\tОб'єм (л)\n", sizeof(dialogBody));

    // Первая строка: быстрое переключение между Слоем 1 и Слоем 2
    if (viewMode == INV_VIEW_LAYER_1)
    {
        new l2W = Storage_IsValidSlot(layer2Slot) ? Storage_GetCurrentWeight(layer2Slot) : 0;
        new l2MaxW = Storage_IsValidSlot(layer2Slot) ? Storage_GetMaxWeight(layer2Slot) : 2000;
        new switchRow[160];
        format(
            switchRow,
            sizeof(switchRow),
            "{FFD54F}>> Перейти: Шар 2 (Таємна кишеня)\t-\t-\t%d.%02d/%d.%02d\t-\n",
            l2W / 1000, (l2W % 1000) / 10,
            l2MaxW / 1000, (l2MaxW % 1000) / 10
        );
        strcat(dialogBody, switchRow, sizeof(dialogBody));
        sPlayerDialogRowMap[playerid][sPlayerDialogRowCount[playerid]++] = INV_ROW_SWITCH_LAYER_2;
    }
    else
    {
        new l1W = Storage_IsValidSlot(layer1Slot) ? Storage_GetCurrentWeight(layer1Slot) : 0;
        new l1MaxW = Storage_IsValidSlot(layer1Slot) ? Storage_GetMaxWeight(layer1Slot) : 25000;
        new switchRow[160];
        format(
            switchRow,
            sizeof(switchRow),
            "{FFD54F}<< Повернутися: Шар 1 (Зовнішній)\t-\t-\t%d.%02d/%d.%02d\t-\n",
            l1W / 1000, (l1W % 1000) / 10,
            l1MaxW / 1000, (l1MaxW % 1000) / 10
        );
        strcat(dialogBody, switchRow, sizeof(dialogBody));
        sPlayerDialogRowMap[playerid][sPlayerDialogRowCount[playerid]++] = INV_ROW_SWITCH_LAYER_1;
    }

    // Если рядом есть внешнее хранилище / предмет на земле — строка быстрого перехода
    new nearContainer = Storage_FindNearestWorldContainer(playerid, CONTEXT_INTERACT_RADIUS_M);
    if (Storage_IsValidSlot(nearContainer))
    {
        sPlayerExternalStorageSlot[playerid] = nearContainer;
        new extW = Storage_GetCurrentWeight(nearContainer);
        new extRow[160];
        format(
            extRow,
            sizeof(extRow),
            "{81D4FA}[Відкрити найближче сховище / пакунок поруч]\t-\t-\t%d.%02d кг\t-\n",
            extW / 1000, (extW % 1000) / 10
        );
        strcat(dialogBody, extRow, sizeof(dialogBody));
        sPlayerDialogRowMap[playerid][sPlayerDialogRowCount[playerid]++] = INV_ROW_OPEN_EXTERNAL;
    }

    // Перечисление всех предметов в текущем выбранном слое/контейнере
    new itemSlot = Storage_GetFirstItemSlot(targetStorage);
    while (itemSlot != INVALID_ITEM_SLOT && sPlayerDialogRowCount[playerid] < MAX_DIALOG_INV_ROWS)
    {
        new defId = Storage_GetItemDefId(itemSlot);
        new amount = Storage_GetItemAmount(itemSlot);
        new ammo = Storage_GetItemAmmo(itemSlot);
        new Float:dura = Storage_GetItemDurability(itemSlot);
        new nestedSlot = Storage_GetItemNestedSlot(itemSlot);

        new itemName[ITEM_DISPLAY_NAME_LEN];
        Item_GetName(defId, itemName, sizeof(itemName));

        new statusStr[32];
        if (defId == ITEM_ID_CLOTHING_OUTFIT)
        {
            new const outfitSkin = Storage_GetItemMetaInt1(itemSlot);
            format(itemName, sizeof(itemName), "Комплект одягу (скін %d)", outfitSkin);
            if (Character_IsOutfitItemEquipped(playerid, itemSlot))
            {
                format(statusStr, sizeof(statusStr), "{66CC66}Одягнено{FFFFFF}");
            }
            else
            {
                format(statusStr, sizeof(statusStr), "{AFAFAF}У сумці{FFFFFF}");
            }
        }
        else
        {
            format(statusStr, sizeof(statusStr), "%d%%", floatround(dura, floatround_round));
        }

        new const meta1 = Storage_GetItemMetaInt1(itemSlot);
        new totalWeightG = Item_CalculateInstanceWeight(defId, amount, ammo, meta1);
        new totalVolumeMl = Item_CalculateInstanceVolume(defId, amount);
        if (Storage_IsValidSlot(nestedSlot))
        {
            totalWeightG += Storage_GetCurrentWeight(nestedSlot);
        }

        new qtyStr[48];
        if (Item_GetCategory(defId) == ITEM_CAT_FIREARM)
        {
            new const calDef = Item_GetCaliberDefIdForWeapon(defId);
            new const calRds = (calDef > 0) ? Weapons_CountCaliberAmmo(playerid, calDef) : ammo;
            if (meta1 != 0)
            {
                new modTag[32];
                Weapons_FormatModFlagsShort(meta1, modTag, sizeof(modTag));
                format(qtyStr, sizeof(qtyStr), "%d наб. [%s]", calRds, modTag);
            }
            else
            {
                format(qtyStr, sizeof(qtyStr), "%d наб. (Калібр)", calRds);
            }
        }
        else if (defId == ITEM_ID_CASH_BUNDLE)
        {
            format(qtyStr, sizeof(qtyStr), "$%d", amount);
        }
        else
        {
            format(qtyStr, sizeof(qtyStr), "%d шт.", amount);
        }

        new rowLine[192];
        format(
            rowLine,
            sizeof(rowLine),
            "%s\t%s\t%s\t%d.%02d\t%d.%02d\n",
            itemName,
            qtyStr,
            statusStr,
            totalWeightG / 1000, (totalWeightG % 1000) / 10,
            totalVolumeMl / 1000, (totalVolumeMl % 1000) / 10
        );
        strcat(dialogBody, rowLine, sizeof(dialogBody));
        sPlayerDialogRowMap[playerid][sPlayerDialogRowCount[playerid]++] = itemSlot;

        itemSlot = Storage_GetNextItemSlot(itemSlot);
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_INV_MAIN_LIST,
        DIALOG_STYLE_TABLIST_HEADERS,
        titleBuf,
        dialogBody,
        "Дія",
        "Закрити"
    );
    return 1;
}

/*
 * Открывает диалог взаимодействия с внешним контейнером (WORLD_DROP, CORPSE_LOOT, багажник, сейф).
 */
stock Dialogs_OpenExternalContainer(playerid, ext_storage_slot)
{
    if (!Character_IsLoaded(playerid) || !Storage_IsValidSlot(ext_storage_slot))
    {
        return 0;
    }

    if (!Storage_OpenForPlayer(playerid, ext_storage_slot))
    {
        SendClientMessage(playerid, COLOR_WARNING, "[Сховище]: Цей контейнер зараз зайнятий іншим гравцем. Зачекайте секунду.");
        return 0;
    }

    sPlayerExternalStorageSlot[playerid] = ext_storage_slot;
    sPlayerDialogRowCount[playerid] = 0;

    new E_STORAGE_TYPE:stType = Storage_GetType(ext_storage_slot);
    new typeTitle[48];
    switch (stType)
    {
        case STORAGE_WORLD_DROP:  format(typeTitle, sizeof(typeTitle), "Пакунок на землі");
        case STORAGE_CORPSE_LOOT: format(typeTitle, sizeof(typeTitle), "Речі загиблого (Тіло)");
        case STORAGE_NESTED_BAG:  format(typeTitle, sizeof(typeTitle), "Вкладена сумка / рюкзак");
        default:                  format(typeTitle, sizeof(typeTitle), "Зовнішнє сховище");
    }

    new curW = Storage_GetCurrentWeight(ext_storage_slot);
    new maxW = Storage_GetMaxWeight(ext_storage_slot);
    new curV = Storage_GetCurrentVolume(ext_storage_slot);
    new maxV = Storage_GetMaxVolume(ext_storage_slot);

    new header[144];
    format(
        header,
        sizeof(header),
        "%s | Вага: %d.%02d/%d.%02d кг | Об'єм: %d.%02d/%d.%02d л",
        typeTitle,
        curW / 1000, (curW % 1000) / 10,
        maxW / 1000, (maxW % 1000) / 10,
        curV / 1000, (curV % 1000) / 10,
        maxV / 1000, (maxV % 1000) / 10
    );

    static body[3584];
    body[0] = '\0';
    strcat(body, "Предмет у контейнері\tК-сть/Наб.\tСтан\tВага (кг)\tОб'єм (л)\n", sizeof(body));

    // Первая строка — вернуться в собственный инвентарь, чтобы положить предмет сюда
    strcat(body, "{FFD54F}<< Відкрити свій інвентар (Покласти річ)\t-\t-\t-\t-\n", sizeof(body));
    sPlayerDialogRowMap[playerid][sPlayerDialogRowCount[playerid]++] = INV_ROW_SWITCH_LAYER_1;

    new itemSlot = Storage_GetFirstItemSlot(ext_storage_slot);
    while (itemSlot != INVALID_ITEM_SLOT && sPlayerDialogRowCount[playerid] < MAX_DIALOG_INV_ROWS)
    {
        new defId = Storage_GetItemDefId(itemSlot);
        new amount = Storage_GetItemAmount(itemSlot);
        new ammo = Storage_GetItemAmmo(itemSlot);
        new Float:dura = Storage_GetItemDurability(itemSlot);

        new itemName[ITEM_DISPLAY_NAME_LEN];
        Item_GetName(defId, itemName, sizeof(itemName));

        new statusStr[32];
        if (defId == ITEM_ID_CLOTHING_OUTFIT)
        {
            new const outfitSkin = Storage_GetItemMetaInt1(itemSlot);
            format(itemName, sizeof(itemName), "Комплект одягу (скін %d)", outfitSkin);
            format(statusStr, sizeof(statusStr), "{AFAFAF}У сумці{FFFFFF}");
        }
        else
        {
            format(statusStr, sizeof(statusStr), "%d%%", floatround(dura, floatround_round));
        }

        new totalW = Item_CalculateInstanceWeight(defId, amount, ammo, Storage_GetItemMetaInt1(itemSlot));
        new totalV = Item_CalculateInstanceVolume(defId, amount);

        new qtyStr[32];
        if (Item_GetGtaWeaponId(defId) >= 22)
        {
            format(qtyStr, sizeof(qtyStr), "%d шт. (%d наб.)", amount, ammo);
        }
        else if (defId == ITEM_ID_CASH_BUNDLE)
        {
            format(qtyStr, sizeof(qtyStr), "$%d", amount);
        }
        else
        {
            format(qtyStr, sizeof(qtyStr), "%d шт.", amount);
        }

        new line[192];
        format(
            line,
            sizeof(line),
            "%s\t%s\t%s\t%d.%02d\t%d.%02d\n",
            itemName,
            qtyStr,
            statusStr,
            totalW / 1000, (totalW % 1000) / 10,
            totalV / 1000, (totalV % 1000) / 10
        );
        strcat(body, line, sizeof(body));
        sPlayerDialogRowMap[playerid][sPlayerDialogRowCount[playerid]++] = itemSlot;

        itemSlot = Storage_GetNextItemSlot(itemSlot);
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_INV_EXTERNAL_CONTAINER,
        DIALOG_STYLE_TABLIST_HEADERS,
        header,
        body,
        "Забрати",
        "Закрити"
    );
    return 1;
}

/*
 * Открывает диалог досмотра (/frisk) или полного обыска (/search) целевого игрока.
 */
stock Dialogs_OpenSearchTarget(actorid, targetid, bool:includeLayer2, bool:allowConfiscate)
{
    if (!Character_IsLoaded(actorid) || !Character_IsLoaded(targetid))
    {
        return 0;
    }

    sPlayerSearchTarget[actorid] = targetid;
    sPlayerSearchIncludeLayer2[actorid] = includeLayer2;
    sPlayerSearchAllowConfiscate[actorid] = allowConfiscate;
    sPlayerDialogRowCount[actorid] = 0;

    static body[3584];
    body[0] = '\0';
    strcat(body, "Шар\tПредмет\tК-сть/Наб.\tСерійний №/Інфо\tВага (кг)\n", sizeof(body));

    new storages[2];
    storages[0] = Character_GetLayer1Slot(targetid);
    storages[1] = includeLayer2 ? Character_GetLayer2Slot(targetid) : INVALID_STORAGE_SLOT;

    for (new sIdx = 0; sIdx < 2; sIdx++)
    {
        new stSlot = storages[sIdx];
        if (!Storage_IsValidSlot(stSlot))
        {
            continue;
        }

        new layerLabel[20];
        if (sIdx == 0)
        {
            format(layerLabel, sizeof(layerLabel), "Шар 1 (Зовнішній)");
        }
        else
        {
            format(layerLabel, sizeof(layerLabel), "Шар 2 (Схованка)");
        }

        new itemSlot = Storage_GetFirstItemSlot(stSlot);
        while (itemSlot != INVALID_ITEM_SLOT && sPlayerDialogRowCount[actorid] < MAX_DIALOG_INV_ROWS)
        {
            new defId = Storage_GetItemDefId(itemSlot);
            new amount = Storage_GetItemAmount(itemSlot);
            new ammo = Storage_GetItemAmmo(itemSlot);
            new itemW = Item_CalculateInstanceWeight(defId, amount, ammo, Storage_GetItemMetaInt1(itemSlot));

            new itemName[ITEM_DISPLAY_NAME_LEN];
            Item_GetName(defId, itemName, sizeof(itemName));
            if (defId == ITEM_ID_CLOTHING_OUTFIT)
            {
                new const outfitSkin = Storage_GetItemMetaInt1(itemSlot);
                format(itemName, sizeof(itemName), "Комплект одягу (скін %d)", outfitSkin);
            }

            new metaStr[ITEM_META_STR_LEN];
            Storage_GetItemMetaStr(itemSlot, metaStr, sizeof(metaStr));
            if (defId == ITEM_ID_CLOTHING_OUTFIT)
            {
                if (Character_IsOutfitItemEquipped(targetid, itemSlot))
                {
                    format(metaStr, sizeof(metaStr), "{66CC66}Одягнено{FFFFFF}");
                }
                else
                {
                    format(metaStr, sizeof(metaStr), "{AFAFAF}У сумці{FFFFFF}");
                }
            }
            else if (metaStr[0] == '\0')
            {
                format(metaStr, sizeof(metaStr), "-");
            }

            new qtyBuf[32];
            if (defId == ITEM_ID_CASH_BUNDLE)
            {
                format(qtyBuf, sizeof(qtyBuf), "$%d", amount);
            }
            else if (Item_GetGtaWeaponId(defId) >= 22)
            {
                format(qtyBuf, sizeof(qtyBuf), "%d шт. (%d наб.)", amount, ammo);
            }
            else
            {
                format(qtyBuf, sizeof(qtyBuf), "%d шт.", amount);
            }

            new rowLine[192];
            format(
                rowLine,
                sizeof(rowLine),
                "%s\t%s\t%s\t%s\t%d.%02d\n",
                layerLabel,
                itemName,
                qtyBuf,
                metaStr,
                itemW / 1000, (itemW % 1000) / 10
            );
            strcat(body, rowLine, sizeof(body));

            new rowIdx = sPlayerDialogRowCount[actorid]++;
            sPlayerDialogRowMap[actorid][rowIdx] = itemSlot;
            sPlayerSearchStorageMap[actorid][rowIdx] = stSlot;

            itemSlot = Storage_GetNextItemSlot(itemSlot);
        }
    }

    if (sPlayerDialogRowCount[actorid] == 0)
    {
        strcat(body, "-\tПід час огляду нічого не знайдено\t-\t-\t0.00\n", sizeof(body));
    }

    new targetName[MAX_PLAYER_NAME + 1];
    GetPlayerName(targetid, targetName, sizeof(targetName));

    new title[128];
    if (allowConfiscate)
    {
        format(title, sizeof(title), "Повний обшук: %s [%d] (Доступне вилучення)", targetName, targetid);
    }
    else
    {
        format(title, sizeof(title), "Поверхневий огляд (Шар 1): %s [%d]", targetName, targetid);
    }

    new actionBtn[24];
    if (allowConfiscate)
    {
        format(actionBtn, sizeof(actionBtn), "Вилучити");
    }
    else
    {
        format(actionBtn, sizeof(actionBtn), "Гаразд");
    }

    ShowPlayerDialog(
        actorid,
        DIALOG_INV_SEARCH_INSPECT,
        DIALOG_STYLE_TABLIST_HEADERS,
        title,
        body,
        actionBtn,
        "Закрити"
    );
    return 1;
}

// =============================================================================
//  5. ОБРАБОТЧИКИ КОНТЕКСТНОЙ КЛАВИШИ KEY_YES (Y) И ДИАЛОГОВ ИНВЕНТАРЯ (y_hooks)
// =============================================================================

hook OnGameModeInit()
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        sPlayerExternalStorageSlot[i] = INVALID_STORAGE_SLOT;
        sPlayerNestedBagSlot[i] = INVALID_STORAGE_SLOT;
        Dialogs_ResetPlayerState(i);
    }
    printf("%s [UI/Dialogs] Inventory dialog router (Layer 1/Layer 2/NESTED_BAG) and Y keys (2.5m) initialized.",
        SERVER_LOG_PREFIX);
    return 1;
}

hook OnPlayerConnect(playerid)
{
    sPlayerExternalStorageSlot[playerid] = INVALID_STORAGE_SLOT;
    sPlayerNestedBagSlot[playerid] = INVALID_STORAGE_SLOT;
    Dialogs_ResetPlayerState(playerid);
    return 1;
}

hook OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason
    Dialogs_ResetPlayerState(playerid);
    return 1;
}

static stock Internal_AddActRow(
    playerid,
    body[],
    bodySize,
    E_ACT_ENTRY_TYPE:entryType,
    targetId,
    const category[],
    const objectLabel[],
    const actionLabel[])
{
    if (sPlayerActRowCount[playerid] >= MAX_ACT_MENU_ROWS)
    {
        return 0;
    }

    new const idx = sPlayerActRowCount[playerid];
    sPlayerActTypeMap[playerid][idx] = entryType;
    sPlayerActTargetMap[playerid][idx] = targetId;
    sPlayerActRowCount[playerid]++;

    new line[192];
    format(line, sizeof(line), "%s\t%s\t%s\n", category, objectLabel, actionLabel);
    strcat(body, line, bodySize);
    return 1;
}

static stock Internal_ShowActPlayerCard(playerid, targetid)
{
    if (targetid == INVALID_PLAYER_ID || !IsPlayerConnected(targetid) || !Character_IsLoaded(targetid))
    {
        SendClientMessage(playerid, COLOR_ERROR, "[Взаємодія]: Обраний гравець більше недоступний.");
        return 0;
    }
    if (Utils_GetDistanceBetweenPlayers(playerid, targetid) > CONTEXT_INTERACT_RADIUS_M + 0.5)
    {
        SendClientMessage(playerid, COLOR_ERROR, "[Взаємодія]: Гравець відійшов занадто далеко (максимум 3.0 м).");
        return 0;
    }

    sPlayerActSelectedPlayer[playerid] = targetid;
    sPlayerActPlayerOpCount[playerid] = 0;

    static body[1024];
    body[0] = '\0';
    strcat(body, "Дія\tКоманда\n", sizeof(body));

    sPlayerActPlayerOpMap[playerid][sPlayerActPlayerOpCount[playerid]++] = ACT_PL_GIVE_ITEM;
    strcat(body, "1. Передати предмет з інвентарю\t/inv -> Передати поруч\n", sizeof(body));

    sPlayerActPlayerOpMap[playerid][sPlayerActPlayerOpCount[playerid]++] = ACT_PL_PAY_CASH;
    strcat(body, "2. Передати готівку (USD)\t/pay [id] [сума]\n", sizeof(body));

    sPlayerActPlayerOpMap[playerid][sPlayerActPlayerOpCount[playerid]++] = ACT_PL_SHOW_PASS;
    strcat(body, "3. Показати паспорт / ID\t/showpass [id]\n", sizeof(body));

    sPlayerActPlayerOpMap[playerid][sPlayerActPlayerOpCount[playerid]++] = ACT_PL_SHOW_LIC;
    strcat(body, "4. Показати ліцензії та дозволи\t/showlic [id]\n", sizeof(body));

    sPlayerActPlayerOpMap[playerid][sPlayerActPlayerOpCount[playerid]++] = ACT_PL_TRIAGE;
    strcat(body, "5. Медичний огляд (Перевірити травми)\t/triage [id]\n", sizeof(body));

    sPlayerActPlayerOpMap[playerid][sPlayerActPlayerOpCount[playerid]++] = ACT_PL_TREAT;
    strcat(body, "6. Надати першу допомогу / операцію\t/treat [id]\n", sizeof(body));

    sPlayerActPlayerOpMap[playerid][sPlayerActPlayerOpCount[playerid]++] = ACT_PL_FRISK;
    strcat(body, "7. Поверхневий огляд (Шар 1)\t/frisk [id]\n", sizeof(body));

    sPlayerActPlayerOpMap[playerid][sPlayerActPlayerOpCount[playerid]++] = ACT_PL_SEARCH;
    strcat(body, "8. Повний обшук та вилучення (Шар 1 + 2)\t/search [id]\n", sizeof(body));

    sPlayerActPlayerOpMap[playerid][sPlayerActPlayerOpCount[playerid]++] = ACT_PL_PICKPOCKET;
    strcat(body, "9. Спроба кишенькової крадіжки\t/pickpocket [id]\n", sizeof(body));

    if (!Survival_IsCuffed(targetid))
    {
        sPlayerActPlayerOpMap[playerid][sPlayerActPlayerOpCount[playerid]++] = ACT_PL_CUFF;
        strcat(body, "10. Одягнути сталеві кайданки\t/cuff [id]\n", sizeof(body));
    }
    else
    {
        sPlayerActPlayerOpMap[playerid][sPlayerActPlayerOpCount[playerid]++] = ACT_PL_UNCUFF;
        strcat(body, "10. Зняти сталеві кайданки\t/uncuff [id]\n", sizeof(body));
    }

    sPlayerActPlayerOpMap[playerid][sPlayerActPlayerOpCount[playerid]++] = ACT_PL_ARREST;
    strcat(body, "11. Помістити затриманого в СІЗО\t/arrest [id]\n", sizeof(body));

    new targetName[MAX_PLAYER_NAME + 1];
    Character_GetRpName(targetid, targetName, sizeof(targetName));

    new title[128];
    format(title, sizeof(title), "Взаємодія з гравцем: %s [ID %d]", targetName, targetid);

    ShowPlayerDialog(
        playerid,
        DIALOG_ACT_PLAYER_CARD,
        DIALOG_STYLE_TABLIST_HEADERS,
        title,
        body,
        "Виконати",
        "Назад"
    );
    return 1;
}

/*
 * Контекстный сканер окружения /act (и клавиша Y).
 * Сканирует радиус 3.0 м вокруг игрока: ближайшие игроки, транспорт (внутри/снаружи),
 * мировые контейнеры (CORPSE_LOOT, WORLD_DROP), двери недвижимости, предприятия,
 * портовые терминалы, банки, сейфы организаций и физические улики.
 */
static stock Internal_OpenActCategorySubmenu(playerid, cat_id)
{
    sPlayerActRowCount[playerid] = 0;
    static body[3072];
    body[0] = '\0';
    strcat(body, "Категорія\tДія\tОпис / Команда\n", sizeof(body));

    switch (cat_id)
    {
        case 1: // Взаємодія з собою
        {
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_SELF_STATUS, 0, "{81D4FA}[Стан]", "Статистика та вітальні показники", "Перевірити здоров'я, голод, роль (/mm)");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_SELF_DOCS, 0, "{81D4FA}[Документи]", "Показати свій паспорт", "Перевірити паспорт та ID (/showpass)");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_SELF_INV, 0, "{81D4FA}[Речі]", "Одяг, їжа, напої, предмети", "Відкрити інвентар (/inv)");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_SELF_ANIM_SIT, 0, "{A5D6A7}[Анімація]", "Сісти на землю", "Анімація сидіння");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_SELF_ANIM_SLEEP, 0, "{A5D6A7}[Анімація]", "Лягти відпочити / спати", "Анімація сну");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_SELF_ANIM_HANDSUP, 0, "{A5D6A7}[Анімація]", "Підняти руки вгору", "Анімація здачі");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_SELF_ANIM_CLEAR, 0, "{FFCC80}[Анімація]", "Зупинити поточну анімацію", "Скинути анімацію");
            ShowPlayerDialog(playerid, DIALOG_INV_CONTEXT_MENU_Y, DIALOG_STYLE_TABLIST_HEADERS,
                "{FFC800}Взаємодія з собою", body, "Виконати", "Назад");
        }
        case 2: // Взаємодія з транспортом
        {
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_VEH_ENGINE, 0, "{81D4FA}[Двигун]", "Завести / заглушити двигун", "/vengine");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_VEH_LOCK, 0, "{81D4FA}[Замок]", "Замкнути / відімкнути двері", "/vlock");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_VEH_LIGHTS, 0, "{FFF176}[Фари]", "Увімкнути / вимкнути фари", "Керування світлом");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_VEH_HOOD, 0, "{FFF176}[Капот]", "Відкрити / закрити капот", "Огляд двигуна");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_VEH_TRUNK, 0, "{A5D6A7}[Багажник]", "Відкрити багажник (лише ззаду)", "/trunk");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_VEH_GLOVEBOX, 0, "{A5D6A7}[Бардачок]", "Відкрити бардачок", "/glovebox");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_VEH_REFUEL, 0, "{FFCC80}[Пальне]", "Заправити транспорт", "/refuel");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_VEH_REPAIR, 0, "{FFCC80}[Ремонт]", "Полагодити транспорт", "/repair");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_VEH_PARK, 0, "{CE93D8}[Гараж]", "Припаркувати авто в гаражі", "/vpark");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_VEH_UNPARK, 0, "{CE93D8}[Гараж]", "Вигнати авто з гаража", "/vunpark");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_VEH_HOTWIRE, 0, "{EF9A9A}[Викрадення]", "Замкнути дроти запалювання", "/hotwire");
            ShowPlayerDialog(playerid, DIALOG_INV_CONTEXT_MENU_Y, DIALOG_STYLE_TABLIST_HEADERS,
                "{FFC800}Взаємодія з транспортом", body, "Виконати", "Назад");
        }
        case 3: // Взаємодія зі зброєю
        {
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_WEAP_SYNC, 0, "{81D4FA}[Зброя]", "Дістати / синхронізувати зброю", "Оновити зброю з Шару 1");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_WEAP_CLEARJAM, 0, "{FFCC80}[Затвор]", "Усунути заклинювання затвора", "/clearjam");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_WEAP_SCOPE, 0, "{A5D6A7}[Обвіси]", "Увімкнути / вимкнути 4x приціл", "/scope");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_WEAP_UNLOAD, 0, "{FFF176}[Набої]", "Розрядити зброю в інвентар", "/unload");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_WEAP_COMBINE, 0, "{FFF176}[Набої]", "Об'єднати та синхронізувати набої", "/combine");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_WEAP_PLANT, 0, "{EF9A9A}[Вибухівка]", "Закласти заряд C4", "/plant");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_WEAP_DETONATE, 0, "{FF5252}[Вибухівка]", "Підірвати закладений кластер", "/detonate");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_SELF_INV, 0, "{CE93D8}[Модифікації]", "Обвіси, чищення, серійний номер", "Відкрити інвентар (/inv)");
            ShowPlayerDialog(playerid, DIALOG_INV_CONTEXT_MENU_Y, DIALOG_STYLE_TABLIST_HEADERS,
                "{FFC800}Взаємодія зі зброєю", body, "Виконати", "Назад");
        }
        case 4: // Нерухомість та гараж
        {
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_PROPERTY_MENU, 0, "{81D4FA}[Нерухомість]", "Меню нерухомості (вхід/вихід/сховище)", "/property");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_PROPERTY_LOCK, 0, "{FFF176}[Замок]", "Замкнути / відімкнути двері", "/plock");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_PROPERTY_PAYBILLS, 0, "{A5D6A7}[Комунальні]", "Сплатити комунальні послуги", "/payutils");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_PROP_GARAGE_ENTER, 0, "{80DEEA}[Гараж]", "Увійти / вийти з гаража", "/garage");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_PROP_GARAGE_EDIT, 0, "{FFCC80}[Гараж]", "Редагувати параметри гаража", "/editgarage");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_PROP_GARAGE_PLACE, 0, "{A5D6A7}[Гараж]", "Режим вибору точки гаража", "Вибір точки + /setgarage");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_PROPERTY_LOCKPICK, 0, "{EF9A9A}[Злам]", "Зламати замок відмичкою", "/lockpick");
            Internal_AddActRow(playerid, body, sizeof(body), ACT_ENTRY_PROPERTY_KICKDOOR, 0, "{EF9A9A}[Штурм]", "Вибити двері (SWAT)", "/kickdoor");
            ShowPlayerDialog(playerid, DIALOG_INV_CONTEXT_MENU_Y, DIALOG_STYLE_TABLIST_HEADERS,
                "{FFC800}Нерухомість та гараж", body, "Виконати", "Назад");
        }
        default:
        {
            Dialogs_OpenActContextMenu(playerid);
        }
    }
    return 1;
}

stock Dialogs_OpenActMenu(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_ERROR, "[Взаємодія]: Ваш персонаж ще не завантажений.");
        return 0;
    }
    if (Economy_IsAdminPlacingWorkNodes(playerid))
    {
        Economy_PlaceWorkNodeAtPlayer(playerid);
        return 1;
    }
    if (Survival_IsCuffed(playerid))
    {
        SendClientMessage(playerid, COLOR_ERROR, "[Взаємодія]: Ваші руки в кайданках!");
        return 0;
    }

    new body[512];
    body[0] = '\0';
    new count = 0;

    strcat(body, "1. Взаємодія з собою\n", sizeof(body));
    sPlayerActCatMap[playerid][count++] = 1;
    strcat(body, "2. Взаємодія з транспортом\n", sizeof(body));
    sPlayerActCatMap[playerid][count++] = 2;
    strcat(body, "3. Взаємодія зі зброєю\n", sizeof(body));
    sPlayerActCatMap[playerid][count++] = 3;
    strcat(body, "4. Нерухомість та гараж\n", sizeof(body));
    sPlayerActCatMap[playerid][count++] = 4;
    strcat(body, "5. Соціальні та RP-дії (гравці й оточення поруч)\n", sizeof(body));
    sPlayerActCatMap[playerid][count++] = 5;
    strcat(body, "6. Інвентар (/inv)\n", sizeof(body));
    sPlayerActCatMap[playerid][count++] = 6;

    if (Admin_HasPermission(playerid, ADMIN_PERM_PANEL_ACCESS) || Admin_IsRoot(playerid))
    {
        strcat(body, "7. {FF5252}Адмін-панель (/apanel)\n", sizeof(body));
        sPlayerActCatMap[playerid][count++] = 7;
    }

    sPlayerActCatCount[playerid] = count;
    ShowPlayerDialog(playerid, DIALOG_ACT_ROOT_CAT, DIALOG_STYLE_LIST,
        "{FFC800}Меню дій персонажа (/act | клавіша Y)", body, "Обрати", "Закрити");
    return 1;
}

stock Dialogs_OpenActContextMenu(playerid)
{
    if (!Character_IsLoaded(playerid))
    {
        SendClientMessage(playerid, COLOR_ERROR, "[Взаємодія]: Ваш персонаж ще не завантажений.");
        return 0;
    }
    if (Economy_IsAdminPlacingWorkNodes(playerid))
    {
        Economy_PlaceWorkNodeAtPlayer(playerid);
        return 1;
    }
    if (Survival_IsCuffed(playerid))
    {
        SendClientMessage(playerid, COLOR_ERROR, "[Взаємодія]: Ваші руки в кайданках!");
        return 0;
    }
    if (Character_GetJailSecondsLeft(playerid) > 0)
    {
        SendClientMessage(playerid, COLOR_WARNING, "[Взаємодія]: Більшість дій обмежено під час відбування строку у в'язниці (доступна команда /labor).");
    }

    sPlayerActRowCount[playerid] = 0;

    static body[3584];
    body[0] = '\0';
    strcat(body, "Категорія\tОб'єкт / Ціль\tДоступна дія (Команда)\n", sizeof(body));

    // 1. Ближайшие игроки в радиусе 3.0 м
    foreach (new targetid : Player)
    {
        if (targetid == playerid || !Character_IsLoaded(targetid))
        {
            continue;
        }
        new const Float:dist = Utils_GetDistanceBetweenPlayers(playerid, targetid);
        if (dist <= CONTEXT_INTERACT_RADIUS_M)
        {
            new rpName[MAX_PLAYER_NAME + 1], targetLabel[64];
            Character_GetRpName(targetid, rpName, sizeof(rpName));
            format(targetLabel, sizeof(targetLabel), "%s [ID %d] (%.1f м)", rpName, targetid, dist);
            Internal_AddActRow(
                playerid, body, sizeof(body),
                ACT_ENTRY_PLAYER, targetid,
                "{81D4FA}[Гравець]",
                targetLabel,
                "Відкрити меню взаємодії з гравцем >>"
            );
        }
    }

    // 2. Транспорт (внутри салона или в радиусе 3.0 м снаружи)
    new const vehSlot = Vehicle_GetNearestSlot(playerid, CONTEXT_INTERACT_RADIUS_M + 0.5);
    if (Vehicle_IsValidSlot(vehSlot))
    {
        new modelName[32], plate[16], vehLabel[64];
        Vehicle_GetSlotModelName(vehSlot, modelName, sizeof(modelName));
        Vehicle_GetSlotPlate(vehSlot, plate, sizeof(plate));
        format(vehLabel, sizeof(vehLabel), "%s [%s]", modelName, plate);

        new const bool:isLocked = Vehicle_IsSlotLocked(vehSlot);
        new const bool:isEngineOn = Vehicle_IsSlotEngineOn(vehSlot);
        new const bool:inVeh = IsPlayerInAnyVehicle(playerid);

        if (inVeh && GetPlayerState(playerid) == PLAYER_STATE_DRIVER)
        {
            Internal_AddActRow(
                playerid, body, sizeof(body),
                ACT_ENTRY_VEH_ENGINE, vehSlot,
                "{FFD54F}[Транспорт]",
                vehLabel,
                isEngineOn ? ("Заглушити двигун (/engine)") : ("Завести двигун (/engine)")
            );
            if (!isEngineOn)
            {
                Internal_AddActRow(
                    playerid, body, sizeof(body),
                    ACT_ENTRY_VEH_HOTWIRE, vehSlot,
                    "{FFD54F}[Транспорт]",
                    vehLabel,
                    "Замкнути дроти запалювання (/hotwire)"
                );
            }
        }

        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_VEH_LOCK, vehSlot,
            "{FFD54F}[Транспорт]",
            vehLabel,
            isLocked ? ("Відімкнути двері (/lock)") : ("Замкнути двері (/lock)")
        );
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_VEH_TRUNK, vehSlot,
            "{FFD54F}[Транспорт]",
            vehLabel,
            "Відкрити багажник (/trunk)"
        );
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_VEH_GLOVEBOX, vehSlot,
            "{FFD54F}[Транспорт]",
            vehLabel,
            "Відкрити бардачок (/glovebox)"
        );
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_VEH_REFUEL, vehSlot,
            "{FFD54F}[Транспорт]",
            vehLabel,
            "Заправити бак (/refuel)"
        );

        if (!inVeh)
        {
            Internal_AddActRow(
                playerid, body, sizeof(body),
                ACT_ENTRY_VEH_REPAIR, vehSlot,
                "{FFD54F}[Транспорт]",
                vehLabel,
                "Польовий ремонт набором механіка (/repair)"
            );
            if (isLocked)
            {
                Internal_AddActRow(
                    playerid, body, sizeof(body),
                    ACT_ENTRY_VEH_LOCKPICK, vehSlot,
                    "{FFAB91}[Викрадення]",
                    vehLabel,
                    "Зламати замок дверей (/lockpick)"
                );
                Internal_AddActRow(
                    playerid, body, sizeof(body),
                    ACT_ENTRY_VEH_BREAKWINDOW, vehSlot,
                    "{FFAB91}[Викрадення]",
                    vehLabel,
                    "Розбити скло (/breakwindow)"
                );
            }
            if (Vehicle_IsNearChopShop(playerid, 14.0))
            {
                Internal_AddActRow(
                    playerid, body, sizeof(body),
                    ACT_ENTRY_VEH_CHOP, vehSlot,
                    "{FFAB91}[Розбірка]",
                    vehLabel,
                    "Розібрати авто на запчастини (/chopshop)"
                );
            }
        }
    }

    if (Vehicle_IsNearDealership(playerid))
    {
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_VEH_BUY, 0,
            "{66CC66}[Автосалон]",
            "Виставковий зал автосалону",
            "Огляд та купівля транспорту (/vbuy)"
        );
    }

    // 3. Мировые контейнеры на земле (CORPSE_LOOT, WORLD_DROP) в радиусе 3.0 м
    new const nearContainer = Storage_FindNearestWorldContainer(playerid, CONTEXT_INTERACT_RADIUS_M);
    if (Storage_IsValidSlot(nearContainer))
    {
        sPlayerExternalStorageSlot[playerid] = nearContainer;
        new const E_STORAGE_TYPE:stType = Storage_GetType(nearContainer);
        if (stType == STORAGE_CORPSE_LOOT)
        {
            Internal_AddActRow(
                playerid, body, sizeof(body),
                ACT_ENTRY_WORLD_CONTAINER, nearContainer,
                "{FF8A65}[Тіло]",
                "Речі загиблого",
                "Оглянути та обшукати контейнер тіла"
            );
        }
        else
        {
            Internal_AddActRow(
                playerid, body, sizeof(body),
                ACT_ENTRY_WORLD_CONTAINER, nearContainer,
                "{81D4FA}[Пакунок]",
                "Кинутий пакунок / схованка",
                "Оглянути та підібрати предмети"
            );
        }
    }

    // 4. Недвижимость и гаражи (внутри или у двери в радиусе 3.0 м)
    new propDbId = Properties_GetInsideDbId(playerid);
    if (propDbId <= 0)
    {
        Properties_GetNearestProperty(playerid, CONTEXT_INTERACT_RADIUS_M + 0.5, propDbId);
    }
    if (propDbId > 0)
    {
        new propType[32], propLabel[64];
        Properties_GetTypeNameRu(propDbId, propType, sizeof(propType));
        format(propLabel, sizeof(propLabel), "%s #%d", propType, propDbId);

        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_PROPERTY_MENU, propDbId,
            "{AED581}[Нерухомість]",
            propLabel,
            "Відкрити меню нерухомості (/house)"
        );
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_PROPERTY_LOCK, propDbId,
            "{AED581}[Нерухомість]",
            propLabel,
            "Замкнути / відімкнути двері (/plock)"
        );
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_PROPERTY_PAYBILLS, propDbId,
            "{AED581}[Нерухомість]",
            propLabel,
            "Сплатити комунальні рахунки (/paybills)"
        );
        if (!Properties_IsPlayerInside(playerid))
        {
            Internal_AddActRow(
                playerid, body, sizeof(body),
                ACT_ENTRY_PROPERTY_LOCKPICK, propDbId,
                "{FFAB91}[Злам]",
                propLabel,
                "Зламати дверний замок (/lockpick)"
            );
            if (Character_GetRoleId(playerid) == 24)
            {
                Internal_AddActRow(
                    playerid, body, sizeof(body),
                    ACT_ENTRY_PROPERTY_KICKDOOR, propDbId,
                    "{FFAB91}[Штурм SWAT]",
                    propLabel,
                    "Вибити двері одним ударом (/kickdoor)"
                );
            }
            Internal_AddActRow(
                playerid, body, sizeof(body),
                ACT_ENTRY_VEH_PARK, propDbId,
                "{AED581}[Гараж]",
                propLabel,
                "Припаркувати авто в гаражі (/vpark)"
            );
            Internal_AddActRow(
                playerid, body, sizeof(body),
                ACT_ENTRY_VEH_UNPARK, propDbId,
                "{AED581}[Гараж]",
                propLabel,
                "Забрати авто з гаража (/garage)"
            );
        }
    }

    // 5. Предприятия, точки добычи (enterprise_work_points), шахты, заводы, магазины и АЗС
    new const nearWp = WorkPoint_FindNearest(playerid, WORK_NODE_INTERACT_RADIUS);
    if (nearWp != INVALID_WORK_POINT_SLOT)
    {
        new wpDbId, wpEntDbId, wpNodeIdx, wpCd;
        WorkPoint_GetInfo(nearWp, wpDbId, wpEntDbId, wpNodeIdx, wpCd);
        new wpEntName[64], wpLabel[96];
        Enterprise_GetNameByDbId(wpEntDbId, wpEntName, sizeof(wpEntName));
        format(wpLabel, sizeof(wpLabel), "%s (Точка #%d)", wpEntName, wpNodeIdx);
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_ENT_MINE, nearWp,
            "{66CC66}[Робоча точка]",
            wpLabel,
            "Видобути / зібрати ресурс (/mine)"
        );
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_ENT_WORKTOOL, nearWp,
            "{66CC66}[Робоча точка]",
            wpLabel,
            "Взяти робочий інструмент (1-й безкошт., далі $50) (/worktool)"
        );
    }

    new const nearEnt = Enterprise_FindNearest(playerid, 25.0);
    if (WorkPoint_IsPlayerCarrying(playerid) && nearEnt != INVALID_ENTERPRISE_ID)
    {
        new carryEntName[64];
        Enterprise_GetName(nearEnt, carryEntName, sizeof(carryEntName));
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_ENT_DELIVER, nearEnt,
            "{66CC66}[Здача вантажу]",
            carryEntName,
            "Здати принесений вантаж на склад (/deliver)"
        );
    }
    if (nearEnt != INVALID_ENTERPRISE_ID)
    {
        new entName[64];
        Enterprise_GetName(nearEnt, entName, sizeof(entName));
        new const E_ENTERPRISE_TYPE:entType = Enterprise_GetType(nearEnt);

        if (entType == ENTERPRISE_MINE_ORE || entType == ENTERPRISE_OIL_RIG ||
            entType == ENTERPRISE_SAWMILL || entType == ENTERPRISE_FARM ||
            Enterprise_GetWorkMode(nearEnt) != ENT_WORK_NONE)
        {
            Internal_AddActRow(
                playerid, body, sizeof(body),
                ACT_ENTRY_ENT_MINE, nearEnt,
                "{FFB74D}[Видобуток]",
                entName,
                "Видобувати сировину (/mine)"
            );
            Internal_AddActRow(
                playerid, body, sizeof(body),
                ACT_ENTRY_ENT_WORKTOOL, nearEnt,
                "{FFB74D}[Видобуток]",
                entName,
                "Взяти робочий інструмент (1-й безкошт., далі $50) (/worktool)"
            );
            Internal_AddActRow(
                playerid, body, sizeof(body),
                ACT_ENTRY_ENT_DELIVER, nearEnt,
                "{FFB74D}[Видобуток]",
                entName,
                "Здати сировину на склад (/deliver)"
            );
        }
        else if (entType == ENTERPRISE_REFINERY || entType == ENTERPRISE_METALLURGY ||
                 entType == ENTERPRISE_FACTORY || entType == ENTERPRISE_CHOP_SHOP)
        {
            Internal_AddActRow(
                playerid, body, sizeof(body),
                ACT_ENTRY_ENT_CRAFT, nearEnt,
                "{FFB74D}[Виробництво]",
                entName,
                "Відкрити верстак крафту й переробки (/craft)"
            );
        }

        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_ENT_BIZ, nearEnt,
            "{FFB74D}[Підприємство]",
            entName,
            "Стійка підприємства та магазин (/biz)"
        );
        if (Enterprise_IsOwnedByPlayer(playerid, nearEnt))
        {
            Internal_AddActRow(
                playerid, body, sizeof(body),
                ACT_ENTRY_ENT_EDITBIZ, nearEnt,
                "{81D4FA}[Конфігуратор]",
                entName,
                "Налаштувати планування і точки (/editbiz)"
            );
        }
        new const actorOrgId = Character_GetOrgId(playerid);
        if (!Enterprise_IsRegistered(nearEnt) &&
            (actorOrgId == 2 || actorOrgId == 3 ||
             actorOrgId == 4 || actorOrgId == 5 ||
             actorOrgId == 9))
        {
            Internal_AddActRow(
                playerid, body, sizeof(body),
                ACT_ENTRY_ENT_RAIDBIZ, nearEnt,
                "{FF6666}[Рейд]",
                entName,
                "Провести рейд і ліквідувати об'єкт (/raidbiz)"
            );
        }
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_ENT_MARKET, nearEnt,
            "{FFB74D}[Підприємство]",
            entName,
            "Постачання та B2B-замовлення (/market)"
        );
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_LAUNDER_MENU, nearEnt,
            "{CE93D8}[Каса]",
            entName,
            "Каса відмивання коштів (/launder)"
        );
    }

    // 6. Портовые терминалы LS / SF / LV
    new const nearPort = Ports_FindNearestPort(playerid, PORT_INTERACT_RADIUS);
    if (nearPort > 0)
    {
        new portName[48];
        Ports_GetPortNameRu(nearPort, portName, sizeof(portName));
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_PORT_MENU, nearPort,
            "{4FC3F7}[Порт]",
            portName,
            "Термінал імпорту/експорту (/port)"
        );
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_CONTRACTS, nearPort,
            "{4FC3F7}[Логістика]",
            portName,
            "Біржа вантажних контрактів (/contracts)"
        );
    }

    // 7. Отделения банков и банкоматы
    if (Banking_IsPlayerNearBranch(playerid))
    {
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_BANK_MENU, 0,
            "{66BB6A}[Банк]",
            "Відділення банку / Банкомат",
            "Відкрити банківські операції (/bank)"
        );
    }

    // 8. Физический сейф организации (ORG_VAULT) и маркер арсенала (ARMORY) в радиусе 3.5 м
    new vaultOrgId = 0;
    if (Organizations_FindNearestVault(playerid, 3.5, vaultOrgId) >= 0 && vaultOrgId > 0)
    {
        new orgName[64];
        Organizations_GetName(vaultOrgId, orgName, sizeof(orgName));
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_ORG_VAULT, vaultOrgId,
            "{BA68C8}[Сейф фракції]",
            orgName,
            "Доступ до сейфу організації (/orgvault)"
        );
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_VAULT_BREACH, vaultOrgId,
            "{EF5350}[Злам сейфу]",
            orgName,
            "Зламати сейф організації (/vaultbreak)"
        );
    }

    new armoryOrgId = 0;
    if (Organizations_FindNearestArmory(playerid, 3.5, armoryOrgId) >= 0 && armoryOrgId > 0)
    {
        new orgName[64];
        Organizations_GetName(armoryOrgId, orgName, sizeof(orgName));
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_ORG_ARMORY, armoryOrgId,
            "{BA68C8}[Зброярня]",
            orgName,
            "Отримати спорядження зі зброярні (/armory)"
        );
    }

    // 9. Криминалистические улики поблизости (в радиусе 12.0 м)
    new const nearEvidenceCount = Forensics_CountNearbyEvidence(playerid, 12.0);
    if (nearEvidenceCount > 0)
    {
        new evLabel[48];
        format(evLabel, sizeof(evLabel), "Місце злочину (слідів у радіусі 12 м: %d)", nearEvidenceCount);
        Internal_AddActRow(
            playerid, body, sizeof(body),
            ACT_ENTRY_FORENSICS, nearEvidenceCount,
            "{FFF176}[Криміналістика]",
            evLabel,
            "Оглянути та зібрати докази (/evidence)"
        );
    }

    // 10. Базовые быстрые действия персонажа (всегда доступны)
    Internal_AddActRow(
        playerid, body, sizeof(body),
        ACT_ENTRY_SELF_INV, 0,
        "{ECEFF1}[Персонаж]",
        "Двошаровий інвентар (Клавіша N)",
        "Відкрити особистий інвентар (/inv)"
    );
    Internal_AddActRow(
        playerid, body, sizeof(body),
        ACT_ENTRY_SELF_MM, 0,
        "{ECEFF1}[Персонаж]",
        "Головне меню та довідка (H / LALT)",
        "Відкрити меню персонажа (/mm)"
    );

    ShowPlayerDialog(
        playerid,
        DIALOG_INV_CONTEXT_MENU_Y,
        DIALOG_STYLE_TABLIST_HEADERS,
        "{FFC800}SAN ANDREAS RP {FFFFFF}| Контекстний сканер взаємодії (/act | Клавіша Y)",
        body,
        "Обрати",
        "Закрити"
    );
    return 1;
}

CMD:act(playerid, params[])
{
    #pragma unused params
    Dialogs_OpenActMenu(playerid);
    return 1;
}
alias:act("interact", "action");

/*
 * Единый обработчик горячих клавиш (Command-First & Keybind-Wrapper, Фаза 12):
 * - KEY_YES (Y)            -> вызывает cmd_act (/act — контекстное меню взаимодействия)
 * - KEY_NO (N)             -> вызывает cmd_inv (/inv — двухслойный инвентарь)
 * - KEY_CTRL_BACK (H) /
 *   KEY_WALK (LALT пешком) -> вызывает MainMenu_Open (/mm — главное меню персонажа)
 */
hook OnPlayerKeyStateChange(playerid, KEY:newkeys, KEY:oldkeys)
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }

    new const bool:pressedY = ((newkeys & KEY_YES) != KEY:0) && ((oldkeys & KEY_YES) == KEY:0);
    new const bool:pressedN = ((newkeys & KEY_NO) != KEY:0) && ((oldkeys & KEY_NO) == KEY:0);
    new const bool:pressedH = ((newkeys & KEY_CTRL_BACK) != KEY:0) && ((oldkeys & KEY_CTRL_BACK) == KEY:0);
    new const bool:pressedAlt = (GetPlayerState(playerid) == PLAYER_STATE_ONFOOT) &&
                                ((newkeys & KEY_WALK) != KEY:0) && ((oldkeys & KEY_WALK) == KEY:0);

    if (!pressedY && !pressedN && !pressedH && !pressedAlt)
    {
        return 1;
    }

    new const nowTick = GetTickCount();
    if ((nowTick - sPlayerLastKeybindTick[playerid]) < KEYBIND_INTERACT_COOLDOWN_MS)
    {
        return 1;
    }
    sPlayerLastKeybindTick[playerid] = nowTick;

    if (pressedY)
    {
        pc_cmd_act(playerid, sDialogEmptyCmdParams);
        return 1;
    }
    if (pressedN)
    {
        pc_cmd_inv(playerid, sDialogEmptyCmdParams);
        return 1;
    }
    if (pressedH || pressedAlt)
    {
        pc_cmd_mm(playerid, sDialogEmptyCmdParams);
        return 1;
    }
    return 1;
}

static stock Internal_ShowFirearmSubMenu(playerid, item_slot)
{
    if (!Storage_IsValidItemSlot(item_slot))
    {
        return 0;
    }

    sPlayerSelectedItemSlot[playerid] = item_slot;
    new const defId = Storage_GetItemDefId(item_slot);
    if (Item_GetCategory(defId) != ITEM_CAT_FIREARM)
    {
        return 0;
    }

    new itemName[ITEM_DISPLAY_NAME_LEN];
    Item_GetName(defId, itemName, sizeof(itemName));

    new const meta1 = Storage_GetItemMetaInt1(item_slot);
    new const serial = Storage_GetItemMetaInt2(item_slot);
    new const Float:dura = Storage_GetItemDurability(item_slot);
    new const calDef = Item_GetCaliberDefIdForWeapon(defId);
    new const calRounds = (calDef > 0) ? Weapons_CountCaliberAmmo(playerid, calDef) : Storage_GetItemAmmo(item_slot);

    new calName[ITEM_DISPLAY_NAME_LEN];
    if (calDef > 0)
    {
        Item_GetName(calDef, calName, sizeof(calName));
    }
    else
    {
        format(calName, sizeof(calName), "Стандарт");
    }

    new modsSummary[48];
    Weapons_FormatModFlagsShort(meta1, modsSummary, sizeof(modsSummary));

    new serialSummary[48];
    if (Weapons_IsSerialFiledOff(item_slot))
    {
        format(serialSummary, sizeof(serialSummary), "{FF4444}СПИЛЯНО (Контрабанда){FFFFFF}");
    }
    else
    {
        format(serialSummary, sizeof(serialSummary), "SN-%d", serial);
    }

    new title[144];
    format(title, sizeof(title), "Меню зброї: %s | %s (%d наб.) | %.0f%%",
        itemName, calName, calRounds, dura);

    new const bool:isEquipped = (Weapons_GetEquippedFirearmSlot(playerid) == item_slot);
    new body[640];
    format(body, sizeof(body),
        "1. %s\n" \
        "2. Встановити модифікацію (Встановлено: %s)\n" \
        "3. Зняти модифікацію\n" \
        "4. Почистити та змастити зброю (Стан: %.0f%%)\n" \
        "5. Усунути заклинювання (%s)\n" \
        "6. Спиляти серійний номер (%s)\n" \
        "7. Розібрати на запчастини (Потрібен Зброяр 500+)",
        isEquipped ? ("{FFC800}Прибрати зброю{FFFFFF}") : ("{66CC66}Взяти зброю в руки{FFFFFF}"),
        modsSummary,
        dura,
        Weapons_IsJammed(playerid) ? ("{FF4444}ЗАТВОР ЗАКЛИНИЛО{FFFFFF}") : ("Затвор справний"),
        serialSummary);

    ShowPlayerDialog(
        playerid,
        DIALOG_INV_FIREARM_SUBMENU,
        DIALOG_STYLE_LIST,
        title,
        body,
        "Виконати",
        "Назад"
    );
    return 1;
}

static stock Internal_ShowFirearmAttachList(playerid, weapon_item_slot)
{
    if (!Storage_IsValidItemSlot(weapon_item_slot))
    {
        return 0;
    }

    new const layer1Slot = Character_GetLayer1Slot(playerid);
    if (!Storage_IsValidSlot(layer1Slot))
    {
        return 0;
    }

    new const weaponDefId = Storage_GetItemDefId(weapon_item_slot);
    new const currentMeta1 = Storage_GetItemMetaInt1(weapon_item_slot);
    sPlayerFirearmModRowCount[playerid] = 0;

    static body[1024];
    body[0] = EOS;
    strcat(body, "Модифікація у Шарі 1\tСумісність / Стан слоту\tВага\n", sizeof(body));

    new iter = Storage_GetFirstItemSlot(layer1Slot);
    while (iter != INVALID_STORAGE_ITEM_SLOT && sPlayerFirearmModRowCount[playerid] < 16)
    {
        new const dId = Storage_GetItemDefId(iter);
        if (Item_IsWeaponAttachment(dId) && Storage_GetItemAmount(iter) > 0)
        {
            if (Weapons_IsModCompatible(weaponDefId, dId))
            {
                new const E_WEAPON_MOD_FLAGS:flag = Weapons_GetModFlagForDefId(dId);
                new const bool:alreadyInstalled = ((currentMeta1 & _:flag) != 0);
                new modName[ITEM_DISPLAY_NAME_LEN];
                Item_GetName(dId, modName, sizeof(modName));
                new const wG = Item_GetBaseWeight(dId);

                new row[160];
                format(row, sizeof(row), "%s\t%s\t%d г\n",
                    modName,
                    alreadyInstalled ? ("{FFAA00}Вже встановлено{FFFFFF}") : ("{66CC66}Сумісно (Готово){FFFFFF}"),
                    wG);
                strcat(body, row, sizeof(body));
                sPlayerFirearmModSlotMap[playerid][sPlayerFirearmModRowCount[playerid]++] = iter;
            }
        }
        iter = Storage_GetNextItemSlot(iter);
    }

    if (sPlayerFirearmModRowCount[playerid] == 0)
    {
        SendClientMessage(playerid, COLOR_WARNING,
            "[Зброя]: У вашому Шарі 1 не знайдено сумісних модифікацій зброї.");
        Internal_ShowFirearmSubMenu(playerid, weapon_item_slot);
        return 0;
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_INV_FIREARM_ATTACH_LIST,
        DIALOG_STYLE_TABLIST_HEADERS,
        "Встановити тактичну модифікацію",
        body,
        "Встановити",
        "Назад"
    );
    return 1;
}

static stock Internal_ShowFirearmDetachList(playerid, weapon_item_slot)
{
    if (!Storage_IsValidItemSlot(weapon_item_slot))
    {
        return 0;
    }

    new const currentMeta1 = Storage_GetItemMetaInt1(weapon_item_slot);
    if (currentMeta1 == 0)
    {
        SendClientMessage(playerid, COLOR_INFO,
            "[Зброя]: На цій зброї немає встановлених модифікацій для зняття.");
        Internal_ShowFirearmSubMenu(playerid, weapon_item_slot);
        return 0;
    }

    sPlayerFirearmModRowCount[playerid] = 0;
    static body[1024];
    body[0] = EOS;
    strcat(body, "Встановлена модифікація\tЕфект\tВага\n", sizeof(body));

    new const E_WEAPON_MOD_FLAGS:allFlags[6] =
    {
        WEAPON_MOD_SUPPRESSOR,
        WEAPON_MOD_OPTICAL_SCOPE,
        WEAPON_MOD_TACTICAL_STOCK,
        WEAPON_MOD_FOREGRIP,
        WEAPON_MOD_EXTENDED_MAG,
        WEAPON_MOD_TACTICAL_SLING
    };

    for (new i = 0; i < sizeof(allFlags); i++)
    {
        new const E_WEAPON_MOD_FLAGS:flag = allFlags[i];
        if ((currentMeta1 & _:flag) != 0)
        {
            new const modDefId = Weapons_GetDefIdForModFlag(flag);
            new modName[ITEM_DISPLAY_NAME_LEN];
            Item_GetName(modDefId, modName, sizeof(modName));

            new effectDesc[48];
            switch (flag)
            {
                case WEAPON_MOD_SUPPRESSOR:     format(effectDesc, sizeof(effectDesc), "Блокує гільзи та глушить постріл");
                case WEAPON_MOD_OPTICAL_SCOPE:  format(effectDesc, sizeof(effectDesc), "4x приціл (/scope) та +35%% дальність");
                case WEAPON_MOD_TACTICAL_STOCK: format(effectDesc, sizeof(effectDesc), "-30%% віддача та -25%% шанс вибити з рук");
                case WEAPON_MOD_FOREGRIP:       format(effectDesc, sizeof(effectDesc), "-35%% віддача та -30%% шанс вибити з рук");
                case WEAPON_MOD_EXTENDED_MAG:   format(effectDesc, sizeof(effectDesc), "Магазин на 45 наб. та -15%% шанс клину");
                case WEAPON_MOD_TACTICAL_SLING: format(effectDesc, sizeof(effectDesc), "-25%% ваги зброї при носінні");
                default:                        format(effectDesc, sizeof(effectDesc), "Тактичний модуль");
            }

            new row[160];
            format(row, sizeof(row), "%s\t%s\t%d г\n",
                modName, effectDesc, Item_GetBaseWeight(modDefId));
            strcat(body, row, sizeof(body));
            sPlayerFirearmDetachFlagMap[playerid][sPlayerFirearmModRowCount[playerid]++] = flag;
        }
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_INV_FIREARM_DETACH_LIST,
        DIALOG_STYLE_TABLIST_HEADERS,
        "Зняти тактичну модифікацію",
        body,
        "Зняти",
        "Назад"
    );
    return 1;
}

static stock Internal_ShowItemActionMenu(playerid, item_slot)
{
    if (!Storage_IsValidItemSlot(item_slot))
    {
        return 0;
    }

    sPlayerSelectedItemSlot[playerid] = item_slot;
    new defId = Storage_GetItemDefId(item_slot);
    new amount = Storage_GetItemAmount(item_slot);

    new itemName[ITEM_DISPLAY_NAME_LEN];
    Item_GetName(defId, itemName, sizeof(itemName));

    new title[128];
    format(title, sizeof(title), "Предмет: %s (%d шт.)", itemName, amount);

    new actions[512];
    actions[0] = '\0';
    if (defId == ITEM_ID_CLOTHING_OUTFIT)
    {
        if (Storage_GetItemMetaInt2(item_slot) == CLOTHING_STATE_EQUIPPED)
        {
            strcat(actions, "1. {FFC800}Зняти та покласти в сумку{FFFFFF}\n", sizeof(actions));
        }
        else
        {
            strcat(actions, "1. {66CC66}Одягнути{FFFFFF}\n", sizeof(actions));
        }
    }
    else if (Item_GetCategory(defId) == ITEM_CAT_FIREARM)
    {
        strcat(actions, "1. {FFC800}Меню зброї (Взяти / Моди / Чистка / Номер){FFFFFF}\n", sizeof(actions));
    }
    else
    {
        strcat(actions, "1. Використати / Взяти\n", sizeof(actions));
    }
    strcat(actions, "2. Відкрити (для вкладеного рюкзака/сумки)\n", sizeof(actions));
    strcat(actions, "3. Розділити / Об'єднати стопку\n", sizeof(actions));
    strcat(actions, "4. Перекласти в інший шар (Шар 1 <-> Шар 2)\n", sizeof(actions));
    strcat(actions, "5. Перекласти у зовнішнє сховище\n", sizeof(actions));
    strcat(actions, "6. Викинути на землю\n", sizeof(actions));
    strcat(actions, "7. Передати гравцю поруч", sizeof(actions));

    ShowPlayerDialog(
        playerid,
        DIALOG_INV_ITEM_ACTIONS,
        DIALOG_STYLE_LIST,
        title,
        actions,
        "Обрати",
        "Назад"
    );
    return 1;
}

static stock Internal_ExecutePendingItemOp(playerid, amount)
{
    new srcSlot = sPlayerActiveStorageSlot[playerid];
    new itemSlot = sPlayerSelectedItemSlot[playerid];
    new E_INV_PENDING_OP:op = sPlayerPendingOp[playerid];
    sPlayerPendingOp[playerid] = INV_OP_NONE;

    if (op == INV_OP_TAKE_FROM_EXTERNAL)
    {
        new extSlot = sPlayerExternalStorageSlot[playerid];
        new dstLayer1 = Character_GetLayer1Slot(playerid);
        if (!Storage_IsValidSlot(extSlot) || !Storage_IsValidItemSlot(itemSlot) || !Storage_IsValidSlot(dstLayer1))
        {
            return 0;
        }

        new avail = Storage_GetItemAmount(itemSlot);
        if (amount <= 0 || amount > avail) amount = avail;

        new E_STORAGE_RESULT:res = Storage_TransferItem(playerid, extSlot, itemSlot, dstLayer1, amount, Character_GetId(playerid));
        if (res == STORAGE_RES_OK)
        {
            Storage_DestroyExpiredOrEmpty(extSlot);
            Character_SyncLayer1Weapons(playerid);
            Character_SyncInventorySkin(playerid);
            Survival_RecalculateEncumbrance(playerid);
            SendClientMessage(playerid, COLOR_SUCCESS, "[Інвентар]: Предмет переміщено до вашого зовнішнього інвентарю (Шар 1).");
        }
        else if (res == STORAGE_RES_WEIGHT_EXCEEDED)
        {
            SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Недостатньо вантажопідйомності! Перевищено ліміт ваги Шару 1.");
        }
        else if (res == STORAGE_RES_VOLUME_EXCEEDED)
        {
            SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: У інвентарі недостатньо вільного об'єму (літрів).");
        }
        else
        {
            SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Не вдалося перемістити предмет (обмеження контейнера).");
        }

        if (Storage_IsValidSlot(extSlot))
        {
            Dialogs_OpenExternalContainer(playerid, extSlot);
        }
        else
        {
            sPlayerExternalStorageSlot[playerid] = INVALID_STORAGE_SLOT;
            Dialogs_OpenInventory(playerid, INV_VIEW_LAYER_1);
        }
        return 1;
    }

    if (!Storage_IsValidSlot(srcSlot) || !Storage_IsValidItemSlot(itemSlot))
    {
        return 0;
    }

    new avail = Storage_GetItemAmount(itemSlot);
    if (amount <= 0 || amount > avail)
    {
        amount = avail;
    }

    switch (op)
    {
        case INV_OP_SPLIT_STACK:
        {
            new defId = Storage_GetItemDefId(itemSlot);
            if (!Item_IsStackable(defId) || avail <= 1 || amount >= avail)
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Вкажіть кількість, меншу за поточний розмір стопки, щоб розділити.");
                Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                return 1;
            }
            new Float:dura = Storage_GetItemDurability(itemSlot);
            new meta1 = Storage_GetItemMetaInt1(itemSlot);
            new meta2 = Storage_GetItemMetaInt2(itemSlot);
            new metaStr[ITEM_META_STR_LEN];
            Storage_GetItemMetaStr(itemSlot, metaStr, sizeof(metaStr));

            if (Storage_RemoveItem(srcSlot, itemSlot, amount))
            {
                Storage_AddItem(srcSlot, defId, amount, 0, dura, meta1, meta2, metaStr);
                SendClientMessage(playerid, COLOR_SUCCESS, "[Інвентар]: Стопку успішно розділено на дві частини.");
            }
            Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
        }
        case INV_OP_MOVE_TO_OTHER_LAYER:
        {
            new layer1 = Character_GetLayer1Slot(playerid);
            new layer2 = Character_GetLayer2Slot(playerid);
            new dstSlot = (srcSlot == layer1) ? layer2 : layer1;

            new E_STORAGE_RESULT:res = Storage_TransferItem(playerid, srcSlot, itemSlot, dstSlot, amount, Character_GetId(playerid));
            if (res == STORAGE_RES_OK)
            {
                Character_SyncLayer1Weapons(playerid);
                Character_SyncInventorySkin(playerid);
                Survival_RecalculateEncumbrance(playerid);
                SendClientMessage(playerid, COLOR_SUCCESS, "[Інвентар]: Предмет успішно переміщено в інший шар інвентарю.");
            }
            else if (res == STORAGE_RES_LAYER2_FORBIDDEN)
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Цей предмет занадто великий для таємної кишені (Шар 2)!");
            }
            else if (res == STORAGE_RES_WEIGHT_EXCEEDED)
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Перевищено ліміт ваги цільового шару!");
            }
            else if (res == STORAGE_RES_VOLUME_EXCEEDED)
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Перевищено ліміт об'єму цільового шару!");
            }
            else
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Переміщення відхилено системою інвентарю.");
            }
            Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
        }
        case INV_OP_MOVE_TO_EXTERNAL:
        {
            new extSlot = sPlayerExternalStorageSlot[playerid];
            if (!Storage_IsValidSlot(extSlot))
            {
                extSlot = Storage_FindNearestWorldContainer(playerid, CONTEXT_INTERACT_RADIUS_M);
            }
            if (!Storage_IsValidSlot(extSlot))
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Поруч немає відкритого зовнішнього сховища (радіус 2.5 м).");
                Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                return 1;
            }

            new E_STORAGE_RESULT:res = Storage_TransferItem(playerid, srcSlot, itemSlot, extSlot, amount, Character_GetId(playerid));
            if (res == STORAGE_RES_OK)
            {
                Character_SyncLayer1Weapons(playerid);
                Character_SyncInventorySkin(playerid);
                Survival_RecalculateEncumbrance(playerid);
                SendClientMessage(playerid, COLOR_SUCCESS, "[Інвентар]: Предмет переміщено у зовнішнє сховище.");
            }
            else if (res == STORAGE_RES_NESTING_LIMIT)
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Заборонено класти сумку/контейнер всередину іншої сумки!");
            }
            else
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: У сховищі недостатньо місця за вагою або об'ємом.");
            }
            Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
        }
        case INV_OP_DROP_TO_GROUND:
        {
            new Float:x = 0.0, Float:y = 0.0, Float:z = 0.0;
            GetPlayerPos(playerid, x, y, z);
            new worldId = GetPlayerVirtualWorld(playerid);
            new interiorId = GetPlayerInterior(playerid);

            new dropSlot = Storage_FindNearestWorldContainer(playerid, 1.8);
            if (!Storage_IsValidSlot(dropSlot) || Storage_GetType(dropSlot) != STORAGE_WORLD_DROP)
            {
                dropSlot = Storage_CreateWorldDrop(x, y, z, worldId, interiorId);
            }

            if (!Storage_IsValidSlot(dropSlot))
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Досягнуто ліміту наземних контейнерів у світі.");
                Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                return 1;
            }

            new E_STORAGE_RESULT:res = Storage_TransferItem(playerid, srcSlot, itemSlot, dropSlot, amount, Character_GetId(playerid));
            if (res == STORAGE_RES_OK)
            {
                ApplyAnimation(playerid, "BOMBER", "BOM_Plant", 4.1, false, false, false, false, 0, SYNC_ALL);
                Character_SyncLayer1Weapons(playerid);
                Character_SyncInventorySkin(playerid);
                Survival_RecalculateEncumbrance(playerid);
                SendClientMessage(playerid, COLOR_INFO, "[Інвентар]: Ви поклали предмет на землю.");
            }
            else
            {
                Storage_DestroyExpiredOrEmpty(dropSlot);
                SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Не вдалося викинути предмет на землю.");
            }
            Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
        }
        default:
        {
        }
    }
    return 1;
}

hook OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    switch (dialogid)
    {
        case DIALOG_ACT_ROOT_CAT:
        {
            if (!response || listitem < 0 || listitem >= sPlayerActCatCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new const catId = sPlayerActCatMap[playerid][listitem];
            switch (catId)
            {
                case 1, 2, 3, 4: Internal_OpenActCategorySubmenu(playerid, catId);
                case 5: Dialogs_OpenActContextMenu(playerid);
                case 6: pc_cmd_inv(playerid, sDialogEmptyCmdParams);
                case 7:
                {
                    if (Admin_HasPermission(playerid, ADMIN_PERM_PANEL_ACCESS) || Admin_IsRoot(playerid))
                    {
                        pc_cmd_apanel(playerid, sDialogEmptyCmdParams);
                    }
                    else
                    {
                        SendClientMessage(playerid, COLOR_ERROR, "[Адмін]: Недостатньо прав для відкриття адмін-панелі.");
                    }
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_INV_CONTEXT_MENU_Y:
        {
            if (!response) return Y_HOOKS_BREAK_RETURN_1;
            if (listitem < 0 || listitem >= sPlayerActRowCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (Survival_IsCuffed(playerid))
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Взаємодія]: Ваші руки в кайданках!");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const E_ACT_ENTRY_TYPE:entryType = sPlayerActTypeMap[playerid][listitem];
            new const targetVal = sPlayerActTargetMap[playerid][listitem];

            switch (entryType)
            {
                case ACT_ENTRY_PLAYER:
                {
                    Internal_ShowActPlayerCard(playerid, targetVal);
                }
                case ACT_ENTRY_VEH_ENGINE:      pc_cmd_vengine(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_VEH_LOCK:        pc_cmd_vlock(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_VEH_TRUNK:       pc_cmd_trunk(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_VEH_GLOVEBOX:    pc_cmd_glovebox(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_VEH_REFUEL:      pc_cmd_refuel(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_VEH_REPAIR:      pc_cmd_repair(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_VEH_LOCKPICK:    pc_cmd_lockpick(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_VEH_BREAKWINDOW: pc_cmd_breakwindow(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_VEH_HOTWIRE:     pc_cmd_hotwire(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_VEH_CHOP:        pc_cmd_chop(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_VEH_PARK:        pc_cmd_vpark(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_VEH_UNPARK:      pc_cmd_vunpark(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_VEH_BUY:         pc_cmd_vbuy(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_WORLD_CONTAINER:
                {
                    new const nearSlot = Storage_FindNearestWorldContainer(playerid, CONTEXT_INTERACT_RADIUS_M);
                    if (Storage_IsValidSlot(nearSlot))
                    {
                        Dialogs_OpenExternalContainer(playerid, nearSlot);
                    }
                    else
                    {
                        SendClientMessage(playerid, COLOR_WARNING, "[Взаємодія]: Контейнер поруч більше недоступний.");
                    }
                }
                case ACT_ENTRY_PROPERTY_MENU:     pc_cmd_property(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_PROPERTY_LOCK:     pc_cmd_plock(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_PROPERTY_PAYBILLS: pc_cmd_payutils(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_PROPERTY_LOCKPICK: pc_cmd_lockpick(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_PROPERTY_KICKDOOR: pc_cmd_kickdoor(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_ENT_MINE:          pc_cmd_mine(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_ENT_WORKTOOL:      pc_cmd_worktool(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_ENT_DELIVER:       pc_cmd_deliver(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_ENT_CRAFT:         pc_cmd_craft(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_ENT_BIZ:           pc_cmd_enterprise(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_ENT_EDITBIZ:       pc_cmd_editbiz(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_ENT_RAIDBIZ:       pc_cmd_raidbiz(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_SELF_ANIM_SIT:     ApplyAnimation(playerid, "BEACH", "ParkSit_M_loop", 4.0, true, false, false, false, 0);
                case ACT_ENTRY_SELF_ANIM_SLEEP:   ApplyAnimation(playerid, "CRACK", "crckidle2", 4.0, true, false, false, false, 0);
                case ACT_ENTRY_SELF_ANIM_HANDSUP: SetPlayerSpecialAction(playerid, SPECIAL_ACTION_HANDSUP);
                case ACT_ENTRY_SELF_ANIM_CLEAR:
                {
                    ClearAnimations(playerid);
                    SetPlayerSpecialAction(playerid, SPECIAL_ACTION_NONE);
                }
                case ACT_ENTRY_SELF_STATUS:       pc_cmd_mm(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_SELF_DOCS:
                {
                    new selfIdStr[12];
                    format(selfIdStr, sizeof(selfIdStr), "%d", playerid);
                    pc_cmd_showpass(playerid, selfIdStr);
                }
                case ACT_ENTRY_VEH_LIGHTS:
                {
                    new const vid = GetPlayerVehicleID(playerid);
                    if (vid != 0)
                    {
                        new eng, lgt, alm, drs, bnt, bot, obj;
                        GetVehicleParamsEx(vid, eng, lgt, alm, drs, bnt, bot, obj);
                        SetVehicleParamsEx(vid, eng, (lgt == 1) ? 0 : 1, alm, drs, bnt, bot, obj);
                        SendClientMessage(playerid, COLOR_INFO, (lgt == 1) ? ("[Транспорт]: Фари вимкнено.") : ("[Транспорт]: Фари увімкнено."));
                    }
                    else
                    {
                        SendClientMessage(playerid, COLOR_ERROR, "[Транспорт]: Сядьте в авто, щоб керувати фарами.");
                    }
                }
                case ACT_ENTRY_VEH_HOOD:
                {
                    new const vid = GetPlayerVehicleID(playerid);
                    if (vid != 0)
                    {
                        new eng, lgt, alm, drs, bnt, bot, obj;
                        GetVehicleParamsEx(vid, eng, lgt, alm, drs, bnt, bot, obj);
                        SetVehicleParamsEx(vid, eng, lgt, alm, drs, (bnt == 1) ? 0 : 1, bot, obj);
                        SendClientMessage(playerid, COLOR_INFO, (bnt == 1) ? ("[Транспорт]: Капот закрито.") : ("[Транспорт]: Капот відкрито."));
                    }
                    else
                    {
                        SendClientMessage(playerid, COLOR_ERROR, "[Транспорт]: Сядьте в авто, щоб відкрити капот.");
                    }
                }
                case ACT_ENTRY_WEAP_SYNC:
                {
                    Character_SyncLayer1Weapons(playerid);
                    SendClientMessage(playerid, COLOR_SUCCESS, "[Зброя]: Зброю в руках синхронізовано з інвентарем.");
                }
                case ACT_ENTRY_WEAP_CLEARJAM:     pc_cmd_clearjam(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_WEAP_SCOPE:        pc_cmd_scope(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_WEAP_UNLOAD:       pc_cmd_unload(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_WEAP_COMBINE:      pc_cmd_combine(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_WEAP_PLANT:        pc_cmd_plant(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_WEAP_DETONATE:     pc_cmd_detonate(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_PROP_GARAGE_ENTER: pc_cmd_garage(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_PROP_GARAGE_EDIT:  pc_cmd_editgarage(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_PROP_GARAGE_PLACE:
                {
                    new propId = Properties_GetInsideDbId(playerid);
                    if (propId <= 0)
                    {
                        Properties_GetNearestProperty(playerid, 6.0, propId);
                    }
                    if (propId > 0)
                    {
                        Properties_StartGaragePlacement(playerid, propId);
                    }
                    else
                    {
                        SendClientMessage(playerid, COLOR_ERROR, "[Гараж]: Підійдіть до вашої нерухомості або увійдіть у неї, щоб вибрати точку гаража.");
                    }
                }
                case ACT_ENTRY_ADMIN_PANEL:       pc_cmd_apanel(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_ENT_MARKET:        pc_cmd_market(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_PORT_MENU:         pc_cmd_port(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_CONTRACTS:         pc_cmd_contracts(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_BANK_MENU:         pc_cmd_bank(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_LAUNDER_MENU:      pc_cmd_launder(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_ORG_VAULT:         pc_cmd_orgvault(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_VAULT_BREACH:      pc_cmd_vaultbreak(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_ORG_ARMORY:        pc_cmd_armory(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_FORENSICS:         pc_cmd_evidence(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_SELF_INV:          pc_cmd_inv(playerid, sDialogEmptyCmdParams);
                case ACT_ENTRY_SELF_MM:           pc_cmd_mm(playerid, sDialogEmptyCmdParams);
                default: {}
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ACT_PLAYER_CARD:
        {
            if (!response)
            {
                Dialogs_OpenActMenu(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sPlayerActPlayerOpCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const targetid = sPlayerActSelectedPlayer[playerid];
            if (targetid == INVALID_PLAYER_ID || !IsPlayerConnected(targetid) || !Character_IsLoaded(targetid))
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Взаємодія]: Цільовий гравець відключився від сервера.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (Utils_GetDistanceBetweenPlayers(playerid, targetid) > CONTEXT_INTERACT_RADIUS_M + 0.5)
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Взаємодія]: Цільовий гравець занадто далеко (максимум 3.0 м).");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new argBuf[16];
            format(argBuf, sizeof(argBuf), "%d", targetid);

            switch (sPlayerActPlayerOpMap[playerid][listitem])
            {
                case ACT_PL_GIVE_ITEM:
                {
                    Dialogs_OpenInventory(playerid, INV_VIEW_LAYER_1);
                    SendClientMessage(playerid, COLOR_INFO, "[Підказка]: Натисніть на будь-який предмет в інвентарі та оберіть '7. Передати гравцю поруч'.");
                }
                case ACT_PL_PAY_CASH:
                {
                    new targetName[MAX_PLAYER_NAME + 1], prompt[256];
                    Character_GetRpName(targetid, targetName, sizeof(targetName));
                    format(prompt, sizeof(prompt),
                        "Введіть суму готівки (USD), яку бажаєте передати %s [ID %d]:\n(Ваша поточна готівка: $%d)",
                        targetName, targetid, Character_GetPhysicalCashUsd(playerid));
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_ACT_PAY_INPUT,
                        DIALOG_STYLE_INPUT,
                        "Передати готівку (/pay)",
                        prompt,
                        "Передати",
                        "Назад"
                    );
                }
                case ACT_PL_SHOW_PASS:  pc_cmd_showpass(playerid, argBuf);
                case ACT_PL_SHOW_LIC:   pc_cmd_showlic(playerid, argBuf);
                case ACT_PL_TRIAGE:     pc_cmd_triage(playerid, argBuf);
                case ACT_PL_TREAT:      pc_cmd_treat(playerid, argBuf);
                case ACT_PL_FRISK:      pc_cmd_frisk(playerid, argBuf);
                case ACT_PL_SEARCH:     pc_cmd_search(playerid, argBuf);
                case ACT_PL_PICKPOCKET: pc_cmd_pickpocket(playerid, argBuf);
                case ACT_PL_CUFF:       pc_cmd_cuff(playerid, argBuf);
                case ACT_PL_UNCUFF:     pc_cmd_uncuff(playerid, argBuf);
                case ACT_PL_ARREST:     pc_cmd_arrest(playerid, argBuf);
                default: {}
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_ACT_PAY_INPUT:
        {
            new const targetid = sPlayerActSelectedPlayer[playerid];
            if (!response)
            {
                if (targetid != INVALID_PLAYER_ID && IsPlayerConnected(targetid) && Character_IsLoaded(targetid))
                {
                    Internal_ShowActPlayerCard(playerid, targetid);
                }
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new const amount = strval(inputtext);
            if (amount <= 0)
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Готівка]: Введіть додатну суму в USD.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new payParams[32];
            format(payParams, sizeof(payParams), "%d %d", targetid, amount);
            pc_cmd_pay(playerid, payParams);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_INV_MAIN_LIST:
        {
            if (!response)
            {
                if (Storage_IsValidSlot(sPlayerNestedBagSlot[playerid]))
                {
                    Storage_CloseForPlayer(playerid, sPlayerNestedBagSlot[playerid]);
                    sPlayerNestedBagSlot[playerid] = INVALID_STORAGE_SLOT;
                }
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (listitem < 0 || listitem >= sPlayerDialogRowCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new mappedCode = sPlayerDialogRowMap[playerid][listitem];
            if (mappedCode == INV_ROW_SWITCH_LAYER_2)
            {
                Dialogs_OpenInventory(playerid, INV_VIEW_LAYER_2);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (mappedCode == INV_ROW_SWITCH_LAYER_1)
            {
                Dialogs_OpenInventory(playerid, INV_VIEW_LAYER_1);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (mappedCode == INV_ROW_OPEN_EXTERNAL)
            {
                new nearSlot = Storage_FindNearestWorldContainer(playerid, CONTEXT_INTERACT_RADIUS_M);
                if (Storage_IsValidSlot(nearSlot))
                {
                    Dialogs_OpenExternalContainer(playerid, nearSlot);
                }
                else
                {
                    SendClientMessage(playerid, COLOR_WARNING, "[Інвентар]: Контейнер поруч більше недоступний.");
                    Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                }
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (Storage_IsValidItemSlot(mappedCode))
            {
                Internal_ShowItemActionMenu(playerid, mappedCode);
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_INV_ITEM_ACTIONS:
        {
            if (!response)
            {
                Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new itemSlot = sPlayerSelectedItemSlot[playerid];
            new srcSlot = sPlayerActiveStorageSlot[playerid];
            if (!Storage_IsValidSlot(srcSlot) || !Storage_IsValidItemSlot(itemSlot))
            {
                Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new defId = Storage_GetItemDefId(itemSlot);
            new amount = Storage_GetItemAmount(itemSlot);

            switch (listitem)
            {
                case 0: // 1. Использовать / Экипировать (или Оружейное подменю для FIREARM)
                {
                    if (Item_GetCategory(defId) == ITEM_CAT_FIREARM)
                    {
                        Internal_ShowFirearmSubMenu(playerid, itemSlot);
                    }
                    else
                    {
                        Survival_UseInventoryItem(playerid, srcSlot, itemSlot);
                        Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                    }
                }
                case 1: // 2. Открыть (для вложенного рюкзака / сумки)
                {
                    if (!Item_IsContainer(defId))
                    {
                        SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Цей предмет не є сумкою, рюкзаком або контейнером.");
                        Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    new nestedSlot = Storage_GetItemNestedSlot(itemSlot);
                    if (!Storage_IsValidSlot(nestedSlot))
                    {
                        SendClientMessage(playerid, COLOR_WARNING, "[Інвентар]: Внутрішній простір цієї сумки порожній або ще не ініціалізований.");
                        Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    sPlayerNestedBagSlot[playerid] = nestedSlot;
                    Storage_OpenForPlayer(playerid, nestedSlot);
                    Dialogs_OpenInventory(playerid, INV_VIEW_NESTED_BAG);
                }
                case 2: // 3. Разделить / Объединить пачку
                {
                    if (!Item_IsStackable(defId))
                    {
                        SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Цей предмет не можна складати в стопки.");
                        Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    new merged = Internal_MergeSimilarStacks(srcSlot, itemSlot);
                    if (merged > 0)
                    {
                        SendClientMessage(playerid, COLOR_SUCCESS, "[Інвентар]: Однакові стопки предметів об'єднано.");
                        Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    if (amount <= 1)
                    {
                        SendClientMessage(playerid, COLOR_GRAY, "[Інвентар]: У стопці лише 1 шт., розділення неможливе.");
                        Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    sPlayerPendingOp[playerid] = INV_OP_SPLIT_STACK;
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_INV_INPUT_AMOUNT,
                        DIALOG_STYLE_INPUT,
                        "Розділення стопки предметів",
                        "Введіть кількість одиниць для відокремлення в нову стопку:",
                        "Розділити",
                        "Скасувати"
                    );
                }
                case 3: // 4. Переложить в другой слой (Слой 1 <-> Слой 2)
                {
                    if (amount > 1)
                    {
                        sPlayerPendingOp[playerid] = INV_OP_MOVE_TO_OTHER_LAYER;
                        ShowPlayerDialog(
                            playerid,
                            DIALOG_INV_INPUT_AMOUNT,
                            DIALOG_STYLE_INPUT,
                            "Переміщення між шарами інвентарю",
                            "Введіть кількість одиниць для переміщення в інший шар:",
                            "Перекласти",
                            "Скасувати"
                        );
                    }
                    else
                    {
                        sPlayerPendingOp[playerid] = INV_OP_MOVE_TO_OTHER_LAYER;
                        Internal_ExecutePendingItemOp(playerid, 1);
                    }
                }
                case 4: // 5. Переложить во внешнее хранилище
                {
                    if (amount > 1)
                    {
                        sPlayerPendingOp[playerid] = INV_OP_MOVE_TO_EXTERNAL;
                        ShowPlayerDialog(
                            playerid,
                            DIALOG_INV_INPUT_AMOUNT,
                            DIALOG_STYLE_INPUT,
                            "Переміщення у зовнішнє сховище",
                            "Введіть кількість одиниць для переміщення у контейнер поруч:",
                            "Перекласти",
                            "Скасувати"
                        );
                    }
                    else
                    {
                        sPlayerPendingOp[playerid] = INV_OP_MOVE_TO_EXTERNAL;
                        Internal_ExecutePendingItemOp(playerid, 1);
                    }
                }
                case 5: // 6. Выбросить на землю
                {
                    if (amount > 1)
                    {
                        sPlayerPendingOp[playerid] = INV_OP_DROP_TO_GROUND;
                        ShowPlayerDialog(
                            playerid,
                            DIALOG_INV_INPUT_AMOUNT,
                            DIALOG_STYLE_INPUT,
                            "Викинути предмет на землю",
                            "Введіть кількість одиниць, яку бажаєте викинути на землю:",
                            "Викинути",
                            "Скасувати"
                        );
                    }
                    else
                    {
                        sPlayerPendingOp[playerid] = INV_OP_DROP_TO_GROUND;
                        Internal_ExecutePendingItemOp(playerid, 1);
                    }
                }
                case 6: // 7. Передать человеку рядом
                {
                    new nearestId = INVALID_PLAYER_ID;
                    new Float:minDist = 999.0;
                    foreach (new targetid : Player)
                    {
                        if (targetid == playerid || !Character_IsLoaded(targetid)) continue;
                        new Float:dist = Utils_GetDistanceBetweenPlayers(playerid, targetid);
                        if (dist <= 3.0 && dist < minDist)
                        {
                            minDist = dist;
                            nearestId = targetid;
                        }
                    }

                    if (nearestId == INVALID_PLAYER_ID)
                    {
                        SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Поруч немає гравців для передачі предмета (до 3.0 м).");
                        Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }

                    new targetLayer1 = Character_GetLayer1Slot(nearestId);
                    if (!Storage_IsValidSlot(targetLayer1))
                    {
                        SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Помилка доступу до інвентарю отримувача.");
                        Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                        return Y_HOOKS_BREAK_RETURN_1;
                    }

                    new E_STORAGE_RESULT:res = Storage_TransferItem(playerid, srcSlot, itemSlot, targetLayer1, 1, Character_GetId(playerid));
                    if (res == STORAGE_RES_OK)
                    {
                        Character_SyncLayer1Weapons(playerid);
                        Character_SyncLayer1Weapons(nearestId);
                        Character_SyncInventorySkin(playerid);
                        Character_SyncInventorySkin(nearestId);
                        Survival_RecalculateEncumbrance(playerid);
                        Survival_RecalculateEncumbrance(nearestId);

                        new actorName[MAX_PLAYER_NAME + 8];
                        new targetName[MAX_PLAYER_NAME + 8];
                        new itemNameBuf[ITEM_DISPLAY_NAME_LEN];
                        Item_GetName(defId, itemNameBuf, sizeof(itemNameBuf));
                        GetPlayerName(playerid, actorName, sizeof(actorName));
                        GetPlayerName(nearestId, targetName, sizeof(targetName));

                        new alertMsg[128];
                        format(alertMsg, sizeof(alertMsg), "[Передача]: Ви передали \"%s\" гравцю %s.", itemNameBuf, targetName);
                        SendClientMessage(playerid, COLOR_SUCCESS, alertMsg);

                        format(alertMsg, sizeof(alertMsg), "[Передача]: Ви отримали \"%s\" від %s.", itemNameBuf, actorName);
                        SendClientMessage(nearestId, COLOR_SUCCESS, alertMsg);
                    }
                    else if (res == STORAGE_RES_WEIGHT_EXCEEDED)
                    {
                        SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Інвентар отримувача переповнений за вагою.");
                    }
                    else if (res == STORAGE_RES_VOLUME_EXCEEDED)
                    {
                        SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: В отримувача недостатньо місця за об'ємом (літри).");
                    }
                    else
                    {
                        SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Не вдалося передати предмет.");
                    }
                    Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_INV_FIREARM_SUBMENU:
        {
            new const itemSlot = sPlayerSelectedItemSlot[playerid];
            if (!response)
            {
                if (Storage_IsValidItemSlot(itemSlot))
                {
                    Internal_ShowItemActionMenu(playerid, itemSlot);
                }
                else
                {
                    Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                }
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (!Storage_IsValidItemSlot(itemSlot))
            {
                Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            switch (listitem)
            {
                case 0: // 1. Equip / Holster
                {
                    Weapons_ToggleEquipFirearm(playerid, itemSlot);
                    Internal_ShowFirearmSubMenu(playerid, itemSlot);
                }
                case 1: // 2. Attach Modification
                {
                    Internal_ShowFirearmAttachList(playerid, itemSlot);
                }
                case 2: // 3. Detach Modification
                {
                    Internal_ShowFirearmDetachList(playerid, itemSlot);
                }
                case 3: // 4. Clean & Oil Weapon
                {
                    Weapons_CleanAndOilFirearm(playerid, itemSlot);
                    Internal_ShowFirearmSubMenu(playerid, itemSlot);
                }
                case 4: // 5. Clear Jam
                {
                    Weapons_ClearFirearmJam(playerid, itemSlot);
                    Internal_ShowFirearmSubMenu(playerid, itemSlot);
                }
                case 5: // 6. File Off Serial Number
                {
                    Weapons_FileOffSerialNumber(playerid, itemSlot);
                    Internal_ShowFirearmSubMenu(playerid, itemSlot);
                }
                case 6: // 7. Disassemble for Parts
                {
                    if (Weapons_DisassembleFirearm(playerid, itemSlot))
                    {
                        Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                    }
                    else
                    {
                        Internal_ShowFirearmSubMenu(playerid, itemSlot);
                    }
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_INV_FIREARM_ATTACH_LIST:
        {
            new const weaponSlot = sPlayerSelectedItemSlot[playerid];
            if (!response)
            {
                if (Storage_IsValidItemSlot(weaponSlot))
                {
                    Internal_ShowFirearmSubMenu(playerid, weaponSlot);
                }
                else
                {
                    Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                }
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (listitem < 0 || listitem >= sPlayerFirearmModRowCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const modSlot = sPlayerFirearmModSlotMap[playerid][listitem];
            Weapons_AttachModification(playerid, weaponSlot, modSlot);
            Internal_ShowFirearmSubMenu(playerid, weaponSlot);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_INV_FIREARM_DETACH_LIST:
        {
            new const weaponSlot = sPlayerSelectedItemSlot[playerid];
            if (!response)
            {
                if (Storage_IsValidItemSlot(weaponSlot))
                {
                    Internal_ShowFirearmSubMenu(playerid, weaponSlot);
                }
                else
                {
                    Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                }
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (listitem < 0 || listitem >= sPlayerFirearmModRowCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const E_WEAPON_MOD_FLAGS:flag = sPlayerFirearmDetachFlagMap[playerid][listitem];
            Weapons_DetachModification(playerid, weaponSlot, flag);
            Internal_ShowFirearmSubMenu(playerid, weaponSlot);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_INV_INPUT_AMOUNT:
        {
            if (!response)
            {
                sPlayerPendingOp[playerid] = INV_OP_NONE;
                Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new qty = strval(inputtext);
            if (qty <= 0)
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Інвентар]: Введіть коректне додатне число.");
                Dialogs_OpenInventory(playerid, sPlayerInvViewMode[playerid]);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            Internal_ExecutePendingItemOp(playerid, qty);
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_INV_EXTERNAL_CONTAINER:
        {
            new extSlot = sPlayerExternalStorageSlot[playerid];
            if (!response)
            {
                if (Storage_IsValidSlot(extSlot))
                {
                    Storage_CloseForPlayer(playerid, extSlot);
                }
                sPlayerExternalStorageSlot[playerid] = INVALID_STORAGE_SLOT;
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (listitem < 0 || listitem >= sPlayerDialogRowCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new mapped = sPlayerDialogRowMap[playerid][listitem];
            if (mapped == INV_ROW_SWITCH_LAYER_1)
            {
                Dialogs_OpenInventory(playerid, INV_VIEW_LAYER_1);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (Storage_IsValidSlot(extSlot) && Storage_IsValidItemSlot(mapped))
            {
                sPlayerSelectedItemSlot[playerid] = mapped;
                new avail = Storage_GetItemAmount(mapped);
                if (avail > 1)
                {
                    sPlayerPendingOp[playerid] = INV_OP_TAKE_FROM_EXTERNAL;
                    ShowPlayerDialog(
                        playerid,
                        DIALOG_INV_INPUT_AMOUNT,
                        DIALOG_STYLE_INPUT,
                        "Забрати предмет зі сховища",
                        "Введіть кількість одиниць, яку бажаєте взяти у Шар 1:",
                        "Забрати",
                        "Скасувати"
                    );
                }
                else
                {
                    sPlayerPendingOp[playerid] = INV_OP_TAKE_FROM_EXTERNAL;
                    Internal_ExecutePendingItemOp(playerid, 1);
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
        case DIALOG_INV_SEARCH_INSPECT:
        {
            if (!response || !sPlayerSearchAllowConfiscate[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new targetid = sPlayerSearchTarget[playerid];
            if (targetid == INVALID_PLAYER_ID || !Character_IsLoaded(targetid))
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Обшук]: Гравець, якого обшукували, покинув сервер.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (Utils_GetDistanceBetweenPlayers(playerid, targetid) > 3.5)
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Обшук]: Гравець занадто далеко від вас.");
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (listitem < 0 || listitem >= sPlayerDialogRowCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new itemSlot = sPlayerDialogRowMap[playerid][listitem];
            new srcStorage = sPlayerSearchStorageMap[playerid][listitem];
            new actorLayer1 = Character_GetLayer1Slot(playerid);

            if (!Storage_IsValidSlot(srcStorage) || !Storage_IsValidItemSlot(itemSlot) || !Storage_IsValidSlot(actorLayer1))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new defId = Storage_GetItemDefId(itemSlot);
            new amount = Storage_GetItemAmount(itemSlot);
            new itemName[ITEM_DISPLAY_NAME_LEN];
            Item_GetName(defId, itemName, sizeof(itemName));

            new E_STORAGE_RESULT:res = Storage_TransferItem(playerid, srcStorage, itemSlot, actorLayer1, amount, Character_GetId(playerid));
            if (res == STORAGE_RES_OK)
            {
                Character_SyncLayer1Weapons(targetid);
                Character_SyncLayer1Weapons(playerid);
                Character_SyncInventorySkin(targetid);
                Character_SyncInventorySkin(playerid);
                Survival_RecalculateEncumbrance(targetid);
                Survival_RecalculateEncumbrance(playerid);

                new msg[160];
                format(msg, sizeof(msg), "[Обшук]: Ви вилучили \"%s\" (%d шт.) у затриманого.", itemName, amount);
                SendClientMessage(playerid, COLOR_SUCCESS, msg);

                format(msg, sizeof(msg), "[Обшук]: Під час обшуку у вас вилучено \"%s\" (%d шт.).", itemName, amount);
                SendClientMessage(targetid, COLOR_WARNING, msg);

                Dialogs_OpenSearchTarget(playerid, targetid, sPlayerSearchIncludeLayer2[playerid], true);
            }
            else
            {
                SendClientMessage(playerid, COLOR_ERROR, "[Обшук]: У вашому інвентарі (Шар 1) недостатньо місця для вилучення предмета.");
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }
    }
    return Y_HOOKS_CONTINUE_RETURN_0;
}
