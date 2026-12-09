-- Separate the name if it has multi
--[[
    By grabbing a single, you can simply do GetStatus("stress")
    If you wish to grab a multi, such as addiction, you have to do GetStatus("addiction", "weed")
]]

-- Track external resources that you use, so we can alter our behaviour
-- For example, wasabi_ambulance already handled the txmadin events
-- Because of our compatibility approach, we will just let wasabi handle this, and catch Wasabi events
EXTERNAL_RESOURCES = {
    ["wasabi_ambulance"] = false,
    ["wasabi_ambulance_v2"] = false
}

local detectionOrder = {
    "wasabi_ambulance_v2",
    "wasabi_ambulance"
}

for i = 1, #detectionOrder do
    local name = detectionOrder[i]
    local resState = GetResourceState(name)

    if (resState == "started" or resState == "starting") then
        EXTERNAL_RESOURCES[name] = true
    end
end

-- Whether the framework keeps hunger, thirst and stress in the player metadata (the QBCore shape), false for the
-- esx_status shape and nil for a framework the library does not support
---@type boolean?
NeedsInMetadata = Z.getFrameworkSchema()?.needsInMetadata

---@param name StatusName
---@return string, string, string
function SeparateStatusName(name)
    local primary, secondary = name:match("([^%.]+)%.([^%.]+)")
    if (not primary) then return name, name, name .. "." .. name end -- If no primary can be found, there is no dot separator

    return primary, secondary, primary .. "." .. secondary
end

---@param primary PrimaryName
---@param secondary? SecondaryName
---@return table | nil
function GetStatusSettings(primary, secondary)
    local baseEffect = Config.Status[primary]
    if (not baseEffect) then Z.debug(("Effect could not be found:"):format(primary, secondary)) return nil end

    return baseEffect[secondary] or baseEffect.base
end

---@param name string
---@return boolean
function IsEffectEnabled(name)
    local settings = Config.Settings.effects
    if (settings == nil) then return true end

    return settings[name] ~= false
end

-- Reversed statuses start at 100.0 and count down, set per status in statuses/registry.lua
---@param name string
---@return boolean
function IsStatusReversed(name)
    return StatusTypes[name]?.reversed == true
end

-- Checks the threshold and if you should run the effect
-- Some effects may be reversed, so we define it in here
---@param name StatusName
---@param statusData PlayerStatus | AddictionStatus
---@return integer | -1 @Index of effect, -1 if none
function GetEffectThreshold(name, statusData)
    local primary, secondary = SeparateStatusName(name)
    local settings = GetStatusSettings(primary, secondary)

    if (not settings or not settings.effect) then return -1 end

    if (IsStatusReversed(primary)) then
        for i = #settings.effect, 1, -1 do
            if (statusData.value <= settings.effect[i].threshold) then
                return i
            end
        end
    else
        for i = #settings.effect, 1, -1 do
            if (statusData.value >= settings.effect[i].threshold) then
                return i
            end
        end
    end

    return -1
end

-- Goes through all status effects and re-orders them if needed
-- Re-orders based on the threshold value
-- This is to make future development easier and mor performant
function EnsureEffectThresholdOrder()
    for key, subValues in pairs(Config.Status) do
        for subName, values in pairs(subValues) do
            if (not values.effect) then goto continue end

            if (IsStatusReversed(key)) then
                table.sort(values.effect, function(a, b)
                    return a.threshold > b.threshold
                end)
            else
                table.sort(values.effect, function(a, b)
                    return a.threshold < b.threshold
                end)
            end

            for i = 2, #values.effect do
                if (values.effect[i].threshold == values.effect[i - 1].threshold) then
                    Z.debug(("^1[WARNING] ^3You have multiple threshold effects registered at the same threshold. Please adjust the values to avoid issues. Status: %s.%s^7"):format(key, subName))
                end
            end

            ::continue::
        end
    end
end

-- The configured command names to register, names another resource already registered are left out unless `overwrite` is set
-- A resource that registers the same name after us still takes it over
---@param settings {command: string[], overwrite?: boolean}
---@return string[]
function GetFreeCommandNames(settings)
    if (settings.overwrite) then return settings.command end

    local taken = {}
    local registeredCommands = GetRegisteredCommands()

    for i = 1, #registeredCommands do
        taken[registeredCommands[i].name] = true
    end

    local names = {}
    for i = 1, #settings.command do
        if (not taken[settings.command[i]]) then
            names[#names + 1] = settings.command[i]
        end
    end

    return names
end