-- Paranoia: sounds only this player hears, played by the page of nui_source. A sound has a place in the world, so it
-- stays there when the player turns around to look, and nobody is there

---@class ParanoiaValue
---@field sound "both" | "steps" | "whispers"
---@field volume number @ 0.0 to 1.0
---@field cooldown {[1]: number, [2]: number} @ Seconds between two sounds

-- Files in nui_source/public/sounds
local sounds = {
    steps = {"steps1", "steps2", "steps3"},
    whispers = {"whisper1", "whisper2", "whisper3", "whisper4"},
}

-- Milliseconds, the longest sound is a little shorter
local soundTime = 4000
local turnInterval = 50
local checkInterval = 250

-- Degrees off straight behind the player
local spread = 70.0

---@type ParanoiaValue?
local current = nil
-- Counts starts and stops, so a thread of an earlier start ends
local runId = 0
---@type string?
local lastSound = nil

---@param kind string
---@return string kind, string file
local function pickSound(kind)
    if (not sounds[kind]) then kind = math.random() < 0.5 and "steps" or "whispers" end

    local files = sounds[kind]
    local file = files[math.random(#files)]

    -- The same one twice in a row gives the trick away
    while (file == lastSound) do
        file = files[math.random(#files)]
    end

    lastSound = file

    return kind, file
end

-- Plays a sound behind the player and turns it with the camera until it is over
---@param id integer
---@param value ParanoiaValue
local function playSound(id, value)
    local kind, file = pickSound(value.sound)
    local bearing = GetGameplayCamRot(2).z + 180.0 + (math.random() * 2.0 - 1.0) * spread
    local startedAt = GetGameTimer()

    SendNUIMessage({action = "hear", sound = file, kind = kind, volume = value.volume, angle = GetGameplayCamRot(2).z - bearing})

    while (runId == id and GetGameTimer() - startedAt < soundTime) do
        SendNUIMessage({action = "turnHeard", angle = GetGameplayCamRot(2).z - bearing})

        Wait(turnInterval)
    end
end

local function startParanoia()
    runId += 1

    local id = runId

    CreateThread(function()
        local nextSound = GetGameTimer() + math.random(2000, 5000)

        while (runId == id) do
            local value = current

            if (value) then
                local now = GetGameTimer()
                local maxNext = now + math.floor(value.cooldown[2] * 1000)
                if (nextSound > maxNext) then nextSound = maxNext end

                local hold = GetActiveHold()

                if (now >= nextSound and not IsPauseMenuActive() and not IsEntityDead(PlayerPedId()) and hold ~= "blackout" and hold ~= "overdose") then
                    playSound(id, value)

                    nextSound = GetGameTimer() + math.random(math.floor(value.cooldown[1] * 1000), math.floor(value.cooldown[2] * 1000))
                end
            end

            Wait(checkInterval)
        end
    end)
end

local function stopParanoia()
    runId += 1
    current = nil

    SendNUIMessage({action = "stopHeard"})
end

RegisterQueueKey("paranoia", {
    ---@param val ParanoiaValue | table
    ---@return ParanoiaValue
    normalize = function(val)
        return {sound = val.sound or "both", volume = val.volume or 0.6, cooldown = val.cooldown or {30.0, 90.0}}
    end,
    ---@param val1 ParanoiaValue
    ---@param val2 ParanoiaValue
    ---@return integer
    compare = function(val1, val2)
        -- The one that plays more often
        if (val1.cooldown[2] < val2.cooldown[2]) then return -1 end
        if (val1.cooldown[2] > val2.cooldown[2]) then return 1 end

        return 0
    end,
    onStart = startParanoia,
    ---@param val ParanoiaValue
    onTick = function(val)
        current = val
    end,
    reset = stopParanoia,
})