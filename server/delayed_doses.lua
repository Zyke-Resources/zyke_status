-- Doses that land later, such as a pill's onset or an edible building up. The resource giving one hands it over once, so
-- a stomach pump reaches what has not landed yet, and a relog or a restart keeps it. It is saved with the statuses, and
-- the wait stands still while the character is offline or frozen

local stomach = Config.Treatment.stomach
local recordedStatuses = Config.Settings.bodyRecord.statuses

-- Seconds between two beats of the queue
local tickSeconds = 2

-- Longest a dose can wait, and longest it can build up
local maxSeconds = 3600

-- Most doses that wait at once, one past this lands now, so the queued_doses column can always hold the queue
local maxQueued = 100

---@class QueuedDose
---@field names StatusNames
---@field total number @ Status points, less what a pump took before they landed
---@field given number @ Status points that have landed
---@field startsAt OsTime
---@field ramp integer @ Seconds it builds up over, 0 lands at once
---@field swallowed boolean
---@field isUse? boolean @ False for a cut, as AddToStatus' isUse
---@field offset? integer @ Only in the database: startsAt less the time of the save

-- Each loaded character's doses still on the way, by player
---@type table<PlayerId, QueuedDose[]>
local queued = {}

-- Players whose queued_doses column holds something, so an emptied queue is written once more to clear it
---@type table<PlayerId, boolean>
local isStored = {}

---@param value any
---@return integer seconds
local function toSeconds(value)
    return math.floor(Z.numbers.clamp(tonumber(value) or 0, 0, maxSeconds))
end

-- The name the body record keeps a dose of these statuses under
---@param statusNames StatusNames
---@return string name
local function getDoseName(statusNames)
    local primary = statusNames[1]

    return Cache.existingStatuses[primary].multi and (statusNames[2] or primary) or primary
end

---@class QueueDoseOptions
---@field delay? number @ Seconds before the first of it lands
---@field ramp? number @ Seconds it builds up over after that
---@field swallowed? boolean @ As AddToStatus' isSwallowed
---@field isUse? boolean @ As AddToStatus' isUse

-- Adds to a status later, the same as AddToStatus would. A dose with no delay and no ramp lands at once
---@param plyId PlayerId
---@param statusNames StatusNames
---@param amount number
---@param options? QueueDoseOptions
---@return boolean queued @ False when the player has no statuses loaded or the dose is not one
function QueueDose(plyId, statusNames, amount, options)
    if (Cache.statuses[plyId] == nil) then return false end
    if (type(statusNames) ~= "table" or type(statusNames[1]) ~= "string" or not IsValidStatus(statusNames)) then return false end
    if (type(amount) ~= "number" or not (amount > 0.0 and amount < math.huge)) then return false end

    if (type(options) ~= "table") then options = {} end

    local delay, ramp = toSeconds(options.delay), toSeconds(options.ramp)
    local isSwallowed = options.swallowed

    if (isSwallowed == nil) then isSwallowed = stomach.swallowed[getDoseName(statusNames)] == true end

    local list = queued[plyId] or {}

    if ((delay == 0 and ramp == 0) or #list >= maxQueued) then
        AddToStatus(plyId, statusNames, amount, false, isSwallowed, options.isUse)

        return true
    end

    queued[plyId] = list
    list[#list + 1] = {
        names = {statusNames[1], statusNames[2]},
        total = amount,
        given = 0.0,
        startsAt = os.time() + delay,
        ramp = ramp,
        swallowed = isSwallowed == true,
        isUse = options.isUse,
    }

    -- Saved at once, so a hard stop before the next save keeps it
    CreateThread(function()
        SavePlayerToDatabase(plyId)
    end)

    return true
end

exports("QueueDose", QueueDose)

-- Lands what is due of each dose
---@param plyId PlayerId
---@param now OsTime
local function landDue(plyId, now)
    local list = queued[plyId]

    for i = #list, 1, -1 do
        local dose = list[i]
        local share = 0.0

        if (now >= dose.startsAt) then share = dose.ramp > 0 and math.min(1.0, (now - dose.startsAt) / dose.ramp) or 1.0 end

        local due = dose.total * share - dose.given

        if (share >= 1.0) then table.remove(list, i) end

        if (due > 0.001) then
            dose.given += due

            AddToStatus(plyId, dose.names, due, false, dose.swallowed, dose.isUse)
        end
    end
end

-- The swallowed doses still on the way are in the stomach, a pump's share of them never lands
---@param plyId PlayerId
---@param share number @ 0.0 to 1.0
---@return table<string, number> taken @ Status points by substance name
function TakeFromQueued(plyId, share)
    local list = queued[plyId] or {}
    local taken = {}

    for i = 1, #list do
        local dose = list[i]
        local amount = dose.swallowed and math.max(0.0, dose.total - dose.given) * share or 0.0

        if (amount > 0.0) then
            local name = getDoseName(dose.names)

            dose.total -= amount
            taken[name] = (taken[name] or 0.0) + amount
        end
    end

    return taken
end

-- Adds what is swallowed and still on the way to the stomach's contents, for the statuses the body record keeps
---@param plyId PlayerId
---@param contents table<string, number> @ Status points by substance name, changed in place
function AddQueuedToContents(plyId, contents)
    local list = queued[plyId] or {}

    for i = 1, #list do
        local dose = list[i]
        local left = dose.total - dose.given

        if (dose.swallowed and left > 0.001 and recordedStatuses[dose.names[1]]) then
            local name = getDoseName(dose.names)

            contents[name] = (contents[name] or 0.0) + left
        end
    end
end

-- Loads the character's doses on the way, before its statuses exist
---@param plyId PlayerId
function LoadDelayedDoses(plyId)
    queued[plyId] = nil

    local identifier = Z.getIdentifier(plyId)
    if (not identifier) then return end

    local encoded = MySQL.scalar.await("SELECT queued_doses FROM zyke_status WHERE identifier = ?", {identifier})

    -- The player may have switched character while the query ran
    if (Z.getIdentifier(plyId) ~= identifier) then return end

    local now = os.time()
    local saved = encoded and json.decode(encoded) or {}
    local list = {}

    for i = 1, #saved do
        local dose = saved[i]

        -- A status that has since been removed is left out
        if (IsValidStatus(dose.names)) then
            dose.startsAt = now + dose.offset
            dose.offset = nil
            list[#list + 1] = dose
        end
    end

    queued[plyId] = list
    isStored[plyId] = #saved > 0
end

-- The doses on the way as the queued_doses column holds them, nil when there is nothing to write: never loaded, so the
-- saved copy is kept, or none now and none saved
---@param plyId PlayerId
---@return string | nil encoded
---@return boolean isEmpty @ The write clears the column, tell ConfirmDelayedDosesCleared once it has gone through
function EncodeDelayedDoses(plyId)
    local list = queued[plyId]
    if (not list or (#list == 0 and not isStored[plyId])) then return nil, false end

    if (#list > 0) then isStored[plyId] = true end

    local now = os.time()
    local saved = {}

    for i = 1, #list do
        local dose = list[i]

        saved[i] = {names = dose.names, total = dose.total, given = dose.given, offset = dose.startsAt - now, ramp = dose.ramp, swallowed = dose.swallowed, isUse = dose.isUse}
    end

    return json.encode(saved), #saved == 0
end

-- The column is cleared, nothing is left to write unless a dose was queued meanwhile
---@param plyId PlayerId
function ConfirmDelayedDosesCleared(plyId)
    if (queued[plyId] and #queued[plyId] == 0) then isStored[plyId] = nil end
end

---@param plyId PlayerId
function UnloadDelayedDoses(plyId)
    queued[plyId] = nil
    isStored[plyId] = nil
end

-- Puts the doses off by the time the player's statuses stood still
---@param plyId PlayerId
---@param seconds integer
local function holdBack(plyId, seconds)
    local list = queued[plyId]

    for i = 1, #list do
        list[i].startsAt += seconds
    end
end

CreateThread(function()
    local lastBeat = os.time()

    while (true) do
        Wait(tickSeconds * 1000)

        -- Collected first, landing a dose runs other scripts' handlers, which may queue for someone new
        local players = {}

        for plyId in pairs(queued) do
            players[#players + 1] = plyId
        end

        local now = os.time()

        for i = 1, #players do
            local plyId = players[i]

            -- A player who is leaving has no statuses, what is left stays for the next load
            if (queued[plyId] and Cache.statuses[plyId]) then
                if (IsPlayerFrozen(plyId)) then
                    holdBack(plyId, now - lastBeat)
                else
                    landDue(plyId, now)
                end
            end
        end

        lastBeat = now
    end
end)