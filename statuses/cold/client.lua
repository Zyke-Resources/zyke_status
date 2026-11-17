-- Weighs the player's surroundings against their outfit and reports the gap, the server moves the cold status from it
-- A client can only lie its way warmer, which hurts nobody else, see statuses/cold/server.lua

local settings = Config.Status.cold.base
if (not settings.enabled) then return end

local environment = settings.environment
local shelter = settings.shelter
local vehicles = shelter.vehicles
local heatSources = shelter.heatSources

---@type table<integer, number>
local weatherChill = {}
for name, chill in pairs(environment.weather) do
    weatherChill[joaat(name)] = chill
end

---@type table<integer, boolean>
local openClasses = {}
for i = 1, #vehicles.openClasses do
    openClasses[vehicles.openClasses[i]] = true
end

---@type table<integer, boolean>
local openModels = {}
for i = 1, #vehicles.openModels do
    openModels[joaat(vehicles.openModels[i])] = true
end

---@type integer[]
local heatSourceModels = {}
for i = 1, #heatSources.props do
    heatSourceModels[i] = joaat(heatSources.props[i])
end

-- GetGameTimer of the last check that found the player in the water
---@type integer | nil
local soakedAt = nil

---@param hour integer
---@return boolean
local function isNight(hour)
    local night = environment.night
    if (night.from > night.to) then return hour >= night.from or hour < night.to end

    return hour >= night.from and hour < night.to
end

-- Warmth points the surroundings ask for, blended while one weather turns into the next
---@param ped Ped
---@return number
local function getChill(ped)
    local from, to, progress = GetWeatherTypeTransition()
    local fromChill, toChill = weatherChill[from] or 0, weatherChill[to] or 0
    local chill = fromChill + (toChill - fromChill) * progress

    if (isNight(GetClockHours())) then chill += environment.night.chill end

    local height = GetEntityCoords(ped).z - environment.altitude.from
    if (height > 0.0) then chill += height / 100.0 * environment.altitude.chillPer100 end

    return chill
end

-- From 1.0 right after swimming to 0.0 once dried off
---@param ped Ped
---@return number
local function getWetness(ped)
    if (IsPedSwimming(ped) or GetEntitySubmergedLevel(ped) > 0.5) then soakedAt = GetGameTimer() end
    if (not soakedAt) then return 0.0 end

    return math.max(0.0, 1.0 - (GetGameTimer() - soakedAt) / (environment.water.dryTime * 1000))
end

-- DOES_VEHICLE_HAVE_ROOF is true for motorcycles and boats too, so the class and model decide
---@param vehicle Vehicle
---@return boolean
local function hasClosedRoof(vehicle)
    local model = GetEntityModel(vehicle)
    if (openClasses[GetVehicleClass(vehicle)] or openModels[model] or IsThisModelAQuadbike(model)) then return false end
    if (IsVehicleAConvertible(vehicle, false) and GetConvertibleRoofState(vehicle) ~= 0) then return false end

    return true
end

---@param ped Ped
---@return boolean
local function isNearHeat(ped)
    local coords = GetEntityCoords(ped)
    if (heatSources.fires and GetNumberOfFiresInRange(coords.x, coords.y, coords.z, heatSources.radius) > 0) then return true end

    for i = 1, #heatSourceModels do
        if (GetClosestObjectOfType(coords.x, coords.y, coords.z, heatSources.radius, heatSourceModels[i], false, false, false) ~= 0) then return true end
    end

    return false
end

---@param ped Ped
---@return boolean
local function isSheltered(ped)
    if (shelter.interiors and GetInteriorFromEntity(ped) ~= 0) then return true end

    local vehicle = GetVehiclePedIsIn(ped, false)
    if (vehicle ~= 0 and vehicles.enabled and hasClosedRoof(vehicle)) then return true end

    return isNearHeat(ped)
end

---@param ped Ped
local function report(ped)
    local sheltered = isSheltered(ped)
    local soakedWarmth = environment.water.soakedWarmth
    local warmth = GetOutfitWarmth(ped) * (1.0 - getWetness(ped) * (1.0 - soakedWarmth))
    local exposure = getChill(ped) - warmth

    -- A player who is warm and dressed for the weather has nothing to change
    if ((sheltered or exposure <= 0.0) and GetRawStatus({"cold"}).value <= 0.0) then return end

    TriggerServerEvent("zyke_status:ReportColdExposure", exposure, sheltered)
end

CreateThread(function()
    while (true) do
        Wait(settings.interval * 1000)

        local ped = PlayerPedId()
        if (Cache.statuses and not Cache.statusFrozen and not IsEntityDead(ped)) then report(ped) end
    end
end)