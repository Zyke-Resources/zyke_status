-- What admins changed about statuses and mixes, put in place of the config here as on the server, and the list of all of
-- them the effect creator opens

---@type table<string, StatusEffect>
local effects = {}
---@type table<string, EffectMix>
local mixes = {}
local isReady = false

-- Actions of the effect creator that run on this player right now, by queue id
---@type table<string, QueueKey>
local triedActions = {}
-- Every action being tried, and which of them the dose has reached
---@type EffectAction[]
local triedList = {}
---@type table<integer, boolean>
local activeTried = {}
local tryCount = 0

-- Not queued: one hurts and the other shows once
local notQueued = {damage = true, notification = true}

-- The effect loop waits for this, so nothing starts from a config an admin has replaced
---@return boolean
function AreStatusEffectsReady()
    return isReady
end

local function sendStatusLooks()
    local list = {}

    for primary, subStatuses in pairs(Config.Status) do
        for secondary, settings in pairs(subStatuses) do
            list[#list + 1] = {name = GetStatusLookName(primary, secondary), label = "", layers = settings.layers or {}}
        end
    end

    SetStatusLooks(list)
end

---@param name string
---@param effect? StatusEffect
local function applyStatus(name, effect)
    effects[name] = effect

    ApplyStatusEffect(name, effect)
end

---@param name string
---@param mix? EffectMix
local function applyMix(name, mix)
    mixes[name] = mix

    ApplyEffectMix(name, mix)
end

-- Tells an open creator to ask for the list again
local function refreshCreator()
    SendNUIMessage({action = "statusEffectsChanged"})
end

---@param name string
---@param effect? StatusEffect
RegisterNetEvent("zyke_status:OnStatusEffectChanged", function(name, effect)
    -- The list this client is still waiting for has it
    if (not isReady) then return end

    local changedPrimary, changedSecondary = SeparateStatusName(name)

    StopChangedEffects(function(primary, secondary)
        if (primary ~= changedPrimary) then return false end
        if (secondary == changedSecondary) then return true end

        -- Every status without settings of its own runs on the base
        return changedSecondary == "base" and Config.Status[primary][secondary] == nil
    end, {})

    applyStatus(name, effect)
    sendStatusLooks()
    refreshCreator()
end)

---@param name string
---@param mix? EffectMix
RegisterNetEvent("zyke_status:OnEffectMixChanged", function(name, mix)
    if (not isReady) then return end

    StopChangedEffects(function() return false end, {[name] = true})

    applyMix(name, mix)
    refreshCreator()
end)

---@return table[]
local function listStatuses()
    local list = {}

    for primary, subStatuses in pairs(Config.Status) do
        local statusType = StatusTypes[primary]

        for secondary in pairs(subStatuses) do
            local name = primary .. "." .. secondary
            local default = GetDefaultStatusSettings(primary, secondary)

            list[#list + 1] = {
                name = name,
                isReversed = statusType.reversed == true,
                isTimed = statusType.timed == true,
                isOwn = default == nil,
                isChanged = effects[name] ~= nil,
                effect = effects[name] or StatusEffectFromConfig(primary, secondary, default or subStatuses[secondary]),
            }
        end
    end

    return list
end

---@return table[]
local function listMixes()
    local list = {}
    local defaults = GetDefaultMixes()

    for name, combination in pairs(defaults) do
        list[#list + 1] = {name = name, isOwn = false, isChanged = mixes[name] ~= nil, mix = mixes[name] or EffectMixFromConfig(name, combination)}
    end

    for name, mix in pairs(mixes) do
        if (not defaults[name]) then list[#list + 1] = {name = name, isOwn = true, isChanged = true, mix = mix} end
    end

    return list
end

---@param list table<string, any>
---@return string[]
local function sortedKeys(list)
    local keys = {}

    for key in pairs(list) do
        keys[#keys + 1] = key
    end

    table.sort(keys)

    return keys
end

-- The trip palettes with their colours as the page draws them
---@return {name: string, colours: string[]}[]
local function listPalettes()
    local palettes = Config.DrugEffects.trip.palettes
    local names = sortedKeys(palettes)
    local list = {}

    for i = 1, #names do
        local colours = {}

        for j = 1, #palettes[names[i]] do
            local colour = palettes[names[i]][j]

            colours[j] = Config.Visuals.colours[colour] or colour
        end

        list[i] = {name = names[i], colours = colours}
    end

    return list
end

-- All the effect creator needs to show and edit every status and mix
---@return table
function GetCreatorEffects()
    return {
        statuses = listStatuses(),
        mixes = listMixes(),
        palettes = listPalettes(),
        poses = sortedKeys(Config.DrugEffects.poses),
    }
end

function StopTriedActions()
    tryCount += 1

    for queueId, key in pairs(triedActions) do
        if (DoseKeyExistsInQueueKey(key, queueId)) then RemoveFromQueue(key, queueId) end
    end

    triedActions = {}
    triedList = {}
    activeTried = {}
end

-- Starts the tried actions that are active at a dose and stops the others
---@param dose? number @ nil runs all of them
function SetTriedDose(dose)
    local notification = nil

    for i = 1, #triedList do
        local action = triedList[i]
        local isActive = not dose or (dose >= action.at and (not action.to or dose < action.to))

        if (isActive ~= (activeTried[i] == true) and IsEffectEnabled(action.type)) then
            -- The id the server knows the action's sound by
            local queueId = ("creator:%s;%s"):format(GetPlayerServerId(PlayerId()), i)

            activeTried[i] = isActive

            if (action.type == "notification") then
                if (isActive) then notification = action.value end
            elseif (isActive and not notQueued[action.type]) then
                triedActions[queueId] = action.type

                AddToQueue(action.type, queueId, nil, action.value)
            elseif (triedActions[queueId]) then
                triedActions[queueId] = nil

                if (DoseKeyExistsInQueueKey(action.type, queueId)) then RemoveFromQueue(action.type, queueId) end
            end
        end
    end

    if (notification) then PlayEffectNotification(notification) end
end

-- Runs actions on this player as if a status did, without the damage
---@param actions EffectAction[]
---@param dose? number @ Only those active at it, nil runs all of them
---@param duration? number @ Seconds, nil runs them until StopTriedActions
function RunTriedActions(actions, dose, duration)
    StopTriedActions()

    local id = tryCount

    triedList = actions

    SetTriedDose(dose)

    if (not duration) then return end

    SetTimeout(math.floor(duration * 1000), function()
        if (tryCount == id) then StopTriedActions() end
    end)
end

AddEventHandler("zyke_lib:OnCharacterLogout", StopTriedActions)

sendStatusLooks()

CreateThread(function()
    local saved = Z.callback.request("zyke_status:GetStatusEffects", nil)

    for i = 1, #(saved and saved.effects or {}) do
        applyStatus(saved.effects[i].name, saved.effects[i])
    end

    for i = 1, #(saved and saved.mixes or {}) do
        applyMix(saved.mixes[i].name, saved.mixes[i])
    end

    isReady = true

    sendStatusLooks()
end)