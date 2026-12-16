-- Blurs the sight every now and then, the visual layer's blurPulse preset times the spells itself. The spells grow with
-- the look of the status that queued them, so they deepen as the dose rises instead of starting at full strength

---@class BlurryVisionValue
---@field value boolean

local layerId = "blurryVision"

-- Strength with no look, and what a full look adds
local baseStrength = 0.35
local lookStrength = 0.65
local strengthStep = 0.02

-- Seconds
local fadeSeconds = 1.0
local stepFadeSeconds = 1.5

local shownStrength = nil

-- A status's spells follow its look, those of a direct effect are full
---@param queueId string
---@return number
local function getStrength(queueId)
    local look = GetStatusVisualStrength(GetQueueSource(queueId))
    if (not look) then return 1.0 end

    return baseStrength + lookStrength * look
end

RegisterQueueKey("blurryVision", {
    ---@param val BlurryVisionValue | boolean
    ---@return BlurryVisionValue
    normalize = function(val)
        local _type = type(val)

        if (_type == "boolean") then
            return {value = val}
        elseif (_type == "table") then
            return {value = val.value}
            ---@diagnostic disable-next-line: missing-return @ table or boolean, always returns something
        end
    end,
    ---@param thresholdIdx1 integer
    ---@param thresholdIdx2 integer
    ---@return integer
    compare = function(_, _, thresholdIdx1, thresholdIdx2)
        -- Could support intensity metadata in future
        -- For now, use threshold
        if (thresholdIdx1 > thresholdIdx2) then return -1
        elseif (thresholdIdx1 < thresholdIdx2) then return 1
        else return 0 end
    end,
    ---@param queueId string
    onStart = function(_, queueId)
        shownStrength = getStrength(queueId)

        AddVisual(layerId, "blurPulse", {strength = shownStrength, fadeIn = fadeSeconds, fadeOut = fadeSeconds})
    end,
    ---@param queueId string
    onTick = function(_, queueId)
        local strength = getStrength(queueId)
        if (not shownStrength or math.abs(strength - shownStrength) < strengthStep) then return end

        shownStrength = strength

        SetVisual(layerId, {strength = strength, fade = stepFadeSeconds})
    end,
    reset = function()
        shownStrength = nil

        RemoveVisual(layerId)
    end,
})