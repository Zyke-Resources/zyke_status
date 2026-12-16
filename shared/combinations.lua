-- Reads Config.Combinations and Config.Overdose for both sides, each side passes how it reads a status value

---@class Combination
---@field statuses string[] @ "high.<substance>" or a plain status name
---@field count? integer @ How many of the statuses are needed, all of them by default
---@field min? number
---@field notification? string
---@field effect? table<QueueKey, EffectValueInput>
---@field damage? number
---@field overdose? number

---@alias StatusValueReader fun(primary: PrimaryName, secondary: SecondaryName): number

-- Status names split once, "high.ghb" to {"high", "ghb"} and "drunk" to {"drunk", "drunk"}
---@type table<string, {[1]: PrimaryName, [2]: SecondaryName}>
local splitNames = {}

---@param name string
---@return PrimaryName, SecondaryName
function SplitEffectStatusName(name)
    local split = splitNames[name]
    if (split) then return split[1], split[2] end

    local primary, secondary = SeparateStatusName(name)

    splitNames[name] = {primary, secondary}

    return primary, secondary
end

-- Reads a value from a statuses table as the server and client caches keep them
---@param statuses table<PrimaryName, PlayerStatuses> | nil
---@return StatusValueReader
function CreateStatusValueReader(statuses)
    return function(primary, secondary)
        local entry = statuses and statuses[primary] and statuses[primary].values[secondary]

        return entry and entry.value or 0.0
    end
end

-- The combinations active for the given values, by their key in Config.Combinations
---@param readValue StatusValueReader
---@return table<string, Combination>
function GetActiveCombinations(readValue)
    local active = {}

    for name, combination in pairs(Config.Combinations or {}) do
        local needed = combination.count or #combination.statuses
        local min = combination.min or 0.0
        local found = 0

        for i = 1, #combination.statuses do
            local value = readValue(SplitEffectStatusName(combination.statuses[i]))

            if (value > 0.0 and value >= min) then
                found += 1
            end
        end

        if (found >= needed) then
            active[name] = combination
        end
    end

    return active
end

-- Highest multiplier of a field among the active combinations that hold the status
---@param combinations table<string, Combination>
---@param statusName string @ "high.<substance>" or a plain status name
---@param field "damage" | "overdose"
---@return number
function GetCombinationMultiplier(combinations, statusName, field)
    local primary, secondary = SplitEffectStatusName(statusName)
    local multiplier = 1.0

    for _, combination in pairs(combinations) do
        local value = combination[field]

        if (value and value > multiplier) then
            for i = 1, #combination.statuses do
                local memberPrimary, memberSecondary = SplitEffectStatusName(combination.statuses[i])

                if (memberPrimary == primary and memberSecondary == secondary) then
                    multiplier = value

                    break
                end
            end
        end
    end

    return multiplier
end

-- How close the statuses are to an overdose, 1.0 or more is an overdose
---@param readValue StatusValueReader
---@return number load, string? statusName, string? kind @ The status with the highest load and its kind
function GetOverdoseLoad(readValue)
    local settings = Config.Overdose
    if (not settings or not settings.enabled) then return 0.0 end

    local combinations = GetActiveCombinations(readValue)
    local highest, highestName, highestKind = 0.0, nil, nil

    for name, substance in pairs(settings.substances) do
        local value = readValue(SplitEffectStatusName(name))

        if (value > 0.0) then
            local load = value / substance.at * GetCombinationMultiplier(combinations, name, "overdose")

            if (load > highest) then
                highest, highestName, highestKind = load, name, substance.kind
            end
        end
    end

    return highest, highestName, highestKind
end