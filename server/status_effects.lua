-- Statuses and mixes in the zyke_status_effects table, which starts out with the shipped ones (server/effect_basics.lua)
-- A row an admin changed in the effect creator stands in for the config of that status

local maxActions = 80
local maxOwn = 200
local maxStatuses = 20

-- Seconds an admin's try of an action's sound stays allowed
local tryTime = 600

-- Only what differs from the config files, every client has those already
---@type table<string, StatusEffect>
local effects = {}
---@type table<string, EffectMix>
local mixes = {}
local hasLoaded = false

-- What the config files ship, as rows hold it
---@type {status: table<string, StatusEffect>, mix: table<string, EffectMix>}
local basics = {status = {}, mix = {}}

---@param value any
---@return {dict: string, clip: string}?
local function readClip(value)
    return type(value) == "table" and type(value.dict) == "string" and type(value.clip) == "string" and value or nil
end

---@param value any
---@return boolean
local function isSoundName(value)
    if (type(value) == "string") then return value ~= "" end
    if (type(value) ~= "table" or #value == 0) then return false end

    for i = 1, #value do
        if (type(value[i]) ~= "string") then return false end
    end

    return true
end

---@param value any
---@return table?
local function readSound(value)
    if (type(value) ~= "table") then return nil end

    local name = value.name
    if (not isSoundName(name) and not (type(name) == "table" and isSoundName(name.male) and isSoundName(name.female))) then return nil end

    value.volume = ReadEffectNumber(value.volume, 0.0, 1.0) or 0.3
    value.distance = ReadEffectNumber(value.distance, 1.0, 50.0) or 10.0

    return value
end

-- A broken clip, sound or delay would stop the effect loop of everyone who has the status
---@param value table?
---@return ReactionValue?
local function readReaction(value)
    if (not value) then return nil end

    value.animation = readClip(value.animation)
    value.facial = readClip(value.facial)
    value.sound = readSound(value.sound)

    if (not value.animation and not value.facial and not value.sound) then return nil end

    local delay = type(value.loop) == "table" and value.loop.delay
    local low = ReadEffectNumber(type(delay) == "table" and delay[1] or delay, 500, 3600000)
    local high = ReadEffectNumber(type(delay) == "table" and delay[2] or delay, 500, 3600000)

    value.loop = low and high and {delay = {math.floor(math.min(low, high)), math.floor(math.max(low, high))}} or nil

    return value
end

---@param value any
---@param isMix? boolean @ Runs while the mix does, so it has no dose and can draw a screen effect
---@return EffectAction[]
function ReadEffectActions(value, isMix)
    local actions = {}
    if (type(value) ~= "table") then return actions end

    for i = 1, math.min(#value, maxActions) do
        local given = value[i]
        local kind = type(given) == "table" and given.type
        local read = type(kind) == "string" and (kind ~= "screenEffect" or isMix) and ReadActionValue(kind, given.value)

        if (kind == "reaction") then read = readReaction(read) end
        if (kind == "notification") then read = ReadEffectNotification(given.value) end

        if (read) then
            local action = {type = kind, value = read}

            if (not isMix) then
                -- At no dose at all it would run on everyone
                action.at = ReadEffectNumber(given.at, 0.0001, 1.0) or 1.0
                action.to = ReadEffectNumber(given.to, 0.0001, 1.0)

                if (action.to and (action.to <= action.at or action.to >= 1.0)) then action.to = nil end
            end

            actions[#actions + 1] = action
        end
    end

    return actions
end

---@param value any
---@return StatusArc | false
local function readArc(value)
    if (type(value) ~= "table") then return false end

    return {
        onset = ReadEffectNumber(value.onset, 0.0, 86400.0) or 0.0,
        onsetStart = ReadEffectNumber(value.onsetStart, 0.0, 1.0) or 0.25,
        peak = ReadEffectNumber(value.peak, 0.0, 86400.0) or 0.0,
        comedown = ReadEffectNumber(value.comedown, 0.0, 86400.0) or 0.0,
        comedownLevel = ReadEffectNumber(value.comedownLevel, 0.0, 1.0) or 0.6,
    }
end

---@param value any
---@return {at: number, kind: string} | false
local function readOverdose(value)
    if (type(value) ~= "table") then return false end

    return {at = ReadEffectNumber(value.at, 1.0, 100.0) or 100.0, kind = value.kind == "stimulant" and "stimulant" or "depressant"}
end

---@param value any
---@return table | false
local function readDecrease(value)
    local notification = type(value) == "table" and ReadEffectNotification(value.notification)
    if (not notification) then return false end

    return {
        notification = notification,
        minAmount = ReadEffectNumber(value.minAmount, 0.0, 100.0) or 1.0,
        cooldown = ReadEffectNumber(value.cooldown, 0.0, 86400.0) or 15.0,
    }
end

---@param value any
---@return table?
local function readAddiction(value)
    if (type(value) ~= "table") then return nil end

    return {
        drain = ReadEffectNumber(value.drain, 0.0, 360000.0) or 36.0,
        threshold = ReadEffectNumber(value.threshold, 0.0, 100.0) or 20.0,
        restore = ReadEffectNumber(value.restore, 0.0, 100.0) or 1.0,
        clearOnHeal = value.clearOnHeal == true,
    }
end

---@param value any
---@return StatusEffect?
local function readStatusEffect(value)
    if (type(value) ~= "table" or type(value.settings) ~= "table") then return nil end

    local primary, secondary = ParseStatusEffectName(value.name)
    if (not primary or not secondary or #value.name > 80) then return nil end

    local isOwn = GetDefaultStatusSettings(primary, secondary) == nil
    local label = isOwn and ReadEffectLabel(value.label) or nil
    if (isOwn and not label) then return nil end

    local given = value.settings

    return {
        name = value.name,
        label = label,
        layers = ReadLookLayers(value.layers),
        actions = ReadEffectActions(value.actions),
        settings = {
            drain = ReadEffectNumber(given.drain, 0.0, 360000.0),
            arc = StatusTypes[primary].timed and readArc(given.arc) or false,
            overdose = secondary ~= "base" and readOverdose(given.overdose) or (not StatusTypes[primary].multi and readOverdose(given.overdose)) or false,
            decrease = readDecrease(given.decrease),
            addiction = primary == "addiction" and readAddiction(given.addiction) or nil,
        },
    }
end

-- A status as mixes name it, "high.<substance>" or a plain name
---@param value any
---@return string?
local function readStatusName(value)
    if (type(value) ~= "string" or #value > 80) then return nil end

    local primary = value:match("^(%w+)%.%w[%w_]*$") or value:match("^%w+$")

    return primary and StatusTypes[primary] and value or nil
end

---@param value any
---@return EffectMix?
local function readMix(value)
    if (type(value) ~= "table") then return nil end

    local name = ReadEffectName(value.name)
    if (not name) then return nil end

    local isOwn = GetDefaultMixes()[name] == nil
    local label = isOwn and ReadEffectLabel(value.label) or nil
    if (isOwn and not label) then return nil end

    local statuses = ReadEffectList(value.statuses, maxStatuses, readStatusName)
    if (#statuses < 2) then return nil end

    return {
        name = name,
        label = label,
        off = value.off == true or nil,
        statuses = statuses,
        count = math.floor(ReadEffectNumber(value.count, 2, #statuses) or #statuses),
        min = ReadEffectNumber(value.min, 0.0, 100.0) or 10.0,
        notification = ReadEffectNotification(value.notification),
        damage = ReadEffectNumber(value.damage, 0.0, 10.0) or 1.0,
        overdose = ReadEffectNumber(value.overdose, 0.0, 10.0) or 1.0,
        actions = ReadEffectActions(value.actions, true),
    }
end

-- After a status changed here: its drain, the sounds it may play and the substances there are
---@param name string
local function refreshStatus(name)
    local primary, secondary = SeparateStatusName(name)

    if (Config.Status[primary][secondary] and secondary ~= "base") then EnsureSubStatus(primary, secondary) end

    RefreshStatusTimeouts(primary)
    BuildReactionSounds()
end

---@param kind "status" | "mix"
---@param name string
---@param value StatusEffect | EffectMix | nil @ nil goes back to the basic, or removes what an admin added
---@param identifier? string
---@return boolean saved
local function store(kind, name, value, identifier)
    if (not value) then
        if (basics[kind][name]) then return StoreEffectBasic(kind, name, basics[kind][name]) end

        return MySQL.query.await("DELETE FROM `zyke_status_effects` WHERE `kind` = ? AND `name` = ?", {kind, name}) ~= nil
    end

    return MySQL.query.await("INSERT INTO `zyke_status_effects` (`kind`, `name`, `data`, `updated_by`) VALUES (?, ?, ?, ?) ON DUPLICATE KEY UPDATE `data` = VALUES(`data`), `updated_by` = VALUES(`updated_by`)", {kind, name, json.encode(value), identifier}) ~= nil
end

---@param name string
---@param effect? StatusEffect
local function applyStatus(name, effect)
    effects[name] = effect

    ApplyStatusEffect(name, effect)
    refreshStatus(name)

    TriggerClientEvent("zyke_status:OnStatusEffectChanged", -1, name, effect)
end

---@param name string
---@param mix? EffectMix
local function applyMix(name, mix)
    mixes[name] = mix

    ApplyEffectMix(name, mix)

    TriggerClientEvent("zyke_status:OnEffectMixChanged", -1, name, mix)
end

local function readBasics()
    for primary, subStatuses in pairs(Config.Status) do
        for secondary, settings in pairs(subStatuses) do
            local name = primary .. "." .. secondary

            basics.status[name] = readStatusEffect(StatusEffectFromConfig(primary, secondary, settings))
        end
    end

    for name, combination in pairs(GetDefaultMixes()) do
        basics.mix[name] = readMix(EffectMixFromConfig(name, combination))
    end
end

---@param name string
local function warnUnreadable(name)
    print(("^3[%s] The saved effect %s could not be read, its config is used^7"):format(ResName, name))
end

local function loadEffects()
    readBasics()

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `zyke_status_effects` (
            `kind` VARCHAR(10) NOT NULL,
            `name` VARCHAR(80) NOT NULL,
            `data` MEDIUMTEXT NOT NULL,
            `shipped` VARCHAR(20) DEFAULT NULL,
            `updated_by` VARCHAR(255) DEFAULT NULL,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`kind`, `name`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;
    ]])

    local rows = MySQL.query.await("SELECT `kind`, `name`, `data`, `shipped` FROM `zyke_status_effects`") or {}

    for name, value in pairs(SyncEffectBasics("status", basics.status, rows)) do
        local effect = readStatusEffect(value)

        if (effect) then
            effects[effect.name] = effect

            ApplyStatusEffect(effect.name, effect)
            refreshStatus(effect.name)
        else
            warnUnreadable(name)
        end
    end

    for name, value in pairs(SyncEffectBasics("mix", basics.mix, rows)) do
        local mix = readMix(value)

        if (mix) then
            mixes[mix.name] = mix

            ApplyEffectMix(mix.name, mix)
        else
            warnUnreadable(name)
        end
    end

    hasLoaded = true
end

---@param list table<string, table>
---@return table[]
local function toArray(list)
    local array = {}

    for _, entry in pairs(list) do
        array[#array + 1] = entry
    end

    return array
end

Z.callback.register("zyke_status:GetStatusEffects", function()
    while (not hasLoaded) do Wait(50) end

    return {effects = toArray(effects), mixes = toArray(mixes)}
end)

---@param list table<string, table>
---@return integer
local function countOwn(list)
    local count = 0

    for _, entry in pairs(list) do
        if (entry.label) then count += 1 end
    end

    return count
end

---@param plyId PlayerId
---@param value any @ The status effect as the page holds it
---@param isNew any @ Whether it was made now, so it takes no name that is in use
---@return StatusEffect? saved
---@return string? reason @ Locale key
Z.callback.register("zyke_status:SaveStatusEffect", function(plyId, value, isNew)
    if (not CanEditEffects(plyId)) then return nil, "noPermission" end
    if (not hasLoaded) then return nil, "fx:error:failed" end

    local effect = readStatusEffect(value)
    if (not effect) then return nil, "fx:error:invalid" end

    local primary, secondary = SeparateStatusName(effect.name)
    if (isNew and Config.Status[primary][secondary]) then return nil, "fx:error:nameTaken" end
    if (effect.label and not effects[effect.name] and countOwn(effects) >= maxOwn) then return nil, "fx:error:tooMany" end
    if (not store("status", effect.name, effect, Z.getIdentifier(plyId))) then return nil, "fx:error:failed" end

    applyStatus(effect.name, effect)

    return effect
end)

-- Back to the config, which removes a substance an admin added
---@param plyId PlayerId
---@param name any
---@return boolean reset
---@return string? reason @ Locale key
Z.callback.register("zyke_status:ResetStatusEffect", function(plyId, name)
    if (not CanEditEffects(plyId)) then return false, "noPermission" end
    if (type(name) ~= "string" or not effects[name] or not store("status", name)) then return false, "fx:error:failed" end

    applyStatus(name, nil)

    return true
end)

---@param plyId PlayerId
---@param value any @ The mix as the page holds it
---@param isNew any
---@return EffectMix? saved
---@return string? reason @ Locale key
Z.callback.register("zyke_status:SaveEffectMix", function(plyId, value, isNew)
    if (not CanEditEffects(plyId)) then return nil, "noPermission" end
    if (not hasLoaded) then return nil, "fx:error:failed" end

    local mix = readMix(value)
    if (not mix) then return nil, "fx:error:invalid" end
    if (isNew and (mixes[mix.name] or GetDefaultMixes()[mix.name])) then return nil, "fx:error:nameTaken" end
    if (mix.label and not mixes[mix.name] and countOwn(mixes) >= maxOwn) then return nil, "fx:error:tooMany" end
    if (not store("mix", mix.name, mix, Z.getIdentifier(plyId))) then return nil, "fx:error:failed" end

    applyMix(mix.name, mix)

    return mix
end)

---@param plyId PlayerId
---@param name any
---@return boolean reset
---@return string? reason @ Locale key
Z.callback.register("zyke_status:ResetEffectMix", function(plyId, name)
    if (not CanEditEffects(plyId)) then return false, "noPermission" end
    if (type(name) ~= "string" or not mixes[name] or not store("mix", name)) then return false, "fx:error:failed" end

    applyMix(name, nil)

    return true
end)

-- Lets a player hear the sounds of actions an admin tries on them, the client plays the rest on its own
---@param plyId PlayerId
---@param actions EffectAction[]
function AllowTriedSounds(plyId, actions)
    for i = 1, #actions do
        local sound = actions[i].type == "reaction" and actions[i].value.sound

        if (sound) then AllowTriedReactionSound(("creator:%s;%s"):format(plyId, i), sound, tryTime) end
    end
end

---@param plyId PlayerId
---@param value any @ Actions as the page holds them
---@return EffectAction[]? actions
Z.callback.register("zyke_status:TryEffectActions", function(plyId, value)
    if (not CanEditEffects(plyId)) then return nil end

    local actions = ReadEffectActions(value)

    AllowTriedSounds(plyId, actions)

    return actions
end)

loadEffects()