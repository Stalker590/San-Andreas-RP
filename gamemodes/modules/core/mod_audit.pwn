/*
 * =============================================================================
 *  SAN ANDREAS RP - Transaction Audit Logger Module (sarpEngine REST Bridge)
 *  File:      gamemodes/modules/core/mod_audit.pwn
 *  Phase:     ROADMAP [1.4, 16.3] - Range-Partitioned PostgreSQL Audit Trail
 *  Encoding:  Windows-1251 (CP1251) without BOM
 * =============================================================================
 */

#if defined _mod_audit_included
    #endinput
#endif
#define _mod_audit_included

#include <YSI_Coding\y_hooks>

#define AUDIT_BUFFER_CAPACITY                   (50)
#define AUDIT_ACTION_TYPE_LEN                   (33)
#define AUDIT_ENTITY_NAME_LEN                   (49)
#define AUDIT_DETAILS_MAX_LEN                   (256)
#define AUDIT_BATCH_JSON_MAX_LEN                (16384)
#define AUDIT_LOCAL_FALLBACK_FILE               "audit_fallback.log"

enum E_AUDIT_RECORD
{
    bool:E_AUDIT_USED,
    E_AUDIT_ACTOR_CHAR_ID,
    E_AUDIT_ADMIN_ACCOUNT_ID,
    E_AUDIT_TARGET_ACCOUNT_ID,
    E_AUDIT_TARGET_CHAR_ID,
    E_AUDIT_ACTION_TYPE[AUDIT_ACTION_TYPE_LEN],
    E_AUDIT_SOURCE_ENTITY[AUDIT_ENTITY_NAME_LEN],
    E_AUDIT_TARGET_ENTITY[AUDIT_ENTITY_NAME_LEN],
    E_AUDIT_ITEM_DEF_ID,
    E_AUDIT_AMOUNT,
    E_AUDIT_DETAILS[AUDIT_DETAILS_MAX_LEN],
    E_AUDIT_TIMESTAMP
};

static stock sAuditBuffer[AUDIT_BUFFER_CAPACITY][E_AUDIT_RECORD];
static stock sAuditBufferCount = 0;
static stock sTotalAuditEventsLogged = 0;
static stock sAuditBatchJsonBuffer[AUDIT_BATCH_JSON_MAX_LEN];

static stock Internal_WriteAuditFallbackLine(slot)
{
    new File:logFile = fopen(AUDIT_LOCAL_FALLBACK_FILE, io_append);
    if (!logFile)
    {
        return 0;
    }

    new line[512];
    format(line, sizeof(line),
        "[ts=%d] actor=%d | admin=%d | target_acc=%d | target_char=%d | action=%s | src=%s | dst=%s | item=%d | amount=%d | details=%s\r\n",
        sAuditBuffer[slot][E_AUDIT_TIMESTAMP],
        sAuditBuffer[slot][E_AUDIT_ACTOR_CHAR_ID],
        sAuditBuffer[slot][E_AUDIT_ADMIN_ACCOUNT_ID],
        sAuditBuffer[slot][E_AUDIT_TARGET_ACCOUNT_ID],
        sAuditBuffer[slot][E_AUDIT_TARGET_CHAR_ID],
        sAuditBuffer[slot][E_AUDIT_ACTION_TYPE],
        sAuditBuffer[slot][E_AUDIT_SOURCE_ENTITY],
        sAuditBuffer[slot][E_AUDIT_TARGET_ENTITY],
        sAuditBuffer[slot][E_AUDIT_ITEM_DEF_ID],
        sAuditBuffer[slot][E_AUDIT_AMOUNT],
        sAuditBuffer[slot][E_AUDIT_DETAILS]);

    fwrite(logFile, line);
    fclose(logFile);
    return 1;
}

static stock Internal_FlushAuditBufferToEngine(bool:syncFlush = false)
{
    if (sAuditBufferCount <= 0)
    {
        return 0;
    }

    new const countToFlush = sAuditBufferCount;

    if (!DB_IsConnected())
    {
        for (new i = 0; i < countToFlush; i++)
        {
            if (sAuditBuffer[i][E_AUDIT_USED])
            {
                Internal_WriteAuditFallbackLine(i);
                sAuditBuffer[i][E_AUDIT_USED] = false;
            }
        }
        sAuditBufferCount = 0;
        return countToFlush;
    }

    sAuditBatchJsonBuffer[0] = '\0';
    strcat(sAuditBatchJsonBuffer, "{\"entries\":[", sizeof(sAuditBatchJsonBuffer));

    new rowJson[768];
    new escAction[96];
    new escSource[128];
    new escTarget[128];
    new escDetails[512];
    new appendedRows = 0;

    for (new i = 0; i < countToFlush; i++)
    {
        if (!sAuditBuffer[i][E_AUDIT_USED])
        {
            continue;
        }

        Bridge_EscapeJson(sAuditBuffer[i][E_AUDIT_ACTION_TYPE], escAction, sizeof(escAction));
        Bridge_EscapeJson(sAuditBuffer[i][E_AUDIT_SOURCE_ENTITY], escSource, sizeof(escSource));
        Bridge_EscapeJson(sAuditBuffer[i][E_AUDIT_TARGET_ENTITY], escTarget, sizeof(escTarget));
        Bridge_EscapeJson(sAuditBuffer[i][E_AUDIT_DETAILS], escDetails, sizeof(escDetails));

        format(rowJson, sizeof(rowJson),
            "%s{\"actor_char_id\":%d,\"admin_account_id\":%d,\"target_account_id\":%d,\"target_char_id\":%d,\"action_type\":\"%s\",\"source_entity\":\"%s\",\"target_entity\":\"%s\",\"item_def_id\":%d,\"amount\":%d,\"details\":\"%s\"}",
            (appendedRows > 0) ? (",") : (""),
            sAuditBuffer[i][E_AUDIT_ACTOR_CHAR_ID],
            sAuditBuffer[i][E_AUDIT_ADMIN_ACCOUNT_ID],
            sAuditBuffer[i][E_AUDIT_TARGET_ACCOUNT_ID],
            sAuditBuffer[i][E_AUDIT_TARGET_CHAR_ID],
            escAction,
            escSource,
            escTarget,
            sAuditBuffer[i][E_AUDIT_ITEM_DEF_ID],
            sAuditBuffer[i][E_AUDIT_AMOUNT],
            escDetails);

        strcat(sAuditBatchJsonBuffer, rowJson, sizeof(sAuditBatchJsonBuffer));
        sAuditBuffer[i][E_AUDIT_USED] = false;
        appendedRows++;
    }

    sAuditBufferCount = 0;

    if (appendedRows > 0)
    {
        strcat(sAuditBatchJsonBuffer, "]}", sizeof(sAuditBatchJsonBuffer));
        if (syncFlush)
        {
            Engine_CallSyncInit("POST", "/admin/audit/log", sAuditBatchJsonBuffer);
        }
        else
        {
            Engine_RequestAsync(
                INVALID_PLAYER_ID,
                0,
                "POST",
                "/admin/audit/log",
                sAuditBatchJsonBuffer,
                "OnAuditBatchInserted",
                "d",
                appendedRows);
        }
    }

    return appendedRows;
}

stock Audit_LogAdmin(
    admin_account_id,
    target_account_id,
    target_char_id,
    actor_char_id,
    const action_type[],
    const source[],
    const target[],
    item_def_id,
    amount,
    const details[])
{
    if (sAuditBufferCount >= AUDIT_BUFFER_CAPACITY)
    {
        Internal_FlushAuditBufferToEngine(false);
    }

    new const slot = sAuditBufferCount;
    if (slot < 0 || slot >= AUDIT_BUFFER_CAPACITY)
    {
        return 0;
    }

    sAuditBuffer[slot][E_AUDIT_USED] = true;
    sAuditBuffer[slot][E_AUDIT_ACTOR_CHAR_ID] = (actor_char_id > 0) ? actor_char_id : 0;
    sAuditBuffer[slot][E_AUDIT_ADMIN_ACCOUNT_ID] = (admin_account_id > 0) ? admin_account_id : 0;
    sAuditBuffer[slot][E_AUDIT_TARGET_ACCOUNT_ID] = (target_account_id > 0) ? target_account_id : 0;
    sAuditBuffer[slot][E_AUDIT_TARGET_CHAR_ID] = (target_char_id > 0) ? target_char_id : 0;
    format(sAuditBuffer[slot][E_AUDIT_ACTION_TYPE], AUDIT_ACTION_TYPE_LEN, "%s", action_type);
    format(sAuditBuffer[slot][E_AUDIT_SOURCE_ENTITY], AUDIT_ENTITY_NAME_LEN, "%s", source);
    format(sAuditBuffer[slot][E_AUDIT_TARGET_ENTITY], AUDIT_ENTITY_NAME_LEN, "%s", target);
    sAuditBuffer[slot][E_AUDIT_ITEM_DEF_ID] = (item_def_id > 0) ? item_def_id : 0;
    sAuditBuffer[slot][E_AUDIT_AMOUNT] = amount;
    format(sAuditBuffer[slot][E_AUDIT_DETAILS], AUDIT_DETAILS_MAX_LEN, "%s", details);
    sAuditBuffer[slot][E_AUDIT_TIMESTAMP] = gettime();

    sAuditBufferCount++;
    sTotalAuditEventsLogged++;

    if (sAuditBufferCount >= AUDIT_BUFFER_CAPACITY)
    {
        Internal_FlushAuditBufferToEngine(false);
    }
    return 1;
}

stock Audit_Log(
    actor_char_id,
    const action_type[],
    const source[],
    const target[],
    item_def_id,
    amount,
    const details[])
{
    return Audit_LogAdmin(0, 0, 0, actor_char_id, action_type, source, target, item_def_id, amount, details);
}

stock Audit_FlushBufferSync()
{
    new const flushed = Internal_FlushAuditBufferToEngine(true);
    printf("%s [Core/Audit] The audit buffer is synchronized via sarpEngine (records flushed: %d, total for session: %d).",
        SERVER_LOG_PREFIX, flushed, sTotalAuditEventsLogged);
    return flushed;
}

stock Audit_GetTotalLoggedCount()
{
    return sTotalAuditEventsLogged;
}

forward OnAuditBatchInserted(insertedCount);
public OnAuditBatchInserted(insertedCount)
{
    #pragma unused insertedCount
    return 1;
}

task Tick_AuditBufferFlush[5000]()
{
    if (Main_IsServerShuttingDown())
    {
        return;
    }
    if (sAuditBufferCount > 0)
    {
        Internal_FlushAuditBufferToEngine(false);
    }
}

hook OnGameModeInit()
{
    sAuditBufferCount = 0;
    sTotalAuditEventsLogged = 0;
    for (new i = 0; i < AUDIT_BUFFER_CAPACITY; i++)
    {
        sAuditBuffer[i][E_AUDIT_USED] = false;
    }

    Audit_Log(
        0,
        "SERVER_STARTUP",
        "CORE_ENGINE",
        "AUDIT_SUBSYSTEM",
        0,
        1,
        "Initializing the SAN ANDREAS RP transaction audit subsystem over sarpEngine"
    );

    printf("%s [Core/Audit] The audit subsystem has been initialized (batch buffer capacity: %d records / 5 sec).",
        SERVER_LOG_PREFIX, AUDIT_BUFFER_CAPACITY);
    return 1;
}
