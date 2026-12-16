-- Face: overrides the idle facial mood, such as a blissful grin or a heavy-lidded stare

---@class FaceValue
---@field value string @ Facial clip of facials@gen_male@base, ex. "mood_happy_1"

local currentMood = nil

RegisterQueueKey("face", {
    ---@param val FaceValue | string
    ---@return FaceValue
    normalize = function(val)
        if (type(val) == "string") then return {value = val} end

        return {value = val.value}
    end,
    compare = function()
        return 0
    end,
    ---@param val FaceValue
    onTick = function(val)
        if (currentMood == val.value) then return end

        currentMood = val.value

        SetFacialIdleAnimOverride(PlayerPedId(), val.value, 0)
    end,
    reset = function()
        currentMood = nil

        ClearFacialIdleAnimOverride(PlayerPedId())
    end,
    onResourceStop = function()
        ClearFacialIdleAnimOverride(PlayerPedId())
    end,
})