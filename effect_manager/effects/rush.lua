-- Rush: a few seconds of bent sound, white pulses and a wobbling camera, with a chance to fall over when standing
-- It starts with the effect and again with every new dose of its status, such as each balloon of nitrous

---@class RushValue
---@field duration {[1]: number, [2]: number} @ Seconds
---@field fall number @ Chance to fall over when on foot, 0.0 to 1.0
---@field flash number @ Strength of the white pulses, 0.0 to 1.0
---@field shake number @ Camera wobble intensity
---@field tint? string @ Preset of the visual layer laid over the rush, nil for none

-- Seconds the pulses linger after the rush ends
local fadeSeconds = 2.0

-- dosedAt of the dose each queue id last rushed for
---@type table<string, integer>
local rushedDoses = {}

local rushEndsAt = 0
local rushing = false
-- Changes with every rush, so the timer of an earlier one does nothing
local rushId = 0

---@param range {[1]: number, [2]: number} | number
---@return number
local function pickRange(range)
    if (type(range) == "number") then return range end

    return range[1] + math.random() * (range[2] - range[1])
end

local function stopRush()
    rushing = false
    rushEndsAt = 0

    PopAudioScene("rush", Config.DrugEffects.audio.rush)
    RemoveVisual("rush")
    RemoveVisual("rush:tint")
    RemoveFromQueue("cameraShaking", "rush")
end

---@param val RushValue
local function startRush(val)
    local duration = pickRange(val.duration)

    rushEndsAt = math.max(rushEndsAt, GetGameTimer() + math.floor(duration * 1000))

    local ped = PlayerPedId()
    if (math.random() < val.fall and not IsPedInAnyVehicle(ped, false) and not GetActiveHold()) then
        CreateThread(function()
            Wait(math.random(800, 2000))

            if (rushing) then SetPedToRagdoll(PlayerPedId(), 2500, 4000, 0, false, false, false) end
        end)
    end

    if (rushing) then return end

    rushing = true

    PushAudioScene("rush", Config.DrugEffects.audio.rush)

    if (not DoseKeyExistsInQueueKey("cameraShaking", "rush")) then
        AddToQueue("cameraShaking", "rush", nil, {value = "DRUNK_SHAKE", intensity = val.shake}, "prev")
    end

    rushId += 1

    local id = rushId

    AddVisual("rush", "rush", {strength = val.flash, fadeIn = 0.3, fadeOut = fadeSeconds})

    if (val.tint) then AddVisual("rush:tint", val.tint, {strength = 0.8, fadeIn = 0.5, fadeOut = fadeSeconds}) end

    CreateThread(function()
        -- A new dose during the rush moves its end
        while (rushing and rushId == id) do
            local remaining = rushEndsAt - GetGameTimer()
            if (remaining <= 0) then break end

            Wait(remaining)
        end

        if (rushing and rushId == id) then stopRush() end
    end)
end

RegisterQueueKey("rush", {
    ---@param val RushValue | table
    ---@return RushValue
    normalize = function(val)
        return {
            duration = val.duration or {5, 10},
            fall = val.fall or 0.0,
            flash = val.flash or 0.7,
            shake = val.shake or 1.0,
            tint = val.tint,
        }
    end,
    ---@param val1 RushValue
    ---@param val2 RushValue
    ---@return integer
    compare = function(val1, val2)
        if (val1.flash > val2.flash) then return -1 end
        if (val1.flash < val2.flash) then return 1 end

        return 0
    end,
    ---@param val RushValue
    ---@param queueId string
    onStart = function(val, queueId)
        local entry = GetQueueStatusEntry(queueId)

        rushedDoses[queueId] = entry and entry.dosedAt or 0

        startRush(val)
    end,
    ---@param val RushValue
    ---@param queueId string
    onTick = function(val, queueId)
        local entry = GetQueueStatusEntry(queueId)
        if (not entry or not entry.dosedAt) then return end

        if (rushedDoses[queueId] == nil) then
            rushedDoses[queueId] = entry.dosedAt

            return
        end

        if (rushedDoses[queueId] == entry.dosedAt) then return end

        rushedDoses[queueId] = entry.dosedAt

        startRush(val)
    end,
    reset = function()
        rushedDoses = {}
    end,
    onResourceStop = function()
        stopRush()
    end,
})