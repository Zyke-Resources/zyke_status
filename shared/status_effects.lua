-- What admins change in the effect creator, put in place of what the config files ship. A status effect places its
-- actions by severity, 0.0 to 1.0: the value of a status that counts up, and what is gone of one that counts down

---@class EffectAction
---@field type string @ Key of a threshold in statuses/*/config.lua, ex. "movementSpeed"
---@field at number @ Severity it starts at
---@field to? number @ Severity it ends at, nil stays to the top
---@field value table

---@class StatusEffectSettings
---@field drain? number @ Per hour
---@field arc? StatusArc | false
---@field overdose? {at: number, kind: "depressant" | "stimulant"} | false
---@field decrease? table | false
---@field addiction? {drain: number, threshold: number, clearOnHeal: boolean, restore: number}

---@class StatusEffect
---@field name string @ "high.cocaine", "drunk.base"
---@field label? string @ Only for a substance an admin added
---@field layers LookLayer[]
---@field actions EffectAction[]
---@field settings StatusEffectSettings

---@class EffectMix
---@field name string
---@field label? string
---@field off? boolean
---@field statuses string[]
---@field count integer
---@field min number
---@field notification? table | false
---@field damage number
---@field overdose number
---@field actions {type: string, value: table}[]

Config.Combinations = Config.Combinations or {}

-- Every action a status can do, with the lowest and highest of its number fields
---@type table<string, table<string, {[1]: number, [2]: number}>>
ActionLimits = {
    movementSpeed = {value = {0.5, 1.49}},
    strength = {value = {0.1, 10.0}},
    walkingStyle = {},
    cameraShaking = {intensity = {0.0, 3.0}},
    blurryVision = {},
    blockSprinting = {},
    blockJumping = {},
    stumble = {value = {0.0, 10.0}},
    damage = {value = {0.0, 50.0}},
    notification = {},
    reaction = {},
    face = {},
    trip = {strength = {0.0, 1.0}, speed = {0.5, 30.0}, visions = {0.0, 1.0}},
    rush = {duration = {1.0, 60.0}, fall = {0.0, 1.0}, flash = {0.0, 1.0}, shake = {0.0, 3.0}},
    slump = {duration = {1.0, 600.0}, cooldown = {1.0, 3600.0}, chance = {0.0, 1.0}, tunnel = {0.0, 1.0}},
    blackout = {duration = {1.0, 600.0}, cooldown = {1.0, 3600.0}, chance = {0.0, 1.0}},
    body = {overheat = {0.0, 10.0}, thirst = {0.0, 1000.0}},
    screenEffect = {intensity = {0.0, 3.0}},
    swerve = {strength = {0.0, 1.0}},
    shakyAim = {strength = {0.0, 1.0}},
    paranoia = {volume = {0.0, 1.0}, cooldown = {1.0, 3600.0}},
    needs = {hunger = {-1000.0, 1000.0}, thirst = {-1000.0, 1000.0}, stress = {-1000.0, 1000.0}},
}

-- Keys whose config holds the bare value, the creator always holds it as {value = ...}
local bareKeys = {damage = true}

-- Hundredths of a percent, so a threshold is the same number wherever it was rounded
local steps = 10000

---@type table<PrimaryName, table<SecondaryName, table>>
local defaults = {}
for primary, subStatuses in pairs(Config.Status) do
    defaults[primary] = {}

    for secondary, settings in pairs(subStatuses) do
        defaults[primary][secondary] = settings
    end
end

---@type table<string, Combination>
local defaultMixes = {}
for name, combination in pairs(Config.Combinations) do
    defaultMixes[name] = combination
end

---@type table<string, {at: number, kind: string}>
local defaultOverdoses = {}
for name, substance in pairs(Config.Overdose and Config.Overdose.substances or {}) do
    defaultOverdoses[name] = substance
end

-- The config's own settings, whatever an admin put in their place
---@param primary PrimaryName
---@param secondary SecondaryName
---@return table?
function GetDefaultStatusSettings(primary, secondary)
    return defaults[primary] and defaults[primary][secondary]
end

---@return table<string, Combination>
function GetDefaultMixes()
    return defaultMixes
end

-- The name Config.Overdose and Config.Combinations know a status by
---@param primary PrimaryName
---@param secondary SecondaryName
---@return string
function GetPlainStatusName(primary, secondary)
    if (secondary == "base" and not StatusTypes[primary].multi) then return primary end

    return primary .. "." .. secondary
end

---@param plainName string
---@return {at: number, kind: string}?
function GetDefaultOverdose(plainName)
    return defaultOverdoses[plainName]
end

---@param name any @ "primary.secondary"
---@return PrimaryName?, SecondaryName?
function ParseStatusEffectName(name)
    if (type(name) ~= "string") then return nil end

    local primary, secondary = name:match("^(%w+)%.(%w[%w_]*)$")
    if (not primary or not StatusTypes[primary]) then return nil end
    if (not StatusTypes[primary].multi and secondary ~= "base") then return nil end

    return primary, secondary
end

-- Whether an effect of a threshold that ends before the top has ended
---@param threshold table @ Entry of a status's `effect`
---@param key string
---@param value number
---@param isReversed boolean
---@return boolean
function HasEffectEnded(threshold, key, value, isReversed)
    local ends = threshold.ends and threshold.ends[key]
    if (not ends) then return false end
    if (isReversed) then return value <= ends end

    return value >= ends
end

---@param severity number
---@return integer
local function toStep(severity)
    return math.floor(math.max(0.0, math.min(1.0, severity)) * steps + 0.5)
end

---@param step integer
---@param isReversed boolean
---@return number
local function toThreshold(step, isReversed)
    return (isReversed and steps - step or step) / 100
end

-- The thresholds the effect manager runs, mild to severe
---@param actions EffectAction[]
---@param isReversed boolean
---@return table[]
local function buildThresholds(actions, isReversed)
    local byStep = {}
    local order = {}

    for i = 1, #actions do
        local action = actions[i]
        local step = toStep(action.at)
        local direction = step > steps / 2 and -1 or 1

        -- A threshold holds one effect of each kind, so a second one at the same dose goes right next to it
        while (byStep[step] and byStep[step][action.type] ~= nil) do
            step += direction
        end

        local threshold = byStep[step]
        if (not threshold) then
            threshold = {threshold = toThreshold(step, isReversed)}
            byStep[step] = threshold
            order[#order + 1] = step
        end

        threshold[action.type] = bareKeys[action.type] and action.value.value or action.value

        if (action.to and toStep(action.to) > step) then
            threshold.ends = threshold.ends or {}
            threshold.ends[action.type] = toThreshold(toStep(action.to), isReversed)
        end
    end

    table.sort(order)

    local thresholds = {}
    for i = 1, #order do
        thresholds[i] = byStep[order[i]]
    end

    return thresholds
end

-- The settings a status effect gives its status. What the creator does not edit stays as the config has it
---@param effect StatusEffect
---@return table
function CompileStatusEffect(effect)
    local primary, secondary = SeparateStatusName(effect.name)
    local default = GetDefaultStatusSettings(primary, secondary) or GetDefaultStatusSettings(primary, "base") or {}
    local given = effect.settings
    local settings = {}

    for key, value in pairs(default) do
        settings[key] = value
    end

    settings.value = Z.table.copy(default.value or {})
    settings.value.drain = given.drain or settings.value.drain
    settings.arc = given.arc or nil
    settings.decrease = given.decrease or nil
    settings.visual = nil
    settings.layers = effect.layers
    settings.effect = buildThresholds(effect.actions, IsStatusReversed(primary))

    if (given.addiction) then
        settings.addiction = {drain = given.addiction.drain, threshold = given.addiction.threshold, clearOnHeal = given.addiction.clearOnHeal}
        settings.value.restore = given.addiction.restore
    end

    return settings
end

-- Puts a status effect in place of the config, or the config back
---@param name string @ "primary.secondary"
---@param effect? StatusEffect
function ApplyStatusEffect(name, effect)
    local primary, secondary = SeparateStatusName(name)
    local plainName = GetPlainStatusName(primary, secondary)

    Config.Status[primary][secondary] = effect and CompileStatusEffect(effect) or GetDefaultStatusSettings(primary, secondary)

    if (not Config.Overdose or not Config.Overdose.substances) then return end

    if (effect) then
        Config.Overdose.substances[plainName] = effect.settings.overdose or nil
    else
        Config.Overdose.substances[plainName] = defaultOverdoses[plainName]
    end
end

---@param name string
---@param mix? EffectMix
function ApplyEffectMix(name, mix)
    if (not mix) then
        Config.Combinations[name] = defaultMixes[name]

        return
    end

    if (mix.off) then
        Config.Combinations[name] = nil

        return
    end

    local effect = {}
    for i = 1, #mix.actions do
        effect[mix.actions[i].type] = mix.actions[i].value
    end

    Config.Combinations[name] = {
        statuses = mix.statuses,
        count = mix.count,
        min = mix.min,
        notification = mix.notification or nil,
        effect = effect,
        damage = mix.damage,
        overdose = mix.overdose,
    }
end