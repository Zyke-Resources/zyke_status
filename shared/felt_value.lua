-- Time since a dose: a sub-status config's `arc` scales the value its thresholds see, so a dose comes up, peaks and comes
-- down over time. dosedAt and since are os.time() on the server, GetCloudTimeAsInt keeps the same clock on the client

---@class StatusArc
---@field onset? number @ Seconds from the first dose of an episode to the full effect
---@field onsetStart? number @ Share of the value felt at the first dose, 0.25 by default
---@field peak? number @ Seconds after the last dose at full strength
---@field comedown? number @ Seconds the comedown takes after the peak
---@field comedownLevel? number @ Share of the value still felt once the comedown is over, 0.6 by default

---@alias HighPhase "onset" | "peak" | "comedown"

local getNow = Context == "server" and os.time or GetCloudTimeAsInt

-- The value an effect is felt at, with the arc applied, and the phase it is in
---@param settings table @ Sub-status settings
---@param statusData PlayerStatus
---@return number, HighPhase?
function GetFeltValue(settings, statusData)
    local arc = settings.arc
    if (not arc or not statusData.dosedAt) then return statusData.value end

    local now = getNow()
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