-- Screen effects other resources and combinations queue directly, drawn by the visual layer (client/visuals.lua). A
-- status's own look follows its felt value in effect_manager/visual_doses.lua instead. Every source adds its own layer,
-- so several effects blend together instead of one hiding the others

---@class ScreenEffectValue
---@field value string @ Preset of the visual layer, or a timecycle name from Config.Visuals.timecycles
---@field intensity number @ 1.0 is strong (~0.75 strength), higher values ease smoothly towards 1.0

-- Seconds
local fadeSeconds = 2.0
local stepFadeSeconds = 1.5

local strengthStep = 0.015

-- Strength of each layer on screen, by layer id
---@type table<string, number>
local shown = {}

local function clearScreenEffects()
    for id in pairs(shown) do
        RemoveVisual(id, fadeSeconds)
    end

    shown = {}
end

RegisterQueueKey("screenEffect", {
    ---@param val ScreenEffectValue | string
    ---@return ScreenEffectValue
    normalize = function(val)
        local _type = type(val)

        if (_type == "string") then
            return {value = val, intensity = 1.0}
        elseif (_type == "table") then
            return {value = val.value, intensity = val.intensity or 1.0}
            ---@diagnostic disable-next-line: missing-return @ table or string, always returns something
        end
    end,
    ---@param val1 ScreenEffectValue
    ---@param val2 ScreenEffectValue
    ---@param thresholdIdx1 integer
    ---@param thresholdIdx2 integer
    ---@return integer
    compare = function(val1, val2, thresholdIdx1, thresholdIdx2)
        -- If same effect name, compare intensity (higher intensity wins)
        if (val1.value == val2.value) then
            if (val1.intensity > val2.intensity) then return -1
            elseif (val1.intensity < val2.intensity) then return 1
            else return 0 end
        end

        -- Different effects - use threshold (higher threshold = more severe)
        if (thresholdIdx1 > thresholdIdx2) then return -1
        elseif (thresholdIdx1 < thresholdIdx2) then return 1
        else return 0 end
    end,
    onTickAll = function(entries)
        local wanted = {}

        for source, entry in pairs(GetStrongestPerSource("screenEffect", entries)) do
            -- The look is part of the id, so a status that changes its look fades from one to the other
            local id = ("screenEffect:%s:%s"):format(source, entry.value.value)
            local strength = IntensityToStrength(entry.value.intensity)

            wanted[id] = true

            if (not shown[id]) then
                AddVisual(id, entry.value.value, {strength = strength, fadeIn = fadeSeconds, fadeOut = fadeSeconds})

                shown[id] = strength
            elseif (math.abs(shown[id] - strength) >= strengthStep) then
                SetVisual(id, {strength = strength, fade = stepFadeSeconds})

                shown[id] = strength
            end
        end

        for id in pairs(shown) do
            if (not wanted[id]) then
                RemoveVisual(id, fadeSeconds)

                shown[id] = nil
            end
        end
    end,
    reset = function()
        clearScreenEffects()
    end,
})