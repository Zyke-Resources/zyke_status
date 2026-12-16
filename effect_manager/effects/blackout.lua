-- Blackout: the screen goes black, the player drops and lies where they fell, the world clock runs on meanwhile
-- They come to slumped on the ground with a glimpse in the middle and a note of the time they lost

---@class BlackoutValue
---@field duration {[1]: number, [2]: number} @ Seconds of black
---@field cooldown {[1]: number, [2]: number} @ Seconds after a blackout before the next roll
---@field chance number
---@field pose string

-- Seconds the player stays down after coming to
local wakeSeconds = 6

-- GetGameTimer of the next roll
local nextRollAt = 0
local blackoutCounter = 0

---@param range {[1]: number, [2]: number} | number
---@return number
local function pickRange(range)
    if (type(range) == "number") then return range end

    return range[1] + math.random() * (range[2] - range[1])
end

---@return string
local function getClockText()
    return ("%02d:%02d"):format(GetClockHours(), GetClockMinutes())
end

-- Fades in and out, the glimpse in the middle and the slow return
---@param duration number @ Seconds
---@param id integer
local function runBlackout(duration, id)
    local lastSeen = getClockText()
    local audioScene = Config.DrugEffects.audio.blackout

    PushAudioScene("blackout", audioScene)
    AddVisual("blackout:glimpse", Config.DrugEffects.tunnel, {strength = 0.85, fadeIn = 0.6, fadeOut = 2.0})
    AddVisual("blackout", "blackout", {fadeIn = 1.8, fadeOut = 3.0})

    Wait(math.floor(duration * 500))

    if (blackoutCounter ~= id or GetActiveHold() ~= "blackout") then return end

    -- A glimpse of the ground in the middle, then black again
    SetVisual("blackout:glimpse", {strength = 1.0, fade = 0.2})
    SetVisual("blackout", {strength = 0.0, fade = 0.4})

    Wait(900)

    SetVisual("blackout", {strength = 1.0, fade = 0.4})

    Wait(math.floor(duration * 500))

    if (blackoutCounter ~= id) then return end

    PopAudioScene("blackout", audioScene)
    RemoveVisual("blackout")
    SetVisual("blackout:glimpse", {strength = 0.8})

    -- A server that holds its clock still has no lost time to show
    local now = getClockText()
    if (now == lastSeen) then
        Z.notify("blackoutEndNoClock")
    else
        Z.notify("blackoutEnd", {lastSeen, now})
    end

    Wait(wakeSeconds * 1000)

    RemoveVisual("blackout:glimpse")
    EndHold("blackout", "timeout")
end

---@param val BlackoutValue
local function rollBlackout(val)
    if (GetActiveHold() == "overdose" or GetActiveHold() == "blackout" or GetGameTimer() < nextRollAt) then return end

    local duration = pickRange(val.duration)

    nextRollAt = GetGameTimer() + math.floor((duration + wakeSeconds + pickRange(val.cooldown)) * 1000)

    if (math.random() > val.chance) then return end

    blackoutCounter += 1

    local id = blackoutCounter
    local started = StartHold("blackout", {
        pose = val.pose,
        muffle = false,
        drift = false,
        tunnel = 0.6,
        onEnd = function()
            if (blackoutCounter ~= id) then return end

            blackoutCounter += 1

            PopAudioScene("blackout", Config.DrugEffects.audio.blackout)
            RemoveVisual("blackout", 1.5)
            RemoveVisual("blackout:glimpse")
        end,
    })

    if (not started) then return end

    Z.notify("blackoutStart")

    CreateThread(function()
        runBlackout(duration, id)
    end)
end

RegisterQueueKey("blackout", {
    ---@param val BlackoutValue | table
    ---@return BlackoutValue
    normalize = function(val)
        return {
            duration = val.duration or {30, 50},
            cooldown = val.cooldown or {300, 600},
            chance = val.chance or 1.0,
            pose = val.pose or "lie",
        }
    end,
    compare = function()
        return 0
    end,
    ---@param val BlackoutValue
    onStart = function(val)
        nextRollAt = 0

        rollBlackout(val)
    end,
    ---@param val BlackoutValue
    onTick = function(val)
        rollBlackout(val)
    end,
    -- A blackout runs its course once started, only a heal or a character switch ends it
    onResourceStop = function()
        EndHold("blackout", "reset")
    end,
})

AddEventHandler("zyke_status:OnPlayerStatusFrozen", function()
    EndHold("blackout", "reset")
end)

RegisterNetEvent("zyke_lib:OnCharacterLogout", function()
    EndHold("blackout", "reset")
end)

RegisterNetEvent("zyke_status:OnHealPlayer", function()
    EndHold("blackout", "reset")
end)