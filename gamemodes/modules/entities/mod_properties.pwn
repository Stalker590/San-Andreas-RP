/*
 * =============================================================================
 *  SAN ANDREAS RP - Universal Real Estate, Green/Blue Pickups & Constructor
 *  File:      gamemodes/modules/entities/mod_properties.pwn
 *  Items:     ROADMAP [8.3]  - Real Estate, Locks, Utilities & Garages
 *             ROADMAP [13.2] - Universal Property System, Green Pickups & Presets
 *             ROADMAP [13.3] - In-Game Admin Property Constructor (/createprop, /editprop, /delprop)
 *  Encoding:  Windows-1251 (CP1251) without BOM
 * =============================================================================
 */

#if defined _mod_properties_included
    #endinput
#endif
#define _mod_properties_included

#include <YSI_Coding\y_hooks>

// =============================================================================
//  1. CONSTANTS, DIALOGS, TYPES, PICKUPS & UTILITY TARIFFS
// =============================================================================

#define DIALOG_PROPERTY_MAIN                    (1800)
#define DIALOG_PROPERTY_CONFIRM                 (1801)
#define DIALOG_PROPERTY_INFO                    (1802)

#define DIALOG_PROP_CREATE_MAIN                 (1803)
#define DIALOG_PROP_CREATE_NAME                 (1804)
#define DIALOG_PROP_CREATE_TYPE                 (1805)
#define DIALOG_PROP_CREATE_OWNERSHIP            (1806)
#define DIALOG_PROP_CREATE_OWNER_ID             (1807)
#define DIALOG_PROP_CREATE_PRESET               (1808)
#define DIALOG_PROP_CREATE_PRICE                (1809)
#define DIALOG_PROP_CREATE_STORAGE              (1810)
#define DIALOG_PROP_CREATE_LOCK                 (1811)
#define DIALOG_PROP_CREATE_GARAGE               (1812)
#define DIALOG_PROP_EDIT_MAIN                   (1813)
#define DIALOG_PROP_DELETE_CONFIRM              (1814)

#define PROPERTY_TYPE_NAME_LEN                  (48)
#define PROPERTY_ADDRESS_LEN                    (64)
#define PROPERTY_MAX_MENU_ACTIONS               (12)
#define PROPERTY_COMMAND_COOLDOWN_MS            (500)
#define PROPERTY_INTERACT_RADIUS                (4.0)
#define PROPERTY_GARAGE_RADIUS                  (12.0)
#define PROPERTY_LABEL_DRAW_DISTANCE            (18.0)
#define PROPERTY_LABEL_STREAM_DISTANCE          (80.0)

#define PROPERTY_PICKUP_FOR_SALE                (1273)
#define PROPERTY_PICKUP_OWNED                   (1272)

#define PROPERTY_BILLING_INTERVAL_SECONDS       (3600)
#define PROPERTY_UTILITY_DISCONNECT_LIMIT_USD   (500)
#define PROPERTY_UTILITY_CONFISCATE_LIMIT_USD   (5000)
#define PROPERTY_RENT_FRACTION_HOURS            (24)

#define PROPERTY_STORAGE_TRAILER_WEIGHT_G       (30000)
#define PROPERTY_STORAGE_TRAILER_VOLUME_ML      (40000)
#define PROPERTY_STORAGE_APARTMENT_WEIGHT_G     (60000)
#define PROPERTY_STORAGE_APARTMENT_VOLUME_ML    (90000)
#define PROPERTY_STORAGE_HOUSE_WEIGHT_G         (180000)
#define PROPERTY_STORAGE_HOUSE_VOLUME_ML        (260000)
#define PROPERTY_STORAGE_MANSION_WEIGHT_G       (500000)
#define PROPERTY_STORAGE_MANSION_VOLUME_ML      (800000)
#define PROPERTY_STORAGE_COMMERCIAL_WEIGHT_G    (120000)
#define PROPERTY_STORAGE_COMMERCIAL_VOLUME_ML   (220000)
#define PROPERTY_STORAGE_WAREHOUSE_WEIGHT_G     (5000000)
#define PROPERTY_STORAGE_WAREHOUSE_VOLUME_ML    (10000000)
#define PROPERTY_STORAGE_GARAGE_WEIGHT_G        (120000)
#define PROPERTY_STORAGE_GARAGE_VOLUME_ML       (220000)
#define PROPERTY_STORAGE_ORG_HQ_WEIGHT_G        (1000000)
#define PROPERTY_STORAGE_ORG_HQ_VOLUME_ML       (2000000)

#define PROPERTY_INTERIOR_ID                    (2)
#define PROPERTY_INTERIOR_X                     (225.75)
#define PROPERTY_INTERIOR_Y                     (1022.50)
#define PROPERTY_INTERIOR_Z                     (1084.00)
#define PROPERTY_VIRTUAL_WORLD_BASE             (10000)
#define PROPERTY_PREVIEW_VW_BASE                (19000)

#define MAX_INTERIOR_PRESETS                    (22)

#define ROLE_ID_EX_SWAT                         (24)
#define PROPERTY_MAX_LIST_ROWS                  (32)
#define PROPERTY_KEY_COPY_COST_USD              (150)

// Cross-module contracts with modules compiled after entities/mod_properties.pwn
forward bool:Banking_DebitAccount(playerid, amount, const reason[]);
forward bool:Banking_CreditAccount(playerid, amount, const reason[]);
forward Banking_GetBalance(playerid);
forward Dialogs_OpenExternalContainer(playerid, ext_storage_slot);
forward Forensics_CreateLockpickScratch(suspect_char_id, Float:x, Float:y, Float:z, interior, virtual_world);
forward bool:Admin_CheckPropCreatePerm(playerid, const action[]);
forward bool:Admin_CheckPropEditPerm(playerid, const action[]);
forward Admin_AuditPropertyAction(playerid, prop_db_id, const action[], amount, const details[]);
forward bool:Organizations_IsValidId(org_db_id);
forward Organizations_CopyName(org_db_id, output[], len);
forward bool:Organizations_CanUseOrgProperty(playerid, org_db_id);

// =============================================================================
//  2. ENUMERATIONS, INTERIOR PRESET CATALOG & STATIC POOLS (static stock)
// =============================================================================

enum E_PROPERTY_TYPE
{
    PROPERTY_TYPE_NONE = 0,
    PROPERTY_TYPE_TRAILER,
    PROPERTY_TYPE_APARTMENT,
    PROPERTY_TYPE_HOUSE,
    PROPERTY_TYPE_MANSION,
    PROPERTY_TYPE_COMMERCIAL,
    PROPERTY_TYPE_WAREHOUSE,
    PROPERTY_TYPE_GARAGE,
    PROPERTY_TYPE_ORG_HQ
};

enum E_PROPERTY_OWNERSHIP
{
    PROPERTY_OWN_STATE_FOR_SALE = 0,
    PROPERTY_OWN_STATE_FOR_RENT,
    PROPERTY_OWN_PRIVATE,
    PROPERTY_OWN_ORG_OWNED
};

enum E_PROPERTY_MENU_ACTION
{
    PROPERTY_MENU_NONE = 0,
    PROPERTY_MENU_INFO,
    PROPERTY_MENU_ENTER,
    PROPERTY_MENU_EXIT,
    PROPERTY_MENU_BUY,
    PROPERTY_MENU_RENT,
    PROPERTY_MENU_STORAGE,
    PROPERTY_MENU_PAY_UTILS,
    PROPERTY_MENU_LOCK,
    PROPERTY_MENU_GARAGE
};

enum E_PROPERTY_CONFIRM_ACTION
{
    PROPERTY_CONFIRM_NONE = 0,
    PROPERTY_CONFIRM_BUY,
    PROPERTY_CONFIRM_RENT
};

enum E_INTERIOR_PRESET
{
    E_IP_ID,
    E_IP_NAME[48],
    E_PROPERTY_TYPE:E_IP_REC_TYPE,
    E_IP_INTERIOR_ID,
    Float:E_IP_INT_X,
    Float:E_IP_INT_Y,
    Float:E_IP_INT_Z
};

enum E_PROPERTY_DATA
{
    bool:E_PROP_VALID,
    E_PROP_DB_ID,
    E_PROP_NAME[PROPERTY_ADDRESS_LEN],
    E_PROPERTY_TYPE:E_PROP_TYPE,
    E_PROPERTY_OWNERSHIP:E_PROP_OWNERSHIP,
    E_PROP_OWNER_CHAR_ID,
    E_PROP_OWNER_ORG_ID,
    E_PROP_PRICE_USD,
    E_PROP_RENT_PER_DAY_USD,
    E_PROP_UTILITY_DEBT_USD,
    bool:E_PROP_UTILITIES_ACTIVE,
    E_PROP_LOCK_LEVEL,
    bool:E_PROP_IS_LOCKED,
    E_PROP_STORAGE_DB_ID,
    E_PROP_STORAGE_SLOT,
    E_PROP_GARAGE_CAPACITY,
    Float:E_PROP_EXT_X,
    Float:E_PROP_EXT_Y,
    Float:E_PROP_EXT_Z,
    Float:E_PROP_EXT_A,
    Float:E_PROP_INT_X,
    Float:E_PROP_INT_Y,
    Float:E_PROP_INT_Z,
    E_PROP_INTERIOR_ID,
    E_PROP_VIRTUAL_WORLD,
    E_PROP_PRESET_ID,
    Float:E_PROP_GARAGE_X,
    Float:E_PROP_GARAGE_Y,
    Float:E_PROP_GARAGE_Z,
    Float:E_PROP_GARAGE_A,
    STREAMER_TAG_3D_TEXT_LABEL:E_PROP_LABEL,
    STREAMER_TAG_PICKUP:E_PROP_PICKUP,
    bool:E_PROP_IS_RENTED
};

enum E_PROP_BUILDER_STATE
{
    bool:E_PB_ACTIVE,
    bool:E_PB_EDIT_MODE,
    E_PB_EDIT_DB_ID,
    E_PB_NAME[PROPERTY_ADDRESS_LEN],
    E_PROPERTY_TYPE:E_PB_TYPE,
    E_PROPERTY_OWNERSHIP:E_PB_OWNERSHIP,
    E_PB_OWNER_CHAR_ID,
    E_PB_OWNER_ORG_ID,
    E_PB_PRESET_ID,
    E_PB_PRICE_USD,
    E_PB_RENT_USD,
    E_PB_WEIGHT_G,
    E_PB_VOLUME_ML,
    E_PB_LOCK_LEVEL,
    E_PB_GARAGE_CAP,
    Float:E_PB_EXT_X,
    Float:E_PB_EXT_Y,
    Float:E_PB_EXT_Z,
    Float:E_PB_EXT_A,
    Float:E_PB_GARAGE_X,
    Float:E_PB_GARAGE_Y,
    Float:E_PB_GARAGE_Z,
    Float:E_PB_GARAGE_A,
    bool:E_PB_PREVIEWING,
    Float:E_PB_SAVED_X,
    Float:E_PB_SAVED_Y,
    Float:E_PB_SAVED_Z,
    E_PB_SAVED_INT,
    E_PB_SAVED_VW
};

enum E_BUILTIN_PROPERTY
{
    E_PROPERTY_TYPE:E_BP_TYPE,
    E_BP_PRESET_ID,
    E_BP_PRICE_USD,
    E_BP_RENT_PER_DAY_USD,
    E_BP_GARAGE_CAPACITY,
    Float:E_BP_EXT_X,
    Float:E_BP_EXT_Y,
    Float:E_BP_EXT_Z,
    Float:E_BP_EXT_A
};

static stock const gInteriorPresets[MAX_INTERIOR_PRESETS][E_INTERIOR_PRESET] =
{
    { 1,  "Rustic Country Trailer",         PROPERTY_TYPE_TRAILER,    1,  244.41,   305.03,   999.14  },
    { 2,  "Compact Motel Room",             PROPERTY_TYPE_TRAILER,    12, 446.32,   509.96,   1001.41 },
    { 3,  "Economy Studio Apartment",       PROPERTY_TYPE_APARTMENT,  2,  225.75,   1022.50,  1084.00 },
    { 4,  "Ganton Low-Rent Flat",           PROPERTY_TYPE_APARTMENT,  4,  260.98,   1284.29,  1080.25 },
    { 5,  "San Fierro Modern Loft",         PROPERTY_TYPE_APARTMENT,  10, 2262.83,  -1137.71, 1050.63 },
    { 6,  "Downtown High-Rise Condo",       PROPERTY_TYPE_APARTMENT,  9,  2317.82,  -1026.75, 1050.21 },
    { 7,  "Suburban Two-Story House",       PROPERTY_TYPE_HOUSE,      1,  223.04,   1287.26,  1082.14 },
    { 8,  "Ryder's Ganton Bungalow",        PROPERTY_TYPE_HOUSE,      2,  2468.84,  -1698.38, 1013.50 },
    { 9,  "Sweet's Family Residence",       PROPERTY_TYPE_HOUSE,      1,  2526.45,  -1679.08, 1015.49 },
    { 10, "Colonel Fuhrberger's House",     PROPERTY_TYPE_HOUSE,      8,  2807.61,  -1174.09, 1025.57 },
    { 11, "Palomino Creek Family Home",     PROPERTY_TYPE_HOUSE,      5,  2233.69,  -1115.26, 1050.88 },
    { 12, "Vinewood Luxury Villa",          PROPERTY_TYPE_MANSION,    5,  140.17,   1366.58,  1083.86 },
    { 13, "Madd Dogg's Vinewood Mansion",   PROPERTY_TYPE_MANSION,    5,  1261.11,  -785.38,  1091.90 },
    { 14, "Verdant Bluffs Executive Estate",PROPERTY_TYPE_MANSION,    3,  235.50,   1186.68,  1080.25 },
    { 15, "24/7 Retail Storefront",         PROPERTY_TYPE_COMMERCIAL, 17, -25.88,   -187.82,  1003.54 },
    { 16, "Corporate Executive Office",     PROPERTY_TYPE_COMMERCIAL, 3,  389.87,   173.80,   1008.38 },
    { 17, "Industrial Freight Warehouse",   PROPERTY_TYPE_WAREHOUSE,  1,  1412.63,  -1.78,    1000.92 },
    { 18, "Doherty Service Garage Bay",     PROPERTY_TYPE_GARAGE,     18, 1302.51,  -1.78,    1001.02 },
    { 19, "LSPD Precinct Headquarters",     PROPERTY_TYPE_ORG_HQ,     6,  246.78,   63.90,    1003.64 },
    { 20, "SFPD Precinct Headquarters",     PROPERTY_TYPE_ORG_HQ,     10, 246.37,   109.24,   1003.21 },
    { 21, "LVPD Precinct Headquarters",     PROPERTY_TYPE_ORG_HQ,     3,  288.74,   169.35,   1007.17 },
    { 22, "FBI / Federal Command Center",   PROPERTY_TYPE_ORG_HQ,     3,  384.80,   173.80,   1008.38 }
};

static stock sProperties[MAX_PROPERTIES][E_PROPERTY_DATA];
new Iterator:PropertyIter<MAX_PROPERTIES>;
static stock sNextPropertyDbId = 1;
static stock bool:sPropertiesExtendedSchema = false;

static stock E_PROPERTY_MENU_ACTION:sPropertyMenuAction[MAX_PLAYERS][PROPERTY_MAX_MENU_ACTIONS];
static stock sPropertyMenuActionCount[MAX_PLAYERS];
static stock sPropertyPendingDbId[MAX_PLAYERS];
static stock E_PROPERTY_CONFIRM_ACTION:sPropertyConfirmAction[MAX_PLAYERS];
static stock sPropertyInsideDbId[MAX_PLAYERS];
static stock sPropertyLastCommandTick[MAX_PLAYERS];
static stock sPropertyBillingCounter = 0;
static stock sPropBuilder[MAX_PLAYERS][E_PROP_BUILDER_STATE];

static stock const sBuiltinProperties[12][E_BUILTIN_PROPERTY] =
{
    { PROPERTY_TYPE_TRAILER,    1,  15000,   0,     0, 2222.0,  -1150.0, 25.8,  0.0 },
    { PROPERTY_TYPE_APARTMENT,  3,  80000,   0,     0, 2233.0,  -1159.0, 25.8,  90.0 },
    { PROPERTY_TYPE_HOUSE,      7,  250000,  0,     2, 2495.0,  -1690.0, 14.8,  180.0 },
    { PROPERTY_TYPE_MANSION,    12, 2000000, 0,     4, 2800.0,  -1170.0, 25.5,  270.0 },
    { PROPERTY_TYPE_COMMERCIAL, 16, 500000,  0,     0, 1352.0,  -1759.0, 13.5,  0.0 },
    { PROPERTY_TYPE_WAREHOUSE,  17, 1000000, 0,     0, 2403.0,  -1406.0, 24.0,  0.0 },
    { PROPERTY_TYPE_GARAGE,     18, 150000,  0,     3, 1940.0,  -1772.0, 13.4,  0.0 },
    { PROPERTY_TYPE_HOUSE,      8,  0,      1500,   2, -1981.0, 137.0,   27.7,  90.0 },
    { PROPERTY_TYPE_APARTMENT,  5,  0,      800,    0, 2134.0,  1990.0,  10.8,  180.0 },
    { PROPERTY_TYPE_TRAILER,    2,  0,      300,    0, -382.0,  -1426.0, 25.7,  270.0 },
    { PROPERTY_TYPE_COMMERCIAL, 15, 0,      2500,   0, 1658.0,  2196.0,  10.8,  0.0 },
    { PROPERTY_TYPE_GARAGE,     18, 0,      500,    2, -1676.0, 413.0,   7.2,   0.0 }
};

// =============================================================================
//  3. INTERNAL HELPER FUNCTIONS (static stock)
// =============================================================================

static stock Internal_GetTypeString(E_PROPERTY_TYPE:propType, output[], len = sizeof(output))
{
    switch (propType)
    {
        case PROPERTY_TYPE_TRAILER:    format(output, len, "TRAILER");
        case PROPERTY_TYPE_APARTMENT:  format(output, len, "APARTMENT");
        case PROPERTY_TYPE_HOUSE:      format(output, len, "HOUSE");
        case PROPERTY_TYPE_MANSION:    format(output, len, "MANSION");
        case PROPERTY_TYPE_COMMERCIAL: format(output, len, "COMMERCIAL");
        case PROPERTY_TYPE_WAREHOUSE:  format(output, len, "WAREHOUSE");
        case PROPERTY_TYPE_GARAGE:     format(output, len, "GARAGE");
        case PROPERTY_TYPE_ORG_HQ:     format(output, len, "ORG_HQ");
        default:                       format(output, len, "TRAILER");
    }
    return 1;
}

static stock E_PROPERTY_TYPE:Internal_ParseType(const typeStr[])
{
    if (!strcmp(typeStr, "APARTMENT", true))  return PROPERTY_TYPE_APARTMENT;
    if (!strcmp(typeStr, "HOUSE", true))      return PROPERTY_TYPE_HOUSE;
    if (!strcmp(typeStr, "MANSION", true))    return PROPERTY_TYPE_MANSION;
    if (!strcmp(typeStr, "COMMERCIAL", true)) return PROPERTY_TYPE_COMMERCIAL;
    if (!strcmp(typeStr, "WAREHOUSE", true))  return PROPERTY_TYPE_WAREHOUSE;
    if (!strcmp(typeStr, "GARAGE", true))     return PROPERTY_TYPE_GARAGE;
    if (!strcmp(typeStr, "ORG_HQ", true))     return PROPERTY_TYPE_ORG_HQ;
    return PROPERTY_TYPE_TRAILER;
}

static stock Internal_GetOwnershipString(E_PROPERTY_OWNERSHIP:ownership, output[], len = sizeof(output))
{
    switch (ownership)
    {
        case PROPERTY_OWN_STATE_FOR_RENT: format(output, len, "STATE_FOR_RENT");
        case PROPERTY_OWN_PRIVATE:        format(output, len, "PRIVATE");
        case PROPERTY_OWN_ORG_OWNED:      format(output, len, "ORG_OWNED");
        default:                          format(output, len, "STATE_FOR_SALE");
    }
    return 1;
}

static stock E_PROPERTY_OWNERSHIP:Internal_ParseOwnership(const ownershipStr[])
{
    if (!strcmp(ownershipStr, "STATE_FOR_RENT", true)) return PROPERTY_OWN_STATE_FOR_RENT;
    if (!strcmp(ownershipStr, "PRIVATE", true))        return PROPERTY_OWN_PRIVATE;
    if (!strcmp(ownershipStr, "ORG_OWNED", true))      return PROPERTY_OWN_ORG_OWNED;
    return PROPERTY_OWN_STATE_FOR_SALE;
}

stock Properties_GetTypeTitleRu(E_PROPERTY_TYPE:propType, output[], len = sizeof(output))
{
    switch (propType)
    {
        case PROPERTY_TYPE_TRAILER:    format(output, len, "Trailer");
        case PROPERTY_TYPE_APARTMENT:  format(output, len, "Apartment");
        case PROPERTY_TYPE_HOUSE:      format(output, len, "House");
        case PROPERTY_TYPE_MANSION:    format(output, len, "Mansion");
        case PROPERTY_TYPE_COMMERCIAL: format(output, len, "Commercial Space");
        case PROPERTY_TYPE_WAREHOUSE:  format(output, len, "Warehouse");
        case PROPERTY_TYPE_GARAGE:     format(output, len, "Garage");
        case PROPERTY_TYPE_ORG_HQ:     format(output, len, "Organization Headquarters");
        default:                       format(output, len, "Property");
    }
    return 1;
}

static stock Internal_GetDefaultPresetForType(E_PROPERTY_TYPE:propType)
{
    switch (propType)
    {
        case PROPERTY_TYPE_TRAILER:    return 1;
        case PROPERTY_TYPE_APARTMENT:  return 3;
        case PROPERTY_TYPE_HOUSE:      return 7;
        case PROPERTY_TYPE_MANSION:    return 12;
        case PROPERTY_TYPE_COMMERCIAL: return 16;
        case PROPERTY_TYPE_WAREHOUSE:  return 17;
        case PROPERTY_TYPE_GARAGE:     return 18;
        case PROPERTY_TYPE_ORG_HQ:     return 19;
        default:                       return 3;
    }
    return 3;
}

static stock Internal_GetPresetCoords(presetId, &interiorId, &Float:intX, &Float:intY, &Float:intZ)
{
    new idx = presetId - 1;
    if (idx < 0 || idx >= MAX_INTERIOR_PRESETS)
    {
        idx = 2;
    }
    interiorId = gInteriorPresets[idx][E_IP_INTERIOR_ID];
    intX = gInteriorPresets[idx][E_IP_INT_X];
    intY = gInteriorPresets[idx][E_IP_INT_Y];
    intZ = gInteriorPresets[idx][E_IP_INT_Z];
    return 1;
}

static stock Internal_GetPresetName(presetId, output[], len = sizeof(output))
{
    new idx = presetId - 1;
    if (idx < 0 || idx >= MAX_INTERIOR_PRESETS)
    {
        format(output, len, "Custom Interior");
        return 0;
    }
    format(output, len, "%s", gInteriorPresets[idx][E_IP_NAME]);
    return 1;
}

static stock Internal_GetPickupModel(E_PROPERTY_OWNERSHIP:ownership)
{
    if (ownership == PROPERTY_OWN_PRIVATE || ownership == PROPERTY_OWN_ORG_OWNED)
    {
        return PROPERTY_PICKUP_OWNED;
    }
    return PROPERTY_PICKUP_FOR_SALE;
}

static stock Internal_GetPropertyLabelText(property_db_id, output[], len = sizeof(output))
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        output[0] = EOS;
        return 0;
    }

    new typeName[PROPERTY_TYPE_NAME_LEN], priceStr[32], rentStr[32];
    Properties_GetTypeTitleRu(sProperties[slot][E_PROP_TYPE], typeName, sizeof(typeName));
    Utils_FormatMoney(sProperties[slot][E_PROP_PRICE_USD], priceStr);
    Utils_FormatMoney(sProperties[slot][E_PROP_RENT_PER_DAY_USD], rentStr);

    new titleLine[96];
    if (sProperties[slot][E_PROP_NAME][0] != EOS &&
        strcmp(sProperties[slot][E_PROP_NAME], "Property", true) != 0 &&
        strcmp(sProperties[slot][E_PROP_NAME], typeName, true) != 0)
    {
        format(titleLine, sizeof(titleLine), "%s (%s #%d)", sProperties[slot][E_PROP_NAME], typeName, property_db_id);
    }
    else
    {
        format(titleLine, sizeof(titleLine), "%s #%d", typeName, property_db_id);
    }

    if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_ORG_OWNED)
    {
        new orgName[64];
        Organizations_CopyName(sProperties[slot][E_PROP_OWNER_ORG_ID], orgName, sizeof(orgName));
        if (orgName[0] == EOS)
        {
            format(orgName, sizeof(orgName), "Organization #%d", sProperties[slot][E_PROP_OWNER_ORG_ID]);
        }
        format(output, len,
            "%s\nOrganization: %s\nPress [Y] (/act) or /property",
            titleLine, orgName);
    }
    else if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_PRIVATE)
    {
        format(output, len,
            "%s\nPrivate Property (Owner ID #%d)\nPress [Y] (/act) or /property",
            titleLine, sProperties[slot][E_PROP_OWNER_CHAR_ID]);
    }
    else if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_STATE_FOR_RENT)
    {
        format(output, len,
            "%s\nFor Rent: %s / day\nPress [Y] (/act) or /property",
            titleLine, rentStr);
    }
    else
    {
        format(output, len,
            "%s\nFor Sale: %s\nPress [Y] (/act) or /property",
            titleLine, priceStr);
    }
    return 1;
}

static stock Internal_RefreshVisuals(property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }

    new text[256];
    Internal_GetPropertyLabelText(property_db_id, text, sizeof(text));

    if (sProperties[slot][E_PROP_LABEL] != STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID)
    {
        DestroyDynamic3DTextLabel(sProperties[slot][E_PROP_LABEL]);
        sProperties[slot][E_PROP_LABEL] = STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID;
    }
    sProperties[slot][E_PROP_LABEL] = CreateDynamic3DTextLabel(
        text,
        COLOR_UI_INFO,
        sProperties[slot][E_PROP_EXT_X],
        sProperties[slot][E_PROP_EXT_Y],
        sProperties[slot][E_PROP_EXT_Z] + 0.85,
        PROPERTY_LABEL_DRAW_DISTANCE,
        INVALID_PLAYER_ID,
        INVALID_VEHICLE_ID,
        0,
        0, 0, -1,
        PROPERTY_LABEL_STREAM_DISTANCE);

    if (sProperties[slot][E_PROP_PICKUP] != STREAMER_TAG_PICKUP:INVALID_STREAMER_ID)
    {
        DestroyDynamicPickup(sProperties[slot][E_PROP_PICKUP]);
        sProperties[slot][E_PROP_PICKUP] = STREAMER_TAG_PICKUP:INVALID_STREAMER_ID;
    }
    new const pickupModel = Internal_GetPickupModel(sProperties[slot][E_PROP_OWNERSHIP]);
    sProperties[slot][E_PROP_PICKUP] = CreateDynamicPickup(
        pickupModel,
        1,
        sProperties[slot][E_PROP_EXT_X],
        sProperties[slot][E_PROP_EXT_Y],
        sProperties[slot][E_PROP_EXT_Z] + 0.2,
        0,
        0,
        -1,
        PROPERTY_LABEL_STREAM_DISTANCE);
    return 1;
}

static stock Internal_RefreshLabel(property_db_id)
{
    return Internal_RefreshVisuals(property_db_id);
}

static stock Internal_GetStorageLimits(E_PROPERTY_TYPE:propType, &weightG, &volumeMl)
{
    switch (propType)
    {
        case PROPERTY_TYPE_TRAILER:
        {
            weightG = PROPERTY_STORAGE_TRAILER_WEIGHT_G;
            volumeMl = PROPERTY_STORAGE_TRAILER_VOLUME_ML;
        }
        case PROPERTY_TYPE_APARTMENT:
        {
            weightG = PROPERTY_STORAGE_APARTMENT_WEIGHT_G;
            volumeMl = PROPERTY_STORAGE_APARTMENT_VOLUME_ML;
        }
        case PROPERTY_TYPE_HOUSE:
        {
            weightG = PROPERTY_STORAGE_HOUSE_WEIGHT_G;
            volumeMl = PROPERTY_STORAGE_HOUSE_VOLUME_ML;
        }
        case PROPERTY_TYPE_MANSION:
        {
            weightG = PROPERTY_STORAGE_MANSION_WEIGHT_G;
            volumeMl = PROPERTY_STORAGE_MANSION_VOLUME_ML;
        }
        case PROPERTY_TYPE_COMMERCIAL:
        {
            weightG = PROPERTY_STORAGE_COMMERCIAL_WEIGHT_G;
            volumeMl = PROPERTY_STORAGE_COMMERCIAL_VOLUME_ML;
        }
        case PROPERTY_TYPE_WAREHOUSE:
        {
            weightG = PROPERTY_STORAGE_WAREHOUSE_WEIGHT_G;
            volumeMl = PROPERTY_STORAGE_WAREHOUSE_VOLUME_ML;
        }
        case PROPERTY_TYPE_ORG_HQ:
        {
            weightG = PROPERTY_STORAGE_ORG_HQ_WEIGHT_G;
            volumeMl = PROPERTY_STORAGE_ORG_HQ_VOLUME_ML;
        }
        default:
        {
            weightG = PROPERTY_STORAGE_GARAGE_WEIGHT_G;
            volumeMl = PROPERTY_STORAGE_GARAGE_VOLUME_ML;
        }
    }
    return 1;
}

static stock Internal_GetUtilityHourlyUsd(E_PROPERTY_TYPE:propType)
{
    switch (propType)
    {
        case PROPERTY_TYPE_NONE:       return 10;
        case PROPERTY_TYPE_TRAILER:    return 5;
        case PROPERTY_TYPE_APARTMENT:  return 15;
        case PROPERTY_TYPE_HOUSE:      return 30;
        case PROPERTY_TYPE_MANSION:    return 100;
        case PROPERTY_TYPE_COMMERCIAL: return 40;
        case PROPERTY_TYPE_WAREHOUSE:  return 80;
        case PROPERTY_TYPE_GARAGE:     return 20;
        case PROPERTY_TYPE_ORG_HQ:     return 0;
    }
    return 10;
}

static stock Internal_GetLockLevel(E_PROPERTY_TYPE:propType)
{
    switch (propType)
    {
        case PROPERTY_TYPE_NONE:       return 1;
        case PROPERTY_TYPE_ORG_HQ:     return 5;
        case PROPERTY_TYPE_MANSION:    return 4;
        case PROPERTY_TYPE_WAREHOUSE:  return 3;
        case PROPERTY_TYPE_COMMERCIAL: return 3;
        case PROPERTY_TYPE_HOUSE:      return 2;
        case PROPERTY_TYPE_APARTMENT:  return 2;
        case PROPERTY_TYPE_GARAGE:     return 2;
        case PROPERTY_TYPE_TRAILER:    return 1;
    }
    return 1;
}

static stock Internal_DestroyPropertyVisuals(slot)
{
    if (slot < 0 || slot >= MAX_PROPERTIES)
    {
        return 0;
    }
    if (sProperties[slot][E_PROP_LABEL] != STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID)
    {
        DestroyDynamic3DTextLabel(sProperties[slot][E_PROP_LABEL]);
        sProperties[slot][E_PROP_LABEL] = STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID;
    }
    if (sProperties[slot][E_PROP_PICKUP] != STREAMER_TAG_PICKUP:INVALID_STREAMER_ID)
    {
        DestroyDynamicPickup(sProperties[slot][E_PROP_PICKUP]);
        sProperties[slot][E_PROP_PICKUP] = STREAMER_TAG_PICKUP:INVALID_STREAMER_ID;
    }
    return 1;
}

static stock Internal_ResetPropertySlot(slot)
{
    Internal_DestroyPropertyVisuals(slot);
    sProperties[slot][E_PROP_VALID] = false;
    sProperties[slot][E_PROP_DB_ID] = 0;
    format(sProperties[slot][E_PROP_NAME], PROPERTY_ADDRESS_LEN, "Property");
    sProperties[slot][E_PROP_TYPE] = PROPERTY_TYPE_NONE;
    sProperties[slot][E_PROP_OWNERSHIP] = PROPERTY_OWN_STATE_FOR_SALE;
    sProperties[slot][E_PROP_OWNER_CHAR_ID] = 0;
    sProperties[slot][E_PROP_OWNER_ORG_ID] = 0;
    sProperties[slot][E_PROP_PRICE_USD] = 0;
    sProperties[slot][E_PROP_RENT_PER_DAY_USD] = 0;
    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = 0;
    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
    sProperties[slot][E_PROP_LOCK_LEVEL] = 1;
    sProperties[slot][E_PROP_IS_LOCKED] = true;
    sProperties[slot][E_PROP_STORAGE_DB_ID] = 0;
    sProperties[slot][E_PROP_STORAGE_SLOT] = INVALID_STORAGE_SLOT;
    sProperties[slot][E_PROP_GARAGE_CAPACITY] = 0;
    sProperties[slot][E_PROP_EXT_X] = 0.0;
    sProperties[slot][E_PROP_EXT_Y] = 0.0;
    sProperties[slot][E_PROP_EXT_Z] = 0.0;
    sProperties[slot][E_PROP_EXT_A] = 0.0;
    sProperties[slot][E_PROP_INT_X] = PROPERTY_INTERIOR_X;
    sProperties[slot][E_PROP_INT_Y] = PROPERTY_INTERIOR_Y;
    sProperties[slot][E_PROP_INT_Z] = PROPERTY_INTERIOR_Z;
    sProperties[slot][E_PROP_INTERIOR_ID] = PROPERTY_INTERIOR_ID;
    sProperties[slot][E_PROP_VIRTUAL_WORLD] = 0;
    sProperties[slot][E_PROP_PRESET_ID] = 3;
    sProperties[slot][E_PROP_GARAGE_X] = 0.0;
    sProperties[slot][E_PROP_GARAGE_Y] = 0.0;
    sProperties[slot][E_PROP_GARAGE_Z] = 0.0;
    sProperties[slot][E_PROP_GARAGE_A] = 0.0;
    sProperties[slot][E_PROP_LABEL] = STREAMER_TAG_3D_TEXT_LABEL:INVALID_STREAMER_ID;
    sProperties[slot][E_PROP_PICKUP] = STREAMER_TAG_PICKUP:INVALID_STREAMER_ID;
    sProperties[slot][E_PROP_IS_RENTED] = false;
    return 1;
}

stock Properties_FindByDbId(property_db_id)
{
    if (property_db_id <= 0)
    {
        return -1;
    }
    foreach (new slot : PropertyIter)
    {
        if (sProperties[slot][E_PROP_VALID] && sProperties[slot][E_PROP_DB_ID] == property_db_id)
        {
            return slot;
        }
    }
    return -1;
}

stock bool:Properties_IsValid(property_db_id)
{
    return (Properties_FindByDbId(property_db_id) >= 0);
}

stock Properties_GetDbId(slot)
{
    if (slot < 0 || slot >= MAX_PROPERTIES || !sProperties[slot][E_PROP_VALID])
    {
        return 0;
    }
    return sProperties[slot][E_PROP_DB_ID];
}

static stock Internal_AddProperty(
    db_id,
    E_PROPERTY_TYPE:propType,
    E_PROPERTY_OWNERSHIP:ownership,
    owner_char_id,
    owner_org_id,
    price_usd,
    rent_per_day_usd,
    utility_debt_usd,
    bool:utilities_active,
    lock_level,
    bool:is_locked,
    storage_db_id,
    garage_capacity,
    Float:ext_x,
    Float:ext_y,
    Float:ext_z,
    Float:ext_a,
    interior_id,
    virtual_world,
    preset_id = 0,
    const prop_name[] = "Property",
    custom_weight_g = 0,
    custom_volume_ml = 0)
{
    new const slot = Iter_Free(PropertyIter);
    if (slot == INVALID_ITERATOR_SLOT)
    {
        return -1;
    }

    Iter_Add(PropertyIter, slot);
    Internal_ResetPropertySlot(slot);

    new resolvedPreset = preset_id;
    if (resolvedPreset < 1 || resolvedPreset > MAX_INTERIOR_PRESETS)
    {
        resolvedPreset = Internal_GetDefaultPresetForType(propType);
    }

    new presetInt = interior_id;
    new Float:intX = PROPERTY_INTERIOR_X;
    new Float:intY = PROPERTY_INTERIOR_Y;
    new Float:intZ = PROPERTY_INTERIOR_Z;
    Internal_GetPresetCoords(resolvedPreset, presetInt, intX, intY, intZ);
    if (interior_id > 0 && preset_id <= 0)
    {
        presetInt = interior_id;
    }

    new const resolvedVw = (virtual_world >= PROPERTY_VIRTUAL_WORLD_BASE)
        ? virtual_world
        : (PROPERTY_VIRTUAL_WORLD_BASE + db_id);

    sProperties[slot][E_PROP_VALID] = true;
    sProperties[slot][E_PROP_DB_ID] = db_id;
    if (prop_name[0] != EOS)
    {
        format(sProperties[slot][E_PROP_NAME], PROPERTY_ADDRESS_LEN, "%s", prop_name);
    }
    else
    {
        Properties_GetTypeTitleRu(propType, sProperties[slot][E_PROP_NAME], PROPERTY_ADDRESS_LEN);
    }
    sProperties[slot][E_PROP_TYPE] = propType;
    sProperties[slot][E_PROP_OWNERSHIP] = ownership;
    sProperties[slot][E_PROP_OWNER_CHAR_ID] = owner_char_id;
    sProperties[slot][E_PROP_OWNER_ORG_ID] = owner_org_id;
    sProperties[slot][E_PROP_PRICE_USD] = price_usd;
    sProperties[slot][E_PROP_RENT_PER_DAY_USD] = rent_per_day_usd;
    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = utility_debt_usd;
    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = utilities_active;
    sProperties[slot][E_PROP_LOCK_LEVEL] = lock_level;
    sProperties[slot][E_PROP_IS_LOCKED] = is_locked;
    sProperties[slot][E_PROP_GARAGE_CAPACITY] = garage_capacity;
    sProperties[slot][E_PROP_EXT_X] = ext_x;
    sProperties[slot][E_PROP_EXT_Y] = ext_y;
    sProperties[slot][E_PROP_EXT_Z] = ext_z;
    sProperties[slot][E_PROP_EXT_A] = ext_a;
    sProperties[slot][E_PROP_INT_X] = intX;
    sProperties[slot][E_PROP_INT_Y] = intY;
    sProperties[slot][E_PROP_INT_Z] = intZ;
    sProperties[slot][E_PROP_INTERIOR_ID] = presetInt;
    sProperties[slot][E_PROP_VIRTUAL_WORLD] = resolvedVw;
    sProperties[slot][E_PROP_PRESET_ID] = resolvedPreset;
    sProperties[slot][E_PROP_IS_RENTED] = (rent_per_day_usd > 0 && price_usd <= 0);

    new weightG = custom_weight_g;
    new volumeMl = custom_volume_ml;
    if (weightG <= 0 || volumeMl <= 0)
    {
        Internal_GetStorageLimits(propType, weightG, volumeMl);
    }

    new storageSlot = INVALID_STORAGE_SLOT;
    if (storage_db_id > 0)
    {
        storageSlot = Storage_FindByDbId(storage_db_id);
        sProperties[slot][E_PROP_STORAGE_DB_ID] = storage_db_id;
    }
    if (storageSlot != INVALID_STORAGE_SLOT)
    {
        sProperties[slot][E_PROP_STORAGE_SLOT] = storageSlot;
    }
    else if (storage_db_id > 0)
    {
        storageSlot = Storage_Create(
            STORAGE_PROPERTY_STASH,
            db_id,
            weightG,
            volumeMl,
            false,
            lock_level,
            intX,
            intY,
            intZ,
            presetInt,
            resolvedVw,
            0,
            storage_db_id);
    }
    else
    {
        storageSlot = Storage_Create(
            STORAGE_PROPERTY_STASH,
            db_id,
            weightG,
            volumeMl,
            false,
            lock_level,
            intX,
            intY,
            intZ,
            presetInt,
            resolvedVw);
        if (storageSlot != INVALID_STORAGE_SLOT)
        {
            sProperties[slot][E_PROP_STORAGE_DB_ID] = Storage_GetDbId(storageSlot);
        }
    }
    sProperties[slot][E_PROP_STORAGE_SLOT] = storageSlot;

    Internal_RefreshVisuals(db_id);
    return slot;
}

static stock Internal_InsertPropertyDb(slot)
{
    if (slot < 0 || slot >= MAX_PROPERTIES || !sProperties[slot][E_PROP_VALID] || !DB_IsConnected())
    {
        return 0;
    }

    new typeStr[24], ownershipStr[24], ownerCharSql[16], ownerOrgSql[16];
    Internal_GetTypeString(sProperties[slot][E_PROP_TYPE], typeStr, sizeof(typeStr));
    Internal_GetOwnershipString(sProperties[slot][E_PROP_OWNERSHIP], ownershipStr, sizeof(ownershipStr));
    if (sProperties[slot][E_PROP_OWNER_CHAR_ID] > 0)
        format(ownerCharSql, sizeof(ownerCharSql), "%d", sProperties[slot][E_PROP_OWNER_CHAR_ID]);
    else
        format(ownerCharSql, sizeof(ownerCharSql), "NULL");
    if (sProperties[slot][E_PROP_OWNER_ORG_ID] > 0)
        format(ownerOrgSql, sizeof(ownerOrgSql), "%d", sProperties[slot][E_PROP_OWNER_ORG_ID]);
    else
        format(ownerOrgSql, sizeof(ownerOrgSql), "NULL");

    new query[1152];
    if (sPropertiesExtendedSchema)
    {
        mysql_format(gMySQL, query, sizeof(query),
            "INSERT INTO `properties` (`id`, `name`, `prop_type`, `ownership`, `owner_char_id`, `owner_org_id`, `purchase_price_usd`, `rent_per_day_usd`, `utility_debt_usd`, `utilities_active`, `lock_level`, `is_locked`, `storage_id`, `garage_capacity`, `ext_x`, `ext_y`, `ext_z`, `int_x`, `int_y`, `int_z`, `interior_id`, `virtual_world`, `preset_id`, `garage_x`, `garage_y`, `garage_z`, `garage_a`) VALUES (%d, '%e', '%e', '%e', %s, %s, %d, %d, %d, %d, %d, %d, %d, %d, %.3f, %.3f, %.3f, %.3f, %.3f, %.3f, %d, %d, %d, %.3f, %.3f, %.3f, %.3f);",
            sProperties[slot][E_PROP_DB_ID],
            sProperties[slot][E_PROP_NAME],
            typeStr,
            ownershipStr,
            ownerCharSql,
            ownerOrgSql,
            sProperties[slot][E_PROP_PRICE_USD],
            sProperties[slot][E_PROP_RENT_PER_DAY_USD],
            sProperties[slot][E_PROP_UTILITY_DEBT_USD],
            sProperties[slot][E_PROP_UTILITIES_ACTIVE] ? 1 : 0,
            sProperties[slot][E_PROP_LOCK_LEVEL],
            sProperties[slot][E_PROP_IS_LOCKED] ? 1 : 0,
            sProperties[slot][E_PROP_STORAGE_DB_ID],
            sProperties[slot][E_PROP_GARAGE_CAPACITY],
            sProperties[slot][E_PROP_EXT_X],
            sProperties[slot][E_PROP_EXT_Y],
            sProperties[slot][E_PROP_EXT_Z],
            sProperties[slot][E_PROP_INT_X],
            sProperties[slot][E_PROP_INT_Y],
            sProperties[slot][E_PROP_INT_Z],
            sProperties[slot][E_PROP_INTERIOR_ID],
            sProperties[slot][E_PROP_VIRTUAL_WORLD],
            sProperties[slot][E_PROP_PRESET_ID],
            sProperties[slot][E_PROP_GARAGE_X],
            sProperties[slot][E_PROP_GARAGE_Y],
            sProperties[slot][E_PROP_GARAGE_Z],
            sProperties[slot][E_PROP_GARAGE_A]);
    }
    else
    {
        mysql_format(gMySQL, query, sizeof(query),
            "INSERT INTO `properties` (`id`, `prop_type`, `ownership`, `owner_char_id`, `owner_org_id`, `purchase_price_usd`, `rent_per_day_usd`, `utility_debt_usd`, `utilities_active`, `lock_level`, `is_locked`, `storage_id`, `garage_capacity`, `ext_x`, `ext_y`, `ext_z`, `int_x`, `int_y`, `int_z`, `interior_id`, `virtual_world`) VALUES (%d, '%e', '%e', %s, %s, %d, %d, %d, %d, %d, %d, %d, %d, %.3f, %.3f, %.3f, %.3f, %.3f, %.3f, %d, %d);",
            sProperties[slot][E_PROP_DB_ID],
            typeStr,
            ownershipStr,
            ownerCharSql,
            ownerOrgSql,
            sProperties[slot][E_PROP_PRICE_USD],
            sProperties[slot][E_PROP_RENT_PER_DAY_USD],
            sProperties[slot][E_PROP_UTILITY_DEBT_USD],
            sProperties[slot][E_PROP_UTILITIES_ACTIVE] ? 1 : 0,
            sProperties[slot][E_PROP_LOCK_LEVEL],
            sProperties[slot][E_PROP_IS_LOCKED] ? 1 : 0,
            sProperties[slot][E_PROP_STORAGE_DB_ID],
            sProperties[slot][E_PROP_GARAGE_CAPACITY],
            sProperties[slot][E_PROP_EXT_X],
            sProperties[slot][E_PROP_EXT_Y],
            sProperties[slot][E_PROP_EXT_Z],
            sProperties[slot][E_PROP_INT_X],
            sProperties[slot][E_PROP_INT_Y],
            sProperties[slot][E_PROP_INT_Z],
            sProperties[slot][E_PROP_INTERIOR_ID],
            sProperties[slot][E_PROP_VIRTUAL_WORLD]);
    }
    mysql_pquery(gMySQL, query);
    return 1;
}

static stock Internal_SeedBuiltinProperties()
{
    for (new i = 0; i < sizeof(sBuiltinProperties); i++)
    {
        new const dbId = i + 1;
        new const E_PROPERTY_OWNERSHIP:ownership = (sBuiltinProperties[i][E_BP_PRICE_USD] > 0)
            ? PROPERTY_OWN_STATE_FOR_SALE
            : PROPERTY_OWN_STATE_FOR_RENT;

        new presetInt = PROPERTY_INTERIOR_ID;
        new Float:intX, Float:intY, Float:intZ;
        Internal_GetPresetCoords(sBuiltinProperties[i][E_BP_PRESET_ID], presetInt, intX, intY, intZ);

        new typeTitle[PROPERTY_ADDRESS_LEN];
        Properties_GetTypeTitleRu(sBuiltinProperties[i][E_BP_TYPE], typeTitle, sizeof(typeTitle));

        new const slot = Internal_AddProperty(
            dbId,
            sBuiltinProperties[i][E_BP_TYPE],
            ownership,
            0,
            0,
            sBuiltinProperties[i][E_BP_PRICE_USD],
            sBuiltinProperties[i][E_BP_RENT_PER_DAY_USD],
            0,
            true,
            Internal_GetLockLevel(sBuiltinProperties[i][E_BP_TYPE]),
            true,
            0,
            sBuiltinProperties[i][E_BP_GARAGE_CAPACITY],
            sBuiltinProperties[i][E_BP_EXT_X],
            sBuiltinProperties[i][E_BP_EXT_Y],
            sBuiltinProperties[i][E_BP_EXT_Z],
            sBuiltinProperties[i][E_BP_EXT_A],
            presetInt,
            PROPERTY_VIRTUAL_WORLD_BASE + dbId,
            sBuiltinProperties[i][E_BP_PRESET_ID],
            typeTitle);

        if (slot >= 0)
        {
            Internal_InsertPropertyDb(slot);
        }
    }

    if (sNextPropertyDbId < (sizeof(sBuiltinProperties) + 1))
    {
        sNextPropertyDbId = sizeof(sBuiltinProperties) + 1;
    }
    return 1;
}

static stock Internal_LoadPropertiesSync()
{
    if (!DB_IsConnected())
    {
        Internal_SeedBuiltinProperties();
        printf("%s [Entities/Properties] Database unavailable: loaded built-in registry of 12 properties.",
            SERVER_LOG_PREFIX);
        return 0;
    }

    sPropertiesExtendedSchema = false;
    new const Cache:colCache = mysql_query(gMySQL,
        "SELECT COUNT(*) AS `cnt` FROM `information_schema`.`COLUMNS` WHERE `TABLE_SCHEMA` = DATABASE() AND `TABLE_NAME` = 'properties' AND `COLUMN_NAME` = 'preset_id';",
        true);
    if (cache_is_valid(colCache))
    {
        new colCnt = 0;
        cache_get_value_name_int(0, "cnt", colCnt);
        sPropertiesExtendedSchema = (colCnt > 0);
        cache_delete(colCache);
    }

    new const Cache:maxCache = mysql_query(gMySQL,
        "SELECT IFNULL(MAX(`id`), 0) AS `max_id` FROM `properties`;",
        true);
    if (cache_is_valid(maxCache))
    {
        new maxId = 0;
        cache_get_value_name_int(0, "max_id", maxId);
        sNextPropertyDbId = maxId + 1;
        cache_delete(maxCache);
    }

    new Cache:propCache;
    if (sPropertiesExtendedSchema)
    {
        propCache = mysql_query(gMySQL,
            "SELECT `id`, IFNULL(`name`, 'Property') AS `prop_name`, `prop_type`, `ownership`, IFNULL(`owner_char_id`, 0) AS `owner_char`, IFNULL(`owner_org_id`, 0) AS `owner_org`, `purchase_price_usd`, `rent_per_day_usd`, `utility_debt_usd`, `utilities_active`, `lock_level`, `is_locked`, `storage_id`, `garage_capacity`, `ext_x`, `ext_y`, `ext_z`, `int_x`, `int_y`, `int_z`, `interior_id`, `virtual_world`, IFNULL(`preset_id`, 1) AS `preset_id`, IFNULL(`garage_x`, 0.0) AS `gx`, IFNULL(`garage_y`, 0.0) AS `gy`, IFNULL(`garage_z`, 0.0) AS `gz`, IFNULL(`garage_a`, 0.0) AS `ga` FROM `properties` ORDER BY `id` ASC;",
            true);
    }
    else
    {
        propCache = mysql_query(gMySQL,
            "SELECT `id`, `prop_type`, `ownership`, IFNULL(`owner_char_id`, 0) AS `owner_char`, IFNULL(`owner_org_id`, 0) AS `owner_org`, `purchase_price_usd`, `rent_per_day_usd`, `utility_debt_usd`, `utilities_active`, `lock_level`, `is_locked`, `storage_id`, `garage_capacity`, `ext_x`, `ext_y`, `ext_z`, `int_x`, `int_y`, `int_z`, `interior_id`, `virtual_world` FROM `properties` ORDER BY `id` ASC;",
            true);
    }

    if (cache_is_valid(propCache))
    {
        new rows = 0;
        cache_get_row_count(rows);
        for (new r = 0; r < rows; r++)
        {
            new dbId, ownerChar, ownerOrg, price, rent, debt, utilitiesInt, lockLevel, lockedInt, storageDbId, garageCapacity;
            new interiorId, vw, presetId = 0;
            new Float:extX, Float:extY, Float:extZ, Float:intX, Float:intY, Float:intZ;
            new Float:gx = 0.0, Float:gy = 0.0, Float:gz = 0.0, Float:ga = 0.0;
            new typeStr[24], ownershipStr[24], propName[PROPERTY_ADDRESS_LEN];
            format(propName, sizeof(propName), "Property");

            cache_get_value_name_int(r, "id", dbId);
            cache_get_value_name(r, "prop_type", typeStr, sizeof(typeStr));
            cache_get_value_name(r, "ownership", ownershipStr, sizeof(ownershipStr));
            cache_get_value_name_int(r, "owner_char", ownerChar);
            cache_get_value_name_int(r, "owner_org", ownerOrg);
            cache_get_value_name_int(r, "purchase_price_usd", price);
            cache_get_value_name_int(r, "rent_per_day_usd", rent);
            cache_get_value_name_int(r, "utility_debt_usd", debt);
            cache_get_value_name_int(r, "utilities_active", utilitiesInt);
            cache_get_value_name_int(r, "lock_level", lockLevel);
            cache_get_value_name_int(r, "is_locked", lockedInt);
            cache_get_value_name_int(r, "storage_id", storageDbId);
            cache_get_value_name_int(r, "garage_capacity", garageCapacity);
            cache_get_value_name_float(r, "ext_x", extX);
            cache_get_value_name_float(r, "ext_y", extY);
            cache_get_value_name_float(r, "ext_z", extZ);
            cache_get_value_name_float(r, "int_x", intX);
            cache_get_value_name_float(r, "int_y", intY);
            cache_get_value_name_float(r, "int_z", intZ);
            cache_get_value_name_int(r, "interior_id", interiorId);
            cache_get_value_name_int(r, "virtual_world", vw);

            if (sPropertiesExtendedSchema)
            {
                cache_get_value_name(r, "prop_name", propName, sizeof(propName));
                cache_get_value_name_int(r, "preset_id", presetId);
                cache_get_value_name_float(r, "gx", gx);
                cache_get_value_name_float(r, "gy", gy);
                cache_get_value_name_float(r, "gz", gz);
                cache_get_value_name_float(r, "ga", ga);
            }

            new const slot = Internal_AddProperty(
                dbId,
                Internal_ParseType(typeStr),
                Internal_ParseOwnership(ownershipStr),
                ownerChar, ownerOrg,
                price, rent,
                debt, (utilitiesInt != 0),
                lockLevel, (lockedInt != 0),
                storageDbId, garageCapacity,
                extX, extY, extZ, 0.0,
                interiorId, vw,
                presetId, propName);

            if (slot >= 0)
            {
                sProperties[slot][E_PROP_INT_X] = intX;
                sProperties[slot][E_PROP_INT_Y] = intY;
                sProperties[slot][E_PROP_INT_Z] = intZ;
                sProperties[slot][E_PROP_INTERIOR_ID] = interiorId;
                sProperties[slot][E_PROP_GARAGE_X] = gx;
                sProperties[slot][E_PROP_GARAGE_Y] = gy;
                sProperties[slot][E_PROP_GARAGE_Z] = gz;
                sProperties[slot][E_PROP_GARAGE_A] = ga;
                Internal_RefreshVisuals(dbId);
            }
        }
        cache_delete(propCache);
    }

    if (Iter_Count(PropertyIter) == 0)
    {
        Internal_SeedBuiltinProperties();
        printf("%s [Entities/Properties] The properties table was empty: seeded built-in registry.",
            SERVER_LOG_PREFIX);
    }
    return 1;
}

// =============================================================================
//  4. PUBLIC REAL ESTATE API (Properties_*)
// =============================================================================

stock Properties_GetNearestProperty(playerid, Float:radius, &property_db_id)
{
    property_db_id = 0;
    if (!IsPlayerConnected(playerid))
    {
        return -1;
    }

    new Float:px, Float:py, Float:pz;
    GetPlayerPos(playerid, px, py, pz);

    new bestSlot = -1;
    new Float:bestDistance = radius + 0.001;

    foreach (new slot : PropertyIter)
    {
        if (!sProperties[slot][E_PROP_VALID])
        {
            continue;
        }
        new const Float:dist = Utils_GetDistance3D(px, py, pz,
            sProperties[slot][E_PROP_EXT_X],
            sProperties[slot][E_PROP_EXT_Y],
            sProperties[slot][E_PROP_EXT_Z]);
        if (dist <= bestDistance)
        {
            bestDistance = dist;
            bestSlot = slot;
        }
    }

    if (bestSlot >= 0)
    {
        property_db_id = sProperties[bestSlot][E_PROP_DB_ID];
    }
    return bestSlot;
}

public bool:Properties_GetExteriorPos(property_db_id, &Float:x, &Float:y, &Float:z, &Float:a)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        x = 0.0;
        y = 0.0;
        z = 0.0;
        a = 0.0;
        return false;
    }
    x = sProperties[slot][E_PROP_EXT_X];
    y = sProperties[slot][E_PROP_EXT_Y];
    z = sProperties[slot][E_PROP_EXT_Z];
    a = sProperties[slot][E_PROP_EXT_A];
    return true;
}

public bool:Properties_GetGarageSpawnPos(property_db_id, &Float:x, &Float:y, &Float:z, &Float:a)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        x = 0.0;
        y = 0.0;
        z = 0.0;
        a = 0.0;
        return false;
    }
    if (sProperties[slot][E_PROP_GARAGE_X] != 0.0 || sProperties[slot][E_PROP_GARAGE_Y] != 0.0)
    {
        x = sProperties[slot][E_PROP_GARAGE_X];
        y = sProperties[slot][E_PROP_GARAGE_Y];
        z = sProperties[slot][E_PROP_GARAGE_Z];
        a = sProperties[slot][E_PROP_GARAGE_A];
        return true;
    }
    x = sProperties[slot][E_PROP_EXT_X] + 3.0;
    y = sProperties[slot][E_PROP_EXT_Y] + 3.0;
    z = sProperties[slot][E_PROP_EXT_Z];
    a = sProperties[slot][E_PROP_EXT_A];
    return true;
}

stock bool:Properties_GetInteriorPos(property_db_id, &Float:x, &Float:y, &Float:z, &interior, &virtual_world)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        x = 0.0;
        y = 0.0;
        z = 0.0;
        interior = 0;
        virtual_world = 0;
        return false;
    }
    x = sProperties[slot][E_PROP_INT_X];
    y = sProperties[slot][E_PROP_INT_Y];
    z = sProperties[slot][E_PROP_INT_Z];
    interior = sProperties[slot][E_PROP_INTERIOR_ID];
    virtual_world = sProperties[slot][E_PROP_VIRTUAL_WORLD];
    return true;
}

stock bool:Properties_PlayerHasKey(playerid, property_db_id)
{
    if (!Character_IsLoaded(playerid))
    {
        return false;
    }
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
            if (Storage_GetItemDefId(itemSlot) == ITEM_ID_PHYSICAL_KEYS &&
                Storage_GetItemMetaInt2(itemSlot) == property_db_id)
            {
                return true;
            }
            itemSlot = Storage_GetNextItemSlot(itemSlot);
        }
    }
    return false;
}

stock bool:Properties_IsOwner(playerid, property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0 || !Character_IsLoaded(playerid))
    {
        return false;
    }
    if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_PRIVATE &&
        sProperties[slot][E_PROP_OWNER_CHAR_ID] == Character_GetId(playerid))
    {
        return true;
    }
    if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_ORG_OWNED &&
        sProperties[slot][E_PROP_OWNER_ORG_ID] > 0 &&
        Character_GetOrgId(playerid) == sProperties[slot][E_PROP_OWNER_ORG_ID] &&
        Organizations_CanUseOrgProperty(playerid, sProperties[slot][E_PROP_OWNER_ORG_ID]))
    {
        return true;
    }
    return false;
}

stock bool:Properties_IsOrgMemberAccess(playerid, property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0 || !Character_IsLoaded(playerid))
    {
        return false;
    }
    if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_ORG_OWNED &&
        sProperties[slot][E_PROP_OWNER_ORG_ID] > 0 &&
        Character_GetOrgId(playerid) == sProperties[slot][E_PROP_OWNER_ORG_ID])
    {
        return true;
    }
    return false;
}

stock bool:Properties_IsPlayerInsideOrgProperty(playerid, org_db_id)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || org_db_id <= 0)
    {
        return false;
    }
    new const propDbId = sPropertyInsideDbId[playerid];
    if (propDbId <= 0)
    {
        return false;
    }
    new const slot = Properties_FindByDbId(propDbId);
    if (slot < 0)
    {
        return false;
    }
    return (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_ORG_OWNED &&
            sProperties[slot][E_PROP_OWNER_ORG_ID] == org_db_id);
}

public bool:Properties_GetNearestOwnedGarage(playerid, &property_db_id, &capacity)
{
    property_db_id = 0;
    capacity = 0;
    if (!Character_IsLoaded(playerid))
    {
        return false;
    }

    new nearestDbId = 0;
    new const nearestSlot = Properties_GetNearestProperty(playerid, PROPERTY_GARAGE_RADIUS, nearestDbId);
    if (nearestSlot < 0)
    {
        return false;
    }
    if (sProperties[nearestSlot][E_PROP_GARAGE_CAPACITY] <= 0)
    {
        return false;
    }
    if (!Properties_IsOwner(playerid, nearestDbId) && !Properties_IsOrgMemberAccess(playerid, nearestDbId))
    {
        return false;
    }

    property_db_id = nearestDbId;
    capacity = sProperties[nearestSlot][E_PROP_GARAGE_CAPACITY];
    return true;
}

static stock bool:Internal_PlayerHasPropertyKeyOrOwner(playerid, property_db_id)
{
    return (Properties_IsOwner(playerid, property_db_id) ||
            Properties_IsOrgMemberAccess(playerid, property_db_id) ||
            Properties_PlayerHasKey(playerid, property_db_id));
}

static stock bool:Internal_CommandAllowed(playerid)
{
    new const nowTick = GetTickCount();
    if ((nowTick - sPropertyLastCommandTick[playerid]) < PROPERTY_COMMAND_COOLDOWN_MS)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING,
            "Not so fast: wait for the previous operation to complete.");
        return false;
    }
    sPropertyLastCommandTick[playerid] = nowTick;
    return true;
}

static stock Internal_IssuePropertyKey(playerid, property_db_id)
{
    new const layer1 = Character_GetLayer1Slot(playerid);
    new const layer2 = Character_GetLayer2Slot(playerid);
    new targetStorage = Storage_IsValidSlot(layer1) ? layer1 : layer2;
    if (!Storage_IsValidSlot(targetStorage))
    {
        return false;
    }

    new keyMeta[64];
    format(keyMeta, sizeof(keyMeta), "PROPERTY-%d", property_db_id);
    new outItem = INVALID_STORAGE_ITEM_SLOT;
    new E_STORAGE_RESULT:result = Storage_AddItem(
        targetStorage,
        ITEM_ID_PHYSICAL_KEYS,
        1,
        0,
        100.0,
        0,
        property_db_id,
        keyMeta,
        outItem);

    if (result != STORAGE_RES_OK && Storage_IsValidSlot(layer2) && targetStorage != layer2)
    {
        result = Storage_AddItem(
            layer2,
            ITEM_ID_PHYSICAL_KEYS,
            1,
            0,
            100.0,
            0,
            property_db_id,
            keyMeta,
            outItem);
    }
    return (result == STORAGE_RES_OK);
}

static stock Internal_UpdatePropertyDb(slot)
{
    if (slot < 0 || slot >= MAX_PROPERTIES || !sProperties[slot][E_PROP_VALID] || !DB_IsConnected())
    {
        return 0;
    }

    new typeStr[24], ownershipStr[24], ownerCharSql[16], ownerOrgSql[16];
    Internal_GetTypeString(sProperties[slot][E_PROP_TYPE], typeStr, sizeof(typeStr));
    Internal_GetOwnershipString(sProperties[slot][E_PROP_OWNERSHIP], ownershipStr, sizeof(ownershipStr));
    if (sProperties[slot][E_PROP_OWNER_CHAR_ID] > 0)
        format(ownerCharSql, sizeof(ownerCharSql), "%d", sProperties[slot][E_PROP_OWNER_CHAR_ID]);
    else
        format(ownerCharSql, sizeof(ownerCharSql), "NULL");
    if (sProperties[slot][E_PROP_OWNER_ORG_ID] > 0)
        format(ownerOrgSql, sizeof(ownerOrgSql), "%d", sProperties[slot][E_PROP_OWNER_ORG_ID]);
    else
        format(ownerOrgSql, sizeof(ownerOrgSql), "NULL");

    new query[1152];
    if (sPropertiesExtendedSchema)
    {
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `properties` SET `name` = '%e', `prop_type` = '%e', `ownership` = '%e', `owner_char_id` = %s, `owner_org_id` = %s, `purchase_price_usd` = %d, `rent_per_day_usd` = %d, `utility_debt_usd` = %d, `utilities_active` = %d, `lock_level` = %d, `is_locked` = %d, `garage_capacity` = %d, `ext_x` = %.3f, `ext_y` = %.3f, `ext_z` = %.3f, `int_x` = %.3f, `int_y` = %.3f, `int_z` = %.3f, `interior_id` = %d, `virtual_world` = %d, `preset_id` = %d, `garage_x` = %.3f, `garage_y` = %.3f, `garage_z` = %.3f, `garage_a` = %.3f WHERE `id` = %d;",
            sProperties[slot][E_PROP_NAME],
            typeStr,
            ownershipStr,
            ownerCharSql,
            ownerOrgSql,
            sProperties[slot][E_PROP_PRICE_USD],
            sProperties[slot][E_PROP_RENT_PER_DAY_USD],
            sProperties[slot][E_PROP_UTILITY_DEBT_USD],
            sProperties[slot][E_PROP_UTILITIES_ACTIVE] ? 1 : 0,
            sProperties[slot][E_PROP_LOCK_LEVEL],
            sProperties[slot][E_PROP_IS_LOCKED] ? 1 : 0,
            sProperties[slot][E_PROP_GARAGE_CAPACITY],
            sProperties[slot][E_PROP_EXT_X],
            sProperties[slot][E_PROP_EXT_Y],
            sProperties[slot][E_PROP_EXT_Z],
            sProperties[slot][E_PROP_INT_X],
            sProperties[slot][E_PROP_INT_Y],
            sProperties[slot][E_PROP_INT_Z],
            sProperties[slot][E_PROP_INTERIOR_ID],
            sProperties[slot][E_PROP_VIRTUAL_WORLD],
            sProperties[slot][E_PROP_PRESET_ID],
            sProperties[slot][E_PROP_GARAGE_X],
            sProperties[slot][E_PROP_GARAGE_Y],
            sProperties[slot][E_PROP_GARAGE_Z],
            sProperties[slot][E_PROP_GARAGE_A],
            sProperties[slot][E_PROP_DB_ID]);
    }
    else
    {
        mysql_format(gMySQL, query, sizeof(query),
            "UPDATE `properties` SET `prop_type` = '%e', `ownership` = '%e', `owner_char_id` = %s, `owner_org_id` = %s, `purchase_price_usd` = %d, `rent_per_day_usd` = %d, `utility_debt_usd` = %d, `utilities_active` = %d, `lock_level` = %d, `is_locked` = %d, `garage_capacity` = %d, `ext_x` = %.3f, `ext_y` = %.3f, `ext_z` = %.3f, `int_x` = %.3f, `int_y` = %.3f, `int_z` = %.3f, `interior_id` = %d, `virtual_world` = %d WHERE `id` = %d;",
            typeStr,
            ownershipStr,
            ownerCharSql,
            ownerOrgSql,
            sProperties[slot][E_PROP_PRICE_USD],
            sProperties[slot][E_PROP_RENT_PER_DAY_USD],
            sProperties[slot][E_PROP_UTILITY_DEBT_USD],
            sProperties[slot][E_PROP_UTILITIES_ACTIVE] ? 1 : 0,
            sProperties[slot][E_PROP_LOCK_LEVEL],
            sProperties[slot][E_PROP_IS_LOCKED] ? 1 : 0,
            sProperties[slot][E_PROP_GARAGE_CAPACITY],
            sProperties[slot][E_PROP_EXT_X],
            sProperties[slot][E_PROP_EXT_Y],
            sProperties[slot][E_PROP_EXT_Z],
            sProperties[slot][E_PROP_INT_X],
            sProperties[slot][E_PROP_INT_Y],
            sProperties[slot][E_PROP_INT_Z],
            sProperties[slot][E_PROP_INTERIOR_ID],
            sProperties[slot][E_PROP_VIRTUAL_WORLD],
            sProperties[slot][E_PROP_DB_ID]);
    }
    mysql_tquery(gMySQL, query);
    return 1;
}

static stock Internal_OpenPropertyMenu(playerid, property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "The property was not found.");
        return 0;
    }

    new count = 0;
    new body[1024];
    body[0] = '\0';

    if (sPropertyInsideDbId[playerid] == property_db_id)
    {
        strcat(body, "Property Information\n", sizeof(body));
        sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_INFO;
        strcat(body, "Open Property Storage\n", sizeof(body));
        sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_STORAGE;
        strcat(body, "Pay Utility Bills\n", sizeof(body));
        sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_PAY_UTILS;
        strcat(body, "Lock / Unlock Door\n", sizeof(body));
        sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_LOCK;
        if (sProperties[slot][E_PROP_GARAGE_CAPACITY] > 0)
        {
            strcat(body, "Garage Management (/vpark, /vunpark)\n", sizeof(body));
            sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_GARAGE;
        }
        strcat(body, "Exit Outside\n", sizeof(body));
        sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_EXIT;
    }
    else
    {
        strcat(body, "Property Information\n", sizeof(body));
        sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_INFO;
        strcat(body, "Enter Property\n", sizeof(body));
        sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_ENTER;
        if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_STATE_FOR_SALE)
        {
            strcat(body, "Purchase Property\n", sizeof(body));
            sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_BUY;
        }
        else if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_STATE_FOR_RENT)
        {
            strcat(body, "Rent Property\n", sizeof(body));
            sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_RENT;
        }
        strcat(body, "Check Door Lock Status\n", sizeof(body));
        sPropertyMenuAction[playerid][count++] = PROPERTY_MENU_LOCK;
    }

    sPropertyMenuActionCount[playerid] = count;
    sPropertyPendingDbId[playerid] = property_db_id;

    new typeName[PROPERTY_TYPE_NAME_LEN], caption[160];
    Properties_GetTypeTitleRu(sProperties[slot][E_PROP_TYPE], typeName, sizeof(typeName));
    format(caption, sizeof(caption),
        "{FFC800}%s #%d {FFFFFF}| %s", typeName, property_db_id, sProperties[slot][E_PROP_NAME]);

    ShowPlayerDialog(playerid, DIALOG_PROPERTY_MAIN, DIALOG_STYLE_LIST, caption, body,
        "Select", "Close");
    return 1;
}

static stock Internal_ShowPropertyInfo(playerid, property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }

    new typeName[PROPERTY_TYPE_NAME_LEN], presetName[48], priceStr[32], rentStr[32], debtStr[32], ownerText[96];
    Properties_GetTypeTitleRu(sProperties[slot][E_PROP_TYPE], typeName, sizeof(typeName));
    Internal_GetPresetName(sProperties[slot][E_PROP_PRESET_ID], presetName, sizeof(presetName));
    Utils_FormatMoney(sProperties[slot][E_PROP_PRICE_USD], priceStr);
    Utils_FormatMoney(sProperties[slot][E_PROP_RENT_PER_DAY_USD], rentStr);
    Utils_FormatMoney(sProperties[slot][E_PROP_UTILITY_DEBT_USD], debtStr);

    if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_ORG_OWNED)
    {
        new orgName[64];
        Organizations_CopyName(sProperties[slot][E_PROP_OWNER_ORG_ID], orgName, sizeof(orgName));
        if (orgName[0] == EOS)
            format(ownerText, sizeof(ownerText), "Organization #%d", sProperties[slot][E_PROP_OWNER_ORG_ID]);
        else
            format(ownerText, sizeof(ownerText), "Organization: %s (#%d)", orgName, sProperties[slot][E_PROP_OWNER_ORG_ID]);
    }
    else if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_PRIVATE)
    {
        if (sProperties[slot][E_PROP_IS_RENTED])
            format(ownerText, sizeof(ownerText), "Rented by Character #%d", sProperties[slot][E_PROP_OWNER_CHAR_ID]);
        else
            format(ownerText, sizeof(ownerText), "Owned by Character #%d", sProperties[slot][E_PROP_OWNER_CHAR_ID]);
    }
    else if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_STATE_FOR_RENT)
    {
        format(ownerText, sizeof(ownerText), "State Lease (Available for Rent)");
    }
    else
    {
        format(ownerText, sizeof(ownerText), "State Sale (Available for Purchase)");
    }

    new body[1024];
    format(body, sizeof(body),
        "{FFC800}Title / Address:{FFFFFF} %s\n" \
        "{FFC800}Property Type:{FFFFFF} %s\n" \
        "{FFC800}Interior Preset:{FFFFFF} #%d (%s | Int %d | VW %d)\n" \
        "{FFC800}Ownership Status:{FFFFFF} %s\n" \
        "{FFC800}Purchase Price:{FFFFFF} %s\n" \
        "{FFC800}Daily Rent:{FFFFFF} %s\n" \
        "{FFC800}Utility Debt:{FFFFFF} %s\n" \
        "{FFC800}Utilities:{FFFFFF} %s\n" \
        "{FFC800}Door Lock:{FFFFFF} Level %d (%s)\n" \
        "{FFC800}Garage Capacity:{FFFFFF} %d vehicle(s)\n" \
        "{FFC800}Exterior Coordinates:{FFFFFF} %.1f, %.1f, %.1f",
        sProperties[slot][E_PROP_NAME],
        typeName,
        sProperties[slot][E_PROP_PRESET_ID],
        presetName,
        sProperties[slot][E_PROP_INTERIOR_ID],
        sProperties[slot][E_PROP_VIRTUAL_WORLD],
        ownerText,
        priceStr,
        rentStr,
        debtStr,
        sProperties[slot][E_PROP_UTILITIES_ACTIVE] ? ("Active") : ("Disconnected for non-payment"),
        sProperties[slot][E_PROP_LOCK_LEVEL],
        sProperties[slot][E_PROP_IS_LOCKED] ? ("Locked") : ("Unlocked"),
        sProperties[slot][E_PROP_GARAGE_CAPACITY],
        sProperties[slot][E_PROP_EXT_X],
        sProperties[slot][E_PROP_EXT_Y],
        sProperties[slot][E_PROP_EXT_Z]);

    ShowPlayerDialog(playerid, DIALOG_PROPERTY_INFO, DIALOG_STYLE_MSGBOX,
        "{FFC800}Property Information", body, "Back", "Close");
    return 1;
}

static stock bool:Internal_PlayerCanAfford(playerid, amount)
{
    if (Banking_GetBalance(playerid) >= amount)
    {
        return true;
    }
    return (Character_GetPhysicalCashUsd(playerid) >= amount);
}

static stock bool:Internal_ChargePlayer(playerid, amount, const reason[])
{
    if (amount <= 0)
    {
        return true;
    }
    if (Banking_DebitAccount(playerid, amount, reason))
    {
        return true;
    }
    return Character_RemovePhysicalCashUsd(playerid, amount);
}

static stock Internal_AcquireProperty(playerid, property_db_id, bool:rent)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }
    if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_PRIVATE ||
        sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_ORG_OWNED)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "This property is already owned.");
        return 0;
    }

    new cost = rent ? sProperties[slot][E_PROP_RENT_PER_DAY_USD] : sProperties[slot][E_PROP_PRICE_USD];
    if (!rent &&
        (sProperties[slot][E_PROP_TYPE] == PROPERTY_TYPE_COMMERCIAL ||
         sProperties[slot][E_PROP_TYPE] == PROPERTY_TYPE_WAREHOUSE) &&
        Roles_HasPerk(Character_GetRoleId(playerid), PERK_CORP_DISCOUNT_25))
    {
        cost = cost - ((cost * 25) / 100);
    }
    if (cost <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "The price of this property has not been configured.");
        return 0;
    }
    if (!Internal_PlayerCanAfford(playerid, cost))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Insufficient funds to complete the real estate transaction.");
        return 0;
    }
    if (!Internal_ChargePlayer(playerid, cost, "Buying or renting property"))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Failed to process payment for the transaction.");
        return 0;
    }

    sProperties[slot][E_PROP_OWNERSHIP] = PROPERTY_OWN_PRIVATE;
    sProperties[slot][E_PROP_OWNER_CHAR_ID] = Character_GetId(playerid);
    sProperties[slot][E_PROP_OWNER_ORG_ID] = 0;
    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = 0;
    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
    sProperties[slot][E_PROP_IS_RENTED] = rent;
    sProperties[slot][E_PROP_IS_LOCKED] = false;
    Internal_UpdatePropertyDb(slot);
    Internal_RefreshVisuals(property_db_id);
    Internal_IssuePropertyKey(playerid, property_db_id);

    new typeName[PROPERTY_TYPE_NAME_LEN], costStr[32], msg[256];
    Properties_GetTypeTitleRu(sProperties[slot][E_PROP_TYPE], typeName, sizeof(typeName));
    Utils_FormatMoney(cost, costStr);
    format(msg, sizeof(msg),
        "Transaction complete: %s #%d %s for %s. Physical keys have been placed in your inventory.",
        typeName, property_db_id, rent ? ("rented") : ("purchased"), costStr);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    Audit_Log(Character_GetId(playerid),
        rent ? "PROPERTY_RENT" : "PROPERTY_BUY",
        "BANK", "PROPERTY", 0, cost,
        rent ? "Renting a property" : "Purchasing a property");
    return 1;
}

static stock Internal_EnterProperty(playerid, property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }
    if (sProperties[slot][E_PROP_IS_LOCKED] && !Internal_PlayerHasPropertyKeyOrOwner(playerid, property_db_id))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "The door is locked. You need a key, lockpicking (/lockpick), or breaching (/kickdoor).");
        return 0;
    }

    sPropertyInsideDbId[playerid] = property_db_id;
    SetPlayerInterior(playerid, sProperties[slot][E_PROP_INTERIOR_ID]);
    SetPlayerVirtualWorld(playerid, sProperties[slot][E_PROP_VIRTUAL_WORLD]);
    Utils_SetPlayerPos(playerid,
        sProperties[slot][E_PROP_INT_X],
        sProperties[slot][E_PROP_INT_Y],
        sProperties[slot][E_PROP_INT_Z]);
    SetCameraBehindPlayer(playerid);

    new typeName[PROPERTY_TYPE_NAME_LEN], msg[192];
    Properties_GetTypeTitleRu(sProperties[slot][E_PROP_TYPE], typeName, sizeof(typeName));
    format(msg, sizeof(msg), "You entered \"%s\" (%s #%d).",
        sProperties[slot][E_PROP_NAME], typeName, property_db_id);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);
    return 1;
}

static stock Internal_ExitProperty(playerid)
{
    new const propertyDbId = sPropertyInsideDbId[playerid];
    if (propertyDbId <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "You are not inside a property.");
        return 0;
    }
    new const slot = Properties_FindByDbId(propertyDbId);
    if (slot < 0)
    {
        sPropertyInsideDbId[playerid] = 0;
        return 0;
    }

    SetPlayerInterior(playerid, 0);
    SetPlayerVirtualWorld(playerid, 0);
    Utils_SetPlayerPos(playerid,
        sProperties[slot][E_PROP_EXT_X],
        sProperties[slot][E_PROP_EXT_Y],
        sProperties[slot][E_PROP_EXT_Z]);
    SetCameraBehindPlayer(playerid);
    sPropertyInsideDbId[playerid] = 0;
    SendClientMessage(playerid, COLOR_UI_INFO, "You stepped outside.");
    return 1;
}

static stock Internal_OpenPropertyStorage(playerid, property_db_id)
{
    if (sPropertyInsideDbId[playerid] != property_db_id)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Property storage is only accessible from inside the interior.");
        return 0;
    }
    if (!Internal_PlayerHasPropertyKeyOrOwner(playerid, property_db_id))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "You do not have access to this property's storage.");
        return 0;
    }

    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }
    new storageSlot = sProperties[slot][E_PROP_STORAGE_SLOT];
    if (!Storage_IsValidSlot(storageSlot))
    {
        storageSlot = Storage_FindByDbId(sProperties[slot][E_PROP_STORAGE_DB_ID]);
        sProperties[slot][E_PROP_STORAGE_SLOT] = storageSlot;
    }
    if (!Storage_IsValidSlot(storageSlot))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Property storage is unavailable.");
        return 0;
    }

    Dialogs_OpenExternalContainer(playerid, storageSlot);
    return 1;
}

static stock Internal_PayUtilities(playerid, property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }
    if (!Internal_PlayerHasPropertyKeyOrOwner(playerid, property_db_id))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Only the owner, tenant, or faction member can pay utility bills.");
        return 0;
    }

    new const debt = sProperties[slot][E_PROP_UTILITY_DEBT_USD];
    if (debt <= 0)
    {
        SendClientMessage(playerid, COLOR_UI_INFO, "There is no outstanding utility debt.");
        if (!sProperties[slot][E_PROP_UTILITIES_ACTIVE])
        {
            sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
            Internal_UpdatePropertyDb(slot);
            SendClientMessage(playerid, COLOR_UI_SUCCESS, "Utilities have been reconnected.");
        }
        return 1;
    }
    if (!Internal_PlayerCanAfford(playerid, debt))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Insufficient funds to pay off the utility debt.");
        return 0;
    }
    if (!Internal_ChargePlayer(playerid, debt, "Payment of utilities"))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Failed to pay utility bills.");
        return 0;
    }

    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = 0;
    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
    Internal_UpdatePropertyDb(slot);

    new debtStr[32], msg[192];
    Utils_FormatMoney(debt, debtStr);
    format(msg, sizeof(msg), "Utility debt of %s has been paid in full. Utilities are active.", debtStr);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    Audit_Log(Character_GetId(playerid), "PROPERTY_UTILITIES", "BANK", "PROPERTY", 0, debt,
        "Payment of utilities for the property");
    return 1;
}

static stock Internal_ConfiscateProperty(slot)
{
    if (slot < 0 || slot >= MAX_PROPERTIES || !sProperties[slot][E_PROP_VALID])
    {
        return 0;
    }

    new const oldOwner = sProperties[slot][E_PROP_OWNER_CHAR_ID];
    new const propertyDbId = sProperties[slot][E_PROP_DB_ID];
    new Float:gx, Float:gy, Float:gz, Float:ga;
    Properties_GetGarageSpawnPos(propertyDbId, gx, gy, gz, ga);
    Vehicle_ReleaseGarage(propertyDbId, gx, gy, gz, ga);

    sProperties[slot][E_PROP_OWNERSHIP] = (sProperties[slot][E_PROP_RENT_PER_DAY_USD] > 0)
        ? PROPERTY_OWN_STATE_FOR_RENT
        : PROPERTY_OWN_STATE_FOR_SALE;
    sProperties[slot][E_PROP_OWNER_CHAR_ID] = 0;
    sProperties[slot][E_PROP_OWNER_ORG_ID] = 0;
    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = 0;
    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
    sProperties[slot][E_PROP_IS_LOCKED] = true;
    sProperties[slot][E_PROP_IS_RENTED] = false;
    Internal_UpdatePropertyDb(slot);
    Internal_RefreshVisuals(propertyDbId);

    foreach (new playerid : Player)
    {
        if (Character_IsLoaded(playerid) && Character_GetId(playerid) == oldOwner)
        {
            SendClientMessage(playerid, COLOR_UI_ERROR,
                "Your property has been repossessed by the state due to unpaid utility bills.");
            break;
        }
    }

    Audit_Log(oldOwner, "PROPERTY_CONFISCATE", "PROPERTY", "STATE", 0, 0,
        "State confiscation of a property for unpaid utility debt");
    return 1;
}

// =============================================================================
//  5. ADMINISTRATIVE REAL ESTATE MANAGEMENT & IN-GAME CONSTRUCTOR (Phase 10 & 13)
// =============================================================================

stock Properties_GetOwnerCharId(property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }
    return sProperties[slot][E_PROP_OWNER_CHAR_ID];
}

stock E_PROPERTY_TYPE:Properties_GetType(property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return PROPERTY_TYPE_TRAILER;
    }
    return sProperties[slot][E_PROP_TYPE];
}

stock E_PROPERTY_OWNERSHIP:Properties_GetOwnership(property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return PROPERTY_OWN_STATE_FOR_SALE;
    }
    return sProperties[slot][E_PROP_OWNERSHIP];
}

stock Properties_GetOwnerOrgId(property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }
    return sProperties[slot][E_PROP_OWNER_ORG_ID];
}

stock Properties_GetTypeNameRu(property_db_id, output[], len = sizeof(output))
{
    output[0] = EOS;
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return 0;
    }
    return Properties_GetTypeTitleRu(sProperties[slot][E_PROP_TYPE], output, len);
}

stock bool:Properties_AdminAssign(property_db_id, owner_char_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0 || owner_char_id <= 0)
    {
        return false;
    }

    sProperties[slot][E_PROP_OWNERSHIP] = PROPERTY_OWN_PRIVATE;
    sProperties[slot][E_PROP_OWNER_CHAR_ID] = owner_char_id;
    sProperties[slot][E_PROP_OWNER_ORG_ID] = 0;
    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = 0;
    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
    sProperties[slot][E_PROP_IS_RENTED] = false;
    sProperties[slot][E_PROP_IS_LOCKED] = false;
    Internal_UpdatePropertyDb(slot);
    Internal_RefreshVisuals(property_db_id);

    foreach (new playerid : Player)
    {
        if (Character_IsLoaded(playerid) && Character_GetId(playerid) == owner_char_id)
        {
            Internal_IssuePropertyKey(playerid, property_db_id);
            break;
        }
    }
    return true;
}

stock bool:Properties_AdminAssignOrg(property_db_id, owner_org_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0 || owner_org_id <= 0 || !Organizations_IsValidId(owner_org_id))
    {
        return false;
    }

    sProperties[slot][E_PROP_OWNERSHIP] = PROPERTY_OWN_ORG_OWNED;
    sProperties[slot][E_PROP_OWNER_CHAR_ID] = 0;
    sProperties[slot][E_PROP_OWNER_ORG_ID] = owner_org_id;
    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = 0;
    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
    sProperties[slot][E_PROP_IS_RENTED] = false;
    sProperties[slot][E_PROP_IS_LOCKED] = false;
    Internal_UpdatePropertyDb(slot);
    Internal_RefreshVisuals(property_db_id);
    return true;
}

stock bool:Properties_AdminClear(property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        return false;
    }

    new Float:gx, Float:gy, Float:gz, Float:ga;
    Properties_GetGarageSpawnPos(property_db_id, gx, gy, gz, ga);
    Vehicle_ReleaseGarage(property_db_id, gx, gy, gz, ga);

    sProperties[slot][E_PROP_OWNERSHIP] = (sProperties[slot][E_PROP_RENT_PER_DAY_USD] > 0)
        ? PROPERTY_OWN_STATE_FOR_RENT
        : PROPERTY_OWN_STATE_FOR_SALE;
    sProperties[slot][E_PROP_OWNER_CHAR_ID] = 0;
    sProperties[slot][E_PROP_OWNER_ORG_ID] = 0;
    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = 0;
    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
    sProperties[slot][E_PROP_IS_LOCKED] = true;
    sProperties[slot][E_PROP_IS_RENTED] = false;
    Internal_UpdatePropertyDb(slot);
    Internal_RefreshVisuals(property_db_id);
    return true;
}

stock Properties_GetNearestDbId(playerid, Float:radius)
{
    new propertyDbId = 0;
    if (Properties_GetNearestProperty(playerid, radius, propertyDbId) >= 0)
    {
        return propertyDbId;
    }
    return 0;
}

static stock Internal_ResetBuilder(playerid)
{
    sPropBuilder[playerid][E_PB_ACTIVE] = false;
    sPropBuilder[playerid][E_PB_EDIT_MODE] = false;
    sPropBuilder[playerid][E_PB_EDIT_DB_ID] = 0;
    format(sPropBuilder[playerid][E_PB_NAME], PROPERTY_ADDRESS_LEN, "Suburban Residence");
    sPropBuilder[playerid][E_PB_TYPE] = PROPERTY_TYPE_HOUSE;
    sPropBuilder[playerid][E_PB_OWNERSHIP] = PROPERTY_OWN_STATE_FOR_SALE;
    sPropBuilder[playerid][E_PB_OWNER_CHAR_ID] = 0;
    sPropBuilder[playerid][E_PB_OWNER_ORG_ID] = 0;
    sPropBuilder[playerid][E_PB_PRESET_ID] = 7;
    sPropBuilder[playerid][E_PB_PRICE_USD] = 250000;
    sPropBuilder[playerid][E_PB_RENT_USD] = 0;
    sPropBuilder[playerid][E_PB_WEIGHT_G] = PROPERTY_STORAGE_HOUSE_WEIGHT_G;
    sPropBuilder[playerid][E_PB_VOLUME_ML] = PROPERTY_STORAGE_HOUSE_VOLUME_ML;
    sPropBuilder[playerid][E_PB_LOCK_LEVEL] = 2;
    sPropBuilder[playerid][E_PB_GARAGE_CAP] = 2;
    sPropBuilder[playerid][E_PB_EXT_X] = 0.0;
    sPropBuilder[playerid][E_PB_EXT_Y] = 0.0;
    sPropBuilder[playerid][E_PB_EXT_Z] = 0.0;
    sPropBuilder[playerid][E_PB_EXT_A] = 0.0;
    sPropBuilder[playerid][E_PB_GARAGE_X] = 0.0;
    sPropBuilder[playerid][E_PB_GARAGE_Y] = 0.0;
    sPropBuilder[playerid][E_PB_GARAGE_Z] = 0.0;
    sPropBuilder[playerid][E_PB_GARAGE_A] = 0.0;
    sPropBuilder[playerid][E_PB_PREVIEWING] = false;
    return 1;
}

static stock Internal_EndPreviewIfActive(playerid)
{
    if (!sPropBuilder[playerid][E_PB_PREVIEWING])
    {
        return 0;
    }
    sPropBuilder[playerid][E_PB_PREVIEWING] = false;
    if (IsPlayerConnected(playerid))
    {
        SetPlayerInterior(playerid, sPropBuilder[playerid][E_PB_SAVED_INT]);
        SetPlayerVirtualWorld(playerid, sPropBuilder[playerid][E_PB_SAVED_VW]);
        Utils_SetPlayerPos(playerid,
            sPropBuilder[playerid][E_PB_SAVED_X],
            sPropBuilder[playerid][E_PB_SAVED_Y],
            sPropBuilder[playerid][E_PB_SAVED_Z]);
        SetCameraBehindPlayer(playerid);
        SendClientMessage(playerid, COLOR_UI_INFO,
            "[Property Constructor]: Returned to your exterior position from interior preview.");
    }
    return 1;
}

static stock Internal_StartPresetPreview(playerid)
{
    if (!sPropBuilder[playerid][E_PB_PREVIEWING])
    {
        GetPlayerPos(playerid,
            sPropBuilder[playerid][E_PB_SAVED_X],
            sPropBuilder[playerid][E_PB_SAVED_Y],
            sPropBuilder[playerid][E_PB_SAVED_Z]);
        sPropBuilder[playerid][E_PB_SAVED_INT] = GetPlayerInterior(playerid);
        sPropBuilder[playerid][E_PB_SAVED_VW] = GetPlayerVirtualWorld(playerid);
        sPropBuilder[playerid][E_PB_PREVIEWING] = true;
    }

    new interiorId = 0;
    new Float:intX, Float:intY, Float:intZ;
    Internal_GetPresetCoords(sPropBuilder[playerid][E_PB_PRESET_ID], interiorId, intX, intY, intZ);

    SetPlayerInterior(playerid, interiorId);
    SetPlayerVirtualWorld(playerid, PROPERTY_PREVIEW_VW_BASE + playerid);
    Utils_SetPlayerPos(playerid, intX, intY, intZ);
    SetCameraBehindPlayer(playerid);

    new presetName[48], msg[192];
    Internal_GetPresetName(sPropBuilder[playerid][E_PB_PRESET_ID], presetName, sizeof(presetName));
    format(msg, sizeof(msg),
        "[Preview]: Viewing preset #%d (%s | Int %d). Run /createprop or /editprop to return & continue.",
        sPropBuilder[playerid][E_PB_PRESET_ID], presetName, interiorId);
    SendClientMessage(playerid, COLOR_UI_INFO, msg);
    return 1;
}

static stock Internal_ShowBuilderDialog(playerid)
{
    if (!sPropBuilder[playerid][E_PB_ACTIVE])
    {
        return 0;
    }

    new typeName[PROPERTY_TYPE_NAME_LEN], ownStr[64], presetName[48], priceStr[32], rentStr[32], garageStr[64];
    Properties_GetTypeTitleRu(sPropBuilder[playerid][E_PB_TYPE], typeName, sizeof(typeName));
    Internal_GetPresetName(sPropBuilder[playerid][E_PB_PRESET_ID], presetName, sizeof(presetName));
    Utils_FormatMoney(sPropBuilder[playerid][E_PB_PRICE_USD], priceStr);
    Utils_FormatMoney(sPropBuilder[playerid][E_PB_RENT_USD], rentStr);

    switch (sPropBuilder[playerid][E_PB_OWNERSHIP])
    {
        case PROPERTY_OWN_STATE_FOR_SALE: format(ownStr, sizeof(ownStr), "STATE_FOR_SALE (Green Pickup 1273)");
        case PROPERTY_OWN_STATE_FOR_RENT: format(ownStr, sizeof(ownStr), "STATE_FOR_RENT (Green Pickup 1273)");
        case PROPERTY_OWN_PRIVATE:        format(ownStr, sizeof(ownStr), "PRIVATE (Char ID #%d | Blue Pickup 1272)", sPropBuilder[playerid][E_PB_OWNER_CHAR_ID]);
        case PROPERTY_OWN_ORG_OWNED:      format(ownStr, sizeof(ownStr), "ORG_OWNED (Org ID #%d | Blue Pickup 1272)", sPropBuilder[playerid][E_PB_OWNER_ORG_ID]);
    }

    if (sPropBuilder[playerid][E_PB_GARAGE_X] != 0.0 || sPropBuilder[playerid][E_PB_GARAGE_Y] != 0.0)
    {
        format(garageStr, sizeof(garageStr), "%d veh (Custom spawn %.1f, %.1f)",
            sPropBuilder[playerid][E_PB_GARAGE_CAP],
            sPropBuilder[playerid][E_PB_GARAGE_X],
            sPropBuilder[playerid][E_PB_GARAGE_Y]);
    }
    else
    {
        format(garageStr, sizeof(garageStr), "%d veh (Default exterior offset)",
            sPropBuilder[playerid][E_PB_GARAGE_CAP]);
    }

    new body[1280];
    if (!sPropBuilder[playerid][E_PB_EDIT_MODE])
    {
        format(body, sizeof(body),
            "Parameter\tCurrent Value\n" \
            "1. Title / Street Address\t%s\n" \
            "2. Property Type\t%s\n" \
            "3. Ownership Mode\t%s\n" \
            "4. Interior Preset (1..22)\t#%d: %s\n" \
            "5. Live Preview Interior\t%s\n" \
            "6. Purchase Price / Daily Rent\tSale: %s | Rent: %s/day\n" \
            "7. Storage Capacity (Weight / Volume)\t%d g (%d kg) / %d mL (%d L)\n" \
            "8. Door Lock Level (0..5)\tLevel %d\n" \
            "9. Garage Capacity & Spawn\t%s\n" \
            "10. Set Garage Spawn to My Position\tCapture current XYZ & angle\n" \
            "{66BB6A}11. [Confirm & Create Property]\tSpawn pickup, storage & save to MySQL",
            sPropBuilder[playerid][E_PB_NAME],
            typeName,
            ownStr,
            sPropBuilder[playerid][E_PB_PRESET_ID], presetName,
            sPropBuilder[playerid][E_PB_PREVIEWING] ? ("Return from Preview") : ("Teleport into Preset"),
            priceStr, rentStr,
            sPropBuilder[playerid][E_PB_WEIGHT_G], sPropBuilder[playerid][E_PB_WEIGHT_G] / 1000,
            sPropBuilder[playerid][E_PB_VOLUME_ML], sPropBuilder[playerid][E_PB_VOLUME_ML] / 1000,
            sPropBuilder[playerid][E_PB_LOCK_LEVEL],
            garageStr);

        ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_MAIN, DIALOG_STYLE_TABLIST_HEADERS,
            "{FFC800}Real Estate Constructor (/createprop)", body, "Select", "Cancel");
    }
    else
    {
        new const propDbId = sPropBuilder[playerid][E_PB_EDIT_DB_ID];
        new const slot = Properties_FindByDbId(propDbId);
        new const bool:utilsActive = (slot >= 0) ? sProperties[slot][E_PROP_UTILITIES_ACTIVE] : true;
        new const debtUsd = (slot >= 0) ? sProperties[slot][E_PROP_UTILITY_DEBT_USD] : 0;

        format(body, sizeof(body),
            "Parameter\tCurrent Value\n" \
            "1. Title / Street Address\t%s\n" \
            "2. Property Type\t%s\n" \
            "3. Ownership Mode\t%s\n" \
            "4. Interior Preset (1..22)\t#%d: %s\n" \
            "5. Live Preview Interior\t%s\n" \
            "6. Purchase Price / Daily Rent\tSale: %s | Rent: %s/day\n" \
            "7. Storage Capacity (Weight / Volume)\t%d g (%d kg) / %d mL (%d L)\n" \
            "8. Door Lock Level (0..5)\tLevel %d\n" \
            "9. Garage Capacity & Spawn\t%s\n" \
            "10. Relocate Exterior Entrance Here\tMove pickup & 3D label to my position\n" \
            "11. Relocate Interior Exit Here\tSet custom interior exit at my position\n" \
            "12. Reset Utility Debt & Reconnect\tDebt: $%d | Active: %s\n" \
            "{EF5350}13. [Delete Property #%d]\tRemove from world & MySQL",
            sPropBuilder[playerid][E_PB_NAME],
            typeName,
            ownStr,
            sPropBuilder[playerid][E_PB_PRESET_ID], presetName,
            sPropBuilder[playerid][E_PB_PREVIEWING] ? ("Return from Preview") : ("Teleport into Preset"),
            priceStr, rentStr,
            sPropBuilder[playerid][E_PB_WEIGHT_G], sPropBuilder[playerid][E_PB_WEIGHT_G] / 1000,
            sPropBuilder[playerid][E_PB_VOLUME_ML], sPropBuilder[playerid][E_PB_VOLUME_ML] / 1000,
            sPropBuilder[playerid][E_PB_LOCK_LEVEL],
            garageStr,
            debtUsd, utilsActive ? ("Yes") : ("No"),
            propDbId);

        new title[128];
        format(title, sizeof(title), "{FFC800}Property Editor (/editprop #%d | VW %d)",
            propDbId, PROPERTY_VIRTUAL_WORLD_BASE + propDbId);
        ShowPlayerDialog(playerid, DIALOG_PROP_EDIT_MAIN, DIALOG_STYLE_TABLIST_HEADERS,
            title, body, "Apply", "Close");
    }
    return 1;
}

static stock Internal_ShowPresetSelector(playerid)
{
    new body[1792];
    body[0] = '\0';
    strcat(body, "#\tInterior Preset Name\tRecommended Type\tInterior ID\n", sizeof(body));

    for (new i = 0; i < MAX_INTERIOR_PRESETS; i++)
    {
        new recType[32], row[128];
        Properties_GetTypeTitleRu(gInteriorPresets[i][E_IP_REC_TYPE], recType, sizeof(recType));
        format(row, sizeof(row), "%d\t%s\t%s\tInt %d\n",
            gInteriorPresets[i][E_IP_ID],
            gInteriorPresets[i][E_IP_NAME],
            recType,
            gInteriorPresets[i][E_IP_INTERIOR_ID]);
        strcat(body, row, sizeof(body));
    }

    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_PRESET, DIALOG_STYLE_TABLIST_HEADERS,
        "{FFC800}Select GTA SA Interior Preset (1..22)", body, "Select", "Back");
    return 1;
}

static stock Internal_SyncEditBuilderToSlot(playerid)
{
    if (!sPropBuilder[playerid][E_PB_EDIT_MODE])
    {
        return 0;
    }
    new const propDbId = sPropBuilder[playerid][E_PB_EDIT_DB_ID];
    new const slot = Properties_FindByDbId(propDbId);
    if (slot < 0)
    {
        return 0;
    }

    format(sProperties[slot][E_PROP_NAME], PROPERTY_ADDRESS_LEN, "%s", sPropBuilder[playerid][E_PB_NAME]);
    sProperties[slot][E_PROP_TYPE] = sPropBuilder[playerid][E_PB_TYPE];
    sProperties[slot][E_PROP_OWNERSHIP] = sPropBuilder[playerid][E_PB_OWNERSHIP];
    sProperties[slot][E_PROP_OWNER_CHAR_ID] = sPropBuilder[playerid][E_PB_OWNER_CHAR_ID];
    sProperties[slot][E_PROP_OWNER_ORG_ID] = sPropBuilder[playerid][E_PB_OWNER_ORG_ID];
    sProperties[slot][E_PROP_PRICE_USD] = sPropBuilder[playerid][E_PB_PRICE_USD];
    sProperties[slot][E_PROP_RENT_PER_DAY_USD] = sPropBuilder[playerid][E_PB_RENT_USD];
    sProperties[slot][E_PROP_IS_RENTED] = (sPropBuilder[playerid][E_PB_RENT_USD] > 0 && sPropBuilder[playerid][E_PB_PRICE_USD] <= 0);
    sProperties[slot][E_PROP_LOCK_LEVEL] = sPropBuilder[playerid][E_PB_LOCK_LEVEL];
    sProperties[slot][E_PROP_GARAGE_CAPACITY] = sPropBuilder[playerid][E_PB_GARAGE_CAP];
    sProperties[slot][E_PROP_GARAGE_X] = sPropBuilder[playerid][E_PB_GARAGE_X];
    sProperties[slot][E_PROP_GARAGE_Y] = sPropBuilder[playerid][E_PB_GARAGE_Y];
    sProperties[slot][E_PROP_GARAGE_Z] = sPropBuilder[playerid][E_PB_GARAGE_Z];
    sProperties[slot][E_PROP_GARAGE_A] = sPropBuilder[playerid][E_PB_GARAGE_A];

    if (sProperties[slot][E_PROP_PRESET_ID] != sPropBuilder[playerid][E_PB_PRESET_ID])
    {
        sProperties[slot][E_PROP_PRESET_ID] = sPropBuilder[playerid][E_PB_PRESET_ID];
        new presetInt = PROPERTY_INTERIOR_ID;
        new Float:intX, Float:intY, Float:intZ;
        Internal_GetPresetCoords(sProperties[slot][E_PROP_PRESET_ID], presetInt, intX, intY, intZ);
        sProperties[slot][E_PROP_INTERIOR_ID] = presetInt;
        sProperties[slot][E_PROP_INT_X] = intX;
        sProperties[slot][E_PROP_INT_Y] = intY;
        sProperties[slot][E_PROP_INT_Z] = intZ;
    }

    new const storageSlot = sProperties[slot][E_PROP_STORAGE_SLOT];
    if (Storage_IsValidSlot(storageSlot))
    {
        Storage_SetMaxLimits(storageSlot, sPropBuilder[playerid][E_PB_WEIGHT_G], sPropBuilder[playerid][E_PB_VOLUME_ML]);
        Storage_SetWorldPosition(storageSlot,
            sProperties[slot][E_PROP_INT_X],
            sProperties[slot][E_PROP_INT_Y],
            sProperties[slot][E_PROP_INT_Z],
            sProperties[slot][E_PROP_INTERIOR_ID],
            sProperties[slot][E_PROP_VIRTUAL_WORLD]);
    }

    Internal_UpdatePropertyDb(slot);
    Internal_RefreshVisuals(propDbId);

    new details[160];
    format(details, sizeof(details), "Updated property #%d (%s) via /editprop", propDbId, sProperties[slot][E_PROP_NAME]);
    Admin_AuditPropertyAction(playerid, propDbId, "ADMIN_PROP_EDIT", sProperties[slot][E_PROP_PRICE_USD], details);
    return 1;
}

static stock Internal_FinalizeCreateProperty(playerid)
{
    Internal_EndPreviewIfActive(playerid);

    if (Iter_Free(PropertyIter) == INVALID_ITERATOR_SLOT)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "The server property pool is full (MAX_PROPERTIES reached).");
        return 0;
    }

    new const dbId = sNextPropertyDbId++;
    new presetInt = PROPERTY_INTERIOR_ID;
    new Float:intX, Float:intY, Float:intZ;
    Internal_GetPresetCoords(sPropBuilder[playerid][E_PB_PRESET_ID], presetInt, intX, intY, intZ);

    new const bool:initialLocked = (sPropBuilder[playerid][E_PB_OWNERSHIP] == PROPERTY_OWN_STATE_FOR_SALE ||
                                    sPropBuilder[playerid][E_PB_OWNERSHIP] == PROPERTY_OWN_STATE_FOR_RENT);

    new const slot = Internal_AddProperty(
        dbId,
        sPropBuilder[playerid][E_PB_TYPE],
        sPropBuilder[playerid][E_PB_OWNERSHIP],
        sPropBuilder[playerid][E_PB_OWNER_CHAR_ID],
        sPropBuilder[playerid][E_PB_OWNER_ORG_ID],
        sPropBuilder[playerid][E_PB_PRICE_USD],
        sPropBuilder[playerid][E_PB_RENT_USD],
        0,
        true,
        sPropBuilder[playerid][E_PB_LOCK_LEVEL],
        initialLocked,
        0,
        sPropBuilder[playerid][E_PB_GARAGE_CAP],
        sPropBuilder[playerid][E_PB_EXT_X],
        sPropBuilder[playerid][E_PB_EXT_Y],
        sPropBuilder[playerid][E_PB_EXT_Z],
        sPropBuilder[playerid][E_PB_EXT_A],
        presetInt,
        PROPERTY_VIRTUAL_WORLD_BASE + dbId,
        sPropBuilder[playerid][E_PB_PRESET_ID],
        sPropBuilder[playerid][E_PB_NAME],
        sPropBuilder[playerid][E_PB_WEIGHT_G],
        sPropBuilder[playerid][E_PB_VOLUME_ML]);

    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Failed to allocate property slot.");
        return 0;
    }

    sProperties[slot][E_PROP_GARAGE_X] = sPropBuilder[playerid][E_PB_GARAGE_X];
    sProperties[slot][E_PROP_GARAGE_Y] = sPropBuilder[playerid][E_PB_GARAGE_Y];
    sProperties[slot][E_PROP_GARAGE_Z] = sPropBuilder[playerid][E_PB_GARAGE_Z];
    sProperties[slot][E_PROP_GARAGE_A] = sPropBuilder[playerid][E_PB_GARAGE_A];

    Internal_InsertPropertyDb(slot);
    Internal_RefreshVisuals(dbId);

    if (sProperties[slot][E_PROP_OWNERSHIP] == PROPERTY_OWN_PRIVATE &&
        sProperties[slot][E_PROP_OWNER_CHAR_ID] > 0)
    {
        foreach (new target : Player)
        {
            if (Character_IsLoaded(target) && Character_GetId(target) == sProperties[slot][E_PROP_OWNER_CHAR_ID])
            {
                Internal_IssuePropertyKey(target, dbId);
                break;
            }
        }
    }

    new typeName[PROPERTY_TYPE_NAME_LEN], msg[256], details[160];
    Properties_GetTypeTitleRu(sProperties[slot][E_PROP_TYPE], typeName, sizeof(typeName));
    format(msg, sizeof(msg),
        "[Property Constructor]: Created %s #%d \"%s\" (Preset #%d | VW %d | Pickup %d).",
        typeName, dbId, sProperties[slot][E_PROP_NAME],
        sProperties[slot][E_PROP_PRESET_ID],
        sProperties[slot][E_PROP_VIRTUAL_WORLD],
        Internal_GetPickupModel(sProperties[slot][E_PROP_OWNERSHIP]));
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    format(details, sizeof(details), "Created property #%d (%s - %s)", dbId, typeName, sProperties[slot][E_PROP_NAME]);
    Admin_AuditPropertyAction(playerid, dbId, "ADMIN_PROP_CREATE", sProperties[slot][E_PROP_PRICE_USD], details);

    Internal_ResetBuilder(playerid);
    return 1;
}

static stock bool:Internal_DeletePropertyById(playerid, property_db_id)
{
    new const slot = Properties_FindByDbId(property_db_id);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Property not found.");
        return false;
    }

    Internal_EndPreviewIfActive(playerid);

    foreach (new p : Player)
    {
        if (sPropertyInsideDbId[p] == property_db_id)
        {
            SetPlayerInterior(p, 0);
            SetPlayerVirtualWorld(p, 0);
            Utils_SetPlayerPos(p,
                sProperties[slot][E_PROP_EXT_X],
                sProperties[slot][E_PROP_EXT_Y],
                sProperties[slot][E_PROP_EXT_Z]);
            sPropertyInsideDbId[p] = 0;
            SendClientMessage(p, COLOR_UI_WARNING,
                "The property you were inside was removed by an administrator.");
        }
    }

    new Float:gx, Float:gy, Float:gz, Float:ga;
    Properties_GetGarageSpawnPos(property_db_id, gx, gy, gz, ga);
    Vehicle_ReleaseGarage(property_db_id, gx, gy, gz, ga);

    new const storageDbId = sProperties[slot][E_PROP_STORAGE_DB_ID];
    new const storageSlot = sProperties[slot][E_PROP_STORAGE_SLOT];
    if (Storage_IsValidSlot(storageSlot))
    {
        Storage_Unload(storageSlot);
    }

    if (DB_IsConnected())
    {
        new query[256];
        mysql_format(gMySQL, query, sizeof(query),
            "DELETE FROM `properties` WHERE `id` = %d;", property_db_id);
        mysql_tquery(gMySQL, query);

        if (storageDbId > 0)
        {
            mysql_format(gMySQL, query, sizeof(query),
                "DELETE FROM `storages` WHERE `id` = %d;", storageDbId);
            mysql_tquery(gMySQL, query);
        }
    }

    new propName[PROPERTY_ADDRESS_LEN];
    format(propName, sizeof(propName), "%s", sProperties[slot][E_PROP_NAME]);

    Internal_ResetPropertySlot(slot);
    Iter_Remove(PropertyIter, slot);

    new msg[192], details[160];
    format(msg, sizeof(msg), "[Property Constructor]: Deleted property #%d (\"%s\") from the world and database.",
        property_db_id, propName);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    format(details, sizeof(details), "Deleted property #%d (%s)", property_db_id, propName);
    Admin_AuditPropertyAction(playerid, property_db_id, "ADMIN_PROP_DELETE", property_db_id, details);
    return true;
}

static stock Internal_RunPropertyBilling()
{
    foreach (new slot : PropertyIter)
    {
        if (!sProperties[slot][E_PROP_VALID] || sProperties[slot][E_PROP_OWNERSHIP] != PROPERTY_OWN_PRIVATE)
        {
            continue;
        }

        new const utility = Internal_GetUtilityHourlyUsd(sProperties[slot][E_PROP_TYPE]);
        new const rent = sProperties[slot][E_PROP_IS_RENTED]
            ? (sProperties[slot][E_PROP_RENT_PER_DAY_USD] / PROPERTY_RENT_FRACTION_HOURS)
            : 0;
        sProperties[slot][E_PROP_UTILITY_DEBT_USD] += utility + rent;

        if (sProperties[slot][E_PROP_UTILITY_DEBT_USD] > PROPERTY_UTILITY_CONFISCATE_LIMIT_USD)
        {
            Internal_ConfiscateProperty(slot);
            continue;
        }

        if (sProperties[slot][E_PROP_UTILITY_DEBT_USD] > PROPERTY_UTILITY_DISCONNECT_LIMIT_USD &&
            sProperties[slot][E_PROP_UTILITIES_ACTIVE])
        {
            sProperties[slot][E_PROP_UTILITIES_ACTIVE] = false;
            Internal_UpdatePropertyDb(slot);

            foreach (new playerid : Player)
            {
                if (Character_IsLoaded(playerid) &&
                    Character_GetId(playerid) == sProperties[slot][E_PROP_OWNER_CHAR_ID])
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR,
                        "Utilities have been disconnected due to unpaid debt. Pay your bill via /property.");
                    break;
                }
            }
        }

        Internal_UpdatePropertyDb(slot);
    }
}

// =============================================================================
//  6. PUBLIC DOOR LOCKPICKING HANDLER (called from /lockpick)
// =============================================================================

public bool:Properties_TryLockpickNearest(playerid)
{
    new propertyDbId = 0;
    new const slot = Properties_GetNearestProperty(playerid, PROPERTY_INTERACT_RADIUS, propertyDbId);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "There is no door or vehicle nearby to lockpick.");
        return false;
    }
    if (!sProperties[slot][E_PROP_IS_LOCKED])
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "The door to this property is already unlocked.");
        return false;
    }
    if (Internal_PlayerHasPropertyKeyOrOwner(playerid, propertyDbId))
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "You already have a key or access to this door.");
        return false;
    }

    new chance = 18 + (Skills_Get(playerid, SKILL_LOCKPICKING) / 14);
    if (Roles_HasPerk(Character_GetRoleId(playerid), PERK_LOCKPICK_BONUS_35))
    {
        chance += 35;
    }
    chance -= (sProperties[slot][E_PROP_LOCK_LEVEL] * 5);
    if (chance > 90) chance = 90;
    if (chance < 5) chance = 5;

    if (random(100) < chance)
    {
        sProperties[slot][E_PROP_IS_LOCKED] = false;
        Internal_UpdatePropertyDb(slot);
        Skills_Add(playerid, SKILL_LOCKPICKING, 2);
        SendClientMessage(playerid, COLOR_UI_SUCCESS,
            "The door lock has been picked! You can now enter via /property.");
        Audit_Log(Character_GetId(playerid), "PROPERTY_LOCKPICK", "PROPERTY", "CHARACTER",
            0, 1, "Successfully picked a property door lock");
        return true;
    }

    Forensics_CreateLockpickScratch(Character_GetId(playerid),
        sProperties[slot][E_PROP_EXT_X],
        sProperties[slot][E_PROP_EXT_Y],
        sProperties[slot][E_PROP_EXT_Z],
        0, 0);
    Skills_Add(playerid, SKILL_LOCKPICKING, 1);
    SendClientMessage(playerid, COLOR_UI_ERROR,
        "The lock held firm, leaving characteristic tool scratches on the cylinder.");
    return false;
}

// =============================================================================
//  7. DIALOGS & COMMANDS
// =============================================================================

hook OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    switch (dialogid)
    {
        case DIALOG_PROPERTY_MAIN:
        {
            if (!response || listitem < 0 || listitem >= sPropertyMenuActionCount[playerid])
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const E_PROPERTY_MENU_ACTION:action = sPropertyMenuAction[playerid][listitem];
            new const propertyDbId = sPropertyPendingDbId[playerid];
            switch (action)
            {
                case PROPERTY_MENU_NONE:
                {
                    return Y_HOOKS_BREAK_RETURN_1;
                }
                case PROPERTY_MENU_INFO:
                {
                    Internal_ShowPropertyInfo(playerid, propertyDbId);
                }
                case PROPERTY_MENU_ENTER:
                {
                    Internal_EnterProperty(playerid, propertyDbId);
                }
                case PROPERTY_MENU_EXIT:
                {
                    Internal_ExitProperty(playerid);
                }
                case PROPERTY_MENU_BUY:
                {
                    new const slot = Properties_FindByDbId(propertyDbId);
                    if (slot < 0)
                    {
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    new priceStr[32];
                    Utils_FormatMoney(sProperties[slot][E_PROP_PRICE_USD], priceStr);
                    new body[256];
                    format(body, sizeof(body),
                        "Do you want to purchase this property for %s?\nPhysical keys will be issued to your inventory upon purchase.",
                        priceStr);
                    sPropertyConfirmAction[playerid] = PROPERTY_CONFIRM_BUY;
                    sPropertyPendingDbId[playerid] = propertyDbId;
                    ShowPlayerDialog(playerid, DIALOG_PROPERTY_CONFIRM, DIALOG_STYLE_MSGBOX,
                        "{FFC800}Purchase Confirmation", body, "Buy", "Cancel");
                }
                case PROPERTY_MENU_RENT:
                {
                    new const slot = Properties_FindByDbId(propertyDbId);
                    if (slot < 0)
                    {
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    new rentStr[32];
                    Utils_FormatMoney(sProperties[slot][E_PROP_RENT_PER_DAY_USD], rentStr);
                    new body[256];
                    format(body, sizeof(body),
                        "Daily rent for this property is %s per day.\nThe first day's payment will be charged immediately.",
                        rentStr);
                    sPropertyConfirmAction[playerid] = PROPERTY_CONFIRM_RENT;
                    sPropertyPendingDbId[playerid] = propertyDbId;
                    ShowPlayerDialog(playerid, DIALOG_PROPERTY_CONFIRM, DIALOG_STYLE_MSGBOX,
                        "{FFC800}Rental Confirmation", body, "Rent", "Cancel");
                }
                case PROPERTY_MENU_STORAGE:
                {
                    Internal_OpenPropertyStorage(playerid, propertyDbId);
                }
                case PROPERTY_MENU_PAY_UTILS:
                {
                    Internal_PayUtilities(playerid, propertyDbId);
                }
                case PROPERTY_MENU_LOCK:
                {
                    new const slot = Properties_FindByDbId(propertyDbId);
                    if (slot < 0)
                    {
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    if (!Internal_PlayerHasPropertyKeyOrOwner(playerid, propertyDbId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "You need a physical key or ownership to operate the door lock.");
                        return Y_HOOKS_BREAK_RETURN_1;
                    }
                    sProperties[slot][E_PROP_IS_LOCKED] = !sProperties[slot][E_PROP_IS_LOCKED];
                    Internal_UpdatePropertyDb(slot);
                    if (sProperties[slot][E_PROP_IS_LOCKED])
                        SendClientMessage(playerid, COLOR_UI_SUCCESS, "The door is now locked.");
                    else
                        SendClientMessage(playerid, COLOR_UI_SUCCESS, "The door is now unlocked.");
                }
                case PROPERTY_MENU_GARAGE:
                {
                    SendClientMessage(playerid, COLOR_UI_INFO,
                        "Garage commands: /vpark to store a vehicle, /vunpark (/garage) to retrieve a vehicle.");
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROPERTY_CONFIRM:
        {
            if (!response)
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new const propertyDbId = sPropertyPendingDbId[playerid];
            new const E_PROPERTY_CONFIRM_ACTION:action = sPropertyConfirmAction[playerid];
            sPropertyConfirmAction[playerid] = PROPERTY_CONFIRM_NONE;
            if (action == PROPERTY_CONFIRM_BUY)
            {
                Internal_AcquireProperty(playerid, propertyDbId, false);
            }
            else if (action == PROPERTY_CONFIRM_RENT)
            {
                Internal_AcquireProperty(playerid, propertyDbId, true);
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROPERTY_INFO:
        {
            if (response)
            {
                Internal_OpenPropertyMenu(playerid, sPropertyPendingDbId[playerid]);
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_MAIN:
        {
            if (!response)
            {
                Internal_EndPreviewIfActive(playerid);
                Internal_ResetBuilder(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!Admin_CheckPropCreatePerm(playerid, "ADMIN_PROP_CREATE"))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            switch (listitem)
            {
                case 0:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_NAME, DIALOG_STYLE_INPUT,
                        "{FFC800}Property Title / Street Address",
                        "Enter a descriptive title or street address (3..60 characters):",
                        "Save", "Back");
                }
                case 1:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_TYPE, DIALOG_STYLE_LIST,
                        "{FFC800}Select Property Type",
                        "1. Trailer (TRAILER)\n" \
                        "2. Apartment (APARTMENT)\n" \
                        "3. House (HOUSE)\n" \
                        "4. Mansion (MANSION)\n" \
                        "5. Commercial Space (COMMERCIAL)\n" \
                        "6. Warehouse (WAREHOUSE)\n" \
                        "7. Garage (GARAGE)\n" \
                        "8. Organization Headquarters (ORG_HQ)",
                        "Select", "Back");
                }
                case 2:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_OWNERSHIP, DIALOG_STYLE_LIST,
                        "{FFC800}Select Ownership Mode",
                        "1. STATE_FOR_SALE (Available for Purchase | Green House Pickup 1273)\n" \
                        "2. STATE_FOR_RENT (Available for Daily Rent | Green House Pickup 1273)\n" \
                        "3. PRIVATE (Assign to Character DB ID | Blue House Pickup 1272)\n" \
                        "4. ORG_OWNED (Assign to Organization ID 1..21+ | Blue House Pickup 1272)",
                        "Select", "Back");
                }
                case 3:
                {
                    Internal_ShowPresetSelector(playerid);
                }
                case 4:
                {
                    if (sPropBuilder[playerid][E_PB_PREVIEWING])
                    {
                        Internal_EndPreviewIfActive(playerid);
                        Internal_ShowBuilderDialog(playerid);
                    }
                    else
                    {
                        Internal_StartPresetPreview(playerid);
                    }
                }
                case 5:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_PRICE, DIALOG_STYLE_INPUT,
                        "{FFC800}Purchase Price & Daily Rent (USD)",
                        "Enter purchase_price_usd and rent_per_day_usd separated by space:\nExample (for sale): 250000 0\nExample (for rent): 0 1500",
                        "Save", "Back");
                }
                case 6:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_STORAGE, DIALOG_STYLE_INPUT,
                        "{FFC800}Storage Weight (g) & Volume (mL)",
                        "Enter max_weight_g and max_volume_ml separated by space:\nExample (180 kg / 260 L): 180000 260000",
                        "Save", "Back");
                }
                case 7:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_LOCK, DIALOG_STYLE_INPUT,
                        "{FFC800}Door Lock Level (0..5)",
                        "Enter door lock security level from 0 (no lock) to 5 (high-security vault door):",
                        "Save", "Back");
                }
                case 8:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_GARAGE, DIALOG_STYLE_INPUT,
                        "{FFC800}Garage Vehicle Capacity (0..10)",
                        "Enter the number of vehicle spaces in the property garage (0..10):",
                        "Save", "Back");
                }
                case 9:
                {
                    GetPlayerPos(playerid,
                        sPropBuilder[playerid][E_PB_GARAGE_X],
                        sPropBuilder[playerid][E_PB_GARAGE_Y],
                        sPropBuilder[playerid][E_PB_GARAGE_Z]);
                    GetPlayerFacingAngle(playerid, sPropBuilder[playerid][E_PB_GARAGE_A]);
                    SendClientMessage(playerid, COLOR_UI_SUCCESS,
                        "[Property Constructor]: Custom garage vehicle spawn point captured at your current position.");
                    Internal_ShowBuilderDialog(playerid);
                }
                case 10:
                {
                    Internal_FinalizeCreateProperty(playerid);
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_EDIT_MAIN:
        {
            if (!response)
            {
                Internal_EndPreviewIfActive(playerid);
                Internal_ResetBuilder(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!Admin_CheckPropEditPerm(playerid, "ADMIN_PROP_EDIT"))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const propDbId = sPropBuilder[playerid][E_PB_EDIT_DB_ID];
            new const slot = Properties_FindByDbId(propDbId);
            if (slot < 0)
            {
                SendClientMessage(playerid, COLOR_UI_ERROR, "The edited property no longer exists.");
                Internal_ResetBuilder(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            switch (listitem)
            {
                case 0:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_NAME, DIALOG_STYLE_INPUT,
                        "{FFC800}Edit Property Title / Address",
                        "Enter a new descriptive title or street address (3..60 characters):",
                        "Save", "Back");
                }
                case 1:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_TYPE, DIALOG_STYLE_LIST,
                        "{FFC800}Change Property Type",
                        "1. Trailer (TRAILER)\n" \
                        "2. Apartment (APARTMENT)\n" \
                        "3. House (HOUSE)\n" \
                        "4. Mansion (MANSION)\n" \
                        "5. Commercial Space (COMMERCIAL)\n" \
                        "6. Warehouse (WAREHOUSE)\n" \
                        "7. Garage (GARAGE)\n" \
                        "8. Organization Headquarters (ORG_HQ)",
                        "Select", "Back");
                }
                case 2:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_OWNERSHIP, DIALOG_STYLE_LIST,
                        "{FFC800}Change Ownership Mode",
                        "1. STATE_FOR_SALE (Available for Purchase | Green House Pickup 1273)\n" \
                        "2. STATE_FOR_RENT (Available for Daily Rent | Green House Pickup 1273)\n" \
                        "3. PRIVATE (Assign to Character DB ID | Blue House Pickup 1272)\n" \
                        "4. ORG_OWNED (Assign to Organization ID 1..21+ | Blue House Pickup 1272)",
                        "Select", "Back");
                }
                case 3:
                {
                    Internal_ShowPresetSelector(playerid);
                }
                case 4:
                {
                    if (sPropBuilder[playerid][E_PB_PREVIEWING])
                    {
                        Internal_EndPreviewIfActive(playerid);
                        Internal_ShowBuilderDialog(playerid);
                    }
                    else
                    {
                        Internal_StartPresetPreview(playerid);
                    }
                }
                case 5:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_PRICE, DIALOG_STYLE_INPUT,
                        "{FFC800}Edit Purchase Price & Daily Rent (USD)",
                        "Enter purchase_price_usd and rent_per_day_usd separated by space:\nExample: 250000 0",
                        "Save", "Back");
                }
                case 6:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_STORAGE, DIALOG_STYLE_INPUT,
                        "{FFC800}Edit Storage Weight (g) & Volume (mL)",
                        "Enter max_weight_g and max_volume_ml separated by space:\nExample: 180000 260000",
                        "Save", "Back");
                }
                case 7:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_LOCK, DIALOG_STYLE_INPUT,
                        "{FFC800}Edit Door Lock Level (0..5)",
                        "Enter door lock security level from 0 to 5:",
                        "Save", "Back");
                }
                case 8:
                {
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_GARAGE, DIALOG_STYLE_INPUT,
                        "{FFC800}Edit Garage Vehicle Capacity (0..10)",
                        "Enter the number of vehicle spaces in the garage (0..10):",
                        "Save", "Back");
                }
                case 9:
                {
                    Internal_EndPreviewIfActive(playerid);
                    GetPlayerPos(playerid,
                        sProperties[slot][E_PROP_EXT_X],
                        sProperties[slot][E_PROP_EXT_Y],
                        sProperties[slot][E_PROP_EXT_Z]);
                    GetPlayerFacingAngle(playerid, sProperties[slot][E_PROP_EXT_A]);
                    sPropBuilder[playerid][E_PB_EXT_X] = sProperties[slot][E_PROP_EXT_X];
                    sPropBuilder[playerid][E_PB_EXT_Y] = sProperties[slot][E_PROP_EXT_Y];
                    sPropBuilder[playerid][E_PB_EXT_Z] = sProperties[slot][E_PROP_EXT_Z];
                    sPropBuilder[playerid][E_PB_EXT_A] = sProperties[slot][E_PROP_EXT_A];
                    Internal_UpdatePropertyDb(slot);
                    Internal_RefreshVisuals(propDbId);
                    Admin_AuditPropertyAction(playerid, propDbId, "ADMIN_PROP_RELOCATE_EXT", propDbId, "Relocated property exterior entrance");
                    SendClientMessage(playerid, COLOR_UI_SUCCESS,
                        "[Property Editor]: Exterior entrance pickup & 3D label relocated to your position.");
                    Internal_ShowBuilderDialog(playerid);
                }
                case 10:
                {
                    GetPlayerPos(playerid,
                        sProperties[slot][E_PROP_INT_X],
                        sProperties[slot][E_PROP_INT_Y],
                        sProperties[slot][E_PROP_INT_Z]);
                    sProperties[slot][E_PROP_INTERIOR_ID] = GetPlayerInterior(playerid);
                    Internal_UpdatePropertyDb(slot);
                    Admin_AuditPropertyAction(playerid, propDbId, "ADMIN_PROP_RELOCATE_INT", propDbId, "Relocated property interior exit");
                    SendClientMessage(playerid, COLOR_UI_SUCCESS,
                        "[Property Editor]: Custom interior spawn/exit coordinates updated to your current position.");
                    Internal_ShowBuilderDialog(playerid);
                }
                case 11:
                {
                    sProperties[slot][E_PROP_UTILITY_DEBT_USD] = 0;
                    sProperties[slot][E_PROP_UTILITIES_ACTIVE] = true;
                    Internal_UpdatePropertyDb(slot);
                    Admin_AuditPropertyAction(playerid, propDbId, "ADMIN_PROP_RESET_UTILS", propDbId, "Cleared utility debt and reconnected utilities");
                    SendClientMessage(playerid, COLOR_UI_SUCCESS,
                        "[Property Editor]: Utility debt cleared and utilities reconnected.");
                    Internal_ShowBuilderDialog(playerid);
                }
                case 12:
                {
                    new confirmBody[256];
                    format(confirmBody, sizeof(confirmBody),
                        "Are you sure you want to permanently delete Property #%d (\"%s\")?\nAny vehicles parked in its garage will be released outside.",
                        propDbId, sProperties[slot][E_PROP_NAME]);
                    ShowPlayerDialog(playerid, DIALOG_PROP_DELETE_CONFIRM, DIALOG_STYLE_MSGBOX,
                        "{EF5350}Confirm Property Deletion", confirmBody, "Delete", "Back");
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_DELETE_CONFIRM:
        {
            if (!response)
            {
                Internal_ShowBuilderDialog(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            if (!Admin_CheckPropEditPerm(playerid, "ADMIN_PROP_DELETE"))
            {
                return Y_HOOKS_BREAK_RETURN_1;
            }
            new const propDbId = sPropBuilder[playerid][E_PB_EDIT_DB_ID];
            Internal_ResetBuilder(playerid);
            Internal_DeletePropertyById(playerid, propDbId);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_NAME:
        {
            if (response)
            {
                if (strlen(inputtext) < 3 || strlen(inputtext) >= PROPERTY_ADDRESS_LEN)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Title must be between 3 and 60 characters.");
                }
                else
                {
                    format(sPropBuilder[playerid][E_PB_NAME], PROPERTY_ADDRESS_LEN, "%s", inputtext);
                    Internal_SyncEditBuilderToSlot(playerid);
                }
            }
            Internal_ShowBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_TYPE:
        {
            if (response && listitem >= 0 && listitem < 8)
            {
                new const E_PROPERTY_TYPE:newType = E_PROPERTY_TYPE:(listitem + 1);
                sPropBuilder[playerid][E_PB_TYPE] = newType;
                sPropBuilder[playerid][E_PB_PRESET_ID] = Internal_GetDefaultPresetForType(newType);
                sPropBuilder[playerid][E_PB_LOCK_LEVEL] = Internal_GetLockLevel(newType);
                new wG, vMl;
                Internal_GetStorageLimits(newType, wG, vMl);
                sPropBuilder[playerid][E_PB_WEIGHT_G] = wG;
                sPropBuilder[playerid][E_PB_VOLUME_ML] = vMl;
                Internal_SyncEditBuilderToSlot(playerid);
            }
            Internal_ShowBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_OWNERSHIP:
        {
            if (!response)
            {
                Internal_ShowBuilderDialog(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }
            switch (listitem)
            {
                case 0:
                {
                    sPropBuilder[playerid][E_PB_OWNERSHIP] = PROPERTY_OWN_STATE_FOR_SALE;
                    sPropBuilder[playerid][E_PB_OWNER_CHAR_ID] = 0;
                    sPropBuilder[playerid][E_PB_OWNER_ORG_ID] = 0;
                    if (sPropBuilder[playerid][E_PB_PRICE_USD] <= 0)
                        sPropBuilder[playerid][E_PB_PRICE_USD] = 250000;
                    sPropBuilder[playerid][E_PB_RENT_USD] = 0;
                    Internal_SyncEditBuilderToSlot(playerid);
                    Internal_ShowBuilderDialog(playerid);
                }
                case 1:
                {
                    sPropBuilder[playerid][E_PB_OWNERSHIP] = PROPERTY_OWN_STATE_FOR_RENT;
                    sPropBuilder[playerid][E_PB_OWNER_CHAR_ID] = 0;
                    sPropBuilder[playerid][E_PB_OWNER_ORG_ID] = 0;
                    sPropBuilder[playerid][E_PB_PRICE_USD] = 0;
                    if (sPropBuilder[playerid][E_PB_RENT_USD] <= 0)
                        sPropBuilder[playerid][E_PB_RENT_USD] = 1500;
                    Internal_SyncEditBuilderToSlot(playerid);
                    Internal_ShowBuilderDialog(playerid);
                }
                case 2:
                {
                    sPropBuilder[playerid][E_PB_OWNERSHIP] = PROPERTY_OWN_PRIVATE;
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_OWNER_ID, DIALOG_STYLE_INPUT,
                        "{FFC800}Assign Private Owner (Character DB ID)",
                        "Enter the Character Database ID (characters.id) to own this property:",
                        "Assign", "Back");
                }
                case 3:
                {
                    sPropBuilder[playerid][E_PB_OWNERSHIP] = PROPERTY_OWN_ORG_OWNED;
                    ShowPlayerDialog(playerid, DIALOG_PROP_CREATE_OWNER_ID, DIALOG_STYLE_INPUT,
                        "{FFC800}Assign Organization Owner (Faction DB ID)",
                        "Enter the Organization ID (e.g., 1=GOV, 2=LSPD, 3=SFPD, 4=LVPD, 9=FBI, 16=GROVE):",
                        "Assign", "Back");
                }
            }
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_OWNER_ID:
        {
            if (response)
            {
                new const targetId = strval(inputtext);
                if (sPropBuilder[playerid][E_PB_OWNERSHIP] == PROPERTY_OWN_ORG_OWNED)
                {
                    if (targetId <= 0 || !Organizations_IsValidId(targetId))
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Invalid Organization ID. Use an existing organization (1..21+).");
                        sPropBuilder[playerid][E_PB_OWNERSHIP] = PROPERTY_OWN_STATE_FOR_SALE;
                    }
                    else
                    {
                        sPropBuilder[playerid][E_PB_OWNER_ORG_ID] = targetId;
                        sPropBuilder[playerid][E_PB_OWNER_CHAR_ID] = 0;
                        Internal_SyncEditBuilderToSlot(playerid);
                    }
                }
                else
                {
                    if (targetId <= 0)
                    {
                        SendClientMessage(playerid, COLOR_UI_ERROR, "Character DB ID must be a positive integer.");
                        sPropBuilder[playerid][E_PB_OWNERSHIP] = PROPERTY_OWN_STATE_FOR_SALE;
                    }
                    else
                    {
                        sPropBuilder[playerid][E_PB_OWNER_CHAR_ID] = targetId;
                        sPropBuilder[playerid][E_PB_OWNER_ORG_ID] = 0;
                        Internal_SyncEditBuilderToSlot(playerid);
                    }
                }
            }
            Internal_ShowBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_PRESET:
        {
            if (response && listitem >= 0 && listitem < MAX_INTERIOR_PRESETS)
            {
                sPropBuilder[playerid][E_PB_PRESET_ID] = gInteriorPresets[listitem][E_IP_ID];
                Internal_SyncEditBuilderToSlot(playerid);
            }
            Internal_ShowBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_PRICE:
        {
            if (response)
            {
                new salePrice = 0, rentPrice = 0;
                new spaceIdx = -1;
                for (new i = 0, len = strlen(inputtext); i < len; i++)
                {
                    if (inputtext[i] == ' ')
                    {
                        spaceIdx = i;
                        break;
                    }
                }
                salePrice = strval(inputtext);
                if (spaceIdx > 0)
                {
                    rentPrice = strval(inputtext[spaceIdx + 1]);
                }
                if (salePrice < 0 || rentPrice < 0 || salePrice > 500000000 || rentPrice > 50000000)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Invalid price or daily rent values.");
                }
                else
                {
                    sPropBuilder[playerid][E_PB_PRICE_USD] = salePrice;
                    sPropBuilder[playerid][E_PB_RENT_USD] = rentPrice;
                    Internal_SyncEditBuilderToSlot(playerid);
                }
            }
            Internal_ShowBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_STORAGE:
        {
            if (response)
            {
                new weightG = 0, volumeMl = 0;
                new spaceIdx = -1;
                for (new i = 0, len = strlen(inputtext); i < len; i++)
                {
                    if (inputtext[i] == ' ')
                    {
                        spaceIdx = i;
                        break;
                    }
                }
                weightG = strval(inputtext);
                if (spaceIdx > 0)
                {
                    volumeMl = strval(inputtext[spaceIdx + 1]);
                }
                if (weightG < 1000 || volumeMl < 1000 || weightG > 50000000 || volumeMl > 50000000)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Weight (g) and volume (mL) must be between 1,000 and 50,000,000.");
                }
                else
                {
                    sPropBuilder[playerid][E_PB_WEIGHT_G] = weightG;
                    sPropBuilder[playerid][E_PB_VOLUME_ML] = volumeMl;
                    Internal_SyncEditBuilderToSlot(playerid);
                }
            }
            Internal_ShowBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_LOCK:
        {
            if (response)
            {
                new const lockLvl = strval(inputtext);
                if (lockLvl < 0 || lockLvl > 5)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Lock level must be between 0 and 5.");
                }
                else
                {
                    sPropBuilder[playerid][E_PB_LOCK_LEVEL] = lockLvl;
                    Internal_SyncEditBuilderToSlot(playerid);
                }
            }
            Internal_ShowBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_PROP_CREATE_GARAGE:
        {
            if (response)
            {
                new const cap = strval(inputtext);
                if (cap < 0 || cap > 10)
                {
                    SendClientMessage(playerid, COLOR_UI_ERROR, "Garage capacity must be between 0 and 10 vehicles.");
                }
                else
                {
                    sPropBuilder[playerid][E_PB_GARAGE_CAP] = cap;
                    Internal_SyncEditBuilderToSlot(playerid);
                }
            }
            Internal_ShowBuilderDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }
    }
    return Y_HOOKS_CONTINUE_RETURN_1;
}

hook OnPlayerConnect(playerid)
{
    sPropertyMenuActionCount[playerid] = 0;
    sPropertyPendingDbId[playerid] = 0;
    sPropertyConfirmAction[playerid] = PROPERTY_CONFIRM_NONE;
    sPropertyInsideDbId[playerid] = 0;
    sPropertyLastCommandTick[playerid] = 0;
    Internal_ResetBuilder(playerid);
    return 1;
}

hook OnPlayerDisconnect(playerid, reason)
{
    #pragma unused reason
    sPropertyMenuActionCount[playerid] = 0;
    sPropertyPendingDbId[playerid] = 0;
    sPropertyInsideDbId[playerid] = 0;
    Internal_ResetBuilder(playerid);
    return 1;
}

hook OnPlayerSpawn(playerid)
{
    sPropertyInsideDbId[playerid] = 0;
    if (!Character_IsLoaded(playerid) || !IsPlayerConnected(playerid))
    {
        return 1;
    }

    // Restore interior context after reconnecting inside a property virtual world
    new const vw = GetPlayerVirtualWorld(playerid);
    if (vw < 1000)
    {
        return 1;
    }

    foreach (new slot : PropertyIter)
    {
        if (!sProperties[slot][E_PROP_VALID])
        {
            continue;
        }
        if (sProperties[slot][E_PROP_VIRTUAL_WORLD] == vw &&
            sProperties[slot][E_PROP_INTERIOR_ID] == GetPlayerInterior(playerid))
        {
            sPropertyInsideDbId[playerid] = sProperties[slot][E_PROP_DB_ID];
            SendClientMessage(playerid, COLOR_UI_INFO,
                "You are inside a property. Use /property (or press [Y]) to exit.");
            break;
        }
    }
    return 1;
}

hook OnGameModeInit()
{
    for (new i = 0; i < MAX_PROPERTIES; i++)
    {
        Internal_ResetPropertySlot(i);
    }
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        sPropertyMenuActionCount[i] = 0;
        sPropertyPendingDbId[i] = 0;
        sPropertyConfirmAction[i] = PROPERTY_CONFIRM_NONE;
        sPropertyInsideDbId[i] = 0;
        sPropertyLastCommandTick[i] = 0;
        Internal_ResetBuilder(i);
    }
    sPropertyBillingCounter = 0;

    Internal_LoadPropertiesSync();
    printf("%s [Entities/Properties] Loaded property entities: %d (Interior presets: %d).",
        SERVER_LOG_PREFIX, Iter_Count(PropertyIter), MAX_INTERIOR_PRESETS);
    return 1;
}

task Tick_PropertyBilling[60000]()
{
    if (Main_IsServerShuttingDown())
    {
        return;
    }
    sPropertyBillingCounter++;
    if (sPropertyBillingCounter < (PROPERTY_BILLING_INTERVAL_SECONDS / 60))
    {
        return;
    }
    sPropertyBillingCounter = 0;
    Internal_RunPropertyBilling();
}

CMD:property(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    if (sPropertyInsideDbId[playerid] > 0)
    {
        Internal_OpenPropertyMenu(playerid, sPropertyInsideDbId[playerid]);
        return 1;
    }

    new propertyDbId = 0;
    new const slot = Properties_GetNearestProperty(playerid, PROPERTY_INTERACT_RADIUS, propertyDbId);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_INFO,
            "There is no property entrance nearby. Stand near a house pickup or 3D marker.");
        return 1;
    }

    Internal_OpenPropertyMenu(playerid, propertyDbId);
    return 1;
}
alias:property("prop", "house", "rent");

CMD:payutils(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    new propertyDbId = sPropertyInsideDbId[playerid];
    if (propertyDbId <= 0)
    {
        new const slot = Properties_GetNearestProperty(playerid, PROPERTY_INTERACT_RADIUS, propertyDbId);
        if (slot < 0)
        {
            SendClientMessage(playerid, COLOR_UI_ERROR, "Stand near or inside a property.");
            return 1;
        }
    }
    Internal_PayUtilities(playerid, propertyDbId);
    return 1;
}
alias:payutils("paybills");

CMD:kickdoor(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }
    if (Character_GetRoleId(playerid) != ROLE_ID_EX_SWAT)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Only a Former SWAT Operative can breach locked doors with a single kick.");
        return 1;
    }

    new propertyDbId = 0;
    new const slot = Properties_GetNearestProperty(playerid, PROPERTY_INTERACT_RADIUS, propertyDbId);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "There is no property door nearby.");
        return 1;
    }
    if (!sProperties[slot][E_PROP_IS_LOCKED])
    {
        SendClientMessage(playerid, COLOR_UI_WARNING, "This door is already unlocked.");
        return 1;
    }

    sProperties[slot][E_PROP_IS_LOCKED] = false;
    Internal_UpdatePropertyDb(slot);
    SendClientMessage(playerid, COLOR_UI_SUCCESS,
        "You breached the door with a single tactical kick! The property is now open.");
    Audit_Log(Character_GetId(playerid), "PROPERTY_KICK_DOOR", "CHARACTER", "PROPERTY", 0, 1,
        "Breaching a property door as Former SWAT");
    return 1;
}

CMD:plock(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    new propertyDbId = sPropertyInsideDbId[playerid];
    if (propertyDbId <= 0)
    {
        new const slot = Properties_GetNearestProperty(playerid, PROPERTY_INTERACT_RADIUS, propertyDbId);
        if (slot < 0)
        {
            SendClientMessage(playerid, COLOR_UI_ERROR, "Stand near or inside a property.");
            return 1;
        }
    }
    if (!Internal_PlayerHasPropertyKeyOrOwner(playerid, propertyDbId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "You need a physical key or ownership to operate the lock.");
        return 1;
    }

    new const slot = Properties_FindByDbId(propertyDbId);
    if (slot < 0)
    {
        return 1;
    }
    sProperties[slot][E_PROP_IS_LOCKED] = !sProperties[slot][E_PROP_IS_LOCKED];
    Internal_UpdatePropertyDb(slot);
    if (sProperties[slot][E_PROP_IS_LOCKED])
        SendClientMessage(playerid, COLOR_UI_SUCCESS, "The property door is now locked.");
    else
        SendClientMessage(playerid, COLOR_UI_SUCCESS, "The property door is now unlocked.");
    return 1;
}

CMD:propertykey(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    new propertyDbId = sPropertyInsideDbId[playerid];
    if (propertyDbId <= 0)
    {
        new const slot = Properties_GetNearestProperty(playerid, PROPERTY_INTERACT_RADIUS, propertyDbId);
        if (slot < 0)
        {
            SendClientMessage(playerid, COLOR_UI_ERROR, "Stand near or inside a property.");
            return 1;
        }
    }
    if (!Properties_IsOwner(playerid, propertyDbId))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Only the property owner can order a duplicate key.");
        return 1;
    }
    if (Character_GetPhysicalCashUsd(playerid) < PROPERTY_KEY_COPY_COST_USD)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Insufficient physical cash for duplicate keys ($150 required).");
        return 1;
    }
    if (!Character_RemovePhysicalCashUsd(playerid, PROPERTY_KEY_COPY_COST_USD))
    {
        SendClientMessage(playerid, COLOR_UI_ERROR, "Failed to pay for duplicate keys.");
        return 1;
    }
    if (!Internal_IssuePropertyKey(playerid, propertyDbId))
    {
        Character_AddPhysicalCashUsd(playerid, PROPERTY_KEY_COPY_COST_USD);
        SendClientMessage(playerid, COLOR_UI_ERROR, "There is not enough room in your inventory for the key.");
        return 1;
    }

    SendClientMessage(playerid, COLOR_UI_SUCCESS, "A duplicate key for this property has been issued.");
    Audit_Log(Character_GetId(playerid), "PROPERTY_KEY_COPY", "CHARACTER", "PROPERTY",
        0, PROPERTY_KEY_COPY_COST_USD, "Making a duplicate of property keys");
    return 1;
}

// =============================================================================
//  8. IN-GAME ADMIN PROPERTY CONSTRUCTOR COMMANDS (/createprop, /editprop, /delprop, /setpropgarage)
// =============================================================================

CMD:createprop(playerid, params[])
{
    #pragma unused params
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Admin_CheckPropCreatePerm(playerid, "ADMIN_PROP_CREATE"))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    if (sPropBuilder[playerid][E_PB_ACTIVE] && !sPropBuilder[playerid][E_PB_EDIT_MODE])
    {
        if (sPropBuilder[playerid][E_PB_PREVIEWING])
        {
            Internal_EndPreviewIfActive(playerid);
        }
        Internal_ShowBuilderDialog(playerid);
        return 1;
    }

    if (GetPlayerInterior(playerid) != 0 || GetPlayerVirtualWorld(playerid) != 0)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Stand outside in the main world (Interior 0, Virtual World 0) at the exterior door to run /createprop.");
        return 1;
    }

    Internal_ResetBuilder(playerid);
    sPropBuilder[playerid][E_PB_ACTIVE] = true;
    sPropBuilder[playerid][E_PB_EDIT_MODE] = false;
    GetPlayerPos(playerid,
        sPropBuilder[playerid][E_PB_EXT_X],
        sPropBuilder[playerid][E_PB_EXT_Y],
        sPropBuilder[playerid][E_PB_EXT_Z]);
    GetPlayerFacingAngle(playerid, sPropBuilder[playerid][E_PB_EXT_A]);

    Internal_ShowBuilderDialog(playerid);
    return 1;
}
alias:createprop("addprop", "newprop");

CMD:editprop(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Admin_CheckPropEditPerm(playerid, "ADMIN_PROP_EDIT"))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    if (sPropBuilder[playerid][E_PB_ACTIVE] && sPropBuilder[playerid][E_PB_EDIT_MODE] &&
        sPropBuilder[playerid][E_PB_PREVIEWING] && params[0] == EOS)
    {
        Internal_EndPreviewIfActive(playerid);
        Internal_ShowBuilderDialog(playerid);
        return 1;
    }

    new propDbId = strval(params);
    if (propDbId <= 0)
    {
        propDbId = sPropertyInsideDbId[playerid];
    }
    if (propDbId <= 0)
    {
        Properties_GetNearestProperty(playerid, 5.0, propDbId);
    }

    new const slot = Properties_FindByDbId(propDbId);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_INFO,
            "Usage: /editprop [property_id] (or stand within 5.0m of a property pickup / inside a property).");
        return 1;
    }

    Internal_EndPreviewIfActive(playerid);
    Internal_ResetBuilder(playerid);

    sPropBuilder[playerid][E_PB_ACTIVE] = true;
    sPropBuilder[playerid][E_PB_EDIT_MODE] = true;
    sPropBuilder[playerid][E_PB_EDIT_DB_ID] = propDbId;
    format(sPropBuilder[playerid][E_PB_NAME], PROPERTY_ADDRESS_LEN, "%s", sProperties[slot][E_PROP_NAME]);
    sPropBuilder[playerid][E_PB_TYPE] = sProperties[slot][E_PROP_TYPE];
    sPropBuilder[playerid][E_PB_OWNERSHIP] = sProperties[slot][E_PROP_OWNERSHIP];
    sPropBuilder[playerid][E_PB_OWNER_CHAR_ID] = sProperties[slot][E_PROP_OWNER_CHAR_ID];
    sPropBuilder[playerid][E_PB_OWNER_ORG_ID] = sProperties[slot][E_PROP_OWNER_ORG_ID];
    sPropBuilder[playerid][E_PB_PRESET_ID] = sProperties[slot][E_PROP_PRESET_ID];
    sPropBuilder[playerid][E_PB_PRICE_USD] = sProperties[slot][E_PROP_PRICE_USD];
    sPropBuilder[playerid][E_PB_RENT_USD] = sProperties[slot][E_PROP_RENT_PER_DAY_USD];
    sPropBuilder[playerid][E_PB_LOCK_LEVEL] = sProperties[slot][E_PROP_LOCK_LEVEL];
    sPropBuilder[playerid][E_PB_GARAGE_CAP] = sProperties[slot][E_PROP_GARAGE_CAPACITY];
    sPropBuilder[playerid][E_PB_EXT_X] = sProperties[slot][E_PROP_EXT_X];
    sPropBuilder[playerid][E_PB_EXT_Y] = sProperties[slot][E_PROP_EXT_Y];
    sPropBuilder[playerid][E_PB_EXT_Z] = sProperties[slot][E_PROP_EXT_Z];
    sPropBuilder[playerid][E_PB_EXT_A] = sProperties[slot][E_PROP_EXT_A];
    sPropBuilder[playerid][E_PB_GARAGE_X] = sProperties[slot][E_PROP_GARAGE_X];
    sPropBuilder[playerid][E_PB_GARAGE_Y] = sProperties[slot][E_PROP_GARAGE_Y];
    sPropBuilder[playerid][E_PB_GARAGE_Z] = sProperties[slot][E_PROP_GARAGE_Z];
    sPropBuilder[playerid][E_PB_GARAGE_A] = sProperties[slot][E_PROP_GARAGE_A];

    new const storageSlot = sProperties[slot][E_PROP_STORAGE_SLOT];
    if (Storage_IsValidSlot(storageSlot))
    {
        sPropBuilder[playerid][E_PB_WEIGHT_G] = Storage_GetMaxWeight(storageSlot);
        sPropBuilder[playerid][E_PB_VOLUME_ML] = Storage_GetMaxVolume(storageSlot);
    }
    else
    {
        new wG, vMl;
        Internal_GetStorageLimits(sProperties[slot][E_PROP_TYPE], wG, vMl);
        sPropBuilder[playerid][E_PB_WEIGHT_G] = wG;
        sPropBuilder[playerid][E_PB_VOLUME_ML] = vMl;
    }

    Internal_ShowBuilderDialog(playerid);
    return 1;
}

CMD:delprop(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Admin_CheckPropEditPerm(playerid, "ADMIN_PROP_DELETE"))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    new propDbId = strval(params);
    if (propDbId <= 0)
    {
        propDbId = sPropertyInsideDbId[playerid];
    }
    if (propDbId <= 0)
    {
        Properties_GetNearestProperty(playerid, 5.0, propDbId);
    }

    new const slot = Properties_FindByDbId(propDbId);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_INFO,
            "Usage: /delprop [property_id] (or stand within 5.0m of a property pickup).");
        return 1;
    }

    Internal_DeletePropertyById(playerid, propDbId);
    return 1;
}
alias:delprop("removeprop", "deleteprop");

CMD:setpropgarage(playerid, params[])
{
    if (!Character_IsLoaded(playerid))
    {
        return 1;
    }
    if (!Admin_CheckPropEditPerm(playerid, "ADMIN_PROP_GARAGE"))
    {
        return 1;
    }
    if (!Internal_CommandAllowed(playerid))
    {
        return 1;
    }

    new propDbId = strval(params);
    if (propDbId <= 0)
    {
        Properties_GetNearestProperty(playerid, 25.0, propDbId);
    }

    new const slot = Properties_FindByDbId(propDbId);
    if (slot < 0)
    {
        SendClientMessage(playerid, COLOR_UI_INFO,
            "Usage: /setpropgarage [property_id] (or stand within 25.0m of the property).");
        return 1;
    }

    GetPlayerPos(playerid,
        sProperties[slot][E_PROP_GARAGE_X],
        sProperties[slot][E_PROP_GARAGE_Y],
        sProperties[slot][E_PROP_GARAGE_Z]);
    GetPlayerFacingAngle(playerid, sProperties[slot][E_PROP_GARAGE_A]);
    if (sProperties[slot][E_PROP_GARAGE_CAPACITY] <= 0)
    {
        sProperties[slot][E_PROP_GARAGE_CAPACITY] = 2;
    }
    Internal_UpdatePropertyDb(slot);

    new msg[192], details[160];
    format(msg, sizeof(msg),
        "[Property Editor]: Set garage spawn point for Property #%d (\"%s\") to (%.2f, %.2f, %.2f, angle %.1f).",
        propDbId, sProperties[slot][E_PROP_NAME],
        sProperties[slot][E_PROP_GARAGE_X],
        sProperties[slot][E_PROP_GARAGE_Y],
        sProperties[slot][E_PROP_GARAGE_Z],
        sProperties[slot][E_PROP_GARAGE_A]);
    SendClientMessage(playerid, COLOR_UI_SUCCESS, msg);

    format(details, sizeof(details), "Updated garage spawn for property #%d", propDbId);
    Admin_AuditPropertyAction(playerid, propDbId, "ADMIN_PROP_GARAGE", propDbId, details);
    return 1;
}

stock bool:Properties_IsPlayerInside(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return false;
    }
    return (sPropertyInsideDbId[playerid] > 0);
}

stock Properties_GetInsideDbId(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0;
    }
    return sPropertyInsideDbId[playerid];
}
