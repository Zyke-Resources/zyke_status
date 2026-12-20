-- Looks admins build in the effect creator, kept in the zyke_status_looks table and sent to every client. What
-- statuses do is in server/status_effects.lua

local settings = Config.Settings.commands.lookCreator

-- A config.lua from before the effect creator lacks it, false turns the creator off
if (settings == nil) then
    settings = {
        command = {"effectcreator", "statuseditor", "status:editor", "statusadmin"},
        permission = {"command", "admin", "superadmin", "owner"},
        overwrite = false,
    }
end

local maxLooks = 100
local maxReplaces = 100

-- Seconds
local maxTestTime = 60.0

---@type table<string, Look>
local looks = {}
local hasLoaded = false

-- A look with only known keys and every value in range
---@param value any
---@return Look? look
local function readLook(value)
    if (type(value) ~= "table" or type(value.layers) ~= "table") then return nil end

    local name = ReadEffectName(value.name)
    if (not name or name == "custom") then return nil end

    local label = ReadEffectLabel(value.label)
    if (not label) then return nil end

    return {name = name, label = label, layers = ReadLookLayers(value.layers), replaces = ReadEffectList(value.replaces, maxReplaces, ReadEffectName)}
end

---@param plyId PlayerId
---@return boolean allowed
function CanEditEffects(plyId)
    return settings and Z.hasPermission(plyId, settings.permission)
end

---@param look Look
---@param identifier? string
---@return {query: string, values: any[]}
local function saveQuery(look, identifier)
    return {
        query = "INSERT INTO `zyke_status_looks` (`name`, `data`, `updated_by`) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE `data` = VALUES(`data`), `updated_by` = VALUES(`updated_by`)",
        values = {look.name, json.encode(look), identifier},
    }
end

-- The other looks that replace one of these presets, without it. A preset is replaced by one look at a time
---@param look Look
---@param previousName? string
---@return Look[] changed
local function takeReplaced(look, previousName)
    local taken, changed = {}, {}

    for i = 1, #look.replaces do
        taken[look.replaces[i]] = true
    end

    for name, other in pairs(looks) do
        if (name == look.name or name == previousName) then goto continue end

        local kept = {}

        for i = 1, #other.replaces do
            if (not taken[other.replaces[i]]) then kept[#kept + 1] = other.replaces[i] end
        end

        if (#kept < #other.replaces) then changed[#changed + 1] = {name = other.name, label = other.label, layers = other.layers, replaces = kept} end

        ::continue::
    end

    return changed
end

---@param changed Look[]
---@param removed string[]
local function publish(changed, removed)
    for i = 1, #removed do
        looks[removed[i]] = nil
    end

    for i = 1, #changed do
        looks[changed[i].name] = changed[i]
    end

    TriggerClientEvent("zyke_status:OnLooksChanged", -1, changed, removed)
end

---@return integer count
local function countLooks()
    local count = 0

    for _ in pairs(looks) do
        count += 1
    end

    return count
end

local function loadLooks()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `zyke_status_looks` (
            `name` VARCHAR(40) NOT NULL,
            `data` MEDIUMTEXT NOT NULL,
            `updated_by` VARCHAR(255) DEFAULT NULL,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`name`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;
    ]])

    local rows = MySQL.query.await("SELECT `name`, `data` FROM `zyke_status_looks`") or {}

    for i = 1, #rows do
        local look = readLook(json.decode(rows[i].data))

        if (look) then
            looks[look.name] = look
        else
            print(("^3[%s] The saved look %s could not be read and is left out^7"):format(ResName, rows[i].name))
        end
    end

    hasLoaded = true
end

---@return Look[]
Z.callback.register("zyke_status:GetLooks", function()
    while (not hasLoaded) do Wait(50) end

    local list = {}

    for _, look in pairs(looks) do
        list[#list + 1] = look
    end

    return list
end)

---@param plyId PlayerId
---@param value any @ The look as the page holds it
---@param previousName? string @ Name it was opened under, nil for a new look
---@return Look? saved
---@return string? reason @ Locale key
Z.callback.register("zyke_status:SaveLook", function(plyId, value, previousName)
    if (not CanEditEffects(plyId)) then return nil, "noPermission" end
    if (not hasLoaded) then return nil, "fx:error:failed" end

    local look = readLook(value)
    if (not look) then return nil, "fx:error:invalid" end

    local previous = type(previousName) == "string" and looks[previousName] or nil
    if (looks[look.name] and looks[look.name] ~= previous) then return nil, "fx:error:nameTaken" end
    if (not previous and countLooks() >= maxLooks) then return nil, "fx:error:tooMany" end

    local changed = takeReplaced(look, previous and previous.name)
    local removed = (previous and previous.name ~= look.name) and {previous.name} or {}
    local identifier = Z.getIdentifier(plyId)
    local queries = {}

    changed[#changed + 1] = look

    for i = 1, #changed do
        queries[#queries + 1] = saveQuery(changed[i], identifier)
    end

    for i = 1, #removed do
        queries[#queries + 1] = {query = "DELETE FROM `zyke_status_looks` WHERE `name` = ?", values = {removed[i]}}
    end

    if (not MySQL.transaction.await(queries)) then return nil, "fx:error:failed" end

    publish(changed, removed)

    return look
end)

---@param plyId PlayerId
---@param name any
---@return boolean deleted
---@return string? reason @ Locale key
Z.callback.register("zyke_status:DeleteLook", function(plyId, name)
    if (not CanEditEffects(plyId)) then return false, "noPermission" end
    if (type(name) ~= "string" or not looks[name]) then return false, "fx:error:failed" end

    MySQL.query.await("DELETE FROM `zyke_status_looks` WHERE `name` = ?", {name})

    publish({}, {name})

    return true
end)

-- Shows a look on a player's screen for a while, saved or not
---@param plyId PlayerId
---@param targetId any @ Player who sees it
---@param value any @ The look as the page holds it
---@param strength any
---@param duration any @ Seconds
---@param actions any @ What it does to the player, none for a screen effect
---@return boolean shown
---@return string? reason @ Locale key
Z.callback.register("zyke_status:TestLook", function(plyId, targetId, value, strength, duration, actions)
    if (not CanEditEffects(plyId)) then return false, "noPermission" end

    targetId = math.tointeger(targetId)
    if (not targetId or not Z.isPlayerIdValid(targetId)) then return false, "invalidTargetId" end

    local look = readLook(value)
    if (not look) then return false, "fx:error:invalid" end

    local read = ReadEffectActions(actions)

    AllowTriedSounds(targetId, read)

    TriggerClientEvent("zyke_status:TestLook", targetId, look, ReadEffectNumber(strength, 0.0, 1.0) or 1.0, ReadEffectNumber(duration, 1.0, maxTestTime) or 15.0, read)

    return true
end)

if (settings) then
    local commands = GetFreeCommandNames(settings)

    if (#commands > 0) then
        ---@param plyId PlayerId
        Z.registerCommand(commands, function(plyId)
            if (plyId == 0) then return end

            TriggerClientEvent("zyke_status:OpenLookCreator", plyId)
        end, T("fx:command"), nil, {
            permission = settings.permission,
            errorMsg = "noPermission"
        })
    end
end

CreateThread(loadLooks)