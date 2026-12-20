-- The look of a status follows its felt value. The page draws all of a status's layers as one look named after it, and
-- this side moves the dose it is drawn at, so more of a drug always looks like more of it

---@class StatusVisualLayer
---@field preset string @ Preset of the visual layer, or a timecycle name from Config.Visuals.timecycles
---@field from? number @ Felt value where the layer starts, nothing below it
---@field full? number @ Felt value where it reaches `max`, below `from` for a status that counts down
---@field max? number @ Strength at `full`, 1.0 by default
---@field power? number @ Shape of the growth, below 1.0 shows more at low values, Config.Visuals.dosePower by default
---@field points? number[][] @ {value, strength} pairs in place of from and full, for any shape, such as a stage that comes and goes

-- Seconds, a bigger change of strength takes longer so a dose comes on instead of snapping
local removeFade = 2.5
local fadePerStrength = 6.0
local minFade = 1.2
local maxFade = 5.0

local doseStep = 0.004

-- Dose and strength of each shown look, by layer id
---@type table<string, {dose: number, strength: number, look: string}>
local shown = {}

-- Strongest layer of each status's look on the last update, by status name
---@type table<StatusName, number>
local statusStrengths = {}

-- The shape of nui_source/src/looks/motion.ts
---@param points number[][]
---@param dose number
---@return number
local function pointLevel(points, dose)
    if (dose <= points[1][1]) then return points[1][2] end

    for i = 2, #points do
        local from, to = points[i - 1], points[i]

        if (dose <= to[1]) then
            local span = to[1] - from[1]
            if (span <= 0.0) then return to[2] end

            return from[2] + (to[2] - from[2]) * ((dose - from[1]) / span)
        end
    end

    return points[#points][2]
end

-- How far a layer is in at a dose, 0.0 to 1.0
---@param layer LookLayer
---@param dose number @ 0.0 to 1.0
---@return number
function GetLayerLevel(layer, dose)
    if (dose <= 0.0) then return 0.0 end
    if (layer.points) then return pointLevel(layer.points, dose) end

    local start, full, fade, gone = table.unpack(layer.dose)
    if (dose < start) then return 0.0 end
    if (dose < full) then return ((dose - start) / (full - start)) ^ (layer.ease or 1.0) end
    if (dose <= fade) then return 1.0 end
    if (dose < gone) then return 1.0 - (dose - fade) / (gone - fade) end

    return 0.0
end

-- The strongest layer of a look at a dose
---@param layers LookLayer[]
---@param dose number
---@return number
function GetLookStrength(layers, dose)
    local strongest = 0.0

    for i = 1, #layers do
        if (not layers[i].muted) then strongest = math.max(strongest, GetLayerLevel(layers[i], dose) * layers[i].strength) end
    end

    return strongest
end

---@param from number
---@param to number
---@return number
local function fadeFor(from, to)
    return math.max(minFade, math.min(maxFade, math.abs(to - from) * fadePerStrength))
end

-- The name the page knows the look of a status by, one without settings of its own draws the base
---@param primary PrimaryName
---@param secondary SecondaryName
---@return string
function GetStatusLookName(primary, secondary)
    return ("status:%s.%s"):format(primary, Config.Status[primary][secondary] and secondary or "base")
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
                if (not settings or not settings.layers) then goto continue end

                local felt = GetFeltValue(settings, statusData)
                local dose = (IsStatusReversed(primary) and 100.0 - felt or felt) / 100
                local strength = GetLookStrength(settings.layers, dose)
                if (strength <= 0.001) then goto continue end

                local name = primary .. "." .. secondary
                local id = "status:" .. name
                local look = GetStatusLookName(primary, secondary)
                local prev = shown[id]

                wanted[id] = true
                statusStrengths[name] = strength

                if (not prev or prev.look ~= look) then
                    AddVisual(id, look, {strength = dose, fadeIn = fadeFor(0.0, strength), fadeOut = removeFade})

                    shown[id] = {dose = dose, strength = strength, look = look}
                elseif (math.abs(prev.dose - dose) >= doseStep) then
                    SetVisual(id, {strength = dose, fade = fadeFor(prev.strength, strength)})

                    shown[id] = {dose = dose, strength = strength, look = look}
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