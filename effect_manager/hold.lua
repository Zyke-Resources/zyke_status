-- Shared client pieces of the drug effects: the screen overlay and audio scenes several effects ask for, and the hold
-- that puts the player on the ground with their input blocked for a slump, blackout or overdose
-- One hold runs at a time, a stronger kind replaces a weaker one and a weaker one waits for its turn to be asked again

local effectSettings = Config.DrugEffects

---@alias HoldKind "slump" | "blackout" | "overdose"

local holdPriority = {slump = 1, blackout = 2, overdose = 3}

-- Control IDs still allowed during a hold: pause, chat and push to talk
local allowedControls = {199, 200, 245, 249}
-- Look, allowed unless the camera drifts
local lookControls = {1, 2}

---@class OverlayRequest
---@field name string
---@field strength number
---@field priority integer

-- By owner, the highest priority shows
---@type table<string, OverlayRequest>
local overlays = {}
local shownOverlay = nil

local function applyOverlay()
    local top = nil

    for _, request in pairs(overlays) do
        if (not top or request.priority > top.priority) then
            top = request
        end
    end

    if (not top) then
        if (shownOverlay) then ClearExtraTimecycleModifier() end

        shownOverlay = nil

        return
    end

    if (shownOverlay ~= top.name) then
        SetExtraTimecycleModifier(top.name)

        shownOverlay = top.name
    end

    SetExtraTimecycleModifierStrength(top.strength)
end

-- Lays a timecycle modifier over the screen effect, on GTA's second timecycle slot
---@param owner string
---@param name string
---@param strength number
---@param priority integer
function SetEffectOverlay(owner, name, strength, priority)
    local request = overlays[owner]

    if (request) then
        request.name = name
        request.strength = strength
        request.priority = priority
    else
        overlays[owner] = {name = name, strength = strength, priority = priority}
    end

    applyOverlay()
end

---@param owner string
function ClearEffectOverlay(owner)
    if (not overlays[owner]) then return end

    overlays[owner] = nil

    applyOverlay()
end

-- Owners of each audio scene we started, a scene stops once its last owner lets go
---@type table<string, table<string, true>>
local audioScenes = {}

---@param owner string
---@param scene string | false | nil
function PushAudioScene(owner, scene)
    if (not scene) then return end

    local owners = audioScenes[scene]

    if (not owners) then
        owners = {}
        audioScenes[scene] = owners

        StartAudioScene(scene)
    end

    owners[owner] = true
end

---@param owner string
---@param scene string | false | nil
function PopAudioScene(owner, scene)
    if (not scene) then return end

    local owners = audioScenes[scene]
    if (not owners) then return end

    owners[owner] = nil
    if (next(owners)) then return end

    audioScenes[scene] = nil

    StopAudioScene(scene)
end

---@class HoldOptions
---@field pose? string @ Key in Config.DrugEffects.poses, none keeps the player as they are
---@field duration? number @ Seconds, none holds until EndHold
---@field muffle? boolean
---@field drift? boolean @ Slow camera drift, the player can not look around
---@field tunnel? number @ Tunnel vision strength, 0.0 to 1.0
---@field onEnd? fun(reason: string) @ Runs after the player is back on their feet, or at once when replaced

---@class ActiveHold
---@field kind HoldKind
---@field options HoldOptions
---@field id integer
---@field endsAt? integer @ GetGameTimer
---@field pose? string

---@type ActiveHold?
local activeHold = nil
local holdCounter = 0
-- GetGameTimer until which a revived player is not put down by a slump or blackout
local graceUntil = 0

---@return HoldKind?
function GetActiveHold()
    return activeHold and activeHold.kind
end

---@param ped Ped
---@param poseName string
---@return boolean
local function playPoseLoop(ped, poseName)
    local pose = effectSettings.poses[poseName]
    if (not pose or not Z.loadDict(pose.loop.dict)) then return false end

    TaskPlayAnim(ped, pose.loop.dict, pose.loop.clip, 1.0, 1.0, -1, 1, 0, false, false, false)

    return true
end

---@param ped Ped
---@param poseName string
---@return boolean
local function isInPose(ped, poseName)
    local pose = effectSettings.poses[poseName]

    return pose ~= nil and IsEntityPlayingAnim(ped, pose.loop.dict, pose.loop.clip, 3)
end

-- Gets the player up from a pose, through its exit clip or a short ragdoll that ends in GTA's own get up
---@param poseName string
local function leavePose(poseName)
    local ped = PlayerPedId()
    local pose = effectSettings.poses[poseName]
    if (not pose or IsPedInAnyVehicle(ped, false) or IsEntityDead(ped)) then return end

    if (pose.exit and Z.loadDict(pose.exit.dict)) then
        TaskPlayAnim(ped, pose.exit.dict, pose.exit.clip, 2.0, 2.0, -1, 0, 0, false, false, false)

        Wait(math.floor(GetAnimDuration(pose.exit.dict, pose.exit.clip) * 1000))

        ClearPedTasks(ped)

        return
    end

    StopAnimTask(ped, pose.loop.dict, pose.loop.clip, 1.0)
    SetPedToRagdoll(ped, 800, 800, 0, false, false, false)
end

-- Keeps the ped in its pose, falling over first when the pose asks for it
---@param hold ActiveHold
local function keepPose(hold)
    local ped = PlayerPedId()
    if (not hold.pose or IsPedInAnyVehicle(ped, false) or IsEntityDead(ped)) then return end
    if (IsPedRagdoll(ped) or isInPose(ped, hold.pose)) then return end

    playPoseLoop(ped, hold.pose)
end

---@param hold ActiveHold
local function enterPose(hold)
    local ped = PlayerPedId()
    if (not hold.pose or IsPedInAnyVehicle(ped, false)) then return end

    local pose = effectSettings.poses[hold.pose]
    if (not pose) then return end

    if (pose.collapse) then
        SetPedToRagdoll(ped, 1500, 2500, 0, false, false, false)

        return
    end

    ClearPedTasks(ped)
    playPoseLoop(ped, hold.pose)
end

---@param hold ActiveHold
local function startHoldEffects(hold)
    local options = hold.options

    if (options.muffle) then PushAudioScene("hold", effectSettings.audio.muffle) end
    if (options.tunnel and options.tunnel > 0.0) then SetEffectOverlay("hold", effectSettings.tunnel, options.tunnel, 20) end

    LocalPlayer.state:set("zyke_status:hold", hold.kind, true)
end

---@param hold ActiveHold
local function stopHoldEffects(hold)
    PopAudioScene("hold", effectSettings.audio.muffle)
    ClearEffectOverlay("hold")

    LocalPlayer.state:set("zyke_status:hold", nil, true)
end

-- Blocks input every frame, drifts the camera and ends the hold on time
---@param hold ActiveHold
local function runHold(hold)
    CreateThread(function()
        local startedAt = GetGameTimer()
        local lastPoseCheck = 0
        local driftHeading = GetGameplayCamRelativeHeading()

        while (activeHold == hold) do
            local now = GetGameTimer()

            DisableAllControlActions(0)

            for i = 1, #allowedControls do
                EnableControlAction(0, allowedControls[i], true)
            end

            if (not hold.options.drift) then
                for i = 1, #lookControls do
                    EnableControlAction(0, lookControls[i], true)
                end
            else
                local seconds = (now - startedAt) / 1000

                SetGameplayCamRelativeHeading(driftHeading + math.sin(seconds * 0.12) * 35.0)
            end

            if (now - lastPoseCheck > 250) then
                lastPoseCheck = now

                if (IsEntityDead(PlayerPedId())) then
                    EndHold(hold.kind, "died")
                elseif (hold.endsAt and now >= hold.endsAt) then
                    EndHold(hold.kind, "timeout")
                else
                    keepPose(hold)
                end
            end

            Wait(0)
        end
    end)
end

-- Starts a hold, refused while a stronger or equal one runs
---@param kind HoldKind
---@param options HoldOptions
---@return boolean
function StartHold(kind, options)
    if (activeHold and holdPriority[activeHold.kind] >= holdPriority[kind]) then return false end
    if (kind ~= "overdose" and GetGameTimer() < graceUntil) then return false end

    if (activeHold) then
        local replaced = activeHold

        activeHold = nil

        stopHoldEffects(replaced)

        if (replaced.options.onEnd) then replaced.options.onEnd("replaced") end
    end

    holdCounter += 1

    local hold = {
        kind = kind,
        options = options,
        id = holdCounter,
        endsAt = options.duration and GetGameTimer() + math.floor(options.duration * 1000) or nil,
        pose = options.pose,
    }

    activeHold = hold

    startHoldEffects(hold)
    enterPose(hold)
    runHold(hold)

    return true
end

-- Changes the pose of the running hold of this kind
---@param kind HoldKind
---@param poseName string
function SetHoldPose(kind, poseName)
    if (not activeHold or activeHold.kind ~= kind or activeHold.pose == poseName) then return end

    activeHold.pose = poseName

    local ped = PlayerPedId()
    if (IsPedInAnyVehicle(ped, false) or IsPedRagdoll(ped)) then return end

    -- Falls over into a lying pose, the pose check plays its loop once the ragdoll ends
    local pose = effectSettings.poses[poseName]
    if (pose and pose.collapse) then
        SetPedToRagdoll(ped, 1500, 2500, 0, false, false, false)

        return
    end

    playPoseLoop(ped, poseName)
end

-- Ends the running hold of this kind and gets the player up, unless they died
---@param kind HoldKind
---@param reason string
---@param stayDown? boolean @ Leaves the player where they lie, for a death script to take over
function EndHold(kind, reason, stayDown)
    local hold = activeHold
    if (not hold or hold.kind ~= kind) then return end

    activeHold = nil

    stopHoldEffects(hold)

    if (hold.kind == "overdose" and reason ~= "died") then
        graceUntil = GetGameTimer() + math.floor((Config.Overdose.reviveGrace or 0) * 1000)
    end

    CreateThread(function()
        if (hold.pose and not stayDown and reason ~= "died") then leavePose(hold.pose) end
        if (hold.options.onEnd) then hold.options.onEnd(reason) end
    end)
end

-- Ends whatever hold runs, for resets and character switches
function ClearHolds()
    if (not activeHold) then return end

    EndHold(activeHold.kind, "reset")
end

-- Another script ends a slump or blackout early, such as a friend helping the player up
---@return boolean
function EndSlump()
    local kind = GetActiveHold()
    if (kind ~= "slump" and kind ~= "blackout") then return false end

    EndHold(kind, "woken")

    return true
end

exports("EndSlump", EndSlump)
exports("GetActiveHold", GetActiveHold)

RegisterNetEvent("zyke_status:WakeUp", function()
    if (EndSlump()) then Z.notify("wokenUp") end
end)

AddEventHandler("onResourceStop", function(resName)
    if (resName ~= ResName) then return end

    ClearExtraTimecycleModifier()

    for scene in pairs(audioScenes) do
        StopAudioScene(scene)
    end

    if (activeHold and activeHold.pose) then
        local pose = effectSettings.poses[activeHold.pose]

        if (pose) then StopAnimTask(PlayerPedId(), pose.loop.dict, pose.loop.clip, 1.0) end
    end

    LocalPlayer.state:set("zyke_status:hold", nil, true)
end)