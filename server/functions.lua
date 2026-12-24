---@param plyId PlayerId
---@return table<StatusName, PlayerStatuses>
function GetAllRawStatuses(plyId)
    return Cache.statuses[plyId] or {}
end

exports("GetAllRawStatuses", GetAllRawStatuses)

-- Second return is if initialized
---@param plyId PlayerId
---@param statusNames StatusNames
---@return {value: number} | PlayerStatus | AddictionStatus, boolean
function GetRawStatus(plyId, statusNames)
    local primary, secondary = statusNames[1], statusNames[2] or statusNames[1]
    local statuses = Cache.statuses[plyId]

    if (not statuses) then return {value = 0.0}, false end
    if (not statuses[primary]) then return {value = 0.0}, false end
    if (not statuses[primary].values) then return {value = 0.0}, false end
    if (not statuses[primary].values[secondary]) then return {value = 0.0}, false end

    return statuses[primary].values[secondary], true
end

exports("GetRawStatus", GetRawStatus)

-- Cache when you last had an update, so that we can attempt to keep the data up to date smoother
-- Utilizing a 25ms threshold we can catch everything that wants to update and perform it instantly
-- All requests within a second of the first update will be queued and executed once the timeout is done
-- This approach keeps the data up to date, without spamming spamming just in case there's tons requests to update every second.
-- This is different from clientSyncQueue, as that just collects what has to be synced
---@type table<PlayerId, OsTime>
local clientLastUpdated = {}

-- Create a queue, to prevent multiple events being sent
---@type table<PlayerId, {toSync: table<StatusName, true>}>
local clientSyncQueue = {}

-- Cache for better performance
local backwardsCompatibility = Config.Settings.backwardsCompatibility

local esxSetMethodUpdateInterval = {}

---@type table<PlayerId, OsTime>
local qbSetMethodUpdateInterval = {}

---@type table<PlayerId, OsTime>
local stressStateBagLastUpdated = {}

---@type table<PlayerId, boolean>
local stressStateBagPending = {}

---@param plyId PlayerId
AddEventHandler("zyke_lib:OnCharacterLogout", function(plyId)
    esxSetMethodUpdateInterval[plyId] = nil
    qbSetMethodUpdateInterval[plyId] = nil
    stressStateBagLastUpdated[plyId] = nil
    stressStateBagPending[plyId] = nil
    clientSyncQueue[plyId] = nil
    clientLastUpdated[plyId] = nil
end)

-- Grab the correct interval
-- For check framework, then check hud overriding
local playerInstanceUpdateInterval = Config.Settings.playerInstanceUpdate.frameworks[Framework] or 300

for hudName, interval in pairs(Config.Settings.playerInstanceUpdate.hudOverriding) do
    local state = GetResourceState(hudName)

    if (
        state == "started" or
        state == "starting" or
        -- For the stop checks, they most likely wouldn't have the resource on their server if they weren't using it
        -- So it is probably just not started yet
        state == "stopped" or
        state == "stopping"
    ) then
        playerInstanceUpdateInterval = interval
        break
    end
end

-- To preverse performance, we rarely update the framework data because it uses a lot of performance as is not needed during slow thread updating
-- However, when using an item directly, the update is very sluggish because of the wait, and in some cases may break altogether
-- To combat this, on use, we force a framework update, along with skipping any extended waiting period
-- There is still a 100ms threshold to catch everything to bundle the update, but that is negligable
---@param plyId PlayerId
---@param primary StatusName | StatusName[]
function SyncPlayerStatus(plyId, primary)
    if (Config.Settings.debug) then
        Z.debug("[SyncPlayerStatus] Syncing", type(primary) == "table" and table.concat(primary, ", ") or primary, "for", plyId)
    end

    local createdQueue = false
    if (not clientSyncQueue[plyId]) then
        clientSyncQueue[plyId] = {toSync = {}}
        createdQueue = true
    end

    if (type(primary) ~= "table") then
        clientSyncQueue[plyId].toSync[primary] = true
    else
        for i = 1, #primary do
            clientSyncQueue[plyId].toSync[primary[i]] = true
        end
    end

    if (not createdQueue) then return end

    CreateThread(function()
        if (os.time() - (clientLastUpdated[plyId] or 0) < 1) then
            -- If the last request was made in the span of a second, wait to sync
            while (clientLastUpdated[plyId] ~= nil and os.time() - clientLastUpdated[plyId] < 1) do Wait(100) end -- 1s limit before sending event
        else
            -- Wait a small bit to catch multiple requests to bundle them
            Wait(25)
        end

        -- Make sure the player is still active
        if (not Cache.statuses[plyId]) then
            clientSyncQueue[plyId] = nil
            return
        end

        local statuses = {}
        for key in pairs(clientSyncQueue[plyId].toSync) do
            ---@type table | "nil"
            local val = Cache.statuses[plyId][key]
            if (val == nil) then
                val = "nil" -- Set to nil, to recognize it being removed on the client
            end

            statuses[key] = val
        end

        clientSyncQueue[plyId] = nil
        clientLastUpdated[plyId] = os.time()

        -- FRAMEWORK COMPATIBILITY STUFF
        -- The code below looks a little messy, basically:
        -- We trigger the events & methods the framework does by default, so we can remain fully backwards compatible
        -- Since we don't want to trigger duplicate events, we provide our data in their events, and catch their events on our client side under their name to apply
        -- If you don't have it enabled, we will just send it via our own events
        -- This method is sloppy, but allows us slightly better performance since there is one less event to send and intercept

        if (backwardsCompatibility.enabled == true) then
            local compatStatus = CompatibilityFuncs.CreateBasePlayerStatus(plyId)
            if (statuses.stress ~= nil) then
                local now = os.time()
                local remainingThrottle = 1 - (now - (stressStateBagLastUpdated[plyId] or 0))
                if (remainingThrottle <= 0) then
                    stressStateBagLastUpdated[plyId] = now
                    Player(plyId).state:set("stress", GetStatus(plyId, {"stress"}), true)
                elseif (not stressStateBagPending[plyId]) then
                    stressStateBagPending[plyId] = true

                    CreateThread(function()
                        Wait(remainingThrottle * 1000)
                        stressStateBagPending[plyId] = nil
                        if (not Cache.statuses[plyId]) then return end

                        stressStateBagLastUpdated[plyId] = os.time()
                        Player(plyId).state:set("stress", GetStatus(plyId, {"stress"}), true)
                    end)
                end
            end

            if (NeedsInMetadata == false) then
                -- Updated every minute by default in ESX
                if (os.time() - (esxSetMethodUpdateInterval[plyId] or 0) >= playerInstanceUpdateInterval) then
                    esxSetMethodUpdateInterval[plyId] = os.time()

                    local player = Z.getPlayerData(plyId)
                    if (not player) then return end

                    player.set("status", compatStatus)
                end

                TriggerClientEvent("zyke_status:compatibility:onTick", plyId, compatStatus, statuses)
            elseif (NeedsInMetadata) then
                -- Updated every 5 minutes by default in QB, or once at the end when food is consumed
                -- TODO: Create some function for zyke_consumables to trigger, onFinished or something, so that we can track when we should perform a manual save
                if (os.time() - (qbSetMethodUpdateInterval[plyId] or 0) >= playerInstanceUpdateInterval) then
                    qbSetMethodUpdateInterval[plyId] = os.time()

                    local written = Z.setPlayerMetadata(plyId, "hunger", compatStatus?.hunger or 0.0)
                    if (not written) then return end

                    Z.setPlayerMetadata(plyId, "thirst", compatStatus?.thirst or 0.0)
                    Z.setPlayerMetadata(plyId, "stress", compatStatus?.stress or 0.0)
                end

                TriggerClientEvent("hud:client:UpdateNeeds", plyId, compatStatus?.hunger or 0, compatStatus?.thirst or 0, statuses)
                TriggerClientEvent("hud:client:UpdateStress", plyId, compatStatus?.stress or 0)
            end
        else
            TriggerClientEvent("zyke_status:SyncStatus", plyId, statuses)
        end
    end)
end

-- Returns the entire table to modify
-- This will always go through, since every player is initialized
-- The only exception is if the player has not yet selected a character
-- The secondary, if using multi, is not always guaranteed to exist
---@param plyId PlayerId
---@param primary PrimaryName
---@return PlayerStatuses | nil
function GetPlayerBaseStatusTable(plyId, primary)
    return Cache.statuses[plyId] and Cache.statuses[plyId][primary] or nil
end

---@param plyId PlayerId
---@param statusNames StatusNames
---@return number
function GetStatus(plyId, statusNames)
    local value = GetPlayerBaseStatusTable(plyId, statusNames[1])
    if (not value) then return 0.0 end

    if (statusNames[2] ~= nil and value.values[statusNames[2]] ~= nil) then return value.values[statusNames[2]]?.value or 0.0 end
    if (value.values[statusNames[1]] ~= nil) then return value.values[statusNames[1]]?.value or 0.0 end

    return 0.0
end

exports("GetStatus", GetStatus)

---@param plyId PlayerId
---@param statusNames StatusNames
---@param amount number
---@param skipEnsuring? boolean @Only use if you have a pool with ensured players
---@param isDrain? boolean @Passive drain from the status tick, which never shows the decrease notification
function RemoveFromStatus(plyId, statusNames, amount, skipEnsuring, isDrain)
    if (Cache.statuses[plyId] == nil) then return end

    local isValid = IsValidStatus(statusNames)
    if (not isValid) then Z.debug(("Invalid status has attempted to be removed: %s %s, invoker: %s"):format(tostring(statusNames[1]), tostring(statusNames[2] or statusNames[1]), GetInvokingResource())) return end

    if (Config.Settings.debug) then
        Z.debug(("[RemoveFromStatus] Removing %s from %s.%s for %s"):format(amount, statusNames[1], statusNames[2] or statusNames[1], plyId))
    end

    if (not skipEnsuring) then
        EnsurePlayerSubStatus(plyId, statusNames)
    end

    local prevValue = GetStatus(plyId, statusNames)
    local hasRemoved = Cache.existingStatuses[statusNames[1]].onRemove(plyId, statusNames, amount)

    if (hasRemoved) then
        SyncPlayerStatus(plyId, statusNames[1])

        if (not isDrain) then NotifyStatusDecrease(plyId, statusNames, prevValue) end
    end
end

exports("RemoveFromStatus", RemoveFromStatus)

local qbActions = NeedsInMetadata and {["stress"] = true, ["hunger"] = true, ["thirst"] = true} or nil

---@param plyId PlayerId
---@param statusNames StatusNames
---@param amount number
---@param skipEnsuring? boolean @Only use if you have a pool with ensured players
function SetStatusValue(plyId, statusNames, amount, skipEnsuring)
    if (Cache.statuses[plyId] == nil) then return end

    local isValid = IsValidStatus(statusNames)
    if (not isValid) then Z.debug(("Invalid status has attempted to be set: %s %s, invoker: %s"):format(tostring(statusNames[1]), tostring(statusNames[2] or statusNames[1]), GetInvokingResource())) return end

    if (Config.Settings.debug) then
        Z.debug(("[SetStatusValue] Setting %s.%s to %s for %s"):format(statusNames[1], statusNames[2] or statusNames[1], amount, plyId))
    end

    if (Cache.existingStatuses[statusNames[1]].onSet) then
        if (not skipEnsuring) then
            EnsurePlayerSubStatus(plyId, statusNames)
        end

        local prevValue = GetStatus(plyId, statusNames)
        local hasRemoved, newVal = Cache.existingStatuses[statusNames[1]].onSet(plyId, statusNames, amount)

        -- All QB status actions are set, which they update instantly, so we'll mimic this
        if (qbActions and qbActions[statusNames[1]]) then Z.setPlayerMetadata(plyId, statusNames[1], newVal) end
        if (IsStatusPriority(statusNames[1], statusNames[2])) then AddPriorityPlayer(plyId) end

        if (hasRemoved) then
            -- Setting a status higher is a dose of the difference
            RecordDose(plyId, statusNames, amount - prevValue)

            if (amount > prevValue) then OnStatusDosed(plyId, statusNames, prevValue) end

            SyncPlayerStatus(plyId, statusNames[1])
            NotifyStatusDecrease(plyId, statusNames, prevValue)
        end
    end
end

exports("SetStatusValue", SetStatusValue)

-- We ensure that the statuses added will be handled in some way, otherwise they will indefinently just stay on our characters unless manually removed
---@param statusNames StatusNames
---@return boolean
function IsValidStatus(statusNames)
    if (not Config.Status[statusNames[1]]) then return false end

    local existingStatus = Cache.existingStatuses[statusNames[1]]
    if (not existingStatus) then return false end

    -- Verify if the status is allowed to have a substatus
    local primary = statusNames[1]
    local secondary = statusNames[2] or statusNames[1]
    if (existingStatus.multi == false and secondary ~= primary) then return false end

    return true
end

-- Whether a status type is registered, so other resources can pick it over their own fallback
---@param primary PrimaryName
---@return boolean
function HasStatus(primary)
    return Cache.existingStatuses[primary] ~= nil
end

exports("HasStatus", HasStatus)

-- Add value to the status
---@param plyId PlayerId
---@param statusNames StatusNames
---@param amount number
---@param skipEnsuring? boolean @Only use if you have a pool with ensured players
---@param isSwallowed? boolean @ Taken by mouth, the body record keeps it in the stomach until it is absorbed. False for a dose that never went down the throat, nil leaves it to Config.Treatment.stomach.swallowed
---@param isUse? boolean @ False for a high that is not a use of its own, such as a cut or bench dust, which adds no addiction
function AddToStatus(plyId, statusNames, amount, skipEnsuring, isSwallowed, isUse)
    if (Cache.statuses[plyId] == nil) then return end

    local isValid = IsValidStatus(statusNames)
    if (not isValid) then Z.debug(("Invalid status has attempted to be added: %s %s, invoker: %s"):format(tostring(statusNames[1]), tostring(statusNames[2] or statusNames[1]), GetInvokingResource())) return end

    if (Config.Settings.debug) then
        Z.debug(("[AddToStatus] Adding %s to %s.%s for %s"):format(amount, statusNames[1], statusNames[2] or statusNames[1], plyId))
    end

    if (not skipEnsuring) then
        EnsurePlayerSubStatus(plyId, statusNames)
    end

    local prevValue = GetStatus(plyId, statusNames)
    local hasAdded = Cache.existingStatuses[statusNames[1]].onAdd(plyId, statusNames, amount)
    if (IsStatusPriority(statusNames[1], statusNames[2])) then
        AddPriorityPlayer(plyId)
    end

    if (hasAdded) then
        RecordDose(plyId, statusNames, amount, isSwallowed)
        NoteRehabDose(plyId, statusNames)
        OnStatusDosed(plyId, statusNames, prevValue)
        SyncPlayerStatus(plyId, statusNames[1])

        if (statusNames[1] == "addiction") then
            NoteOwnAddiction(statusNames[2] or statusNames[1])
        elseif (statusNames[1] == "high" and isUse ~= false) then
            CountDrugUse(plyId, statusNames[2] or statusNames[1], amount, isSwallowed)
        end
    end
end

exports("AddToStatus", AddToStatus)

-- AddToStatus for a dose taken by mouth, such as a pill or an edible of a drug that is also smoked. Until it is absorbed
-- it is in the stomach, where a stomach pump can still take it out
---@param plyId PlayerId
---@param statusNames StatusNames
---@param amount number
function AddSwallowedDose(plyId, statusNames, amount)
    AddToStatus(plyId, statusNames, amount, false, true)
end

exports("AddSwallowedDose", AddSwallowedDose)

-- Automatically chooses add/remove based on amount being positive or negative
---@param plyId PlayerId
---@param statusNames StatusNames
---@param amount number
---@param skipEnsuring? boolean @Only use if you have a pool with ensured players
function AutoToStatus(plyId, statusNames, amount, skipEnsuring)
    if (amount > 0.0) then
        AddToStatus(plyId, statusNames, amount, skipEnsuring)
    else
        amount = math.abs(amount)
        RemoveFromStatus(plyId, statusNames, amount, skipEnsuring)
    end
end

exports("AutoToStatus", AutoToStatus)

-- Writes the statuses, the body record and the doses on the way in one query, so a failure can never leave a dose both
-- landed and still waiting
---@param plyId PlayerId
function SavePlayerToDatabase(plyId)
    local statuses = Cache.statuses[plyId]
    if (not statuses) then return end

    local plyIdentifier = Z.getIdentifier(plyId)
    if (not plyIdentifier) then return end

    local columns = {"data", "direct_effects"}
    local values = {json.encode(statuses), json.encode(Cache.directEffects[plyId])}
    local encodedDoseLog = EncodeDoseLog(plyId)
    local encodedQueuedDoses, isQueueEmpty = EncodeDelayedDoses(plyId)

    if (encodedDoseLog) then
        columns[#columns + 1] = "dose_log"
        values[#values + 1] = encodedDoseLog
    end

    if (encodedQueuedDoses) then
        columns[#columns + 1] = "queued_doses"
        values[#values + 1] = encodedQueuedDoses
    end

    local updates, params = {}, {plyIdentifier}

    for i = 1, #columns do
        updates[i] = columns[i] .. " = ?"
        params[i + 1] = values[i]
        params[#columns + i + 1] = values[i]
    end

    local query = ("INSERT INTO zyke_status (identifier, %s) VALUES (?%s) ON DUPLICATE KEY UPDATE %s"):format(table.concat(columns, ", "), (", ?"):rep(#columns), table.concat(updates, ", "))

    Z.debug("Saving status for", plyIdentifier, "to database.")

    -- A refused query throws, and the logout that waits on this still has to clear the character
    local isSaved, reason = pcall(MySQL.query.await, query, params)

    if (not isSaved) then
        print(("^1[%s] Saving the status of %s failed: %s^7"):format(ResName, plyIdentifier, tostring(reason)))

        return
    end

    -- Another character may have taken the slot while the query ran
    if (isQueueEmpty and Z.getIdentifier(plyId) == plyIdentifier) then ConfirmDelayedDosesCleared(plyId) end
end

-- Runs onReset for all statuses the player has registered
---@param plyId PlayerId
function ResetStatuses(plyId)
    if (not Cache.statuses[plyId]) then return end

    for primary, statusValues in pairs(Cache.statuses[plyId]) do
        for statusName in pairs(statusValues.values) do
            Z.debug("[ResetStauses] Resetting", primary .. "." .. statusName, "for", plyId)
            Cache.existingStatuses[primary].onReset(plyId, {primary, statusName})
        end

        SyncPlayerStatus(plyId, primary)
    end

    EndOverdose(plyId, "reset")
end

exports("ResetStatuses", ResetStatuses)

-- Runs onSoftReset and falls back to onReset for all statuses the player has registered
---@param plyId PlayerId
function SoftResetStatuses(plyId)
    if (not Cache.statuses[plyId]) then return end

    for primary, statusValues in pairs(Cache.statuses[plyId]) do
        for statusName in pairs(statusValues.values) do
            Z.debug("[SoftResetStatuses] Resetting", primary .. "." .. statusName, "for", plyId)

            if (Cache.existingStatuses[primary].onSoftReset) then
                Cache.existingStatuses[primary].onSoftReset(plyId, {primary, statusName})
            else
                Cache.existingStatuses[primary].onReset(plyId, {primary, statusName})
            end
        end

        SyncPlayerStatus(plyId, primary)
    end

    EndOverdose(plyId, "reset")
end

exports("SoftResetStatuses", SoftResetStatuses)

local playerHealAuth = {}

-- Function to heal a player, and reset their stats
-- It uses softReset if it exists, falls back to the onReset function
---@param plyId PlayerId
function HealPlayer(plyId)
    Z.debug(("[HEALING] Healing %s"):format(plyId))

    EndOverdose(plyId, "healed")
    SoftResetStatuses(plyId)

    -- Slightly unsafe event due to FiveM limitations, however, we do warn about heals that are not properly ran
    playerHealAuth[plyId] = true
    TriggerClientEvent("zyke_status:OnHealPlayer", plyId)
end

RegisterNetEvent("zyke_status:OnHealPlayer", function()
    if (not playerHealAuth[source]) then
        Z.debug(("^1[WARNING] Player %s has ran the healing event without being authorized to do so. Possible exploit attempt. ^7"):format(source))
    end

    SyncPlayerStatus(source, GetAllPrimaryStatuses())

    playerHealAuth[source] = nil
end)

exports("HealPlayer", HealPlayer)

---@alias BulkAction "add" | "remove" | "set"

-- Run one bulk export instead of multiple requests
-- Has no benefits except for a cleaner layout when triggering multiple effects
-- Will be processed top to bottom of list
---@param plyId PlayerId
---@param actions {[1]: BulkAction, [2]: StatusNames, [3]: number}[]
function BulkAction(plyId, actions)
    Z.debug(("[BulkAction] Processing %s actions for %s"):format(#actions, plyId))

    for i = 1, #actions do
        if (actions[i][1] == "add") then
            AddToStatus(plyId, actions[i][2], actions[i][3])
        elseif (actions[i][1] == "remove") then
            RemoveFromStatus(plyId, actions[i][2], actions[i][3])
        elseif (actions[i][1] == "set") then
            SetStatusValue(plyId, actions[i][2], actions[i][3])
        else
            Z.debug(("Player %s attempted to trigger an incorrect action:"):format(plyId), json.encode(actions[i]))
        end
    end
end

exports("BulkAction", BulkAction)

-- Pre-load and cache an array of all the primary status names
---@type PrimaryName[]
local primaryStatuses = {}
for statusName in pairs(Cache.existingStatuses) do
    primaryStatuses[#primaryStatuses+1] = statusName
end

---@return PrimaryName[]
function GetAllPrimaryStatuses()
    return primaryStatuses
end