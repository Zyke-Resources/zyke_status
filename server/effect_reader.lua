-- Checks what admins send from the effect creator. The page and the effects only run what they are given, so every value
-- is read and clamped here before it is saved or shown to anyone

local maxLayers = 8
local maxColours = 8
local maxPoints = 24
local maxNameLength = 40
local maxLabelLength = 40
local maxTextLength = 200
local maxKeys = 40

local customPreset = "custom"

---@type table<string, true>
local motionKinds = {pulse = true, heartbeat = true, flicker = true, swell = true}

-- Knobs of nui_source/src/params.ts
---@type string[]
local knobs = {
    "blur", "radial", "zoom", "breathe", "wobble", "drift", "double", "chroma", "kaleido", "trails",
    "hue", "hueCycle", "saturation", "contrast", "brightness", "tint",
    "vignette", "tunnel", "wash", "pulse", "pattern", "snow", "grain", "leaks", "flash", "blink", "blackout",
}

---@class LookMotion
---@field kind "pulse" | "heartbeat" | "flicker" | "swell"
---@field rate number @ Times a second
---@field depth number @ 0.0 to 1.0

---@class LookLayer
---@field preset string @ Preset of the visual layer, or "custom" for one built from `mix` alone
---@field strength number @ 0.0 to 1.0
---@field dose number[] @ Where it starts, is full, starts to fade and is gone, 0.0 to 1.0
---@field muted? boolean
---@field speed? number
---@field colour? string
---@field edge? string
---@field palette? string[]
---@field geometry? number
---@field mix? table<string, number>
---@field motion? LookMotion
---@field ease? number @ Shape of the way from the start to full, below 1.0 shows more early on
---@field points? number[][] @ {dose, strength} pairs in place of `dose`, for any shape

---@class Look
---@field name string
---@field label string
---@field layers LookLayer[]
---@field replaces string[] @ Presets drawn as this look everywhere

---@param value any
---@param min number
---@param max number
---@return number? number @ nil when it is no number
function ReadEffectNumber(value, min, max)
    if (type(value) ~= "number" or value ~= value) then return nil end

    return Z.numbers.round(math.max(min, math.min(max, value)), 4) + 0.0
end

---@param value any
---@return string? colour
local function readColour(value)
    if (type(value) ~= "string" or not value:match("^#%x%x%x%x%x%x$")) then return nil end

    return value:lower()
end

---@param value any
---@return string? name
function ReadEffectName(value)
    if (type(value) ~= "string" or #value > maxNameLength or not value:match("^%w[%w_]*$")) then return nil end

    return value
end

---@param value any
---@param limit integer
---@param read fun(entry: any): string?
---@return string[] entries @ Without the invalid ones
function ReadEffectList(value, limit, read)
    local entries = {}
    if (type(value) ~= "table") then return entries end

    for i = 1, math.min(#value, limit) do
        entries[#entries + 1] = read(value[i])
    end

    return entries
end

---@param value any
---@return number[] dose
local function readDose(value)
    local dose = {0.0, 1.0, 1.0, 1.0}
    if (type(value) ~= "table") then return dose end

    local previous = 0.0

    for i = 1, #dose do
        dose[i] = math.max(previous, ReadEffectNumber(value[i], 0.0, 1.0) or dose[i])
        previous = dose[i]
    end

    return dose
end

---@param value any
---@param isCustom boolean
---@return table<string, number>? mix
local function readMix(value, isCustom)
    if (type(value) ~= "table") then return nil end

    local mix = {}

    for i = 1, #knobs do
        mix[knobs[i]] = ReadEffectNumber(value[knobs[i]], isCustom and -1.0 or 0.0, isCustom and 1.0 or 2.0)
    end

    return next(mix) and mix or nil
end

---@param value any
---@return LookMotion? motion
local function readMotion(value)
    if (type(value) ~= "table" or not motionKinds[value.kind]) then return nil end

    return {kind = value.kind, rate = ReadEffectNumber(value.rate, 0.05, 3.0) or 1.0, depth = ReadEffectNumber(value.depth, 0.0, 1.0) or 1.0}
end

-- Up to the last one that can be read
---@param value any
---@return number[][]? points
local function readPoints(value)
    if (type(value) ~= "table") then return nil end

    local points = {}
    local previous = 0.0

    for i = 1, math.min(#value, maxPoints) do
        local dose = type(value[i]) == "table" and ReadEffectNumber(value[i][1], 0.0, 1.0)
        local level = dose and ReadEffectNumber(value[i][2], 0.0, 1.0)
        if (not dose or not level) then break end

        previous = math.max(previous, dose)
        points[i] = {previous, level}
    end

    return #points >= 2 and points or nil
end

---@param value any
---@return LookLayer? layer
local function readLayer(value)
    if (type(value) ~= "table") then return nil end

    local preset = ReadEffectName(value.preset)
    if (not preset) then return nil end

    local palette = ReadEffectList(value.palette, maxColours, readColour)
    local points = readPoints(value.points)

    return {
        preset = preset,
        strength = ReadEffectNumber(value.strength, 0.0, 1.0) or 1.0,
        dose = readDose(value.dose),
        muted = value.muted == true or nil,
        speed = ReadEffectNumber(value.speed, 0.1, 3.0),
        colour = readColour(value.colour),
        edge = readColour(value.edge),
        palette = #palette > 0 and palette or nil,
        geometry = ReadEffectNumber(value.geometry, 0.0, 1.0),
        mix = readMix(value.mix, preset == customPreset),
        motion = readMotion(value.motion),
        ease = ReadEffectNumber(value.ease, 0.1, 4.0),
        points = points,
    }
end

---@param value any
---@return LookLayer[] layers
function ReadLookLayers(value)
    local layers = {}
    if (type(value) ~= "table") then return layers end

    for i = 1, math.min(#value, maxLayers) do
        layers[#layers + 1] = readLayer(value[i])
    end

    return layers
end

---@param value any
---@return string? label
function ReadEffectLabel(value)
    local label = type(value) == "string" and value:match("^%s*(.-)%s*$") or ""

    -- utf8.len is nil for broken text, which would not survive the database
    if (label == "" or (utf8.len(label) or math.huge) > maxLabelLength) then return nil end

    return label
end

---@param value any
---@param depth integer
---@return any @ nil for what can not be kept
local function readValue(value, depth)
    local kind = type(value)
    if (kind == "boolean") then return value end
    if (kind == "number") then return value == value and math.abs(value) < 1e9 and value or nil end
    if (kind == "string") then return utf8.len(value) and utf8.len(value) <= maxTextLength and value or nil end
    if (kind ~= "table" or depth <= 0) then return nil end

    local copy = {}
    local count = 0

    for key, entry in pairs(value) do
        count += 1

        if (count > maxKeys) then break end
        if (type(key) == "number" or (type(key) == "string" and #key <= maxNameLength)) then copy[key] = readValue(entry, depth - 1) end
    end

    return copy
end

-- Actions that can not run without their value
---@type table<string, "number" | "string">
local neededValues = {
    movementSpeed = "number",
    strength = "number",
    stumble = "number",
    damage = "number",
    walkingStyle = "string",
    cameraShaking = "string",
    notification = "string",
    face = "string",
    screenEffect = "string",
}

-- The number fields of an action within the limits the creator's own fields have
---@param kind string
---@param value any
---@return table? value
function ReadActionValue(kind, value)
    local limits = ActionLimits[kind]
    if (not limits or type(value) ~= "table") then return nil end

    local read = readValue(value, 4)

    for key, limit in pairs(limits) do
        local given = read[key]

        if (type(given) == "table") then
            local low = ReadEffectNumber(given[1], limit[1], limit[2])
            local high = ReadEffectNumber(given[2], limit[1], limit[2])
            if (not low or not high) then return nil end

            read[key] = {math.min(low, high), math.max(low, high)}
        elseif (given ~= nil) then
            read[key] = ReadEffectNumber(given, limit[1], limit[2])
        end
    end

    if (neededValues[kind] and type(read.value) ~= neededValues[kind]) then return nil end
    if (read.pose ~= nil and not Config.DrugEffects.poses[read.pose]) then return nil end

    return read
end

-- A notification of an action, a mix or a drop
---@param value any
---@return table | false notification
function ReadEffectNotification(value)
    local read = type(value) == "table" and ReadActionValue("notification", value)
    if (not read or read.value == "") then return false end

    return read
end