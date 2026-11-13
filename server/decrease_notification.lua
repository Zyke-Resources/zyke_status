-- Tells a player when something lowers a status that has `decrease` in its config, such as a vape relieving stress
-- The passive drain never gets here, it calls RemoveFromStatus with isDrain

-- By player, then by full status name
---@type table<PlayerId, table<string, OsTime>>
local lastNotified = {}

---@param plyId PlayerId
---@param statusNames StatusNames
---@param prevValue number @Value before the change
function NotifyStatusDecrease(plyId, statusNames, prevValue)
    local primary, secondary = statusNames[1], statusNames[2] or statusNames[1]
    local decrease = GetStatusSettings(primary, secondary)?.decrease
    if (not decrease or not decrease.notification) then return end
    if (not IsEffectEnabled("notification") or IsPlayerFrozen(plyId)) then return end

    local dropped = prevValue - GetStatus(plyId, statusNames)
    if (dropped <= 0.0 or dropped < (decrease.minAmount or 0.0)) then return end

    local name = primary .. "." .. secondary
    local now = os.time()
    local playerNotified = lastNotified[plyId] or {}
    if (now - (playerNotified[name] or 0) < (decrease.cooldown or 0)) then return end

    playerNotified[name] = now
    lastNotified[plyId] = playerNotified

    -- Like the threshold notifications, a value without a translation is shown as written
    local notif = decrease.notification

    Z.notify(plyId, notif.value, nil, nil, Translations[notif.value] == nil, notif.type)
end

---@param plyId PlayerId
AddEventHandler("zyke_lib:OnCharacterLogout", function(plyId)
    lastNotified[plyId] = nil
end)

AddEventHandler("playerDropped", function()
    lastNotified[source] = nil
end)