-- Initializes all values that need to exist, such as players
-- All caches, functions etc have to be defined before

-- Hoisting this, gets populated once the base values have been registered
local baseValues = {}

-- The saved statuses over the base values, nil when nothing is saved
---@param identifier CharacterIdentifier
---@return table<StatusName, PlayerStatuses>?
local function fetchStatusFromDatabase(identifier)
    Z.debug("[FetchStatus] Fetching status from database for", identifier)

    local dbStatus = MySQL.scalar.await("SELECT data FROM zyke_status WHERE identifier = ?", {identifier})
    local decoded = dbStatus and json.decode(dbStatus)
    if (not decoded) then return nil end

    local statuses = Z.table.copy(baseValues)

    for status in pairs(Cache.existingStatuses) do
        statuses[status] = statuses[status] or {values = {}}

        if (decoded[status]) then
            for _status, statusData in pairs(decoded[status].values) do
                statuses[status].values[_status] = statusData
            end
        end
    end

    return statuses
end

---@param plyId PlayerId
local function initializePlayer(plyId)
    Z.debug("Attempting to initialize", plyId)

    local identifier = Z.getIdentifier(plyId)
    if (not identifier) then return end

    RestorePlayerFreezeStatus(plyId)

    -- Before the statuses exist, so no add can pass before the record is there to log it
    LoadDoseLog(plyId)
    LoadDelayedDoses(plyId)

    -- Everything is read before the statuses exist, a save while a query runs or after one failed would write the base
    -- values over the character's own
    local directEffects = FetchDirectEffects(identifier)
    local statuses = fetchStatusFromDatabase(identifier)

    -- The player may have left or switched character while the queries ran
    if (Z.getIdentifier(plyId) ~= identifier) then return end

    Cache.directEffects[plyId] = directEffects
    Cache.statuses[plyId] = statuses or Z.table.copy(baseValues)

    if (not statuses) then ResetStatuses(plyId) end

    -- Otherwise only adding to or setting a status adds priority players, and loaded fast draining statuses would wait
    -- for the slow interval
    if (ShouldBePriorityPlayer(plyId)) then AddPriorityPlayer(plyId) end

    SyncPlayerStatus(plyId, GetAllPrimaryStatuses())

    -- The client may have asked for them while the queries ran, and got none
    if (next(directEffects)) then SyncDirectEffects(plyId) end

    -- Naive init that runs after a while, to avoid timing issues
    -- This is for huds / systems that don't grab player data to initialize, and simply rely on events
    -- If we initialize at the same time, they may miss that window
    CreateThread(function()
        Wait(1500)
        if (not Cache.statuses[plyId]) then return end

        SyncPlayerStatus(plyId, GetAllPrimaryStatuses())
    end)

    EnsurePlayerSubStatusesCache(plyId)
end

---@param plyId PlayerId
---@param statusNames StatusNames
function EnsurePlayerSubStatus(plyId, statusNames)
    if (not plyId) then return end
    local status = Cache.statuses[plyId]

    local primary = statusNames[1]
    local secondary = statusNames[2] or statusNames[1]

    if (status) then
        if (not status[primary]) then
            Cache.statuses[plyId][primary] = {values = {}}
        end

        if (not status[primary].values[secondary]) then
            ---@diagnostic disable-next-line: missing-fields
            Cache.statuses[plyId][primary].values[secondary] = {}
        end

        for key, baseValue in pairs(Cache.existingStatuses[primary].baseValues) do
            if (Cache.statuses[plyId][primary].values[secondary][key] == nil) then
                Cache.statuses[plyId][primary].values[secondary][key] = baseValue
            end
        end
    end

    EnsureSubStatus(primary, secondary)
end

while (not QueriesExecuted) do Wait(10) end

---@param plyId PlayerId
AddEventHandler("zyke_lib:OnCharacterSelect", function(plyId)
    Z.debug("[CharacterSelect] Character selected for", plyId)
    initializePlayer(plyId)
end)

---@param plyId PlayerId
AddEventHandler("zyke_lib:OnCharacterLogout", function(plyId)
    Z.debug("[CharacterLogout] Character logged out for", plyId)

    -- The save reads the caches before it first waits, so they are dropped without waiting for the database: an
    -- unanswered query would keep the character loaded for good, and a late one would wipe the next character's
    Citizen.CreateThreadNow(function()
        SavePlayerToDatabase(plyId)
    end)

    Cache.statuses[plyId] = nil
    Cache.directEffects[plyId] = nil
    Cache.doseLogs[plyId] = nil
    UnloadDelayedDoses(plyId)
    UnloadDrugSittings(plyId)
end)

Wait(1000)

for status, values in pairs(Cache.existingStatuses) do
    -- Reversed statuses start full so every character has them, multi statuses only exist once a substance is added
    if (IsStatusReversed(status) and not values.multi) then
        baseValues[status] = {values = {[status] = Z.table.copy(values.baseValues)}}
    end
end

local players = Z.getPlayers()
for i = 1, #players do
    initializePlayer(players[i])
end

TriggerClientEvent("zyke_status:HasInitialized", -1)

-- zyke_status drains hunger and thirst itself, so the framework's own drain is off while it runs
Z.setFrameworkNeedsDecay(false)

---@param resName string
AddEventHandler("onResourceStop", function(resName)
    if (resName ~= ResName) then return end

    Z.setFrameworkNeedsDecay(true)
end)