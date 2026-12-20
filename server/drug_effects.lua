-- Dose times for timed statuses, overheating reports and waking a slumped player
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

-- A fallback overdose check, a high that drains still counts towards an overdose until it is gone
CreateThread(function()
    while (true) do
        Wait(bodyInterval * 1000)

        local frozenPlys = GetFrozenPlayers()

        for plyId, statuses in pairs(Cache.statuses) do
            if (not frozenPlys[plyId] and statuses.high and next(statuses.high.values)) then CheckOverdose(plyId) end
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