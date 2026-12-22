-- Overdoses: the server decides from its own status values, the client only holds the downed pose
-- Other resources follow them through the zyke_status:OnOverdose and zyke_status:OnOverdoseEnd server events

local settings = Config.Overdose

---@class OverdoseState
---@field status string @ The status that tipped the player over, ex. "high.ghb"
---@field kind string @ "depressant" or "stimulant"
---@field since OsTime
---@field pumpFinished? boolean @ A stomach pump finished, the wait for help has yet to count it

---@type table<PlayerId, OverdoseState>
local overdosed = {}

-- os.time() of each player's last warning
---@type table<PlayerId, OsTime>
local lastWarned = {}

-- Seconds
local warnCooldown = 60

---@param plyId PlayerId
---@return boolean
function IsOverdosed(plyId)
    return overdosed[plyId] ~= nil
end

exports("IsOverdosed", IsOverdosed)

-- The overdose state of a player, nil when they are not overdosed
---@param plyId PlayerId
---@return OverdoseState?
function GetOverdose(plyId)
    return overdosed[plyId]
end

exports("GetOverdose", GetOverdose)

-- How close a player is to an overdose, 1.0 or more is an overdose
---@param plyId PlayerId
---@return number
function GetPlayerOverdoseLoad(plyId)
    return (GetOverdoseLoad(CreateStatusValueReader(Cache.statuses[plyId])))
end

exports("GetOverdoseLoad", GetPlayerOverdoseLoad)

-- Clears the overdose state without touching the statuses
---@param plyId PlayerId
---@param reason "revived" | "recovered" | "healed" | "reset" | "died" | "left" | "dropped"
function EndOverdose(plyId, reason)
    local state = overdosed[plyId]
    if (not state) then return end

    overdosed[plyId] = nil

    if (reason ~= "dropped") then
        Player(plyId).state:set("zyke_status:overdose", nil, true)
        TriggerClientEvent("zyke_status:ClearOverdose", plyId, reason)
    end

    TriggerEvent("zyke_status:OnOverdoseEnd", plyId, reason)
end

-- Brings every overdose substance down to Config.Overdose.reviveTo of its `at`, so the player does not go down again
---@param plyId PlayerId
local function lowerSubstances(plyId)
    -- A dangerous combination still in the body counts, so the load ends at reviveTo with it
    local combinations = GetActiveCombinations(CreateStatusValueReader(Cache.statuses[plyId]))

    for name, substance in pairs(settings.substances) do
        local primary, secondary = SplitEffectStatusName(name)
        local limit = substance.at * settings.reviveTo / GetCombinationMultiplier(combinations, name, "overdose")

        if (GetStatus(plyId, {primary, secondary}) > limit) then
            SetStatusValue(plyId, {primary, secondary}, limit)
        end
    end
end

-- Lowers the overdose substances and ends the overdose
---@param plyId PlayerId
---@param reason? "revived" | "recovered"
---@return boolean @ Whether the player was overdosed
function ReviveOverdose(plyId, reason)
    if (not overdosed[plyId]) then return false end

    lowerSubstances(plyId)
    EndOverdose(plyId, reason or "revived")

    return true
end

exports("ReviveOverdose", ReviveOverdose)

-- Server only, so a client can not revive itself
---@param plyId PlayerId
AddEventHandler("zyke_status:ReviveOverdose", function(plyId)
    ReviveOverdose(plyId)
end)

-- Leaves the medic time to help after a finished stomach pump, see Config.Overdose.pumpGrace
---@param plyId PlayerId
function NoteFinishedPump(plyId)
    local state = overdosed[plyId]
    if (not state) then return end

    state.pumpFinished = true
end

-- What happens to a downed player nobody helped in time
---@param plyId PlayerId
---@param since OsTime
local function waitForHelp(plyId, since)
    local left, holdLeft = settings.waitForHelp, settings.pumpHold or 180
    local grace = settings.pumpGrace or 60
    local graceLeft = grace
    local lastAt = os.time()

    CreateThread(function()
        while (left > 0) do
            Wait(1000)

            local state = overdosed[plyId]
            if (not state or state.since ~= since) then return end

            local now = os.time()
            local passed = now - lastAt

            lastAt = now

            -- A stomach pump holds the clock, only for so long in total so starting it over and over can't either
            if (holdLeft > 0 and IsBeingPumped(plyId)) then
                holdLeft -= passed
            else
                left -= passed
            end

            -- What all pumps together add is capped, so pumping again and again can't stretch the wait either
            if (state.pumpFinished) then
                local added = math.min(math.max(grace - math.max(left, 0), 0), graceLeft)

                left = math.max(left, 0) + added
                graceLeft -= added
                state.pumpFinished = nil
            end
        end

        local outcome = DeathSystem and settings.afterWaiting or settings.afterWaitingWithoutDeathScript
        if (outcome == "recover") then
            ReviveOverdose(plyId, "recovered")

            return
        end

        TriggerClientEvent("zyke_status:OverdoseDie", plyId)
    end)
end

---@param plyId PlayerId
---@param statusName string
---@param kind string
local function startOverdose(plyId, statusName, kind)
    local now = os.time()

    overdosed[plyId] = {status = statusName, kind = kind, since = now}

    Player(plyId).state:set("zyke_status:overdose", {status = statusName, kind = kind}, true)
    TriggerClientEvent("zyke_status:ApplyOverdose", plyId, statusName, kind, settings.mode)
    TriggerEvent("zyke_status:OnOverdose", plyId, statusName, kind)

    if (settings.mode == "down" and settings.waitForHelp > 0) then
        waitForHelp(plyId, now)
    end
end

-- Starts an overdose when the load reaches 1.0, and warns from Config.Overdose.warnAt
---@param plyId PlayerId
function CheckOverdose(plyId)
    if (not settings.enabled or overdosed[plyId] or IsPlayerFrozen(plyId)) then return end

    local load, statusName, kind = GetOverdoseLoad(CreateStatusValueReader(Cache.statuses[plyId]))
    if (not statusName or not kind) then return end

    if (load >= 1.0) then
        if (Z.isPlayerDead(plyId)) then return end

        startOverdose(plyId, statusName, kind)

        return
    end

    if (load < settings.warnAt) then return end

    local now = os.time()
    if (now - (lastWarned[plyId] or 0) < warnCooldown) then return end

    lastWarned[plyId] = now

    Z.notify(plyId, kind == "stimulant" and "overdoseWarnStimulant" or "overdoseWarnDepressant")
end

-- A death script's revive ends the overdose the same way our own revive does
---@param plyId PlayerId
Z.medical.onRevive(function(plyId)
    ReviveOverdose(plyId)
end)

---@param plyId PlayerId
Z.medical.onRespawn(function(plyId)
    ReviveOverdose(plyId, "recovered")
end)

-- Lowered on any death, or a player revived by a script that never heals the statuses would go down again at once
---@param plyId PlayerId
Z.medical.onDeath(function(plyId)
    lowerSubstances(plyId)
    EndOverdose(plyId, "died")
end)

---@param plyId PlayerId
AddEventHandler("zyke_lib:OnCharacterLogout", function(plyId)
    EndOverdose(plyId, "left")

    lastWarned[plyId] = nil
end)

AddEventHandler("playerDropped", function()
    EndOverdose(source, "dropped")

    lastWarned[source] = nil
end)