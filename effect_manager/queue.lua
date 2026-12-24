-- Handles value queueing
-- Primarily meant to handle effects

---@alias QueueKey
---| "blockJumping"
---| "blockSprinting"
---| "blurryVision"
---| "cameraShaking"
---| "movementSpeed"
---| "screenEffect"
---| "strength"
---| "walkingStyle"
---| "stumble"
---| "reaction"
---| "slump"
---| "blackout"
---| "trip"
---| "rush"
---| "body"
---| "face"
---| "swerve"
---| "shakyAim"
---| "paranoia"

---@alias QueueData { value: RichEffectValue }

---@alias RichEffectValue BlockJumpingValue | BlockSprintingValue | BlurryVisionValue | CameraShakingValue | MovementSpeedValue | ScreenEffectValue | StrengthValue | StumbleValue | WalkingStyleValue | ReactionValue | SlumpValue | BlackoutValue | TripValue | RushValue | BodyValue | FaceValue | SwerveValue | ShakyAimValue | ParanoiaValue

---@alias EffectValueInput string | number | boolean | RichEffectValue

---@alias CompareFunction fun(val1: RichEffectValue, val2: RichEffectValue, thresholdIdx1: integer, thresholdIdx2: integer): integer
--- Returns -1 if val1 wins, 1 if val2 wins, 0 to use threshold fallback

---@alias NormalizeFunction fun(value: RichEffectValue): RichEffectValue
--- Adds default values for missing metadata fields and validates required fields

-- Total seconds of all direct effects together before can start actually triggering them
-- This is to prevent effects from only triggering for a few seconds unless we specifically want that
-- If we trigger without a set threshold it will set it to 0
-- Even if we haven't hit a threshold yet, the timer will still be ticking away in the background
-- We only accept lower values for new thresholds, since if there is an active threshold, that means an effect will be active, and we don't want to raise the bar for an existing effect
-- Once all of our effects are done, we will reset the threshold to 0
local thresholdToActivate = 0
local hasActivatedEffects = false

---@type table<QueueKey, table<string, QueueData>>
local queues = {}

-- Array of the keys in queues
---@type QueueKey[]
local queueKeys = {}

-- Cache the previously ran effects, so we know when to run the reset function
---@type table<QueueKey, {queueId: string, value: RichEffectValue}> @Caches the effect value, to check start/reset
local prevEffects = {}

-- onResourceStop runs when the resource stops
-- onTick runs every script tick, which is set at 1000ms
-- onTickAll runs every script tick with every queued entry of the key, for effects that stack instead of showing one winner
-- reset runs when the queue key is not running at all, to reset all effects around it, it does not get ran when the effect value changes
-- onStart runs when an effect has been started (not if it changes value, just if the effect was previously not ran at all)
-- onStop runs when a specific effect value has stopped, for example, switching between two different screenEffects, it will be ran once for the effect that was stopped, not that this will also run when reset runs, if the effect is ran

---@class EffectFunctions
---@field compare CompareFunction Comparison function to determine dominant value
---@field normalize NormalizeFunction Normalization/validation function to add defaults and validate
---@field onResourceStop fun()?
---@field onTick fun(value: RichEffectValue, queueId: string, effectMultiplier: number)?
---@field onTickAll fun(entries: table<string, QueueData>, effectMultiplier: number)? Entries by queue id
---@field reset fun()?
---@field onStart fun(value: RichEffectValue, queueId: string, effectMultiplier: number)?
---@field onStop fun(value: RichEffectValue, queueId: string, effectMultiplier: number)?

---@type table<QueueKey, EffectFunctions>
local funcs = {}

-- Deep comparison for rich effect values
-- Returns true if both represent the same effect with same metadata
---@param val1 RichEffectValue
---@param val2 RichEffectValue
---@return boolean
local function richValuesEqual(val1, val2)
    if (val1 == nil and val2 == nil) then return true end
    if (val1 == nil or val2 == nil) then return false end

    -- Compare all fields in val1
    for k, v in pairs(val1) do
        if (val2[k] ~= v) then return false end
    end

    -- Compare all fields in val2 (catch extra fields)
    for k, v in pairs(val2) do
        if (val1[k] ~= v) then return false end
    end

    return true
end

---@param key QueueKey
---@param functions EffectFunctions
function RegisterQueueKey(key, functions)
    Z.debug("[Queue] Registering queue key:", key)

    if (not Z.table.contains(queueKeys, key)) then
        queueKeys[#queueKeys+1] = key
    end

    funcs[key] = {
        compare = functions.compare,
        normalize = functions.normalize,
        onResourceStop = functions.onResourceStop,
        onTick = functions.onTick,
        onTickAll = functions.onTickAll,
        reset = functions.reset,
        onStart = functions.onStart,
        onStop = functions.onStop
    }
end

AddEventHandler("onResourceStop", function(resName)
    if (ResName ~= resName) then return end

    for  _, func in pairs(funcs) do
        if (func.onResourceStop) then func.onResourceStop() end
    end
end)

---@param queueKey QueueKey
---@param queueId string
---@param thresholdIdx? integer @Required if there is no value
---@param value? EffectValueInput
---@param newThresholdToActivate? integer | "prev" @"prev" to keep, nil/0 to restore, integer to set, total seconds of all effects together before can start actually triggering them
function AddToQueue(queueKey, queueId, thresholdIdx, value, newThresholdToActivate)
    if (Config.Settings.debug == true) then
        Z.debug("Attempting to queue...", json.encode({
            queueKey = queueKey,
            queueId = queueId,
            thresholdIdx = thresholdIdx,
            value = value,
            newThresholdToActivate = newThresholdToActivate
        }, {indent = true}))
    end

    if (not IsEffectEnabled(queueKey)) then return false end

    -- Effects the server runs have no functions here, such as needs
    if (not funcs[queueKey]) then return false end

    if (queues[queueKey] and queues[queueKey][queueId]) then
        error(("Queue already exists for queueKey: '%s' and queueId: '%s'"):format(queueKey, queueId))
        return false
    end

    -- This threshold part is a little messy and will probably be refactored in the future, but the concept is working

    -- Keep the previous threshold
    if (newThresholdToActivate == "prev") then
        newThresholdToActivate = thresholdToActivate

        -- If the don't specify a threshold, or we set it as 0, we reset it
    elseif (newThresholdToActivate == nil or newThresholdToActivate == 0) then
        thresholdToActivate = 0

        -- If we haven't activated any effects yet, and haven't set a threshold, we set it to whatever the input is
    elseif (
        not hasActivatedEffects
        and thresholdToActivate == 0
    ) then
        ---@diagnostic disable-next-line: cast-local-type
        thresholdToActivate = newThresholdToActivate or 0

        -- If we specify a threshold, we set it if it is lower than the old
    elseif (newThresholdToActivate < thresholdToActivate) then
        ---@diagnostic disable-next-line: cast-local-type
        thresholdToActivate = newThresholdToActivate
    end

    if (not value) then
        -- If we don't provide a value, that means we are using a static effect registered
        if (thresholdIdx) then
            local statusName = queueId:match("^(.+);%d+$") or queueId
            local primary, secondary = SeparateStatusName(statusName)
            local statusSettings = GetStatusSettings(primary, secondary)
            if (not statusSettings or not statusSettings.effect[thresholdIdx]) then return end

            value = statusSettings.effect[thresholdIdx][queueKey]
        else
            Z.debug("No effect value provided and no valid status name.")
            return false
        end
    end

    if (not value) then Z.debug("No value found...") return false end

    -- Normalize
    ---@diagnostic disable-next-line: cast-local-type, param-type-mismatch
    value = funcs[queueKey].normalize(value)

    local queue = queues[queueKey]
    if (not queue) then
        queue = {}
        queues[queueKey] = queue
    end

    queue[queueId] = {value = value}

    TriggerEvent("zyke_status:OnQueueUpdated")
end

local function shouldQueueRemainActive()
    return Z.table.doesTableHaveEntries(queues) == true or Z.table.doesTableHaveEntries(prevEffects) == true
end

-- Checks if the key exists in the queueKey data
---@param queueKey QueueKey
---@param queueId string
function DoseKeyExistsInQueueKey(queueKey, queueId)
    return queues[queueKey] ~= nil and queues[queueKey][queueId] ~= nil
end

---@param queueKey QueueKey
---@param queueId string
function RemoveFromQueue(queueKey, queueId)
    Z.debug("Attempting to remove from queue...", json.encode({
        queueKey = queueKey,
        queueId = queueId,
    }, {indent = true}))

    local queue = queues[queueKey]
    if (not queue) then
        Z.debug("Queue does not exist for queueKey:", queueKey)
        return false
    end

    queues[queueKey][queueId] = nil
    if (not Z.table.doesTableHaveEntries(queues[queueKey])) then
        Z.debug(("Queue for '%s' is now empty, removing queue"):format(queueKey))
        queues[queueKey] = nil
    end

    TriggerEvent("zyke_status:OnQueueUpdated")
end

--- Updates the value of an existing queue entry without removing and re-adding it
---@param queueKey QueueKey
---@param queueId string
---@param value EffectValueInput
function UpdateQueueValue(queueKey, queueId, value)
    if (not IsEffectEnabled(queueKey)) then
        RemoveFromQueue(queueKey, queueId)

        return false
    end

    local queue = queues[queueKey]
    if (not queue or not queue[queueId]) then
        Z.debug("Cannot update queue value, entry does not exist for:", queueKey, queueId)
        return false
    end

    ---@diagnostic disable-next-line: param-type-mismatch
    local normalized = funcs[queueKey].normalize(value)
    queue[queueId].value = normalized

    TriggerEvent("zyke_status:OnQueueUpdated")
end

exports("UpdateQueueValue", UpdateQueueValue)

---@param toRemove {[1]: string, [2]: string}[]
function RemoveFromQueueBulk(toRemove)
    for i = 1, #toRemove do
        RemoveFromQueue(toRemove[i][1], toRemove[i][2])
    end
end

exports("RemoveFromQueueBulk", RemoveFromQueueBulk)

-- Key, index pairs for effect hierarchies, for performance
-- We want to maintain an array where each effect has it's queue position in the config to avoid confusion
-- We process it here on start to get a quicker solution when we are managing effects
---@type table<string, table<string, integer>>
local effectHierarchy = {}
for category, values in pairs(Config.EffectHierarchy) do
    effectHierarchy[category] = {}

    for i = 1, #values do
        effectHierarchy[category][values[i]] = i
    end
end

-- What queued an entry, without its threshold: every reached threshold of a status is queued as "<status>;<index>"
---@param queueId string
---@return string
function GetQueueSource(queueId)
    return queueId:match("^(.+);%d+$") or queueId
end

---@param queueId string
---@return integer | nil
local function extractThresholdFromQueueId(queueId)
    local thresholdIdxStr = queueId:match(";(%d+)$")
    if (not thresholdIdxStr) then return nil end

    return math.tointeger(thresholdIdxStr)
end

-- The strongest entry of each source, by the key's own compare function, so stacking effects count a status once
---@param queueKey QueueKey
---@param entries table<string, QueueData>
---@return table<string, {queueId: string, value: RichEffectValue}> @ By source
function GetStrongestPerSource(queueKey, entries)
    local compareFunc = funcs[queueKey].compare
    local strongest = {}

    for queueId, entry in pairs(entries) do
        local source = GetQueueSource(queueId)
        local best = strongest[source]
        local thresholdIdx = extractThresholdFromQueueId(queueId) or 1

        if (best) then
            local result = compareFunc(entry.value, best.value, thresholdIdx, best.thresholdIdx)

            if (result == -1 or (result == 0 and thresholdIdx > best.thresholdIdx)) then best = nil end
        end

        if (not best) then
            strongest[source] = {queueId = queueId, value = entry.value, thresholdIdx = thresholdIdx}
        end
    end

    return strongest
end

-- Gets the effect that should be played this tick
-- Uses the registered compare function to determine dominance
---@param queueKey QueueKey
---@return string | nil @key of dominant value
local function getDominantValueQueueId(queueKey)
    local queue = queues[queueKey]
    if (not queue) then return nil end

    local queueLen = Z.table.count(queue)
    if (queueLen == 0) then return nil end

    local firstKey = Z.table.getFirstDictionaryKey(queue)
    if (queueLen == 1) then return firstKey end

    -- Get the compare function for this effect type
    local compareFunc = funcs[queueKey].compare
    if (not compareFunc) then
        Z.debug(("Warning: No compare function for '%s', using first value"):format(queueKey))
        return firstKey
    end

    -- Track dominant index and threshold
    local dominantKey = firstKey
    local dominantThresholdIdx = extractThresholdFromQueueId(dominantKey) or 1

    for queueId, queueData in pairs(queue) do
        local currThresholdIdx = extractThresholdFromQueueId(queueId) or 1

        -- Compare using registered function
        local result = compareFunc(
            queueData.value,          -- val1 (current)
            queue[dominantKey].value, -- val2 (dominant)
            currThresholdIdx,         -- thresholdIdx1
            dominantThresholdIdx      -- thresholdIdx2
        )

        if (result == -1) then
            -- val1 (current) wins
            dominantKey = queueId
            dominantThresholdIdx = currThresholdIdx
        elseif (result == 0) then
            -- Equal - use threshold as tiebreaker
            if (currThresholdIdx > dominantThresholdIdx) then
                dominantKey = queueId
                dominantThresholdIdx = currThresholdIdx
            end
        end
        -- result == 1 means val2 (dominant) wins, no change needed
    end

    return dominantKey
end

-- We use events to catch queue updated and then run a thread
-- This is to eliminate background threads when nothing is happening, and instantly executing the effecst once they are queued
-- This thread runs the queued effects

-- The queue keys as they are now, so keys added or removed while a tick runs can't break its loop
---@return QueueKey[]
local function getActiveQueueKeys()
    local keys = {}

    for queueKey in pairs(queues) do
        keys[#keys + 1] = queueKey
    end

    return keys
end

local queueActive = false -- Cheap flag instead of checking table population
RegisterNetEvent("zyke_status:OnQueueUpdated", function()
    if (queueActive) then return end

    local newEffects = {}

    queueActive = true
    while (queueActive) do
        local sleep = 250
        local effectMultiplier = sleep / 1000

        ---@type table<QueueKey, {queueId: string, value: RichEffectValue}>
        newEffects = {}

        -- This is to manage direct effects:
        -- If we haven't activated any effects yet, we check for a threshold
        -- If we have a threshold at 0, that means there is no active threshold, and we can skip the check if so
        -- if we have a threshold set, we check if our total duration is greater than the threshold
        -- If we run a effect via other means like a status, it will run the AddToQueue function without a threshold, which sets it to 0 and will force-start all effects
        -- With nothing left to wait for, the loop goes on to its end
        if (
            not hasActivatedEffects
            and thresholdToActivate ~= 0
            and thresholdToActivate > (Cache.directEffectsTotalDuration or 0)
            and next(queues)
        ) then goto continue end

        hasActivatedEffects = true

        -- A callback can yield, such as a reaction waiting for its sound, and the queues can change meanwhile, so each
        -- entry's value is kept before its callbacks run
        for _, queueKey in ipairs(getActiveQueueKeys()) do
            local queueData = queues[queueKey]
            if (not queueData or not Z.table.doesTableHaveEntries(queueData)) then goto continue end

            local dominantQueueId = getDominantValueQueueId(queueKey)

            if (dominantQueueId) then
                local value = queueData[dominantQueueId].value

                if (
                    -- onStart should only trigger if the previous effect was nil (and we got a new value, which we already checked)
                    -- All other changes should go under onTick
                    prevEffects[queueKey] == nil
                ) then
                    if (funcs[queueKey].onStart) then
                        funcs[queueKey].onStart(value, dominantQueueId, effectMultiplier)
                    end
                end

                if (funcs[queueKey].onTick) then
                    funcs[queueKey].onTick(value, dominantQueueId, effectMultiplier)
                end

                if (funcs[queueKey].onTickAll) then
                    funcs[queueKey].onTickAll(queueData, effectMultiplier)
                end

                -- Kept even when the entry went during a callback, so the next tick resets what was started
                newEffects[queueKey] = {queueId = dominantQueueId, value = value}
            end

            ::continue::
        end

        for queueKey, prevQueueData in pairs(prevEffects) do
            if (not newEffects[queueKey]) then
                if (funcs[queueKey].reset) then funcs[queueKey].reset() end
            end

            if (not richValuesEqual(prevEffects[queueKey], newEffects[queueKey])) then
                if (funcs[queueKey].onStop) then
                    funcs[queueKey].onStop(prevQueueData.value, prevQueueData.queueId, effectMultiplier)
                end
            end
        end

        prevEffects = newEffects

        if (not shouldQueueRemainActive()) then
            queueActive = false
        end

        ::continue::

        Wait(sleep)
    end

    -- We reset the threshold
    thresholdToActivate = 0
    hasActivatedEffects = false
end)

---@param queueKey string
function ClearEffectQueueKey(queueKey)
    queues[queueKey] = nil
end

-- Completely clears the queue effect, which will then also run the reset for all effects
-- If you wish to clear all of it really quickly, such as when switching characters
function ClearEffectQueue()
    Z.debug("[Queue] Clearing all effect queues.")

    for key in pairs(queues) do
        queues[key] = nil
    end

    for queueKey in pairs(prevEffects) do
        if (funcs[queueKey].reset) then funcs[queueKey].reset() end
    end

    -- Reset the cached effects, to avoid timing issues
    prevEffects = {}
    thresholdToActivate = 0
end

---@return string[]
function GetExistingQueueKeys()
    return queueKeys
end

exports("GetExistingQueueKeys", GetExistingQueueKeys)
exports("AddToQueue", AddToQueue)
exports("ClearEffectQueueKey", ClearEffectQueueKey)
exports("RemoveFromQueue", RemoveFromQueue)