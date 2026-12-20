-- What effects do to a player's hunger, thirst and stress over time. The client runs every other effect

-- Seconds
local needInterval = 10

local needs = {"hunger", "thirst", "stress"}

---@alias NeedRates table<string, number> @ Per hour by need, above 0.0 it gets worse

---@param rates NeedRates
---@param need string
---@param rate any
local function addRate(rates, need, rate)
    if (type(rate) ~= "number") then return end

    rates[need] = (rates[need] or 0.0) + rate
end

-- Adds what the thresholds a status has reached do. For each need the last one that changes it counts, and the highest
-- `thirst` of its body effects
---@param rates NeedRates
---@param name string @ primary.secondary
---@param statusData PlayerStatus
local function addStatusRates(rates, name, statusData)
    local primary, secondary = SeparateStatusName(name)
    local settings = GetStatusSettings(primary, secondary)
    if (not settings or not settings.effect) then return end

    local value = GetFeltValue(settings, statusData)
    local isReversed = IsStatusReversed(primary)
    local own = {}
    local bodyThirst = 0.0

    for i = 1, GetEffectThreshold(name, {value = value}) do
        local threshold = settings.effect[i]

        if (threshold.needs and IsEffectEnabled("needs") and not HasEffectEnded(threshold, "needs", value, isReversed)) then
            for j = 1, #needs do
                local rate = threshold.needs[needs[j]]
                if (rate and rate ~= 0.0) then own[needs[j]] = rate end
            end
        end

        if (type(threshold.body) == "table" and IsEffectEnabled("body") and not HasEffectEnded(threshold, "body", value, isReversed)) then
            bodyThirst = math.max(bodyThirst, threshold.body.thirst or 0.0)
        end
    end

    for need, rate in pairs(own) do
        addRate(rates, need, rate)
    end

    addRate(rates, "thirst", bodyThirst)
end

-- Everything that changes a player's needs right now, statuses and combinations add up
---@param statuses table<PrimaryName, PlayerStatuses>
---@return NeedRates
local function getRates(statuses)
    local rates = {}

    for primary, status in pairs(statuses) do
        for secondary, statusData in pairs(status.values) do
            addStatusRates(rates, primary .. "." .. secondary, statusData)
        end
    end

    for _, combination in pairs(GetActiveCombinations(CreateStatusValueReader(statuses))) do
        local effect = combination.effect or {}

        if (effect.needs and IsEffectEnabled("needs")) then
            for i = 1, #needs do
                addRate(rates, needs[i], effect.needs[needs[i]])
            end
        end

        if (type(effect.body) == "table" and IsEffectEnabled("body")) then addRate(rates, "thirst", effect.body.thirst) end
    end

    return rates
end

---@param plyId PlayerId
---@param need string
---@param rate number @ Per hour
local function changeNeed(plyId, need, rate)
    if (rate == 0.0) then return end

    local amount = GetDrainPerSecond(math.abs(rate)) * needInterval

    -- Hunger and thirst count down, so they get worse as their value drops
    if ((rate > 0.0) == IsStatusReversed(need)) then
        RemoveFromStatus(plyId, {need}, amount, nil, true)
    else
        AddToStatus(plyId, {need}, amount)
    end
end

CreateThread(function()
    while (true) do
        Wait(needInterval * 1000)

        local frozenPlys = GetFrozenPlayers()

        for plyId, statuses in pairs(Cache.statuses) do
            if (not frozenPlys[plyId]) then
                for need, rate in pairs(getRates(statuses)) do
                    changeNeed(plyId, need, rate)
                end
            end
        end
    end
end)