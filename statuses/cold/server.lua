-- Moves the cold status from the client's reports of how far its outfit falls short of the weather
-- Only the client can read clothing and weather, a lie can only keep its own player warm, so the report is trusted within limits

local primary = "cold"
local settings = Config.Status.cold.base
local value = settings.value

-- No passive drain, the reports move the value
local hooks = {
    onTick = false,
}

if (not settings.enabled) then return hooks end

-- GetGameTimer of each player's last report
---@type table<PlayerId, integer>
local lastReported = {}

-- Signed amount to move the value by, towards where it settles
---@param current number
---@param exposure number @Warmth points the outfit is short of the weather, negative when dressed warmer than needed
---@param sheltered boolean
---@param seconds number
---@return number
local function getChange(current, exposure, sheltered, seconds)
    local target = sheltered and 0.0 or math.max(0.0, math.min(100.0, exposure * value.settle))

    if (current < target) then
        return math.min(target - current, GetDrainPerSecond(value.gain * exposure / 100.0) * seconds)
    end

    local warmUp = sheltered and value.shelterWarmUp or value.warmUp

    return -math.min(current - target, GetDrainPerSecond(warmUp) * seconds)
end

---@param exposure number
---@param sheltered boolean
RegisterNetEvent("zyke_status:ReportColdExposure", function(exposure, sheltered)
    local plyId = source
    if (not Cache.statuses[plyId] or IsPlayerFrozen(plyId)) then return end
    if (type(exposure) ~= "number" or exposure ~= exposure) then return end

    -- Time between reports counts at most two intervals, a gap means the player was warm or not checked
    local now = GetGameTimer()
    local interval = settings.interval * 1000
    local seconds = math.min(now - (lastReported[plyId] or now - interval), interval * 2) / 1000

    lastReported[plyId] = now

    local change = getChange(GetStatus(plyId, {primary}), math.max(-100.0, math.min(100.0, exposure)), sheltered == true, seconds)

    if (change > 0.0) then
        AddToStatus(plyId, {primary}, change)
    elseif (change < 0.0) then
        RemoveFromStatus(plyId, {primary}, -change, nil, true)
    end
end)

---@param plyId PlayerId
AddEventHandler("zyke_lib:OnCharacterLogout", function(plyId)
    lastReported[plyId] = nil
end)

AddEventHandler("playerDropped", function()
    lastReported[source] = nil
end)

return hooks