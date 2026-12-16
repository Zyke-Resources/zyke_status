-- The look of a status follows its felt value: each layer of its `visual` fades in from `from`, grows with every dose
-- and is full at `full`, so more of a drug always looks like more of it. A status can mix several layers, such as a
-- light stage that gives way to a heavy one. A status that still gives `screenEffect` on its thresholds gets layers
-- made from them, each threshold a point at its old strength

---@class StatusVisualLayer
---@field preset string @ Preset of the visual layer, or a timecycle name from Config.Visuals.timecycles
---@field from? number @ Felt value where the layer starts, nothing below it
---@field full? number @ Felt value where it reaches `max`, below `from` for a status that counts down
---@field max? number @ Strength at `full`, 1.0 by default
---@field power? number @ Shape of the growth, below 1.0 shows more at low values, Config.Visuals.dosePower by default
---@field points? number[][] @ {value, strength} pairs in place of from and full, for any shape, such as a stage that comes and goes

---@class DoseLayer
---@field preset string
---@field from? number
---@field full? number
---@field max? number
---@field power? number
---@field points? number[][]

-- Seconds, a bigger change of strength takes longer so a dose comes on instead of snapping
local removeFade = 2.5
local fadePerStrength = 6.0
local minFade = 1.2
local maxFade = 5.0

local strengthStep = 0.005

-- Most value a derived look fades in before its first threshold
local derivedLead = 10.0
-- Intensity a derived look adds past its last threshold
local derivedTail = 0.15

local dosePower = Config.Visuals.dosePower or 0.45

-- Layers of each status's settings, by the settings table
---@type table<table, DoseLayer[]>
local layersBySettings = {}

-- Strength of each shown layer, by layer id
---@type table<string, number>
local shown = {}

-- Strongest layer of each status's look on the last update, by status name
---@type table<StatusName, number>
local statusStrengths = {}

-- Strength of a screenEffect intensity: linear up to 0.7 strength (1.0 is 0.75), then eased towards 1.0
---@param intensity number
---@return number
function IntensityToStrength(intensity)
    local raw = math.max(0.0, intensity * 0.75)
    if (raw <= 0.7) then return raw end

    return 0.7 + 0.3 * (1.0 - math.exp(-(raw - 0.7) / 0.3))
end

---@param raw ScreenEffectValue | string | nil
---@return string?, number
local function readScreenEffect(raw)
    local kind = type(raw)
    if (kind == "string") then return raw, 1.0 end
    if (kind == "table") then return raw.value, raw.intensity or 1.0 end

    return nil, 0.0
end

-- Layers from the screenEffect of each threshold. The look fades in shortly before the first, each threshold is a point
-- at its old strength, and a later preset takes over from an earlier one
---@param effects table[] @ Sorted from mild to severe
---@param reversed boolean
---@return DoseLayer[]
local function deriveLayers(effects, reversed)
    local direction = reversed and -1.0 or 1.0
    local rangeEnd = reversed and 0.0 or 100.0
    local layers = {}
    local current = nil
    local prevThreshold = reversed and 100.0 or 0.0
    local lastThreshold = nil
    local lastIntensity = nil

    for i = 1, #effects do
        local threshold = effects[i].threshold
        local preset, intensity = readScreenEffect(effects[i].screenEffect)

        if (preset) then
            if (not current or current.preset ~= preset) then
                local lead = math.min(derivedLead, math.abs(threshold - prevThreshold) * 0.5)
                local start = threshold - lead * direction

                -- The earlier preset holds until the new one starts and is gone once it is in
                if (current) then
                    local held = current.points[#current.points][2]
                    current.points[#current.points + 1] = {start, held}
                    current.points[#current.points + 1] = {threshold + lead * direction, 0.0}
                end

                current = {preset = preset, points = {{start, 0.0}}}
                layers[#layers + 1] = current
            end

            current.points[#current.points + 1] = {threshold, IntensityToStrength(intensity)}
            lastThreshold = threshold
            lastIntensity = intensity
        end

        prevThreshold = threshold
    end

    if (current and lastThreshold ~= rangeEnd) then
        current.points[#current.points + 1] = {rangeEnd, IntensityToStrength(lastIntensity + derivedTail)}
    end

    return layers
end

-- The layers of a status's `visual`, one layer or a list of them
---@param visual StatusVisualLayer | StatusVisualLayer[]
---@param name string @ For the warning
---@return DoseLayer[]
local function readLayers(visual, name)
    local list = visual.preset and {visual} or visual
    local layers = {}

    for i = 1, #list do
        local layer = list[i]
        local valid = type(layer.preset) == "string" and (type(layer.points) == "table" and #layer.points >= 2 or (tonumber(layer.from) and tonumber(layer.full) and layer.from ~= layer.full))

        if (valid) then
            layers[#layers + 1] = {preset = layer.preset, from = layer.from, full = layer.full, max = layer.max, power = layer.power, points = layer.points}
        else
            print(("^3[zyke_status] Layer %s of the visual of %s needs a preset and either from and full or two points^7"):format(i, name))
        end
    end

    return layers
end

-- Every status gets its layers once, and the screenEffect of its thresholds is left to them
for primary, subStatuses in pairs(Config.Status) do
    local reversed = IsStatusReversed(primary)

    for secondary, settings in pairs(subStatuses) do
        local effects = settings.effect or {}
        local layers = settings.visual and readLayers(settings.visual, primary .. "." .. secondary) or deriveLayers(effects, reversed)

        for i = 1, #effects do
            effects[i].screenEffect = nil
        end

        if (#layers > 0) then layersBySettings[settings] = layers end
    end
end

---@param points number[][]
---@param value number
---@return number
local function evalPoints(points, value)
    local first = points[1]
    local last = points[#points]
    local direction = (last[1] >= first[1]) and 1.0 or -1.0
    local x = value * direction
    if (x <= first[1] * direction) then return first[2] end
    if (x >= last[1] * direction) then return last[2] end

    for i = 2, #points do
        local a = points[i - 1]
        local b = points[i]

        if (x <= b[1] * direction) then
            local span = (b[1] - a[1]) * direction
            if (span <= 0.0) then return b[2] end

            return a[2] + (b[2] - a[2]) * ((x - a[1] * direction) / span)
        end
    end

    return last[2]
end

---@param layer DoseLayer
---@param felt number
---@return number
local function layerStrength(layer, felt)
    if (layer.points) then return math.max(0.0, math.min(1.0, evalPoints(layer.points, felt))) end

    local progress = (felt - layer.from) / (layer.full - layer.from)
    if (progress <= 0.0) then return 0.0 end

    local max = layer.max or 1.0

    return max * math.min(1.0, progress) ^ (layer.power or dosePower)
end

---@param from number
---@param to number
---@return number
local function fadeFor(from, to)
    return math.max(minFade, math.min(maxFade, math.abs(to - from) * fadePerStrength))
end

-- The strongest layer of a status's look right now, 0.0 to 1.0, nil while it shows none
---@param name StatusName
---@return number?
function GetStatusVisualStrength(name)
    return statusStrengths[name]
end

-- Shows every status's look at its felt value now, the effect loop calls it every tick
function UpdateStatusVisuals()
    local wanted = {}

    statusStrengths = {}

    if (Cache.statuses and IsEffectEnabled("screenEffect")) then
        for primary, statusTypeData in pairs(Cache.statuses) do
            for secondary, statusData in pairs(statusTypeData.values) do
                local settings = GetStatusSettings(primary, secondary)
                local layers = settings and layersBySettings[settings]
                if (not layers) then goto continue end

                local name = primary .. "." .. secondary
                local felt = GetFeltValue(settings, statusData)

                for i = 1, #layers do
                    local strength = layerStrength(layers[i], felt)

                    if (strength > 0.001) then
                        local id = ("status:%s:%s"):format(name, i)
                        local prev = shown[id]
                        wanted[id] = true
                        statusStrengths[name] = math.max(statusStrengths[name] or 0.0, strength)

                        if (not prev) then
                            AddVisual(id, layers[i].preset, {strength = strength, fadeIn = fadeFor(0.0, strength), fadeOut = removeFade})

                            shown[id] = strength
                        elseif (math.abs(prev - strength) >= strengthStep) then
                            SetVisual(id, {strength = strength, fade = fadeFor(prev, strength)})

                            shown[id] = strength
                        end
                    end
                end

                ::continue::
            end
        end
    end

    for id in pairs(shown) do
        if (not wanted[id]) then
            RemoveVisual(id, removeFade)

            shown[id] = nil
        end
    end
end

function ClearStatusVisuals()
    for id in pairs(shown) do
        RemoveVisual(id, removeFade)
    end

    shown = {}
    statusStrengths = {}
end

RegisterNetEvent("zyke_lib:OnCharacterLogout", ClearStatusVisuals)
AddEventHandler("zyke_status:OnPlayerStatusFrozen", ClearStatusVisuals)