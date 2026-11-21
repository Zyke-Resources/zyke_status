-- What went into each character's body and when, so drug tests can look further back than the current status levels
-- Heals and resets never touch it, only ClearDoseLog does. It is saved with the statuses in SavePlayerToDatabase

local settings = Config.Settings.bodyRecord
local recordedStatuses = settings.statuses

-- Real seconds one real-world hour of a curve takes
local hourSeconds = 3600 / settings.timeScale
local keepSeconds = settings.keepHours * hourSeconds

-- Seconds, doses of one name this close share an entry
local mergeWindow = 60

-- Above this the closest two doses of one name merge
local maxEntries = 200

---@param amount number
---@return number
local function roundAmount(amount)
    return Z.numbers.round(amount, 3)
end

-- Drops the entries past the keep time, the log is oldest first so they are all at the front
---@param log Dose[]
---@param now OsTime
local function pruneDoseLog(log, now)
    local cutoff = now - keepSeconds
    local count = #log
    local expired = 0

    while (expired < count and log[expired + 1].time < cutoff) do
        expired += 1
    end

    if (expired == 0) then return end

    table.move(log, expired + 1, count, 1)

    for i = count - expired + 1, count do
        log[i] = nil
    end
end

-- Merges the two doses of one name that lie closest in time, at their amount-weighted time, so the total amount stays
---@param log Dose[]
local function mergeClosestDoses(log)
    ---@type table<string, integer>
    local lastIndex = {}
    local firstIndex, secondIndex, smallestGap

    for i = 1, #log do
        local name = log[i].name
        local prevIndex = lastIndex[name]

        if (prevIndex) then
            local gap = log[i].time - log[prevIndex].time

            if (not smallestGap or gap < smallestGap) then
                firstIndex, secondIndex, smallestGap = prevIndex, i, gap
            end
        end

        lastIndex[name] = i
    end

    -- Only reached when every entry holds a different name
    if (not firstIndex) then
        table.remove(log, 1)

        return
    end

    local first, second = log[firstIndex], log[secondIndex]
    local amount = first.amount + second.amount

    first.time = math.floor((first.time * first.amount + second.time * second.amount) / amount + 0.5)
    first.amount = roundAmount(amount)

    table.remove(log, secondIndex)

    -- The merged dose moved later, keep the log oldest first
    local i = firstIndex
    while (log[i + 1] and log[i + 1].time < log[i].time) do
        log[i], log[i + 1] = log[i + 1], log[i]
        i += 1
    end
end

---@param log Dose[]
local function compactDoseLog(log)
    while (#log > maxEntries) do
        mergeClosestDoses(log)
    end
end

-- Called by every path that raises a status, with the status points asked for before clamping
---@param plyId PlayerId
---@param statusNames StatusNames
---@param amount number
function RecordDose(plyId, statusNames, amount)
    if (roundAmount(amount) <= 0.0) then return end

    local primary = statusNames[1]
    if (not recordedStatuses[primary]) then return end

    local log = Cache.doseLogs[plyId]
    if (not log) then return end

    local name = Cache.existingStatuses[primary].multi and (statusNames[2] or primary) or primary
    local now = os.time()

    pruneDoseLog(log, now)

    for i = #log, 1, -1 do
        local dose = log[i]
        if (now - dose.time >= mergeWindow) then break end

        if (dose.name == name) then
            dose.amount = roundAmount(dose.amount + amount)

            return
        end
    end

    log[#log + 1] = {name = name, amount = roundAmount(amount), time = now}

    compactDoseLog(log)
end

-- Loads the character's record, left empty when the record is turned off so nothing is recorded or saved
---@param plyId PlayerId
function LoadDoseLog(plyId)
    Cache.doseLogs[plyId] = nil

    if (not settings.enabled) then return end

    local identifier = Z.getIdentifier(plyId)
    if (not identifier) then return end

    local encoded = MySQL.scalar.await("SELECT dose_log FROM zyke_status WHERE identifier = ?", {identifier})

    -- The player may have switched character while the query ran
    if (Z.getIdentifier(plyId) ~= identifier) then return end

    local log = encoded and json.decode(encoded) or {}

    pruneDoseLog(log, os.time())
    compactDoseLog(log)

    Cache.doseLogs[plyId] = log
end

-- The record as the dose_log column holds it, nil when it was never loaded so the saved copy is kept
---@param plyId PlayerId
---@return string | nil
function EncodeDoseLog(plyId)
    local log = Cache.doseLogs[plyId]
    if (not log) then return nil end

    pruneDoseLog(log, os.time())

    return json.encode(log)
end

-- The character's doses, oldest first
---@param plyId PlayerId
---@return Dose[]
function GetDoseLog(plyId)
    local log = Cache.doseLogs[plyId]
    if (not log) then return {} end

    pruneDoseLog(log, os.time())

    return log
end

exports("GetDoseLog", GetDoseLog)

-- Each dose halves on its own, so the doses simply add up
---@param doses Dose[]
---@param name string
---@param delay number @ Seconds
---@param halfLife number @ Seconds
---@param atTime OsTime
---@return number
local function sumHalfLife(doses, name, delay, halfLife, atTime)
    local level = 0.0

    for i = 1, #doses do
        local dose = doses[i]
        local age = atTime - dose.time - delay

        if (dose.name == name and age >= 0) then
            level += dose.amount * 0.5 ^ (age / halfLife)
        end
    end

    return level
end

-- The body clears a fixed amount per hour however much is in it, as the liver does with alcohol
-- So the doses fill one level that falls in a straight line, which needs them oldest first
---@param doses Dose[]
---@param name string
---@param delay number @ Seconds
---@param perSecond number @ Status points
---@param atTime OsTime
---@return number
local function drainStraightLine(doses, name, delay, perSecond, atTime)
    local level = 0.0
    ---@type OsTime | nil
    local lastTime = nil

    for i = 1, #doses do
        local dose = doses[i]
        local countsFrom = dose.time + delay

        if (dose.name == name and countsFrom <= atTime) then
            if (lastTime) then level = math.max(0.0, level - perSecond * (countsFrom - lastTime)) end

            level += dose.amount
            lastTime = countsFrom
        end
    end

    if (not lastTime) then return 0.0 end

    return math.max(0.0, level - perSecond * (atTime - lastTime))
end

-- What is left of one substance at a moment, from a dose list oldest first such as a sealed sample's copy
---@param doses Dose[]
---@param name string
---@param curve BodyCurve
---@param atTime OsTime
---@return number level
function ComputeBodyLevel(doses, name, curve, atTime)
    local delay = (curve.delay or 0.0) * hourSeconds

    if (curve.halfLife) then return sumHalfLife(doses, name, delay, curve.halfLife * hourSeconds, atTime) end
    if (curve.perHour) then return drainStraightLine(doses, name, delay, curve.perHour / hourSeconds, atTime) end

    return drainStraightLine(doses, name, delay, 0.0, atTime)
end

exports("ComputeBodyLevel", ComputeBodyLevel)

-- What is left of one substance right now
---@param plyId PlayerId
---@param name string
---@param curve BodyCurve
---@return number level
function GetBodyLevel(plyId, name, curve)
    return ComputeBodyLevel(GetDoseLog(plyId), name, curve, os.time())
end

exports("GetBodyLevel", GetBodyLevel)

-- ComputeBodyLevel for many substances at once, so another resource sends its dose list over once instead of per substance
---@param doses Dose[]
---@param curves table<string, BodyCurve> @ By substance name
---@param atTime OsTime
---@return table<string, number> levels @ By substance name
function ComputeBodyLevels(doses, curves, atTime)
    local levels = {}

    for name, curve in pairs(curves) do
        levels[name] = ComputeBodyLevel(doses, name, curve, atTime)
    end

    return levels
end

exports("ComputeBodyLevels", ComputeBodyLevels)

---@param plyId PlayerId
---@param curves table<string, BodyCurve> @ By substance name
---@return table<string, number> levels @ By substance name
function GetBodyLevels(plyId, curves)
    return ComputeBodyLevels(GetDoseLog(plyId), curves, os.time())
end

exports("GetBodyLevels", GetBodyLevels)

-- Wipes a character's record, online by server ID or offline by character identifier
---@param plyId PlayerId | CharacterIdentifier
function ClearDoseLog(plyId)
    local identifier = type(plyId) == "string" and plyId or Z.getIdentifier(plyId)
    if (not identifier) then return end

    local onlineId = Z.getPlayerId(plyId)
    if (onlineId and Cache.doseLogs[onlineId]) then Cache.doseLogs[onlineId] = {} end

    MySQL.update("UPDATE zyke_status SET dose_log = NULL WHERE identifier = ?", {identifier})
end

exports("ClearDoseLog", ClearDoseLog)