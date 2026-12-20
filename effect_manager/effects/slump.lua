-- Slump: the player sinks into a sitting or lying pose and can not move, the k-hole of ketamine
-- It ends on its own after its duration and can come back after its cooldown while the effect stays queued

---@class SlumpValue
---@field pose string @ Key in Config.DrugEffects.poses
---@field duration {[1]: number, [2]: number} @ Seconds, picked between the two
---@field cooldown {[1]: number, [2]: number} @ Seconds after a slump before the next roll
---@field chance number @ 0.0 to 1.0, rolled when the effect starts and after every cooldown
---@field muffle boolean
---@field drift boolean
---@field tunnel number
---@field notification string | false

-- GetGameTimer of the next roll
local nextRollAt = 0

---@param range {[1]: number, [2]: number} | number
---@return number
local function pickRange(range)
    if (type(range) == "number") then return range end

    return range[1] + math.random() * (range[2] - range[1])
end

---@param val SlumpValue
local function rollSlump(val)
    if (GetActiveHold() or GetGameTimer() < nextRollAt) then return end

    local duration = pickRange(val.duration)

    nextRollAt = GetGameTimer() + math.floor((duration + pickRange(val.cooldown)) * 1000)

    if (math.random() > val.chance) then return end

    local started = StartHold("slump", {
        pose = val.pose,
        duration = duration,
        muffle = val.muffle,
        drift = val.drift,
        tunnel = val.tunnel,
        onEnd = function(reason)
            if (reason == "timeout" or reason == "faded") then Z.notify("slumpEnd") end
        end,
    })

    if (started and val.notification) then PlayEffectNotification({value = val.notification}) end
end

RegisterQueueKey("slump", {
    ---@param val SlumpValue | table
    ---@return SlumpValue
    normalize = function(val)
        return {
            pose = val.pose or "sit",
            duration = val.duration or {40, 70},
            cooldown = val.cooldown or {60, 120},
            chance = val.chance or 1.0,
            muffle = val.muffle ~= false,
            drift = val.drift ~= false,
            tunnel = val.tunnel or 0.8,
            -- false starts the slump without a notification
            notification = val.notification == nil and "slumpStart" or val.notification,
        }
    end,
    -- The higher threshold wins, it is the stronger slump
    compare = function()
        return 0
    end,
    ---@param val SlumpValue
    onStart = function(val)
        nextRollAt = 0

        rollSlump(val)
    end,
    ---@param val SlumpValue
    onTick = function(val)
        -- A slump that deepens while it runs, such as a k-hole going from sitting to lying, changes pose in place
        if (GetActiveHold() == "slump") then
            SetHoldPose("slump", val.pose)

            return
        end

        rollSlump(val)
    end,
    -- The value fell below every slump threshold
    reset = function()
        EndHold("slump", "faded")
    end,
    onResourceStop = function()
        EndHold("slump", "reset")
    end,
})