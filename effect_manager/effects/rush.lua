-- Rush: a few seconds of bent sound, white pulses and a wobbling camera, with a chance to fall over when standing
-- It starts with the effect and again with every new dose of its status, such as each balloon of nitrous

---@class RushValue
---@field duration {[1]: number, [2]: number} @ Seconds
---@field fall number @ Chance to fall over when on foot, 0.0 to 1.0
---@field flash number @ Strength of the white pulses, 0.0 to 1.0
---@field shake number @ Camera wobble intensity
---@field tint? string @ Timecycle modifier for the rush, nil for none

-- Seconds per white pulse
local pulseLength = 1.6

-- dosedAt of the dose each queue id last rushed for
---@type table<string, integer>
local rushedDoses = {}

local rushEndsAt = 0
local rushing = false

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
    ClearEffectOverlay("rush")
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

    CreateThread(function()
        local startedAt = GetGameTimer()

        while (rushing and GetGameTimer() < rushEndsAt) do
            local seconds = (GetGameTimer() - startedAt) / 1000
            local remaining = (rushEndsAt - GetGameTimer()) / 1000
            local fade = math.min(1.0, remaining / 2.0)
            local pulse = math.sin((seconds % pulseLength) / pulseLength * math.pi) ^ 4
            local alpha = math.floor(255 * val.flash * pulse * fade * 0.6)

            if (alpha > 0) then
                DrawRect(0.5, 0.5, 1.0, 1.0, 255, 255, 255, alpha)
            end

            if (val.tint) then SetEffectOverlay("rush", val.tint, (0.5 + pulse * 0.5) * fade, 15) end

            Wait(0)
        end

        if (rushing) then stopRush() end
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