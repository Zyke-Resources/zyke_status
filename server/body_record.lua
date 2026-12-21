-- What went into each character's body and when, so drug tests can look further back than the current status levels
-- Heals and resets never touch it, only ClearDoseLog does. It is saved with the statuses in SavePlayerToDatabase

local settings = Config.Settings.bodyRecord
local recordedStatuses = settings.statuses
local stomach = Config.Treatment.stomach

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

    -- A merged dose has no single time it was swallowed at, only a log far over its size merges, and those doses are old
    first.swallowed, first.keep = nil, nil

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
---@param isSwallowed? boolean @ Whether it went through the stomach, nil leaves it to Config.Treatment.stomach.swallowed
function RecordDose(plyId, statusNames, amount, isSwallowed)
    if (roundAmount(amount) <= 0.0) then return end

    local primary = statusNames[1]
    if (not recordedStatuses[primary]) then return end

    local log = Cache.doseLogs[plyId]
    if (not log) then return end

    local name = Cache.existingStatuses[primary].multi and (statusNames[2] or primary) or primary
    local now = os.time()

    if (isSwallowed == nil) then isSwallowed = stomach.swallowed[name] == true end

    pruneDoseLog(log, now)

    for i = #log, 1, -1 do
        local dose = log[i]
        if (now - dose.time >= mergeWindow) then break end

        -- A sip of a drink and a pull of a joint of the same name stay apart, only one of them is in the stomach
        if (dose.name == name and (dose.swallowed ~= nil) == isSwallowed) then
            dose.amount = roundAmount(dose.amount + amount)

            if (isSwallowed) then
                -- A pump's share only applies to what was in the stomach then, not to what is swallowed after it
                dose.swallowed = roundAmount(dose.swallowed * (dose.keep or 1.0) + amount)
                dose.keep = nil
            end

            return
        end
    end

    log[#log + 1] = {name = name, amount = roundAmount(amount), time = now, swallowed = isSwallowed and roundAmount(amount) or nil}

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

-- Share of a swallowed dose still in the stomach, a third at half the absorb time and none at the end of it
---@param name string
---@param age number @ Seconds since the dose
---@return number share
local function getUnabsorbedShare(name, age)
    local minutes = stomach.absorbMinutes[name] or stomach.absorbMinutes.default
    local progress = age / (minutes * 60)
    if (progress >= 1.0) then return 0.0 end

    return (1.0 - math.max(0.0, progress)) ^ 1.6
end

-- Status points of one swallowed dose that are still in the stomach
---@param dose Dose
---@param now OsTime
---@return number points
local function getDoseInStomach(dose, now)
    if (not dose.swallowed) then return 0.0 end

    return dose.swallowed * (dose.keep or 1.0) * getUnabsorbedShare(dose.name, now - dose.time)
end

-- Status points still in the stomach, by substance name, with swallowed doses that are queued to land. A substance with
-- nothing left is not in the list
---@param plyId PlayerId
---@return table<string, number> contents
function GetStomachContents(plyId)
    local log = GetDoseLog(plyId)
    local now = os.time()
    local contents = {}

    for i = #log, 1, -1 do
        local amount = getDoseInStomach(log[i], now)

        if (amount > 0.0) then contents[log[i].name] = (contents[log[i].name] or 0.0) + amount end
    end

    AddQueuedToContents(plyId, contents)

    return contents
end

exports("GetStomachContents", GetStomachContents)

-- Takes a share of what is still in the stomach out of the body, as a pump or charcoal does. It never reached the blood,
-- so it is taken off the doses too and tests find less, and the same share of what is queued never lands. What was
-- already absorbed stays
---@param plyId PlayerId
---@param share number @ 0.0 to 1.0
---@return table<string, number> taken @ Status points of doses that had landed, by substance name
---@return table<string, number> takenQueued @ Status points that had not landed yet, by substance name
function TakeFromStomach(plyId, share)
    local log = GetDoseLog(plyId)
    local now = os.time()
    local taken = {}

    share = Z.numbers.clamp(share, 0.0, 1.0)

    for i = #log, 1, -1 do
        local dose = log[i]
        local amount = getDoseInStomach(dose, now) * share

        if (amount > 0.0) then
            dose.amount = roundAmount(math.max(0.0, dose.amount - amount))
            dose.keep = Z.numbers.round((dose.keep or 1.0) * (1.0 - share), 4)
            taken[dose.name] = (taken[dose.name] or 0.0) + amount
        end
    end

    return taken, TakeFromQueued(plyId, share)
end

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