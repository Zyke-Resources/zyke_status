-- Dose times for timed statuses, the body effects' thirst, overheating reports and waking a slumped player
-- The client reads dosedAt and since against GetCloudTimeAsInt, so both are os.time() seconds

local bodySettings = Config.DrugEffects.body

-- Seconds
local bodyInterval = 10

-- Stamps the dose time on a timed status, a dose on an empty value starts a new episode
---@param plyId PlayerId
---@param statusNames StatusNames
---@param prevValue number
function OnStatusDosed(plyId, statusNames, prevValue)
    local primary = statusNames[1]
    if (not StatusTypes[primary]?.timed) then return end

    local entry = GetPlayerBaseStatusTable(plyId, primary)?.values[statusNames[2] or primary]
    if (not entry) then return end

    local now = os.time()

    entry.dosedAt = now

    if (prevValue <= 0.0 or not entry.since) then
        entry.since = now
    end

    CheckOverdose(plyId)
end

-- Highest value of a body field over the thresholds a status has reached, thresholds below the active one stay queued
---@param name string @ primary.secondary
---@param statusData PlayerStatus
---@param field string
---@return number
local function getBodyValue(name, statusData, field)
    local thresholdIdx = GetEffectThreshold(name, statusData)
    if (thresholdIdx == -1) then return 0.0 end

    local primary, secondary = SeparateStatusName(name)
    local settings = GetStatusSettings(primary, secondary)
    if (not settings) then return 0.0 end

    local highest = 0.0

    for i = 1, thresholdIdx do
        local threshold = settings.effect[i]
        local body = threshold.body
        local value = type(body) == "table" and not HasEffectEnded(threshold, "body", statusData.value, IsStatusReversed(primary)) and body[field]

        if (value and value > highest) then
            highest = value
        end
    end

    return highest
end

-- Extra thirst per hour from the body effects of a player's highs
---@param plyId PlayerId
---@return number
local function getBodyThirst(plyId)
    local high = GetPlayerBaseStatusTable(plyId, "high")
    if (not high) then return 0.0 end

    local thirst = 0.0

    for secondary, statusData in pairs(high.values) do
        thirst += getBodyValue("high." .. secondary, statusData, "thirst")
    end

    return thirst
end

-- Body thirst and a fallback overdose check, a high that drains still counts towards an overdose until it is gone
CreateThread(function()
    while (true) do
        Wait(bodyInterval * 1000)

        local frozenPlys = GetFrozenPlayers()

        for plyId, statuses in pairs(Cache.statuses) do
            if (frozenPlys[plyId] or not statuses.high or not next(statuses.high.values)) then goto continue end

            CheckOverdose(plyId)

            local thirst = getBodyThirst(plyId)
            if (thirst > 0.0) then
                RemoveFromStatus(plyId, {"thirst"}, GetDrainPerSecond(thirst) * bodyInterval, nil, true)
            end

            ::continue::
        end
    end
end)

-- GetGameTimer of each player's last overheating report
---@type table<PlayerId, integer>
local lastOverheatReport = {}

-- A client reports overheating every 10 seconds, it only costs that player thirst, so the report is trusted at that rate
RegisterNetEvent("zyke_status:ReportOverheating", function()
    local plyId = source
    if (not Cache.statuses[plyId] or IsPlayerFrozen(plyId)) then return end

    local now = GetGameTimer()
    if (now - (lastOverheatReport[plyId] or 0) < bodyInterval * 1000 - 500) then return end

    lastOverheatReport[plyId] = now

    RemoveFromStatus(plyId, {"thirst"}, bodySettings.thirst, nil, true)
end)

-- Ends a player's slump or blackout early, such as a friend shaking them awake
---@param plyId PlayerId
---@return boolean @ Whether the player was slumped or blacked out
function WakePlayer(plyId)
    local hold = Player(plyId).state["zyke_status:hold"]
    if (hold ~= "slump" and hold ~= "blackout") then return false end

    TriggerClientEvent("zyke_status:WakeUp", plyId)

    return true
end

exports("WakePlayer", WakePlayer)

---@param plyId PlayerId
AddEventHandler("zyke_lib:OnCharacterLogout", function(plyId)
    lastOverheatReport[plyId] = nil
end)

AddEventHandler("playerDropped", function()
    lastOverheatReport[source] = nil
end)