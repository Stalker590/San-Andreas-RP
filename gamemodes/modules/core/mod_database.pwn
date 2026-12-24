/*
 * =============================================================================
 *  SAN ANDREAS RP - Persistence & Dirty-Flag Facade Over sarpEngine Bridge
 *  File:      gamemodes/modules/core/mod_database.pwn
 *  Phase:     ROADMAP [1.3, 16.3] - Thin Persistence Facade Delegating to mod_bridge
 *  Encoding:  Windows-1251 (CP1251) without BOM
 * =============================================================================
 */

#if defined _mod_database_included
    #endinput
#endif
#define _mod_database_included

#include <YSI_Coding\y_hooks>

#define MAX_DIRTY_QUEUE_ENTRIES                 (1024)
#define DIRTY_ENDPOINT_MAX_LEN                  (64)
#define DIRTY_PAYLOAD_MAX_LEN                   (2048)
#define DIRTY_FLUSH_BATCH_LIMIT                 (20)

enum E_DIRTY_QUEUE_ENTRY
{
    bool:E_DIRTY_ACTIVE,
    E_DIRTY_ENTITY_TYPE:E_DIRTY_TYPE,
    E_DIRTY_ENTITY_ID,
    E_DIRTY_QUEUED_AT,
    E_DIRTY_ENDPOINT[DIRTY_ENDPOINT_MAX_LEN],
    E_DIRTY_JSON_PAYLOAD[DIRTY_PAYLOAD_MAX_LEN]
};

static stock sDirtyQueue[MAX_DIRTY_QUEUE_ENTRIES][E_DIRTY_QUEUE_ENTRY];
static stock Iterator:sDirtyQueueIter<MAX_DIRTY_QUEUE_ENTRIES>;
static stock bool:sBatchFlushInProgress = false;

static stock Internal_DefaultEndpointForDirtyType(E_DIRTY_ENTITY_TYPE:entityType, endpoint[], maxLen = sizeof(endpoint))
{
    switch (entityType)
    {
        case DIRTY_ENTITY_CHARACTER:  format(endpoint, maxLen, "/characters/save");
        case DIRTY_ENTITY_INJURY:     format(endpoint, maxLen, "/characters/injuries/save");
        case DIRTY_ENTITY_VEHICLE:    format(endpoint, maxLen, "/vehicles/save");
        case DIRTY_ENTITY_ENTERPRISE: format(endpoint, maxLen, "/economy/enterprises/save");
        case DIRTY_ENTITY_STORAGE:    format(endpoint, maxLen, "/storages/update");
        default:                      format(endpoint, maxLen, "/characters/save");
    }
    return 1;
}

stock bool:DB_IsConnected()
{
    return Bridge_IsConnected();
}

stock bool:DB_EnqueueDirtyEndpoint(E_DIRTY_ENTITY_TYPE:entityType, entityId, const endpoint[], const jsonPayload[])
{
    if (entityType == DIRTY_ENTITY_NONE || entityId <= 0 || endpoint[0] == '\0' || jsonPayload[0] == '\0')
    {
        return false;
    }

    foreach (new slot : sDirtyQueueIter)
    {
        if (sDirtyQueue[slot][E_DIRTY_ACTIVE] &&
            sDirtyQueue[slot][E_DIRTY_TYPE] == entityType &&
            sDirtyQueue[slot][E_DIRTY_ENTITY_ID] == entityId)
        {
            format(sDirtyQueue[slot][E_DIRTY_ENDPOINT], DIRTY_ENDPOINT_MAX_LEN, "%s", endpoint);
            format(sDirtyQueue[slot][E_DIRTY_JSON_PAYLOAD], DIRTY_PAYLOAD_MAX_LEN, "%s", jsonPayload);
            sDirtyQueue[slot][E_DIRTY_QUEUED_AT] = gettime();
            return true;
        }
    }

    new freeSlot = Iter_Free(sDirtyQueueIter);
    if (freeSlot == INVALID_ITERATOR_SLOT)
    {
        DB_FlushDirtyBatch(DIRTY_FLUSH_BATCH_LIMIT);
        freeSlot = Iter_Free(sDirtyQueueIter);
        if (freeSlot == INVALID_ITERATOR_SLOT)
        {
            return false;
        }
    }

    Iter_Add(sDirtyQueueIter, freeSlot);
    sDirtyQueue[freeSlot][E_DIRTY_ACTIVE] = true;
    sDirtyQueue[freeSlot][E_DIRTY_TYPE] = entityType;
    sDirtyQueue[freeSlot][E_DIRTY_ENTITY_ID] = entityId;
    sDirtyQueue[freeSlot][E_DIRTY_QUEUED_AT] = gettime();
    format(sDirtyQueue[freeSlot][E_DIRTY_ENDPOINT], DIRTY_ENDPOINT_MAX_LEN, "%s", endpoint);
    format(sDirtyQueue[freeSlot][E_DIRTY_JSON_PAYLOAD], DIRTY_PAYLOAD_MAX_LEN, "%s", jsonPayload);
    return true;
}

stock bool:DB_EnqueueDirtyQuery(E_DIRTY_ENTITY_TYPE:entityType, entityId, const jsonPayload[])
{
    new endpoint[DIRTY_ENDPOINT_MAX_LEN];
    Internal_DefaultEndpointForDirtyType(entityType, endpoint, sizeof(endpoint));
    return DB_EnqueueDirtyEndpoint(entityType, entityId, endpoint, jsonPayload);
}

stock DB_FlushDirtyBatch(maxCount = DIRTY_FLUSH_BATCH_LIMIT)
{
    new flushedCount = 0;
    new slotsToRemove[DIRTY_FLUSH_BATCH_LIMIT];
    new removeCount = 0;

    foreach (new slot : sDirtyQueueIter)
    {
        if (flushedCount >= maxCount || removeCount >= DIRTY_FLUSH_BATCH_LIMIT)
        {
            break;
        }

        if (sDirtyQueue[slot][E_DIRTY_ACTIVE] && sDirtyQueue[slot][E_DIRTY_JSON_PAYLOAD][0] != '\0')
        {
            if (Bridge_IsConnected())
            {
                Engine_RequestAsync(
                    INVALID_PLAYER_ID,
                    0,
                    "POST",
                    sDirtyQueue[slot][E_DIRTY_ENDPOINT],
                    sDirtyQueue[slot][E_DIRTY_JSON_PAYLOAD],
                    "OnDatabaseDirtyQueryFlushed",
                    "dd",
                    _:sDirtyQueue[slot][E_DIRTY_TYPE],
                    sDirtyQueue[slot][E_DIRTY_ENTITY_ID]);
            }
            sDirtyQueue[slot][E_DIRTY_ACTIVE] = false;
            sDirtyQueue[slot][E_DIRTY_ENDPOINT][0] = '\0';
            sDirtyQueue[slot][E_DIRTY_JSON_PAYLOAD][0] = '\0';
            slotsToRemove[removeCount++] = slot;
            flushedCount++;
        }
    }

    for (new i = 0; i < removeCount; i++)
    {
        Iter_Remove(sDirtyQueueIter, slotsToRemove[i]);
    }
    return flushedCount;
}

stock DB_FlushAllDirtySync()
{
    new totalFlushed = 0;
    foreach (new slot : sDirtyQueueIter)
    {
        if (sDirtyQueue[slot][E_DIRTY_ACTIVE] && sDirtyQueue[slot][E_DIRTY_JSON_PAYLOAD][0] != '\0')
        {
            if (Bridge_IsConnected())
            {
                Engine_CallSyncInit("POST", sDirtyQueue[slot][E_DIRTY_ENDPOINT], sDirtyQueue[slot][E_DIRTY_JSON_PAYLOAD]);
            }
            sDirtyQueue[slot][E_DIRTY_ACTIVE] = false;
            sDirtyQueue[slot][E_DIRTY_ENDPOINT][0] = '\0';
            sDirtyQueue[slot][E_DIRTY_JSON_PAYLOAD][0] = '\0';
            totalFlushed++;
        }
    }
    Iter_Clear(sDirtyQueueIter);

    new const pending = SarpBridge_PendingCount();
    if (pending > 0)
    {
        printf("%s [Core/Database] Waiting for %d background sarpEngine HTTP requests to complete...",
            SERVER_LOG_PREFIX, pending);
    }

    printf("%s [Core/Database] Forced save of Dirty-Flag queue via sarpEngine (updated entities: %d).",
        SERVER_LOG_PREFIX, totalFlushed);
    return totalFlushed;
}

stock DB_GetPendingDirtyCount()
{
    return Iter_Count(sDirtyQueueIter);
}

forward OnDatabaseDirtyQueryFlushed(entityType, entityId);
public OnDatabaseDirtyQueryFlushed(entityType, entityId)
{
    #pragma unused entityType, entityId
    return 1;
}

timer OnDatabaseDirtyBatchSlice[100]()
{
    if (Main_IsServerShuttingDown())
    {
        sBatchFlushInProgress = false;
        return;
    }

    DB_FlushDirtyBatch(DIRTY_FLUSH_BATCH_LIMIT);
    if (Iter_Count(sDirtyQueueIter) > 0)
    {
        defer OnDatabaseDirtyBatchSlice();
    }
    else
    {
        sBatchFlushInProgress = false;
    }
}

task Tick_DatabaseDirtyFlush[60000]()
{
    if (Main_IsServerShuttingDown())
    {
        return;
    }
    if (Iter_Count(sDirtyQueueIter) > 0 && !sBatchFlushInProgress)
    {
        sBatchFlushInProgress = true;
        defer OnDatabaseDirtyBatchSlice();
    }
}

hook OnGameModeInit()
{
    Iter_Init(sDirtyQueueIter);
    for (new i = 0; i < MAX_DIRTY_QUEUE_ENTRIES; i++)
    {
        sDirtyQueue[i][E_DIRTY_ACTIVE] = false;
        sDirtyQueue[i][E_DIRTY_TYPE] = DIRTY_ENTITY_NONE;
        sDirtyQueue[i][E_DIRTY_ENTITY_ID] = 0;
        sDirtyQueue[i][E_DIRTY_QUEUED_AT] = 0;
        sDirtyQueue[i][E_DIRTY_ENDPOINT][0] = '\0';
        sDirtyQueue[i][E_DIRTY_JSON_PAYLOAD][0] = '\0';
    }
    printf("%s [Core/Database] Thin persistence facade connected to sarpEngine bridge (status: %s).",
        SERVER_LOG_PREFIX,
        Bridge_IsConnected() ? ("CONNECTED") : ("DISCONNECTED"));
    return 1;
}
