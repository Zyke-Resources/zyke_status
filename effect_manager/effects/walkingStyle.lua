---@class WalkingStyleValue
---@field value string

-- A list of movement styles we won't override
-- For example, crouching counts as a movement style which we don't want to override
-- Don't forget to hash it
local ignoreOverriding = {
    [`move_ped_crouched`] = true
}

-- Milliseconds
local loadTimeout = 3000

-- Names the game did not load, admins can type any in the effect creator
---@type table<string, true>
local brokenStyles = {}

-- Ensures that the correct walking style (movement clip) is being used
---@param name string
local function ensureWalkingStyle(name)
    if (not name or brokenStyles[name]) then return end

    local ply = PlayerPedId()
    local currWalkingStyle = GetPedMovementClipset(ply)

    if (ignoreOverriding[currWalkingStyle]) then return end
    if (currWalkingStyle == joaat(name)) then return end

    RequestClipSet(name)

    local startedAt = GetGameTimer()
    while (not HasClipSetLoaded(name)) do
        if (GetGameTimer() - startedAt > loadTimeout) then
            brokenStyles[name] = true

            print(("^3[zyke_status] The walking style \"%s\" does not exist^7"):format(name))

            return
        end

        Wait(0)
    end

    Z.debug(("Now using movement clip (walking styling) type %s."):format(name))
    SetPedMovementClipset(PlayerPedId(), name, 1.0)
end

local function clearWalkingStyle()
    local ply = PlayerPedId()
    local currWalkingStyle = GetPedMovementClipset(ply)
    if (ignoreOverriding[currWalkingStyle]) then return end

    local walkStyle = Z.getGender() == "male" and "move_m@multiplayer" or "move_f@multiplayer"

    Z.debug("Clearing walking style.")
    SetPedMovementClipset(ply, walkStyle, 1.0)
end

RegisterQueueKey("walkingStyle", {
    ---@param val WalkingStyleValue | string
    ---@return WalkingStyleValue
    normalize = function(val)
        local _type = type(val)

        if (_type == "string") then
            return {value = val}
        elseif (_type == "table") then
            return {value = val.value}
            ---@diagnostic disable-next-line: missing-return @ table or string, always returns something
        end
    end,
    ---@param thresholdIdx1 integer
    ---@param thresholdIdx2 integer
    ---@return integer
    compare = function(_, _, thresholdIdx1, thresholdIdx2)
        -- Different walking styles, use threshold
        -- Higher threshold = more severe impairment
        if (thresholdIdx1 > thresholdIdx2) then return -1
        elseif (thresholdIdx1 < thresholdIdx2) then return 1
        else return 0 end
    end,
    ---@param val WalkingStyleValue
    onTick = function(val)
        ensureWalkingStyle(val.value)
    end,
    onResourceStop = function()
        clearWalkingStyle()
    end,
    reset = function()
        clearWalkingStyle()
    end
})