-- The felt value of statuses as queued effects need it, see shared/felt_value.lua

-- The status a queue id belongs to, "high.lsd;3" gives the entry of high.lsd, nil for ids that are no status
---@param queueId string
---@return PlayerStatus?, string?
function GetQueueStatusEntry(queueId)
    local name = queueId:match("^([^;]+);%d+$")
    if (not name or not Cache.statuses) then return nil end

    local primary, secondary = SeparateStatusName(name)
    local entry = Cache.statuses[primary] and Cache.statuses[primary].values[secondary]

    return entry, name
end

-- How far the felt value has come from the threshold that queued `key` to the next threshold that has `key` too, 0.0
-- to 1.0, with that next threshold's value, so a number such as a shake's intensity glides between them
---@param queueId string @ "high.lsd;3"
---@param key QueueKey
---@return number progress, any nextValue @ 0.0 and nil when no later threshold has the key
function GetThresholdGlide(queueId, key)
    local idx = math.tointeger(tonumber(queueId:match(";(%d+)$")))
    local entry, name = GetQueueStatusEntry(queueId)
    if (not idx or not entry or not name) then return 0.0, nil end

    local primary, secondary = SeparateStatusName(name)
    local settings = GetStatusSettings(primary, secondary)
    local effects = settings and settings.effect
    if (not effects or not effects[idx]) then return 0.0, nil end
    if (effects[idx].ends and effects[idx].ends[key]) then return 0.0, nil end

    for i = idx + 1, #effects do
        local nextValue = effects[i][key]

        if (nextValue ~= nil) then
            local from = effects[idx].threshold
            local span = effects[i].threshold - from
            if (span == 0.0) then return 0.0, nil end

            local progress = (GetFeltValue(settings, entry) - from) / span

            return math.max(0.0, math.min(1.0, progress)), nextValue
        end
    end

    return 0.0, nil
end

-- A number of an effect's value now, part way to the same number at the next threshold that has the effect
---@param val table
---@param queueId string
---@param key QueueKey
---@param field string
---@return number
function GetGlidedNumber(val, queueId, key, field)
    local progress, nextValue = GetThresholdGlide(queueId, key)
    local nextNumber = type(nextValue) == "table" and nextValue[field]
    if (not nextNumber) then return val[field] end

    return val[field] + (nextNumber - val[field]) * progress
end

-- The phase of a high for other scripts, nil while the player is not on it
---@param substance string @ Sub-status of high, ex. "lsd"
---@return HighPhase?, number? @ The phase and the felt value
function GetHighPhase(substance)
    local entry = Cache.statuses and Cache.statuses.high and Cache.statuses.high.values[substance]
    if (not entry) then return nil end

    local settings = GetStatusSettings("high", substance)
    if (not settings) then return nil end

    local felt, phase = GetFeltValue(settings, entry)

    return phase or "peak", felt
end

exports("GetHighPhase", GetHighPhase)