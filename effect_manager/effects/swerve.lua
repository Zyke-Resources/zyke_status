-- Swerving: small tugs at the wheel that never stop while the player drives, so they have to keep correcting. They add to
-- the player's own steering, since SetVehicleSteerBias turns the wheel to full lock and is shared with other resources

---@class SwerveValue
---@field strength number @ 0.0 to 1.0

local steerControl = 59
-- The player's own steering is read from these, the game gives back what was set on steerControl the frame before
local leftControl = 63
local rightControl = 64

-- Milliseconds
local checkInterval = 250

-- Metres a second
local minSpeed = 5.0

-- Each at no strength and at full strength. Below 0.2 the game ignores the steering input
local tugSize = {0.3, 0.6}
-- Milliseconds
local tugTime = {350, 450}
local tugGap = {900, 120}

-- How often a tug goes the other way than the one before, the rest makes the car wander off
local turnChance = 0.65

-- Helicopters, planes and trains
local noClasses = {[15] = true, [16] = true, [21] = true}

local strength = 0.0
-- Counts starts and stops, so a thread of an earlier start ends
local runId = 0

-- The vehicle the player drives fast enough to swerve
---@return Vehicle?
local function getDrivenVehicle()
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)
    if (vehicle == 0 or GetPedInVehicleSeat(vehicle, -1) ~= ped) then return nil end
    if (noClasses[GetVehicleClass(vehicle)] or GetEntitySpeed(vehicle) < minSpeed) then return nil end

    return vehicle
end

---@param range number[]
---@return number value @ For the strength now, a little different every time
local function getVaried(range)
    return (range[1] + (range[2] - range[1]) * strength) * (0.7 + math.random() * 0.6)
end

-- Steers to one side, in and out again without a jerk
---@param id integer
---@param direction number
local function tug(id, direction)
    local size = getVaried(tugSize)
    local duration = getVaried(tugTime)
    local startedAt = GetGameTimer()

    while (runId == id and getDrivenVehicle()) do
        local progress = (GetGameTimer() - startedAt) / duration
        if (progress >= 1.0) then break end

        local steering = GetControlNormal(0, rightControl) - GetControlNormal(0, leftControl) + direction * size * math.sin(progress * math.pi)

        SetControlNormal(0, steerControl, math.max(-1.0, math.min(1.0, steering)))

        Wait(0)
    end
end

local function startSwerving()
    runId += 1

    local id = runId

    CreateThread(function()
        local direction = math.random() < 0.5 and -1.0 or 1.0

        while (runId == id) do
            if (getDrivenVehicle()) then
                if (math.random() < turnChance) then direction = -direction end

                tug(id, direction)

                Wait(math.floor(getVaried(tugGap)))
            else
                Wait(checkInterval)
            end
        end
    end)
end

local function stopSwerving()
    runId += 1
end

RegisterQueueKey("swerve", {
    ---@param val SwerveValue | table
    ---@return SwerveValue
    normalize = function(val)
        return {strength = val.strength or 0.5}
    end,
    ---@param val1 SwerveValue
    ---@param val2 SwerveValue
    ---@return integer
    compare = function(val1, val2)
        if (val1.strength > val2.strength) then return -1 end
        if (val1.strength < val2.strength) then return 1 end

        return 0
    end,
    onStart = startSwerving,
    ---@param val SwerveValue
    ---@param queueId string
    onTick = function(val, queueId)
        strength = GetGlidedNumber(val, queueId, "swerve", "strength")
    end,
    reset = stopSwerving,
})