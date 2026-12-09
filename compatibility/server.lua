if (Config.Settings.backwardsCompatibility.enabled ~= true) then return end

CompatibilityFuncs = {}

---@type table<PrimaryName, true>
local existingESXStatuses = {
    ["hunger"] = true,
    ["thirst"] = true,
    ["drunk"] = true,
    ["stress"] = true, -- Not really default, but exists frequently in resources and by default within our systems
}

-- esx_status
-- Default max is 1000000, we use 100.0
RegisterNetEvent("zyke_status:compatibility:SetStatus", function(name, value)
    if (Config.Settings.debug) then
        Z.debug(("%s set status %s to %s via compatibility."):format(source, name, value / 10000))
    end

    if (not existingESXStatuses[name]) then Z.debug("Attempting to set invalid status:", name) return end

    SetStatusValue(source, {name}, value / 10000)
end)

RegisterNetEvent("zyke_status:compatibility:AddStatus", function(name, value)
    if (Config.Settings.debug) then
        Z.debug(("%s added %s to status and gained %s via compatibility."):format(source, name, value / 10000))
    end

    if (not existingESXStatuses[name]) then Z.debug("Attempting to set invalid status:", name) return end

    AddToStatus(source, {name}, value / 10000)
end)

RegisterNetEvent("zyke_status:compatibility:RemoveStatus", function(name, value)
    if (Config.Settings.debug) then
        Z.debug(("%s removed %s from status and gained %s via compatibility."):format(source, name, value / 10000))
    end

    if (not existingESXStatuses[name]) then Z.debug("Attempting to set invalid status:", name) return end

    RemoveFromStatus(source, {name}, value / 10000)
end)

RegisterNetEvent("zyke_status:compatibility:HealPlayer", function()
    if (Config.Settings.debug) then
        Z.debug(("%s has triggered HealPlayer via compatibility."):format(source))
    end

    HealPlayer(source)
end)

RegisterNetEvent("zyke_status:compatibility:SoftResetStatuses", function()
    if (Config.Settings.debug) then
        Z.debug(("%s has triggered HealPlayer via compatibility."):format(source))
    end

    SoftResetStatuses(source)
end)

---@param plyId PlayerId
---@param name string
---@return table | number | nil
---@diagnostic disable-next-line: duplicate-set-field
local function convertStatus(plyId, name)
    local dummyReturnVal = IsStatusReversed(name) and 100.0 or 0.0
    local defaultESX, defaultQB = {name = name, val = dummyReturnVal * 10000, percent = dummyReturnVal, getPercent = function() return dummyReturnVal end}, dummyReturnVal
    local defaultReturn = Config.Settings.backwardsCompatibility.dummyReturn and (Framework == "ESX" and defaultESX or defaultQB) or nil

    local data = Cache.statuses[plyId]
    if (not data) then error("Attempting to create a player base status, but the player is not cached, critical!") return defaultReturn end

    if (Framework == "ESX") then
        if (not data[name]) then return defaultReturn end

        -- Same as in compatibility/client.lua
        local val = data?[name]?.values?[name]?.value

        return val ~= nil and  {name = name, val = math.floor(val * 10000), percent = val} or defaultReturn
    elseif (Framework == "QB" or Framework == "QBX") then
        local val = data?[name]?.values?[name]?.value

        return val ~= nil and val or defaultReturn
    end
end

-- Same as the fetching, we need to make sure the resource is backwards compatible with other systems
-- We take our data and translate it to the base of the framework
---@param plyId PlayerId
---@return table
---@diagnostic disable-next-line: duplicate-set-field
function CompatibilityFuncs.CreateBasePlayerStatus(plyId)
    if (Framework == "ESX") then
        local statuses = {}
        statuses[#statuses+1] = convertStatus(plyId, "hunger")
        statuses[#statuses+1] = convertStatus(plyId, "thirst")
        statuses[#statuses+1] = convertStatus(plyId, "stress")
        statuses[#statuses+1] = convertStatus(plyId, "drunk")

        return statuses
    elseif (Framework == "QB" or Framework == "QBX") then
        return {
            ["hunger"] = convertStatus(plyId, "hunger"),
            ["thirst"] = convertStatus(plyId, "thirst"),
            ["stress"] = convertStatus(plyId, "stress"),
        }
    end

    error("MISSING SUPPORTED FRAMEWORK!")

    return {}
end

-- ESX 1.16+ changes statuses server-side (ox_inventory items, esx_basicneeds, admin heals)
-- Local events only, so clients can't trigger them
---@param plyId PlayerId
---@param name string
---@param value number @ ESX scale, 0 to 1000000
AddEventHandler("esx_status:set", function(plyId, name, value)
    if (type(plyId) ~= "number" or type(value) ~= "number") then return end
    if (not existingESXStatuses[name]) then Z.debug("Attempting to set invalid status:", name) return end

    SetStatusValue(plyId, {name}, value / 10000)
end)

-- ESX 1.16 has no server remove event, negative values are sent through add
---@param plyId PlayerId
---@param name string
---@param value number @ ESX scale, negative to remove
AddEventHandler("esx_status:add", function(plyId, name, value)
    if (type(plyId) ~= "number" or type(value) ~= "number") then return end
    if (not existingESXStatuses[name]) then Z.debug("Attempting to add invalid status:", name) return end

    AutoToStatus(plyId, {name}, value / 10000)
end)

RegisterNetEvent("esx_status:getStatus", function(target, name, cb)
    local status = convertStatus(target, name)

    -- Mimick what the default esx_status event does, it doesn't cb anything unless you have cached values
    if (not status) then return end

    cb(status)
end)

if (Config.Settings.backwardsCompatibility.addThirstEvent) then
    RegisterNetEvent("consumables:server:addThirst", function(amount)
        SetStatusValue(source, {"thirst"}, amount, false)
    end)
end

if (Config.Settings.backwardsCompatibility.addHungerEvent) then
    RegisterNetEvent("consumables:server:addHunger", function(amount)
        SetStatusValue(source, {"hunger"}, amount, false)
    end)
end