-- The config files as the effect creator holds them, so a status nobody changed opens on the timeline like any other

local dosePower = Config.Visuals.dosePower or 0.45

-- Most value a derived look fades in before its first threshold
local derivedLead = 10.0
-- Intensity a derived look adds past its last threshold
local derivedTail = 0.15

-- Keys of a threshold that are no action of their own
local noActions = {threshold = true, screenEffect = true}

-- Strength of a screenEffect intensity: linear up to 0.7 strength (1.0 is 0.75), then eased towards 1.0
---@param intensity number
---@return number
function IntensityToStrength(intensity)
    local raw = math.max(0.0, intensity * 0.75)
    if (raw <= 0.7) then return raw end

    return 0.7 + 0.3 * (1.0 - math.exp(-(raw - 0.7) / 0.3))
end

---@param value number
---@param isReversed boolean
---@return number
local function toSeverity(value, isReversed)
    return (isReversed and 100.0 - value or value) / 100
end

-- A name configs used before the visual layer gives the preset and colour it maps to
---@param name string
---@return string preset, string? colour
local function resolveName(name)
    local mapped = Config.Visuals.timecycles[name]
    if (type(mapped) == "table") then return mapped.preset, mapped.colour end

    return mapped or name
end

---@param name string
---@param points number[][] @ {severity, strength} pairs, mild to severe
---@return LookLayer
local function pointLayer(name, points)
    local preset, colour = resolveName(name)

    return {preset = preset, colour = colour, strength = 1.0, dose = {points[1][1], points[1][1], 1.0, 1.0}, points = points}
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
---@param isReversed boolean
---@return LookLayer[]
local function deriveLayers(effects, isReversed)
    local layers = {}
    local current = nil
    local previous = 0.0
    local last = nil
    local lastIntensity = nil

    for i = 1, #effects do
        local severity = toSeverity(effects[i].threshold, isReversed)
        local name, intensity = readScreenEffect(effects[i].screenEffect)

        if (name) then
            if (not current or current.name ~= name) then
                local lead = math.min(derivedLead / 100, math.abs(severity - previous) * 0.5)

                -- The earlier preset holds until the new one starts and is gone once it is in
                if (current) then
                    local held = current.points[#current.points][2]

                    current.points[#current.points + 1] = {severity - lead, held}
                    current.points[#current.points + 1] = {severity + lead, 0.0}
                end

                current = {name = name, points = {{severity - lead, 0.0}}}
                layers[#layers + 1] = current
            end

            current.points[#current.points + 1] = {severity, IntensityToStrength(intensity)}
            last = severity
            lastIntensity = intensity
        end

        previous = severity
    end

    if (current and last < 1.0) then
        current.points[#current.points + 1] = {1.0, IntensityToStrength(lastIntensity + derivedTail)}
    end

    for i = 1, #layers do
        layers[i] = pointLayer(layers[i].name, layers[i].points)
    end

    return layers
end

-- The layers of a status's `visual`, one layer or a list of them
---@param visual StatusVisualLayer | StatusVisualLayer[]
---@param name string @ For the warning
---@param isReversed boolean
---@return LookLayer[]
local function readVisual(visual, name, isReversed)
    local list = visual.preset and {visual} or visual
    local layers = {}

    for i = 1, #list do
        local given = list[i]

        if (type(given.preset) == "string" and type(given.points) == "table" and #given.points >= 2) then
            local points = {}
            for j = 1, #given.points do
                points[j] = {toSeverity(given.points[j][1], isReversed), math.max(0.0, math.min(1.0, given.points[j][2]))}
            end

            layers[#layers + 1] = pointLayer(given.preset, points)
        elseif (type(given.preset) == "string" and tonumber(given.from) and tonumber(given.full) and given.from ~= given.full) then
            local preset, colour = resolveName(given.preset)

            layers[#layers + 1] = {
                preset = preset,
                colour = colour,
                strength = given.max or 1.0,
                dose = {toSeverity(given.from, isReversed), toSeverity(given.full, isReversed), 1.0, 1.0},
                ease = given.power or dosePower,
            }
        else
            print(("^3[zyke_status] Layer %s of the visual of %s needs a preset and either from and full or two points^7"):format(i, name))
        end
    end

    return layers
end

-- A config value as the creator holds it
---@param key string
---@param value any
---@return table
local function toActionValue(key, value)
    if (type(value) == "table") then return value end
    if (key == "cameraShaking") then return {value = type(value) == "string" and value or "DRUNK_SHAKE", intensity = 1.0} end
    if (key == "body") then return {overheat = value} end
    if (key == "stumble" and type(value) == "boolean") then return {value = 1.0} end

    return {value = value}
end

---@param effects table[]
---@param isReversed boolean
---@return EffectAction[]
local function readActions(effects, isReversed)
    local actions = {}

    for i = 1, #effects do
        for key, value in pairs(effects[i]) do
            if (not noActions[key] and value) then
                actions[#actions + 1] = {type = key, at = toSeverity(effects[i].threshold, isReversed), value = toActionValue(key, value)}
            end
        end
    end

    -- The keys of a threshold have no order of their own
    table.sort(actions, function(a, b)
        if (a.at ~= b.at) then return a.at < b.at end

        return a.type < b.type
    end)

    return actions
end

---@param primary PrimaryName
---@param secondary SecondaryName
---@param settings table @ Sub-status settings of the config
---@return StatusEffect
function StatusEffectFromConfig(primary, secondary, settings)
    local name = primary .. "." .. secondary
    local isReversed = IsStatusReversed(primary)
    local effects = settings.effect or {}
    local addiction = settings.addiction

    return {
        name = name,
        layers = settings.layers or settings.visual and readVisual(settings.visual, name, isReversed) or deriveLayers(effects, isReversed),
        actions = readActions(effects, isReversed),
        settings = {
            drain = settings.value and settings.value.drain,
            arc = settings.arc or false,
            overdose = GetDefaultOverdose(GetPlainStatusName(primary, secondary)) or false,
            decrease = settings.decrease or false,
            addiction = addiction and {drain = addiction.drain, threshold = addiction.threshold, clearOnHeal = addiction.clearOnHeal == true, restore = settings.value.restore or 1.0} or nil,
        },
    }
end

---@param name string
---@param combination Combination
---@return EffectMix
function EffectMixFromConfig(name, combination)
    local actions = {}

    for key, value in pairs(combination.effect or {}) do
        actions[#actions + 1] = {type = key, value = toActionValue(key, value)}
    end

    table.sort(actions, function(a, b)
        return a.type < b.type
    end)

    local notification = combination.notification

    return {
        name = name,
        statuses = combination.statuses,
        count = combination.count or #combination.statuses,
        min = combination.min or 0.0,
        notification = type(notification) == "string" and {value = notification} or notification or false,
        damage = combination.damage or 1.0,
        overdose = combination.overdose or 1.0,
        actions = actions,
    }
end

-- What each status draws, from the config until an admin's version takes its place. The screenEffect of its thresholds
-- is left to these layers, queued as well it would draw twice
for primary, subStatuses in pairs(Config.Status) do
    for secondary, settings in pairs(subStatuses) do
        settings.layers = StatusEffectFromConfig(primary, secondary, settings).layers

        for i = 1, #(settings.effect or {}) do
            settings.effect[i].screenEffect = nil
        end
    end
end