-- Time since a dose on the client: a sub-status config's `arc` scales the value its thresholds see, so a dose comes up,
-- peaks and comes down over time. dosedAt and since are os.time() on the server, GetCloudTimeAsInt keeps the same clock

---@class StatusArc
---@field onset? number @ Seconds from the first dose of an episode to the full effect
---@field onsetStart? number @ Share of the value felt at the first dose, 0.25 by default
---@field peak? number @ Seconds after the last dose at full strength
---@field comedown? number @ Seconds the comedown takes after the peak
---@field comedownLevel? number @ Share of the value still felt once the comedown is over, 0.6 by default

---@alias HighPhase "onset" | "peak" | "comedown"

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

-- The value an effect is felt at, with the arc applied, and the phase it is in
---@param settings table @ Sub-status settings
---@param statusData PlayerStatus
---@return number, HighPhase?
function GetFeltValue(settings, statusData)
    local arc = settings.arc
    if (not arc or not statusData.dosedAt) then return statusData.value end

    local now = GetCloudTimeAsInt()
    local sinceFirst = math.max(0, now - (statusData.since or statusData.dosedAt))
    local sinceLast = math.max(0, now - statusData.dosedAt)
    local factor = 1.0
    local phase = "peak"

    if (arc.onset and arc.onset > 0 and sinceFirst < arc.onset) then
        local start = arc.onsetStart or 0.25

        factor = start + (1.0 - start) * (sinceFirst / arc.onset)
        phase = "onset"
    elseif (arc.peak and sinceLast > arc.peak) then
        local low = arc.comedownLevel or 0.6
        local progress = (arc.comedown and arc.comedown > 0) and math.min(1.0, (sinceLast - arc.peak) / arc.comedown) or 1.0

        factor = 1.0 - (1.0 - low) * progress
        phase = "comedown"
    end

    return statusData.value * factor, phase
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