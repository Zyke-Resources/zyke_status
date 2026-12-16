-- Trip: colour pulses from the visual layer, on top of the status's own screen effect, and visions only the tripping
-- player sees. The strength follows the felt value of the status, so a trip comes up and down with its arc. Each
-- status trips on its own layer, so the colours of two trips blend

---@class TripValue
---@field palette string @ Key in Config.DrugEffects.trip.palettes
---@field strength number @ Strength of each colour pulse at its top, 0.0 to 1.0
---@field speed number @ Seconds per colour pulse
---@field visions number @ Chance of a vision every Config.DrugEffects.trip.visions.interval seconds

local tripSettings = Config.DrugEffects.trip
local visionSettings = tripSettings.visions

-- Seconds per pulse of the trip preset, a trip's `speed` sets its own
local presetPulse = 6.0

-- Smallest change of strength worth a new fade, and the seconds it takes
local strengthStep = 0.02
local strengthFade = 2.0

-- Metres around the player a passer-by can turn into a vision
local swapRange = 25.0

-- By layer id
---@type table<string, {value: TripValue, strength: number}>
local shown = {}

local tripping = false
local visionBusy = false
-- GetGameTimer of the next roll for a vision
local nextVisionRoll = 0

-- Felt share of a trip's status, 1.0 for a trip that is no status, such as a combination
---@param queueId string
---@return number
local function getArcShare(queueId)
    local entry, name = GetQueueStatusEntry(queueId)
    if (not entry or not name or entry.value <= 0.0) then return 1.0 end

    local primary, secondary = SeparateStatusName(name)
    local settings = GetStatusSettings(primary, secondary)
    if (not settings) then return 1.0 end

    local felt = GetFeltValue(settings, entry)

    return math.max(0.2, math.min(1.0, felt / entry.value))
end

-- Strength of a trip part way to the next threshold's trip, so the colours grow with the felt value between thresholds
---@param value TripValue
---@param queueId string
---@return number
local function getGlidedStrength(value, queueId)
    local progress, nextValue = GetThresholdGlide(queueId, "trip")
    if (type(nextValue) ~= "table") then return value.strength end

    return value.strength + ((nextValue.strength or 0.5) - value.strength) * progress
end

-- Colours of a palette, its entries are names from Config.Visuals.colours or "#rrggbb"
---@param name string
---@return string[]
local function getPaletteColours(name)
    local palette = tripSettings.palettes[name] or tripSettings.palettes.acid
    local colours = {}

    for i = 1, #palette do
        colours[i] = Config.Visuals.colours[palette[i]] or palette[i]
    end

    return colours
end

---@param model string
---@param coords vector3
---@param heading number
---@return Ped?
local function createVisionPed(model, coords, heading)
    if (not Z.loadModel(model, true, 3000)) then return nil end

    local ped = CreatePed(28, joaat(model), coords.x, coords.y, coords.z, heading, false, false)

    SetModelAsNoLongerNeeded(joaat(model))

    if (not DoesEntityExist(ped)) then return nil end

    SetEntityInvincible(ped, true)
    SetEntityCollision(ped, false, false)
    FreezeEntityPosition(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetEntityAlpha(ped, 0, false)

    return ped
end

-- A passer-by in view, nil when none is close
---@param plyPed Ped
---@return Ped?
local function findPasserBy(plyPed)
    local plyCoords = GetEntityCoords(plyPed)
    local peds = GetGamePool("CPed")

    for i = 1, #peds do
        local ped = peds[i]

        if (ped ~= plyPed and not IsPedAPlayer(ped) and not IsEntityDead(ped) and IsEntityOnScreen(ped)) then
            if (#(GetEntityCoords(ped) - plyCoords) < swapRange) then return ped end
        end
    end

    return nil
end

-- Fades a vision in and out, the swapped passer-by is hidden for us while it shows
---@param vision Ped
---@param hidden? Ped
local function playVision(vision, hidden)
    local duration = visionSettings.duration * 1000
    local startedAt = GetGameTimer()

    while (GetGameTimer() - startedAt < duration and tripping) do
        local progress = (GetGameTimer() - startedAt) / duration
        local alpha = math.floor(255 * math.min(1.0, math.sin(progress * math.pi) * 1.6))

        SetEntityAlpha(vision, alpha, false)

        if (hidden and DoesEntityExist(hidden)) then SetEntityLocallyInvisible(hidden) end

        Wait(0)
    end

    DeleteEntity(vision)
end

local function spawnVision()
    local models = visionSettings.models
    local model = models[math.random(#models)]
    local plyPed = PlayerPedId()
    local passerBy = math.random() < 0.5 and findPasserBy(plyPed) or nil

    if (passerBy) then
        local coords = GetEntityCoords(passerBy)
        local vision = createVisionPed(model, vector3(coords.x, coords.y, coords.z - 1.0), GetEntityHeading(passerBy))
        if (not vision) then return end

        playVision(vision, passerBy)

        return
    end

    -- Off to one side ahead of the camera, so it shows at the edge of the view
    local camRot = GetGameplayCamRot(2)
    local heading = math.rad(camRot.z + (math.random() < 0.5 and -35.0 or 35.0))
    local distance = 9.0 + math.random() * 8.0
    local plyCoords = GetEntityCoords(plyPed)
    local x = plyCoords.x - math.sin(heading) * distance
    local y = plyCoords.y + math.cos(heading) * distance
    local found, groundZ = GetGroundZFor_3dCoord(x, y, plyCoords.z + 5.0, false)
    if (not found) then return end

    local vision = createVisionPed(model, vector3(x, y, groundZ), camRot.z + 180.0)
    if (not vision) then return end

    playVision(vision)
end

---@param id string
---@param value TripValue
---@param strength number
local function showTrip(id, value, strength)
    local layer = shown[id]

    if (layer and layer.value == value) then
        if (math.abs(layer.strength - strength) < strengthStep) then return end

        layer.strength = strength

        SetVisual(id, {strength = strength, fade = strengthFade})

        return
    end

    shown[id] = {value = value, strength = strength}

    local look = {strength = strength, palette = getPaletteColours(value.palette), speed = presetPulse / value.speed}

    if (layer) then
        look.fade = strengthFade

        SetVisual(id, look)

        return
    end

    look.fadeIn = strengthFade
    look.fadeOut = strengthFade

    AddVisual(id, "trip", look)
end

---@param chance number
local function rollVision(chance)
    local now = GetGameTimer()
    if (now < nextVisionRoll) then return end

    nextVisionRoll = now + visionSettings.interval * 1000

    if (visionBusy or GetActiveHold() or math.random() >= chance) then return end

    visionBusy = true

    CreateThread(function()
        spawnVision()

        visionBusy = false
    end)
end

local function stopTrips()
    tripping = false

    for id in pairs(shown) do
        RemoveVisual(id)
    end

    shown = {}
end

RegisterQueueKey("trip", {
    ---@param val TripValue | table
    ---@return TripValue
    normalize = function(val)
        return {
            palette = val.palette or "acid",
            strength = val.strength or 0.5,
            speed = math.max(1.0, val.speed or 6.0),
            visions = val.visions or 0.0,
        }
    end,
    ---@param val1 TripValue
    ---@param val2 TripValue
    ---@return integer
    compare = function(val1, val2)
        if (val1.strength > val2.strength) then return -1 end
        if (val1.strength < val2.strength) then return 1 end

        return 0
    end,
    onStart = function()
        tripping = true
        nextVisionRoll = GetGameTimer() + visionSettings.interval * 1000
    end,
    onTickAll = function(entries)
        local wanted = {}
        local visions = 0.0

        for source, entry in pairs(GetStrongestPerSource("trip", entries)) do
            local id = "trip:" .. source

            wanted[id] = true
            visions = math.max(visions, entry.value.visions)

            showTrip(id, entry.value, getGlidedStrength(entry.value, entry.queueId) * getArcShare(entry.queueId))
        end

        for id in pairs(shown) do
            if (not wanted[id]) then
                RemoveVisual(id)

                shown[id] = nil
            end
        end

        rollVision(visions)
    end,
    reset = function()
        stopTrips()
    end,
})