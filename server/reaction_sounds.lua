-- Server-side sound bridge for the reaction system
-- Handles sound playback requests from the client via zyke_sounds

local hasSounds = GetResourceState("zyke_sounds") == "started" or GetResourceState("zyke_sounds") == "starting"

---@type table<integer, table<string, string>> @ [playerId][queueId] = soundId
local activeSounds = {}

---@type table<integer, integer> @ [playerId] = last reaction timestamp (ms)
local lastReactionTime = {}

local rateLimitMs = 500

-- Reactions an admin tries in the effect creator, by their queue id
---@type table<string, table>
local triedSounds = {}

---@param queueId string
---@param sound table
---@param seconds number @ How long it stays allowed
function AllowTriedReactionSound(queueId, sound, seconds)
    triedSounds[queueId] = sound

    SetTimeout(seconds * 1000, function()
        -- A later try of the same one has its own time
        if (triedSounds[queueId] == sound) then triedSounds[queueId] = nil end
    end)
end

---@alias ReactionSound { name: string | string[] | { male: string | string[], female: string | string[] }, volume: number, distance: number }

-- The sound the config gives a queued reaction, by the queue ids of effect_manager: "<status>.<substance>;<threshold>"
-- for a status, with the base settings for an unknown substance, "combo.<name>" for a mix and "direct_effect:reaction"
-- for a direct effect
---@param plyId PlayerId
---@param queueId string
---@return ReactionSound?
local function getReactionSound(plyId, queueId)
    local reaction
    local mix = queueId:match("^combo%.(.+)$")
    local statusName, thresholdIdx = queueId:match("^(.+);(%d+)$")

    if (queueId == "direct_effect:reaction") then
        reaction = Cache.directEffects[plyId]?.reaction?[1]?.value
    elseif (mix) then
        reaction = Config.Combinations?[mix]?.effect?.reaction
    elseif (statusName) then
        local primary, secondary = SeparateStatusName(statusName)

        reaction = GetStatusSettings(primary, secondary)?.effect?[tonumber(thresholdIdx)]?.reaction
    end

    return type(reaction) == "table" and reaction.sound or nil
end

---@param soundConfig ReactionSound
---@param gender string? @ "male" or "female"
---@return string? @ resolved file name
local function resolveSoundFile(soundConfig, gender)
    local name = soundConfig.name

    -- Gender-specific: table with male/female keys
    if (type(name) == "table" and (name.male ~= nil or name.female ~= nil)) then
        local genderFiles = name[gender or "male"]
        if (genderFiles == nil) then
            genderFiles = name.male or name.female
        end

        if (type(genderFiles) == "table") then
            return genderFiles[math.random(#genderFiles)]
        else
            return genderFiles
        end
    end

    -- Array of sound names (random pick)
    if (type(name) == "table") then
        return name[math.random(#name)]
    end

    -- Simple string
    return name
end

---@param source integer
---@param queueId string
---@return string
local function getSoundId(source, queueId)
    return "zyke_status_reaction:" .. source .. ":" .. queueId
end

-- Callback: client requests sound start
-- Returns true on success so the client knows when to play the animation
Z.callback.register("zyke_status:ReactionSound", function(plyId, queueId, action)
    if (not hasSounds) then return false end
    if (type(queueId) ~= "string") then return false end
    if (action ~= "start") then return false end

    -- Only sounds of the config, never one the client names
    local soundConfig = getReactionSound(plyId, queueId) or triedSounds[queueId]
    if (not soundConfig) then
        Z.debug("^1[zyke_status] Rejected reaction sound request from " .. tostring(plyId) .. " — no sound for queueId: " .. tostring(queueId) .. "^7")
        return false
    end

    -- Rate limiting
    local now = GetGameTimer()
    if (lastReactionTime[plyId] and (now - lastReactionTime[plyId]) < rateLimitMs) then
        return false
    end

    lastReactionTime[plyId] = now

    -- Resolve gender and sound file
    local gender = Z.getGender(plyId)
    local soundFile = resolveSoundFile(soundConfig, gender)
    if (not soundFile or soundFile == "") then return false end

    -- Build sound ID and play
    local soundId = getSoundId(plyId, queueId)
    local plyPed = GetPlayerPed(plyId)

    exports["zyke_sounds"]:PlaySoundOnEntity(plyPed, soundId, soundFile, soundConfig.volume, soundConfig.distance, false, 1)

    -- Track active sound
    if (not activeSounds[plyId]) then activeSounds[plyId] = {} end

    activeSounds[plyId][queueId] = soundId

    return true
end)

-- Event: client requests sound stop (fire-and-forget, no callback needed)
RegisterNetEvent("zyke_status:StopReactionSound", function(queueId)
    local plyId = source

    if (not hasSounds) then return end
    if (type(queueId) ~= "string") then return end

    -- Check if this player actually has an active sound for this queueId
    if (not activeSounds[plyId] or not activeSounds[plyId][queueId]) then return end

    local soundId = activeSounds[plyId][queueId]
    exports["zyke_sounds"]:StopSound(soundId)
    activeSounds[plyId][queueId] = nil
end)

-- Cleanup on character logout
---@param plyId PlayerId
AddEventHandler("zyke_lib:OnCharacterLogout", function(plyId)
    if (activeSounds[plyId]) then
        if (hasSounds) then
            for queueId, soundId in pairs(activeSounds[plyId]) do
                exports["zyke_sounds"]:StopSound(soundId)
            end
        end

        activeSounds[plyId] = nil
    end

    lastReactionTime[plyId] = nil
end)

-- Cleanup on player drop
AddEventHandler("playerDropped", function()
    local plyId = source

    if (activeSounds[plyId]) then
        if (hasSounds) then
            for queueId, soundId in pairs(activeSounds[plyId]) do
                exports["zyke_sounds"]:StopSound(soundId)
            end
        end

        activeSounds[plyId] = nil
    end

    lastReactionTime[plyId] = nil
end)