-- Shakes the camera. A status's shake glides from the intensity of its threshold to that of the next one with the same
-- shake as the felt value rises, instead of stepping up at each threshold

-- Possible issues
-- If someone else is using the shaking, it may be overriden, perhaps check and make sure it is still played, possible suspects are recoil systems

---@class CameraShakingValue
---@field value string
---@field intensity number

local defaultShakeType = "DRUNK_SHAKE"
-- Smallest change of intensity worth setting again
local intensityStep = 0.01

local currShakeType = nil
local currShakeIntensity = nil

---@param val CameraShakingValue | string | boolean | table
---@return CameraShakingValue
local function normalizeShake(val)
    local _type = type(val)

    if (_type == "string") then
        return {value = val or defaultShakeType, intensity = 1.0}
    elseif (_type == "table") then
        return {
            value = val.value or defaultShakeType,
            intensity = val.intensity or 1.0
        }
    end

    return {value = defaultShakeType, intensity = 1.0}
end

-- The intensity now, part way to the next threshold's shake of the same type
---@param val CameraShakingValue
---@param queueId string
---@return number
local function getGlidedIntensity(val, queueId)
    local progress, nextValue = GetThresholdGlide(queueId, "cameraShaking")
    if (not nextValue) then return val.intensity end

    local nextShake = normalizeShake(nextValue)
    if (nextShake.value ~= val.value) then return val.intensity end

    return val.intensity + (nextShake.intensity - val.intensity) * progress
end

RegisterQueueKey("cameraShaking", {
    normalize = normalizeShake,
    ---@param val1 CameraShakingValue
    ---@param val2 CameraShakingValue
    ---@param thresholdIdx1 integer
    ---@param thresholdIdx2 integer
    ---@return integer
    compare = function(val1, val2, thresholdIdx1, thresholdIdx2)
        -- If same shake type, compare intensity
        if (val1.value == val2.value) then
            if (val1.intensity > val2.intensity) then return -1
            elseif (val1.intensity < val2.intensity) then return 1
            else return 0 end
        end

        -- Different shake types - use threshold
        if (thresholdIdx1 > thresholdIdx2) then return -1
        elseif (thresholdIdx1 < thresholdIdx2) then return 1
        else return 0 end
    end,
    ---@param val CameraShakingValue
    ---@param queueId string
    onStart = function(val, queueId)
        currShakeType = val.value
        currShakeIntensity = getGlidedIntensity(val, queueId)

        ShakeGameplayCam(currShakeType, currShakeIntensity)
    end,
    ---@param val CameraShakingValue
    ---@param queueId string
    onTick = function(val, queueId)
        local intensity = getGlidedIntensity(val, queueId)

        if (currShakeType ~= val.value) then
            ShakeGameplayCam(val.value, intensity)
        elseif (math.abs(intensity - (currShakeIntensity or 0.0)) >= intensityStep) then
            SetGameplayCamShakeAmplitude(intensity)
        else
            return
        end

        currShakeType = val.value
        currShakeIntensity = intensity
    end,
    reset = function()
        StopGameplayCamShaking(false)

        currShakeType = nil
        currShakeIntensity = nil
    end,
    onResourceStop = function()
        StopGameplayCamShaking(false)

        currShakeType = nil
        currShakeIntensity = nil
    end
})