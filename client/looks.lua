-- The looks admins made, handed to the page, and the effect creator they are made in. The creator previews on this
-- client alone, the server checks and shares what is saved in server/looks.lua

-- Pause and back (Backspace and Escape)
local pauseControls = {199, 200}
local backControl = 202

---@type table<string, Look>
local looks = {}

local isOpen = false
local isRoaming = false
-- nil runs every action, whatever the dose
---@type number?
local roamDose = nil

-- Events of the page that go straight to the server
---@type table<string, string>
local creatorCallbacks = {
    SaveStatus = "zyke_status:SaveStatusEffect",
    ResetStatus = "zyke_status:ResetStatusEffect",
    SaveMix = "zyke_status:SaveEffectMix",
    ResetMix = "zyke_status:ResetEffectMix",
}

local function applyLooks()
    SetVisualLooks(looks)
end

---@param changed Look[]
---@param removed string[]
RegisterNetEvent("zyke_status:OnLooksChanged", function(changed, removed)
    for i = 1, #removed do
        looks[removed[i]] = nil
    end

    for i = 1, #changed do
        looks[changed[i].name] = changed[i]
    end

    applyLooks()
end)

---@param look Look
---@param strength number
---@param duration number @ Seconds
---@param actions EffectAction[]
RegisterNetEvent("zyke_status:TestLook", function(look, strength, duration, actions)
    ShowTestLook(look, strength, duration)
    RunTriedActions(actions, strength, duration)
end)

local function closeCreator()
    if (not isOpen) then return end

    isOpen = false
    isRoaming = false

    SetNuiFocus(false, false)
    SetVisualPageRaised(false)
    SendNUIMessage({action = "closeCreator"})
end

RegisterNetEvent("zyke_status:OpenLookCreator", function()
    if (isOpen) then return end

    isOpen = true

    SetNuiFocusKeepInput(false)
    SetNuiFocus(true, true)
    SetVisualPageRaised(true)
    SendNUIMessage({action = "openCreator"})
end)

-- Gives the admin their character back with the preview still on, until they press Backspace
---@param actions? EffectAction[] @ What the effect does to the player, run meanwhile
---@param dose? number @ Only the actions active at it, nil runs all of them
local function roam(actions, dose)
    if (not isOpen or isRoaming) then return end

    isRoaming = true
    roamDose = dose

    local tried = actions and #actions > 0 and Z.callback.request("zyke_status:TryEffectActions", nil, actions)

    if (tried) then RunTriedActions(tried, roamDose) end

    SetNuiFocus(false, false)
    SetVisualPageRaised(true)

    while (isRoaming) do
        for i = 1, #pauseControls do
            DisableControlAction(0, pauseControls[i], true)
        end

        DisableControlAction(0, backControl, true)

        if (IsDisabledControlJustPressed(0, backControl)) then isRoaming = false end

        Wait(0)
    end

    StopTriedActions()

    if (not isOpen) then return end

    SetNuiFocus(true, true)
    SetVisualPageRaised(true)
end

---@param passed {event: string, data?: table}
---@param cb fun(response: table)
RegisterNUICallback("lookCreator", function(passed, cb)
    local event, data = passed.event, passed.data or {}

    if (event == "GetStrings") then
        return cb(Translations)
    elseif (event == "Close") then
        closeCreator()

        return cb({ok = true})
    elseif (event == "Roam") then
        roam(data.actions, data.dose)

        return cb({ok = true})
    elseif (event == "RoamDose") then
        if (isRoaming and roamDose) then
            roamDose = data.dose

            SetTriedDose(roamDose)
        end

        return cb({ok = true})
    elseif (event == "GetEffects") then
        while (not AreStatusEffectsReady()) do Wait(50) end

        return cb(GetCreatorEffects())
    elseif (creatorCallbacks[event]) then
        local done, reason = Z.callback.request(creatorCallbacks[event], nil, data.value, data.isNew)

        -- The page asks for the list once this is in it
        if (done) then Wait(100) end

        return cb({ok = done and true or false, value = done, error = not done and (reason or "fx:error:failed") or nil})
    elseif (event == "Save") then
        local saved, reason = Z.callback.request("zyke_status:SaveLook", nil, data.look, data.previousName)

        return cb({ok = saved ~= nil, look = saved, error = not saved and (reason or "fx:error:failed") or nil})
    elseif (event == "Delete") then
        local deleted, reason = Z.callback.request("zyke_status:DeleteLook", nil, data.name)

        return cb({ok = deleted == true, error = not deleted and (reason or "fx:error:failed") or nil})
    elseif (event == "Test") then
        local shown, reason = Z.callback.request("zyke_status:TestLook", nil, data.targetId, data.look, data.strength, data.duration, data.actions)

        return cb({ok = shown == true, error = not shown and (reason or "fx:error:failed") or nil})
    end

    return cb({ok = false, error = "fx:error:failed"})
end)

RegisterNetEvent("zyke_lib:OnCharacterLogout", closeCreator)

---@param resName string
AddEventHandler("onResourceStop", function(resName)
    if (resName == ResName) then closeCreator() end
end)

CreateThread(function()
    local list = Z.callback.request("zyke_status:GetLooks", nil)

    for i = 1, #(list or {}) do
        looks[list[i].name] = list[i]
    end

    applyLooks()
end)