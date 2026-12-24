-- The stomach pump on the two clients it is done by: the medic's keys, panel and kneel, and the patient's answer, pose,
-- gags and retching. The server decides every step (server/treatment/pump.lua), both follow the medic's bag

local settings = Config.Treatment.stomachPump
local keys = settings.keys
local clips = PumpProps.clips

-- Metres the medic kneels from the patient's mouth
local kneelDistance = 0.7
-- Milliseconds the walk to the patient may take
local walkTimeout = 12000

-- Control IDs a patient on their knees can not use: move, sprint, jump, attack, aim, enter, cover
local patientControls = {21, 22, 24, 25, 30, 31, 23, 44}

-- The medic's side
---@type PumpBag?
local medicBag = nil
local medicKnelt = false
local medicWalking = false
local workDown = false
local lastAct = 0
local lastGag = 0
local shownPanel = ""
local lastTint = 0.0

-- The patient's side
---@type PumpBag?
local patientBag = nil
-- The server ID of the medic pumping this player
---@type integer?
local patientMedic = nil
local isPosed = false

---@param anim PumpClip
local function loadClip(anim)
    Z.loadDict(anim.dict)
end

-- What the medic's panel says about the last return, by how murky it was
---@param tint number
---@return string key
local function getReturnKey(tint)
    if (tint >= 0.6) then return "pump:return:thick" end
    if (tint >= 0.3) then return "pump:return:cloudy" end
    if (tint >= 0.1) then return "pump:return:faint" end

    return "pump:return:clear"
end

local panelItems = {
    work = {label = "", command = "+zyke_status_pump_work"},
    drain = {label = "", command = "+zyke_status_pump_drain"},
    charcoal = {label = "", command = "+zyke_status_pump_charcoal"},
    finish = {label = "", command = "+zyke_status_pump_finish"},
}

-- One table for the whole session, the panel is known by it
---@type KeybindItem[]
local stepItems = {}

-- The keys the medic has in this step, with what each does
---@param bag PumpBag
---@return KeybindItem[] items
local function getStepItems(bag)
    local step, list = bag.step, stepItems

    for i = #list, 1, -1 do
        list[i] = nil
    end

    ---@param name string
    ---@param label string
    local function add(name, label)
        panelItems[name].label = T(label)
        list[#list + 1] = panelItems[name]
    end

    if (step == "tube") then add("work", "pump:key:feed") end
    if (step == "pour") then add("work", "pump:key:pour") end
    if (step == "full") then add("drain", "pump:key:drain") end
    if (step == "charcoal") then add("work", "pump:key:pourCharcoal") end

    if (step == "choose") then
        if (not bag.charcoalGiven and bag.flushes < bag.maxFlushes) then add("work", "pump:key:flush") end
        if (not bag.charcoalGiven and settings.items.charcoal) then add("charcoal", "pump:key:charcoal") end

        add("finish", "pump:key:tubeOut")
    elseif (step ~= "drain" and step ~= "tubeOut") then
        add("finish", "pump:key:stop")
    end

    return list
end

-- The line over the panel: what to do, or what the hands just saw
---@param bag PumpBag
---@param scene PumpScene
---@return string? hint
---@return string? warning
local function getStepHint(bag, scene)
    local step = bag.step

    if (step == "tube" and bag.awake and bag.gag ~= lastGag) then return nil, T("pump:hint:gag") end
    if (step == "tube") then return T(bag.awake and "pump:hint:tubeAwake" or "pump:hint:tube"), nil end
    if (step == "pour") then return T("pump:hint:pour"), nil end
    if (step == "full") then return T("pump:hint:full"), nil end
    if (step == "drain") then return T("pump:hint:drain"), nil end
    if (step == "charcoal") then return T("pump:hint:charcoal"), nil end
    if (step == "choose" and bag.charcoalGiven) then return T("pump:hint:charcoalDone"), nil end
    if (step == "choose") then return T(getReturnKey(lastTint)), nil end

    return nil, nil
end

-- The medic's panel, shown again only when it changed
---@param bag PumpBag
local function showPanel(bag)
    local scene = GetPumpScene(GetPlayerServerId(PlayerId()))
    if (not scene) then return end

    local items = getStepItems(bag)
    local hint, warning = getStepHint(bag, scene)
    local detail = bag.targetMs and T("pump:held", {("%.1f"):format(GetPumpProgress(scene) * bag.targetMs / 1000), ("%.1f"):format(bag.targetMs / 1000)}) or nil
    local signature = ("%s|%s|%s|%s|%d"):format(bag.step, hint or "", warning or "", detail or "", bag.flushes)

    if (signature == shownPanel) then return end

    shownPanel = signature

    Z.keybinds.show(items, {
        title = T("pump:title"),
        detail = detail,
        marks = {left = bag.maxFlushes - bag.flushes, total = bag.maxFlushes},
        hint = hint,
        warning = warning,
        position = "center-left",
    })
end

local function hidePanel()
    if (shownPanel == "") then return end

    shownPanel = ""

    Z.keybinds.hide(stepItems)
end

-- The medic stays on one knee at the patient's head for the whole session
local function keepKneeling()
    local ped = PlayerPedId()
    local kneel = clips.kneel

    if (IsEntityPlayingAnim(ped, kneel.dict, kneel.clip, 3)) then return end

    loadClip(kneel)
    TaskPlayAnim(ped, kneel.dict, kneel.clip, 4.0, 4.0, -1, kneel.flag, 0.0, false, false, false)
end

---@param name string
local function playAct(name)
    local anim = clips[name]
    if (not anim) then return end

    loadClip(anim)
    TaskPlayAnim(PlayerPedId(), anim.dict, anim.clip, 4.0, 4.0, anim.duration or -1, anim.flag, 0.0, false, false, false)
end

local function runMedic()
    CreateThread(function()
        while (medicBag) do
            local bag = medicBag

            if (medicKnelt and bag.act == lastAct) then keepKneeling() end

            -- While the patient is asked and on the way over, the panel only holds the stop key
            if (medicKnelt or bag.step == "request" or bag.step == "position") then showPanel(bag) end

            Wait(100)
        end

        hidePanel()
    end)
end

-- The patient on their knees over the bucket, held bent over between retches
local function holdPatientPose()
    local ped = PlayerPedId()
    local pose = clips.patientKneel

    if (IsPedInAnyVehicle(ped, false) or Z.isPlayerDead()) then return end

    if (not IsEntityPlayingAnim(ped, pose.dict, pose.clip, 3)) then
        loadClip(pose)
        TaskPlayAnim(ped, pose.dict, pose.clip, 4.0, 4.0, -1, pose.flag, clips.patientHoldPhase, false, false, false)
    end

    isPosed = true
end

-- Only our own clip is stopped, a death or ragdoll of another script stays
local function releasePose()
    if (not isPosed) then return end

    isPosed = false

    local pose = clips.patientKneel

    StopAnimTask(PlayerPedId(), pose.dict, pose.clip, 4.0)
end

local retchUntil = 0

-- The patient's own key while the tube is in: pulling it out ends the pump
local patientItems = {{label = "", command = "+zyke_status_treat_refuse"}}

local function runPatient()
    local isPanelShown = false

    AddVisual("zyke_status:pump", "poisoned", {strength = 0.35, fadeIn = 2.0, fadeOut = 3.0})

    CreateThread(function()
        while (patientBag) do
            local bag = patientBag

            if (bag.awake and bag.step ~= "request" and bag.step ~= "position") then
                local ped = PlayerPedId()
                local pose = clips.patientKneel

                if (not isPanelShown) then
                    isPanelShown = true
                    patientItems[1].label = T("pump:key:pullAway")

                    Z.keybinds.show(patientItems, {title = T("pump:title"), position = "center-left"})
                end

                holdPatientPose()

                -- Between retches the clip stands still at its bent over frame
                if (GetGameTimer() > retchUntil and IsEntityPlayingAnim(ped, pose.dict, pose.clip, 3)) then
                    SetEntityAnimCurrentTime(ped, pose.dict, pose.clip, clips.patientHoldPhase)
                    SetEntityAnimSpeed(ped, pose.dict, pose.clip, 0.0)
                end

                for i = 1, #patientControls do
                    DisableControlAction(0, patientControls[i], true)
                end
            elseif (isPanelShown) then
                -- Went down with the tube in
                isPanelShown = false

                Z.keybinds.hide(patientItems)
                releasePose()
            end

            Wait(0)
        end

        RemoveVisual("zyke_status:pump", 3.0)

        if (isPanelShown) then Z.keybinds.hide(patientItems) end

        releasePose()
    end)
end

-- A gag of the patient: the face pulls and the view lurches, on the patient's own client
local function playGag()
    local ped = PlayerPedId()
    local face = clips.gagFace

    Z.loadDict(face.dict)
    PlayFacialAnim(ped, face.clip, face.dict)
    ShakeGameplayCam("DRUNK_SHAKE", 0.6)
    SetVisual("zyke_status:pump", {strength = 0.8, fade = 0.3})

    SetTimeout(1200, function()
        if (patientBag) then SetVisual("zyke_status:pump", {strength = 0.35, fade = 1.5}) end

        StopGameplayCamShaking(false)
    end)
end

-- Called by the scene for every bag of every medic near
---@param medic integer
---@param bag PumpBag
---@param previous? PumpBag
function OnPumpBag(medic, bag, previous)
    local myId = GetPlayerServerId(PlayerId())

    if (medic == myId) then
        local isNew = not medicBag

        medicBag = bag

        if (isNew) then runMedic() end

        -- The bag's act counter plays each clip of the hands once
        if (medicKnelt and bag.act ~= lastAct) then
            lastAct = bag.act

            if (bag.actName) then playAct(bag.actName) end
        end

        if (bag.awake and previous and bag.gag ~= previous.gag) then
            SetTimeout(1500, function()
                lastGag = bag.gag
            end)
        end
    end

    -- A patient who is still being asked is not on their knees yet
    if (bag.patient ~= myId or bag.step == "request") then return end

    local isNew = not patientBag

    patientBag, patientMedic = bag, medic

    if (isNew) then runPatient() end
    if (bag.awake and previous and bag.gag ~= previous.gag) then playGag() end
end

-- The medic walks to the patient's head and goes down on one knee, facing it
---@param sessionId string
---@param patientServerId integer
---@return boolean isReady
Z.callback.register("zyke_status:PumpPosition", function(sessionId, patientServerId)
    local player = GetPlayerFromServerId(patientServerId)
    if (player == -1) then return false end

    local ped, patientPed = PlayerPedId(), GetPlayerPed(player)
    local mouth = GetPumpMouth(patientPed)
    local coords = GetEntityCoords(ped)
    local away = vector3(coords.x - mouth.x, coords.y - mouth.y, 0.0)
    local length = #away
    local direction = length > 0.01 and away / length or vector3(0.0, -1.0, 0.0)
    local spot = vector3(mouth.x, mouth.y, coords.z) + direction * kneelDistance
    local heading = GetHeadingFromVector_2d(-direction.x, -direction.y)
    local endsAt = GetGameTimer() + walkTimeout

    if (not medicBag or medicBag.id ~= sessionId) then return false end

    TaskGoStraightToCoord(ped, spot.x, spot.y, spot.z, 1.0, walkTimeout, heading, 0.1)

    medicWalking = true

    -- Stopping the pump on the way also ends the walk
    while (medicBag and medicBag.id == sessionId and #(GetEntityCoords(ped).xy - spot.xy) > 0.25 and GetGameTimer() < endsAt) do
        Wait(100)
    end

    if (not medicBag or medicBag.id ~= sessionId) then return false end

    medicWalking = false

    SetEntityHeading(ped, heading)

    lastAct = medicBag.act
    medicKnelt = true

    keepKneeling()

    return true
end)

---@param key "work" | "drain" | "charcoal" | "finish"
---@param isDown boolean
local function sendKey(key, isDown)
    -- Stopping works from the moment the patient is asked, the rest once the medic has knelt
    if (not medicBag or (not medicKnelt and key ~= "finish")) then return end
    if (key == "work") then workDown = isDown end

    TriggerServerEvent("zyke_status:PumpKey", medicBag.id, key, isDown)
end

-- The patient is asked, unless they are down
---@param sessionId string
---@param medicName string
---@return "accept" | "refused" | "timeout" answer
Z.callback.register("zyke_status:AskPump", function(sessionId, medicName)
    local answer = AskTreatmentConsent(sessionId, T("pump:askTitle"), T("pump:askBody", {medicName}), settings.requestTimeout)

    return answer == "cancelled" and "timeout" or answer
end)

-- During the pump the refuse key pulls the tube out and away
AddRefuseKeyFallback(function()
    if (patientBag and patientBag.awake) then TriggerServerEvent("zyke_status:PumpPullAway", patientBag.id) end
end)

-- The medic lowered the funnel and the stomach ran out: the panel says what came up
---@param sessionId string
---@param tint number
RegisterNetEvent("zyke_status:PumpReturn", function(sessionId, tint)
    if (not medicBag or medicBag.id ~= sessionId) then return end

    lastTint = tint
end)

-- The patient retches into the bucket as it drains
---@param sessionId string
RegisterNetEvent("zyke_status:PumpRetch", function(sessionId)
    if (not patientBag or patientBag.id ~= sessionId or not patientBag.awake) then return end

    local ped = PlayerPedId()
    local pose = clips.patientKneel
    local from, to = clips.patientRetchPhase[1], clips.patientRetchPhase[2]
    local seconds = GetAnimDuration(pose.dict, pose.clip) * (to - from)

    retchUntil = GetGameTimer() + math.floor(seconds * 1000)

    SetEntityAnimCurrentTime(ped, pose.dict, pose.clip, from)
    SetEntityAnimSpeed(ped, pose.dict, pose.clip, 1.0)
    SetVisual("zyke_status:pump", {strength = 0.9, fade = 0.5})

    SetTimeout(math.floor(seconds * 1000), function()
        if (patientBag) then SetVisual("zyke_status:pump", {strength = 0.35, fade = 2.0}) end
    end)
end)

-- The session ended, on the patient's client
---@param sessionId string
RegisterNetEvent("zyke_status:PumpEnded", function(sessionId)
    CancelTreatmentConsent(sessionId)

    if (patientBag and patientBag.id == sessionId) then patientBag = nil end
end)

-- A medic who is down keeps the death script's pose
local function standUp()
    if (not Z.isPlayerDead()) then ClearPedTasks(PlayerPedId()) end
end

-- The medic's bag went away, the session is over on this client, for the medic and for the patient
---@param bagName string
---@param value? PumpBag
AddStateBagChangeHandler("zyke_status:pump", nil, function(bagName, _, value)
    if (value) then return end

    local medic = tonumber(bagName:match("^player:(%d+)$"))

    if (medic == patientMedic) then patientBag = nil end
    if (medic ~= GetPlayerServerId(PlayerId()) or not medicBag) then return end

    local hasMoved = medicKnelt or medicWalking

    medicBag, medicKnelt, medicWalking, workDown = nil, false, false, false
    lastTint, lastAct, lastGag = 0.0, 0, 0

    -- A medic still where the patient was asked keeps whatever they were doing
    if (hasMoved) then standUp() end
end)

---@param resourceName string
AddEventHandler("onResourceStop", function(resourceName)
    if (resourceName ~= ResName) then return end

    releasePose()

    if (medicKnelt or medicWalking) then standUp() end
end)

Z.registerKey("zyke_status_pump_work", keys.work, T("keymap:pumpWork"), function() sendKey("work", true) end, function() if (workDown) then sendKey("work", false) end end)
Z.registerKey("zyke_status_pump_drain", keys.drain, T("keymap:pumpDrain"), function() sendKey("drain", true) end)
Z.registerKey("zyke_status_pump_charcoal", keys.charcoal, T("keymap:pumpCharcoal"), function() sendKey("charcoal", true) end)
Z.registerKey("zyke_status_pump_finish", keys.finish, T("keymap:pumpFinish"), function() sendKey("finish", true) end)