-- Shaky aim: the crosshair wanders around where the player aims. It moves the camera itself, a camera shake would leave
-- the shots where they were

---@class ShakyAimValue
---@field strength number @ 0.0 to 1.0

-- Degrees a second at full strength
local yawSpeed = 6.0
local pitchSpeed = 4.5

-- Milliseconds between checks while not aiming
local idleInterval = 150

local strength = 0.0
-- Counts starts and stops, so a thread of an earlier start ends
local runId = 0

-- Two waves that never line up, so the way it wanders can't be learned, and which average out to no drift
---@param seconds number
---@param fast number
---@param slow number
---@return number @ -1.0 to 1.0
local function wander(seconds, fast, slow)
    return math.cos(seconds * fast) * 0.6 + math.cos(seconds * slow) * 0.4
end

local function startShaking()
    runId += 1

    local id = runId

    CreateThread(function()
        local plyId = PlayerId()

        while (runId == id) do
            local isAiming = IsPlayerFreeAiming(plyId)

            if (isAiming) then
                local seconds = GetGameTimer() / 1000
                local amount = strength * GetFrameTime()

                SetGameplayCamRelativeHeading(GetGameplayCamRelativeHeading() + wander(seconds, 2.3, 1.1) * yawSpeed * amount)
                SetGameplayCamRelativePitch(GetGameplayCamRelativePitch() + wander(seconds, 3.1, 1.7) * pitchSpeed * amount, 1.0)
            end

            Wait(isAiming and 0 or idleInterval)
        end
    end)
end

local function stopShaking()
    runId += 1
end

RegisterQueueKey("shakyAim", {
    ---@param val ShakyAimValue | table
    ---@return ShakyAimValue
    normalize = function(val)
        return {strength = val.strength or 0.5}
    end,
    ---@param val1 ShakyAimValue
    ---@param val2 ShakyAimValue
    ---@return integer
    compare = function(val1, val2)
        if (val1.strength > val2.strength) then return -1 end
        if (val1.strength < val2.strength) then return 1 end

        return 0
    end,
    onStart = startShaking,
    ---@param val ShakyAimValue
    ---@param queueId string
    onTick = function(val, queueId)
        strength = GetGlidedNumber(val, queueId, "shakyAim", "strength")
    end,
    reset = stopShaking,
})