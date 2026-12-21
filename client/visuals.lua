-- The visual layer's client side: keeps the layers our effects and other resources ask for and sends them to the WebGL
-- page in nui_source, which draws nothing while no layer is active

local settings = Config.Visuals

---@class VisualOptions
---@field strength? number @ 0.0 to 1.0, 1.0 by default
---@field fadeIn? number @ Seconds, 1.5 by default
---@field fadeOut? number @ Seconds the layer takes to go once removed or its duration ends, 1.5 by default
---@field fade? number @ Seconds SetVisual takes to reach a new strength, 1.0 by default
---@field duration? number @ Seconds before the layer removes itself
---@field preset? string @ SetVisual only, switches the layer to another preset
---@field colour? string | integer[] @ "#rrggbb" or {r, g, b} from 0 to 255, in place of the preset's colour
---@field palette? (string | integer[])[] @ Colours the preset's pulses run through
---@field speed? number @ Multiplies the preset's motion
---@field seed? integer @ The same seed gives the same random blinks and swells

---@class VisualLayer
---@field preset string
---@field strength number
---@field colour? string | integer[]
---@field palette? (string | integer[])[]
---@field speed? number
---@field seed? integer
---@field fadeOut number
---@field owner string
---@field timer integer @ Changes with every new duration, so an older duration timer does nothing

-- By id
---@type table<string, VisualLayer>
local layers = {}
local layerCount = 0

-- Names the page can draw, nil until it has loaded
---@type table<string, true>?
local presetNames = nil
---@type {picture: boolean, reason: string}?
local pictureMode = nil
local watching = false
local warnedNames = {}

-- Milliseconds
local watchInterval = 50
-- The page finishes its fades on its own, the watcher stays a little longer
local watchLinger = 5000
-- How often the game's frame rate is measured for the page, which draws no more often than the game's picture changes
local paceInterval = 500
-- Share the frame rate has to change by before the page is told
local paceChange = 0.1

-- Under the pages of every other resource, so a HUD, an inventory or a phone is never covered. FiveM numbers all pages
-- anew from 0 whenever one of them takes the focus, so the watcher sets it again: on every wake while a page has the
-- focus, else this often in milliseconds, for a focus that came and went between two wakes
local pageZIndex = -1
local pageZInterval = 500
-- Over the other pages while the effect creator is open
local raisedZIndex = 900
local isRaised = false

-- Looks admins made, by name, nil until client/looks.lua has them
---@type table<string, Look>?
local looks = nil
-- What each status draws, named by GetStatusLookName
---@type table<string, Look>
local statusLooks = {}
-- Layer and look name of an unsaved look an admin shows this player
local testLook = "look:test"

-- The preset a name draws: a preset, a timecycle name from before the visual layer, or the fallback
---@param name string
---@param owner string
---@return string, string?
local function resolvePreset(name, owner)
    if (not presetNames or presetNames[name] or (looks and looks[name]) or statusLooks[name] or name == testLook) then return name end

    local mapped = settings.timecycles[name]
    if (type(mapped) == "string") then return mapped end
    if (type(mapped) == "table") then return mapped.preset, mapped.colour end

    if (not warnedNames[name]) then
        warnedNames[name] = true

        print(("^3[zyke_status] %s asked for the visual \"%s\", which is no preset and not in Config.Visuals.timecycles. Drawing \"%s\"^7"):format(owner, name, settings.unknown))
    end

    return settings.unknown
end

---@param value any
---@return number
local function toStrength(value)
    return math.max(0.0, math.min(1.0, tonumber(value) or 1.0))
end

---@param id string
---@param layer VisualLayer
---@param fadeIn number
local function sendAdd(id, layer, fadeIn)
    -- May be the name of a look that is still on its way, SetVisualLooks adds it then
    if (not looks and not statusLooks[layer.preset] and not (presetNames and presetNames[layer.preset]) and not settings.timecycles[layer.preset]) then return end

    local preset, colour = resolvePreset(layer.preset, layer.owner)

    SendNUIMessage({
        action = "add",
        id = id,
        preset = preset,
        strength = layer.strength,
        fadeIn = fadeIn,
        colour = layer.colour or colour,
        palette = layer.palette,
        speed = layer.speed,
        seed = layer.seed,
    })
end

-- Keeps the page under the others, hides it while the pause menu or a character switch covers the game and tells it the
-- game's frame rate, only while a layer is active
local function watchScreen()
    if (watching) then return end

    watching = true

    CreateThread(function()
        local hidden = false
        local emptySince = nil
        local wasFocused = false
        local lowerAt = 0
        local paceAt = GetGameTimer()
        local paceFrame = GetFrameCount()
        local sentFps = 0.0

        while (true) do
            if (layerCount > 0) then
                emptySince = nil
            else
                emptySince = emptySince or GetGameTimer()

                if (GetGameTimer() - emptySince > watchLinger) then break end
            end

            local focused = IsNuiFocused()

            if (focused or wasFocused or GetGameTimer() >= lowerAt) then
                lowerAt = GetGameTimer() + pageZInterval

                SetNuiZindex(isRaised and raisedZIndex or pageZIndex)
            end

            wasFocused = focused

            local shouldHide = IsPauseMenuActive() or IsPlayerSwitchInProgress()

            if (shouldHide ~= hidden) then
                hidden = shouldHide

                SendNUIMessage({action = "hide", hidden = hidden})
            end

            local pacedFor = GetGameTimer() - paceAt

            if (pacedFor >= paceInterval) then
                local frame = GetFrameCount()
                local fps = (frame - paceFrame) * 1000 / pacedFor

                paceAt += pacedFor
                paceFrame = frame

                if (math.abs(fps - sentFps) > sentFps * paceChange) then
                    sentFps = fps

                    SendNUIMessage({action = "pace", fps = fps})
                end
            end

            Wait(watchInterval)
        end

        watching = false

        if (hidden) then SendNUIMessage({action = "hide", hidden = false}) end
    end)
end

local function sendLooks()
    local list = {}

    for _, look in pairs(looks or {}) do
        list[#list + 1] = look
    end

    SendNUIMessage({action = "looks", looks = list})
end

local function sendStatusLooks()
    if (not presetNames) then return end

    local list = {}

    for name, look in pairs(statusLooks) do
        local lookLayers = {}

        for i = 1, #look.layers do
            local layer = look.layers[i]

            -- A preset of a config may be gone or misspelt
            lookLayers[i] = layer
            if (layer.preset ~= "custom" and not presetNames[layer.preset]) then
                lookLayers[i] = Z.table.copy(layer)
                lookLayers[i].preset = resolvePreset(layer.preset, name)
            end
        end

        list[#list + 1] = {name = name, label = "", layers = lookLayers}
    end

    SendNUIMessage({action = "statusLooks", looks = list})
end

-- Takes what every status draws, those shown now change in place
---@param list Look[]
function SetStatusLooks(list)
    statusLooks = {}

    for i = 1, #list do
        statusLooks[list[i].name] = list[i]
    end

    sendStatusLooks()
end

-- Takes the looks admins made. Layers that name a look which came or went are drawn again
---@param newLooks table<string, Look>
function SetVisualLooks(newLooks)
    local known = looks

    looks = {}

    for name, look in pairs(newLooks) do
        looks[name] = look
    end

    if (not presetNames) then return end

    sendLooks()

    for id, layer in pairs(layers) do
        local name = layer.preset
        local isNew = not known and not presetNames[name] and not settings.timecycles[name]

        if (isNew or (known and (known[name] ~= nil) ~= (looks[name] ~= nil))) then sendAdd(id, layer, 0.5) end
    end
end

---@param raised boolean @ Over the pages of every other resource, for the effect creator
function SetVisualPageRaised(raised)
    isRaised = raised

    SetNuiZindex(raised and raisedZIndex or pageZIndex)
end

---@param id string
---@param layer VisualLayer
---@param duration? number @ Seconds, nil never removes it
local function removeAfter(id, layer, duration)
    if (not duration) then return end

    local timer = layer.timer

    SetTimeout(math.floor(duration * 1000), function()
        local current = layers[id]
        if (not current or current.timer ~= timer) then return end

        RemoveVisual(id)
    end)
end

-- Adds a layer, or replaces the one with the same id. Layers of one kind add up within limits, so several highs
-- together make a stronger trip and not a broken picture
---@param id string @ Your own name for the layer, such as "zyke_lean:high"
---@param preset string @ Preset name, or a timecycle name from Config.Visuals.timecycles
---@param opts? VisualOptions
---@param owner? string @ Resource the layer goes with, removed when it stops
---@return boolean added
function AddVisual(id, preset, opts, owner)
    if (type(id) ~= "string" or type(preset) ~= "string") then return false end

    opts = opts or {}

    local existing = layers[id]
    local layer = {
        preset = preset,
        strength = toStrength(opts.strength),
        colour = opts.colour,
        palette = opts.palette,
        speed = opts.speed,
        seed = opts.seed,
        fadeOut = tonumber(opts.fadeOut) or 1.5,
        owner = owner or ResName,
        timer = (existing and existing.timer or 0) + 1,
    }

    if (not existing) then layerCount += 1 end

    layers[id] = layer

    if (presetNames) then sendAdd(id, layer, tonumber(opts.fadeIn) or 1.5) end

    removeAfter(id, layer, tonumber(opts.duration))
    watchScreen()

    return true
end

---@param look Look
---@param strength number
---@param duration number @ Seconds
function ShowTestLook(look, strength, duration)
    if (not presetNames) then return end

    SendNUIMessage({action = "testLook", name = testLook, look = look})
    AddVisual(testLook, testLook, {strength = strength, duration = duration, fadeIn = 1.0, fadeOut = 1.0})
end

-- Changes a layer in place: a new strength is reached over `fade` seconds
---@param id string
---@param opts VisualOptions
---@return boolean changed @ false when no layer has that id
function SetVisual(id, opts)
    local layer = layers[id]
    if (not layer or type(opts) ~= "table") then return false end

    if (opts.strength ~= nil) then layer.strength = toStrength(opts.strength) end
    if (opts.preset ~= nil) then layer.preset = opts.preset end
    if (opts.colour ~= nil) then layer.colour = opts.colour end
    if (opts.palette ~= nil) then layer.palette = opts.palette end
    if (opts.speed ~= nil) then layer.speed = opts.speed end
    if (opts.fadeOut ~= nil) then layer.fadeOut = tonumber(opts.fadeOut) or layer.fadeOut end

    if (opts.duration ~= nil) then
        layer.timer += 1

        removeAfter(id, layer, tonumber(opts.duration))
    end

    if (not presetNames) then return true end

    local message = {action = "set", id = id, colour = opts.colour, palette = opts.palette, speed = opts.speed, fade = opts.fade}

    if (opts.strength ~= nil) then message.strength = layer.strength end

    if (opts.preset ~= nil) then
        local preset, colour = resolvePreset(opts.preset, layer.owner)

        message.preset = preset
        message.colour = opts.colour or colour
    end

    SendNUIMessage(message)

    return true
end

---@param id string
---@param fadeOut? number @ Seconds, the layer's own fadeOut by default
---@return boolean removed @ false when no layer has that id
function RemoveVisual(id, fadeOut)
    local layer = layers[id]
    if (not layer) then return false end

    layers[id] = nil
    layerCount -= 1

    if (presetNames) then SendNUIMessage({action = "remove", id = id, fadeOut = tonumber(fadeOut) or layer.fadeOut}) end

    return true
end

exports("AddVisual", function(id, preset, opts)
    return AddVisual(id, preset, opts, GetInvokingResource() or ResName)
end)

exports("SetVisual", SetVisual)
exports("RemoveVisual", RemoveVisual)

-- The layers now with the strength each is going to, whether the page has loaded and whether this client reads the
-- game's picture (nil until checked)
---@return {ready: boolean, picture?: boolean, reason?: string, layers: table<string, string>, strengths: table<string, number>}
exports("GetVisuals", function()
    local active = {}
    local strengths = {}

    for id, layer in pairs(layers) do
        active[id] = layer.preset
        strengths[id] = layer.strength
    end

    return {ready = presetNames ~= nil, picture = pictureMode and pictureMode.picture, reason = pictureMode and pictureMode.reason, layers = active, strengths = strengths}
end)

RegisterNUICallback("visualsReady", function(data, cb)
    cb("ok")

    if (presetNames) then return end

    presetNames = {}

    for i = 1, #data.presets do
        presetNames[data.presets[i]] = true
    end

    SendNUIMessage({action = "setup", gamePicture = settings.gamePicture, pictureScale = settings.pictureScale, gpuLimit = settings.gpuLimit})

    sendStatusLooks()

    if (looks) then sendLooks() end

    for id, layer in pairs(layers) do
        sendAdd(id, layer, 0.5)
    end

    if (layerCount > 0) then watchScreen() end

    -- Other resources add their layers again after a restart of zyke_status
    TriggerEvent("zyke_status:OnVisualsReady")
end)

RegisterNUICallback("visualsMode", function(data, cb)
    pictureMode = {picture = data.picture == true, reason = tostring(data.reason)}

    Z.debug(("[Visuals] The game's picture is %s (%s)"):format(pictureMode.picture and "read" or "not readable, drawing the fallback", pictureMode.reason))
    cb("ok")
end)

-- Layers of a resource that stops go with it
AddEventHandler("onResourceStop", function(resName)
    if (resName == ResName) then return end

    for id, layer in pairs(layers) do
        if (layer.owner == resName) then RemoveVisual(id, 0.5) end
    end
end)

-- The page may have loaded before these callbacks were here to hear it
SendNUIMessage({action = "hello"})