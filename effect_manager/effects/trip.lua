-- Trip: colour pulses on the second timecycle slot, on top of the status's own screen effect, and visions only the
-- tripping player sees. The strength follows the felt value of the status, so a trip comes up and down with its arc

---@class TripValue
---@field palette string @ Key in Config.DrugEffects.trip.palettes
---@field strength number @ Strength of each colour pulse at its top, 0.0 to 1.0
---@field speed number @ Seconds per colour pulse
---@field visions number @ Chance of a vision every Config.DrugEffects.trip.visions.interval seconds

local tripSettings = Config.DrugEffects.trip
local visionSettings = tripSettings.visions

-- Milliseconds between colour updates
local updateInterval = 50

-- Metres around the player a passer-by can turn into a vision
local swapRange = 25.0

---@type TripValue?
local current = nil
local currentQueueId = nil
local running = false
local tripId = 0

-- Felt share of the trip's status, 1.0 for a trip that is no status, such as a combination
---@return number
local function getArcShare()
    if (not currentQueueId) then return 1.0 end

    local entry, name = GetQueueStatusEntry(currentQueueId)
    if (not entry or not name or entry.value <= 0.0) then return 1.0 end

    local primary, secondary = SeparateStatusName(name)
    local settings = GetStatusSettings(primary, secondary)
    if (not settings) then return 1.0 end

    local felt = GetFeltValue(settings, entry)

    return math.max(0.2, math.min(1.0, felt / entry.value))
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

    while (GetGameTimer() - startedAt < duration and running) do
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

local function startTrip()
    if (running) then return end

    running = true
    tripId += 1

    local id = tripId

    CreateThread(function()
        local colourIdx = 1
        local pulseStartedAt = GetGameTimer()
        local nextVisionRoll = GetGameTimer() + visionSettings.interval * 1000
        local visionBusy = false

        while (running and current and tripId == id) do
            local now = GetGameTimer()
            local palette = tripSettings.palettes[current.palette] or tripSettings.palettes.acid
            local pulseLength = current.speed * 1000
            local progress = (now - pulseStartedAt) / pulseLength

            if (progress >= 1.0) then
                pulseStartedAt = now
                progress = 0.0
                colourIdx = colourIdx % #palette + 1
            end

            local colour = palette[math.min(colourIdx, #palette)]
            local strength = math.sin(progress * math.pi) ^ 2 * current.strength * getArcShare()

            SetEffectOverlay("trip", colour, strength, 10)

            if (now >= nextVisionRoll) then
                nextVisionRoll = now + visionSettings.interval * 1000

                if (not visionBusy and not GetActiveHold() and math.random() < current.visions) then
                    visionBusy = true

                    CreateThread(function()
                        spawnVision()

                        visionBusy = false
                    end)
                end
            end

            Wait(updateInterval)
        end

        if (tripId == id) then ClearEffectOverlay("trip") end
    end)
end

local function stopTrip()
    running = false
    current = nil
    currentQueueId = nil

    ClearEffectOverlay("trip")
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
    ---@param val TripValue
    ---@param queueId string
    onTick = function(val, queueId)
        current = val
        currentQueueId = queueId

        startTrip()
    end,
    reset = function()
        stopTrip()
    end,
    onResourceStop = function()
        stopTrip()
    end,
})