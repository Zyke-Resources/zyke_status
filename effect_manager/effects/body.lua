-- Body: the heat of a stimulant such as MDMA. Dancing or running in the heat builds it up, resting cools it down, and
-- an overheated player gets blurred, stumbling and thirsty. The server drains the body's thirst itself

---@class BodyValue
---@field overheat number @ Multiplies how fast the heat builds, 0.0 never overheats
---@field thirst? number @ Thirst per hour, drained on the server

local bodySettings = Config.DrugEffects.body

-- Milliseconds
local checkInterval = 2000
local reportInterval = 10000

-- Heat at which the player is warned, overheating starts at 100
local warnHeat = 60.0

local hotWeathers = {}
for i = 1, #bodySettings.hotWeathers do
    hotWeathers[joaat(bodySettings.hotWeathers[i])] = true
end

local heat = 0.0
local overheatRate = 0.0
local running = false
local overheated = false
local warned = false

-- Indoors, such as a club, or outside on a hot clear day
---@param ped Ped
---@return boolean
local function isInHeat(ped)
    if (GetInteriorFromEntity(ped) ~= 0) then return true end

    local hour = GetClockHours()
    if (hour < bodySettings.dayHours[1] or hour >= bodySettings.dayHours[2]) then return false end

    local weather = GetPrevWeatherTypeHashName()

    return hotWeathers[weather] == true
end

-- Running, or dancing, which is any scripted animation on foot
---@param ped Ped
---@return boolean
local function isExerting(ped)
    if (IsPedInAnyVehicle(ped, false) or GetActiveHold()) then return false end
    if (IsPedRunning(ped) or IsPedSprinting(ped)) then return true end

    -- CTaskScriptedAnimation, the task of a played clip such as a dance emote, the native answers 1 or 0
    local dancing = GetIsTaskActive(ped, 134)

    return dancing == true or dancing == 1
end

local function setOverheated(state)
    if (overheated == state) then return end

    overheated = state

    if (state) then
        Z.notify("overheating")
        AddToQueue("blurryVision", "body:overheat", nil, true, "prev")
        AddToQueue("stumble", "body:overheat", nil, 0.15, "prev")
        AddVisual("body:heat", "heat", {strength = 0.7, fadeIn = 3.0, fadeOut = 3.0})

        return
    end

    RemoveFromQueue("blurryVision", "body:overheat")
    RemoveFromQueue("stumble", "body:overheat")
    RemoveVisual("body:heat")
end

local function stopBody()
    running = false
    heat = 0.0
    warned = false

    setOverheated(false)
end

local function startBody()
    if (running) then return end

    running = true

    CreateThread(function()
        local lastReport = 0
        local lastDamage = GetGameTimer()

        while (running) do
            local ped = PlayerPedId()
            local now = GetGameTimer()

            if (overheatRate > 0.0 and isExerting(ped) and isInHeat(ped)) then
                heat = math.min(120.0, heat + bodySettings.gain * overheatRate)
            else
                heat = math.max(0.0, heat - bodySettings.cooling)
            end

            if (heat >= warnHeat and not warned) then
                warned = true

                Z.notify("overheatingWarn")
            elseif (heat < warnHeat * 0.5) then
                warned = false
            end

            setOverheated(heat >= 100.0 or (overheated and heat > 70.0))

            if (overheated) then
                if (IsEffectEnabled("damage")) then
                    AddToStat("health", -bodySettings.damage * (now - lastDamage) / 1000)
                end

                if (now - lastReport >= reportInterval) then
                    lastReport = now

                    TriggerServerEvent("zyke_status:ReportOverheating")
                end
            end

            lastDamage = now

            Wait(checkInterval)
        end
    end)
end

-- The body heat, 100.0 and over is overheating, for a HUD or another script
---@return number
exports("GetBodyHeat", function()
    return heat
end)

RegisterQueueKey("body", {
    ---@param val BodyValue | table | number
    ---@return BodyValue
    normalize = function(val)
        if (type(val) == "number") then return {overheat = val} end

        return {overheat = val.overheat or 0.0, thirst = val.thirst}
    end,
    ---@param val1 BodyValue
    ---@param val2 BodyValue
    ---@return integer
    compare = function(val1, val2)
        if (val1.overheat > val2.overheat) then return -1 end
        if (val1.overheat < val2.overheat) then return 1 end

        return 0
    end,
    ---@param val BodyValue
    onTick = function(val)
        overheatRate = val.overheat

        startBody()
    end,
    reset = function()
        stopBody()
    end,
    onResourceStop = function()
        stopBody()
    end,
})