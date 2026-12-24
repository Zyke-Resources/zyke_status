-- The stomach pump: a medic with a kit and a patient who said yes, or who is down. The server owns the session and times
-- every step, the medic's client only says what the hands do (the work key held or let go, a press). Every client near
-- plays it from the medic's state bag zyke_status:pump (client/treatment/pump_scene.lua)

---@alias PumpStep "request" | "position" | "tube" | "pour" | "full" | "drain" | "choose" | "charcoal" | "tubeOut"

---@class PumpSession
---@field id string
---@field medic integer
---@field patient integer
---@field awake boolean @ Gags while the tube goes down and can pull away, false while they are down or overdosed
---@field kitSlot? integer
---@field needsKit boolean
---@field step PumpStep
---@field busyUntil integer @ GetGameTimer(), the hands are in a clip or the stomach drains until then
---@field holdFrom? integer @ GetGameTimer() the work key went down, nil while it is up
---@field heldMs integer
---@field funnel "hand" | "bucket"
---@field flushes integer
---@field tint number @ How murky the last return was, 0.0 to 1.0
---@field charcoalGiven boolean
---@field act integer @ Counts the clips the hands play, so each client plays each one once
---@field actName? string
---@field gag integer @ Counts the patient's gags
---@field gagAt? integer @ GetGameTimer() the next gag's tell shows
---@field gagHitAt? integer @ GetGameTimer() the gag itself comes
---@field taken table<string, number> @ Status points taken out, by substance
---@field activeAt integer @ GetGameTimer() the medic last worked, or the patient was last awake
---@field pressedAt table<string, integer> @ GetGameTimer() of the last press of each of the medic's keys

local settings = Config.Treatment.stomachPump
local clips = PumpProps.clips

-- Milliseconds the medic gets to walk to the patient
local positionTimeout = 15000

-- The monitor's beat in milliseconds, and its beats between the distance checks
local tickMs = 100
local checkEvery = 5

-- Metres past the reach the two may drift once the work is under way
local reachSlack = 1.5

-- Milliseconds from a gag's tell to the gag, and how long the gag lasts
local gagTellMs = 600
local gagHitMs = 900

-- Milliseconds of ping counted back at most from a key's time
local maxLeadMs = 150

-- Milliseconds between two presses of one key, so a spamming client can not flood the state bag
local pressGapMs = 200

local tubeMs = math.floor(settings.tubeSeconds * 1000)
local pourMs = math.floor(settings.pourSeconds * 1000)
local charcoalMs = math.floor(settings.charcoalSeconds * 1000)
local drainMs = math.floor(settings.drainSeconds * 1000)
local slipMs = math.floor(settings.gagSlip * 1000)
local idleMs = math.floor(settings.idleSeconds * 1000)

-- The held steps and how long each is held
local holdTargets = {tube = tubeMs, pour = pourMs, charcoal = charcoalMs}

-- What the medic and the patient are told when a session ends early, by the reason
local medicNotices = {
    refused = "pumpRefused",
    timeout = "pumpNoAnswer",
    noKit = "pumpNoKit",
    tooFar = "pumpTooFar",
    unreachable = "pumpCantReach",
    gone = "pumpPatientGone",
    patientStopped = "pumpPatientPulledAway",
    interrupted = "pumpInterrupted",
    idle = "pumpIdle",
}
local patientNotices = {
    tooFar = "pumpStopped",
    unreachable = "pumpStopped",
    interrupted = "pumpStopped",
    medicStopped = "pumpStopped",
    idle = "pumpStopped",
}

---@type table<integer, PumpSession> @ By medic
local sessions = {}
---@type table<integer, integer> @ Medic by patient
local patients = {}

local sessionCounter = 0

-- A player who pumps or is pumped
---@param plyId integer
---@return boolean busy
function IsPumpBusy(plyId)
    return sessions[plyId] ~= nil or patients[plyId] ~= nil
end

exports("IsPumping", IsPumpBusy)

---@param plyId integer
---@return boolean beingPumped @ As the patient, a medic pumping someone else is not
function IsBeingPumped(plyId)
    return patients[plyId] ~= nil
end

---@param session PumpSession
---@return boolean isLive
local function isLive(session)
    return sessions[session.medic] == session
end

---@param plyId integer
---@return integer at @ GetGameTimer() the key went down or up, less the time the event took to get here
local function getKeyTime(plyId)
    return GetGameTimer() - math.min(math.floor((GetPlayerPing(plyId) or 0) / 2), maxLeadMs)
end

---@param session PumpSession
---@param now integer
---@return integer heldMs
local function getHeldMs(session, now)
    if (not session.holdFrom) then return session.heldMs end

    return session.heldMs + math.max(0, now - session.holdFrom)
end

-- What every client plays the session from
---@param session PumpSession
local function publish(session)
    Player(session.medic).state:set("zyke_status:pump", {
        id = session.id,
        patient = session.patient,
        awake = session.awake,
        step = session.step,
        holding = session.holdFrom ~= nil,
        heldMs = getHeldMs(session, GetGameTimer()),
        targetMs = holdTargets[session.step],
        funnel = session.funnel,
        flushes = session.flushes,
        maxFlushes = settings.flushes,
        tint = session.tint,
        charcoalGiven = session.charcoalGiven,
        act = session.act,
        actName = session.actName,
        gag = session.gag,
    }, true)
end

---@param session PumpSession
---@param name string @ Key in PumpProps.clips
local function playAct(session, name)
    session.act += 1
    session.actName = name
    session.busyUntil = GetGameTimer() + (clips[name].duration or 1000)
end

---@param plyId integer
---@param sounds string[] | {male: string[], female: string[]}
---@param volume number
local function playSound(plyId, sounds, volume)
    if (GetResourceState("zyke_sounds") ~= "started") then return end

    local ped = GetPlayerPed(plyId)
    if (ped == 0) then return end

    local list = sounds.male and (sounds[Z.getGender(plyId) or "male"] or sounds.male) or sounds

    exports["zyke_sounds"]:PlaySoundOnEntity(ped, nil, list[math.random(#list)], volume, 10.0, false, 1)
end

-- The statuses a dose of the body record was added to
---@param name string
---@return StatusNames
local function getDoseStatus(name)
    local existing = Cache.existingStatuses[name]
    if (existing and not existing.multi) then return {name} end

    return {"high", name}
end

-- Takes a share of what is still in the patient's stomach out of the doses and the statuses
---@param session PumpSession
---@param share number
local function takeOut(session, share)
    local taken, takenQueued = TakeFromStomach(session.patient, share)

    -- Only what had landed is in the statuses, what was still queued just never gets there
    for name, amount in pairs(taken) do
        RemoveFromStatus(session.patient, getDoseStatus(name), amount)
        RefundDrugUse(session.patient, name, amount)

        session.taken[name] = (session.taken[name] or 0.0) + amount
    end

    for name, amount in pairs(takenQueued) do
        session.taken[name] = (session.taken[name] or 0.0) + amount
    end
end

---@param session PumpSession
---@return number points @ Everything still in the patient's stomach
local function getStomachTotal(session)
    local total = 0.0

    for _, amount in pairs(GetStomachContents(session.patient)) do
        total += amount
    end

    return total
end

---@param session PumpSession
---@param reason string
local function endSession(session, reason)
    if (not isLive(session)) then return end

    sessions[session.medic] = nil

    if (patients[session.patient] == session.medic) then patients[session.patient] = nil end

    Player(session.medic).state:set("zyke_status:pump", nil, true)
    TriggerClientEvent("zyke_status:PumpEnded", session.patient, session.id)

    if (medicNotices[reason]) then Z.notify(session.medic, medicNotices[reason]) end
    if (patientNotices[reason]) then Z.notify(session.patient, patientNotices[reason]) end

    -- A tube that went in comes out, however the session ended
    if (session.step ~= "request" and session.step ~= "position") then playSound(session.patient, PumpProps.sounds.cough, 0.4) end

    if (session.flushes == 0 and not session.charcoalGiven) then return end

    if (reason == "done") then
        NoteFinishedPump(session.patient)

        Z.notify(session.medic, "pumpDone")
        Z.notify(session.patient, "pumpDonePatient")
    end

    TriggerEvent("zyke_status:OnStomachPumped", session.patient, session.medic, session.taken, session.flushes, session.charcoalGiven)
end

---@param session PumpSession
---@param stress number
local function hurtPatient(session, stress)
    if (stress <= 0.0 or not HasStatus("stress")) then return end

    AddToStatus(session.patient, {"stress"}, stress)
end

-- Both still on foot or down where they were, close enough to work
---@param medicId integer
---@param patientId integer
---@param range number
---@return string? reason @ Nil while the work can go on
local function getStopReason(medicId, patientId, range)
    local medicPed, patientPed = GetPlayerPed(medicId), GetPlayerPed(patientId)
    if (patientPed == 0) then return "gone" end
    if (medicPed == 0 or Z.isPlayerDead(medicId)) then return "interrupted" end
    if (GetVehiclePedIsIn(medicPed, false) ~= 0 or GetVehiclePedIsIn(patientPed, false) ~= 0) then return "interrupted" end
    if (GetPlayerRoutingBucket(medicId) ~= GetPlayerRoutingBucket(patientId)) then return "gone" end
    if (#(GetEntityCoords(medicPed) - GetEntityCoords(patientPed)) > range) then return "tooFar" end

    return nil
end

---@param plyId integer
---@return boolean isAwake
local function isAwake(plyId)
    return not Z.isPlayerDead(plyId) and not IsOverdosed(plyId)
end

-- A patient who goes down stops gagging, and one who comes round can pull the tube out
---@param session PumpSession
local function updateAwake(session)
    local awake = isAwake(session.patient)
    if (awake == session.awake) then return end

    session.awake = awake
    session.gagAt, session.gagHitAt = nil, nil

    publish(session)
end

-- The work key went down or up during a held step
---@param session PumpSession
---@param isDown boolean
local function onWork(session, isDown)
    if (isDown) then
        if (session.holdFrom) then return end

        session.holdFrom = getKeyTime(session.medic)

        if (session.step == "pour" and session.heldMs == 0) then playSound(session.medic, PumpProps.sounds.pour, 0.35) end
        if (session.step == "tube" and session.awake and not session.gagAt) then session.gagAt = GetGameTimer() + math.random(math.floor(settings.gagEvery[1] * 1000), math.floor(settings.gagEvery[2] * 1000)) end

        publish(session)

        return
    end

    if (not session.holdFrom) then return end

    session.heldMs = getHeldMs(session, getKeyTime(session.medic))
    session.holdFrom = nil

    publish(session)
end

---@param session PumpSession
---@return integer? slot @ The first charcoal the medic carries
local function findCharcoal(session)
    if (not settings.items.charcoal) then return nil end

    local item = Z.getPlayerItems(session.medic, settings.items.charcoal, {firstOnly = true})

    return item and item.slot or nil
end

---@param session PumpSession
---@return boolean used
local function useCharcoal(session)
    local slot = findCharcoal(session)

    return slot ~= nil and Z.removeFromSlot(session.medic, settings.items.charcoal, 1, slot)
end

-- A held step is done
---@param session PumpSession
local function finishHold(session)
    local step = session.step

    session.holdFrom, session.heldMs = nil, 0
    session.gagAt, session.gagHitAt = nil, nil

    if (step == "tube") then
        session.step = "pour"

        hurtPatient(session, settings.stress)
    elseif (step == "pour") then
        session.step = "full"
    elseif (step == "charcoal") then
        session.step = "choose"

        -- Taken only once it has gone down, a pump cut short leaves it in the medic's pockets
        if (not useCharcoal(session)) then
            publish(session)

            return Z.notify(session.medic, "pumpNoCharcoal")
        end

        session.charcoalGiven = true

        takeOut(session, settings.charcoalShare)

        if (HasStatus("poisoning")) then RemoveFromStatus(session.patient, {"poisoning"}, settings.charcoalPoisoning) end
    end

    publish(session)
end

-- The stomach has run out into the bucket, the flush is counted
---@param session PumpSession
local function finishDrain(session)
    session.flushes += 1
    session.step = "choose"

    takeOut(session, settings.flushShare)
    hurtPatient(session, settings.stress)
    publish(session)

    TriggerClientEvent("zyke_status:PumpReturn", session.medic, session.id, session.tint)
end

-- A press of one of the medic's keys outside the held steps
---@param session PumpSession
---@param key "drain" | "charcoal" | "finish" | "work"
local function onPress(session, key)
    local step = session.step

    if (key == "drain" and step == "full") then
        session.step = "drain"
        session.funnel = "bucket"
        session.tint = math.max(0.05, Z.numbers.clamp(getStomachTotal(session) / settings.murkyAt, 0.0, 1.0))

        playAct(session, "reach")

        session.busyUntil += drainMs

        publish(session)
        TriggerClientEvent("zyke_status:PumpRetch", session.patient, session.id)

        return
    end

    if (step ~= "choose") then return end

    if (key == "finish") then
        session.step = "tubeOut"

        playAct(session, "tubeOut")
        publish(session)

        return
    end

    if (key == "work") then
        if (session.charcoalGiven) then return Z.notify(session.medic, "pumpCharcoalIn") end
        if (session.flushes >= settings.flushes) then return Z.notify(session.medic, "pumpNoWater") end

        session.step = "pour"
        session.funnel = "hand"

        playAct(session, "reach")
        publish(session)

        return
    end

    if (key == "charcoal") then
        if (session.charcoalGiven) then return end
        if (not findCharcoal(session)) then return Z.notify(session.medic, "pumpNoCharcoal") end

        session.step = "charcoal"
        session.funnel = "hand"

        playAct(session, "reach")
        publish(session)
    end
end

-- The patient is awake while the tube goes down: a gag shows a moment ahead, pushing through it slips the tube back
---@param session PumpSession
---@param now integer
local function runGags(session, now)
    if (session.gagHitAt) then
        if (now >= session.gagHitAt + gagHitMs) then
            session.gagHitAt = nil
            session.gagAt = now + math.random(math.floor(settings.gagEvery[1] * 1000), math.floor(settings.gagEvery[2] * 1000))

            return
        end

        if (now < session.gagHitAt or not session.holdFrom) then return end

        -- Pushed through the gag: the tube comes back up a little and the patient coughs
        session.heldMs = math.max(0, getHeldMs(session, now) - slipMs)
        session.holdFrom = now
        session.gagHitAt = nil
        session.gagAt = now + math.random(math.floor(settings.gagEvery[1] * 1000), math.floor(settings.gagEvery[2] * 1000))

        playSound(session.patient, PumpProps.sounds.cough, 0.4)
        hurtPatient(session, settings.stress * 0.5)
        Z.notify(session.medic, "pumpGagSlip")
        publish(session)

        return
    end

    if (not session.gagAt or now < session.gagAt) then return end

    session.gag += 1
    session.gagAt = nil
    session.gagHitAt = now + gagTellMs

    publish(session)
end

-- Runs the session's clock: held steps, drains, clips, gags and the distance between the two
---@param session PumpSession
local function monitor(session)
    local beat = 0

    while (isLive(session)) do
        Wait(tickMs)

        if (not isLive(session)) then return end

        local now = GetGameTimer()

        beat += 1

        if (beat % checkEvery == 0) then
            local reason = getStopReason(session.medic, session.patient, settings.reach + reachSlack)
            if (reason) then return endSession(session, reason) end

            updateAwake(session)
        end

        local step = session.step

        -- A patient who is down can not pull the tube out, so a medic who leaves them there does not keep them
        if (session.awake or session.holdFrom or session.busyUntil > now) then
            session.activeAt = now
        elseif (now - session.activeAt >= idleMs) then
            return endSession(session, "idle")
        end

        if (session.busyUntil > now) then goto continue end

        if (step == "drain") then
            finishDrain(session)
        elseif (step == "tubeOut") then
            return endSession(session, "done")
        elseif (holdTargets[step]) then
            if (step == "tube" and session.awake) then runGags(session, now) end
            if (getHeldMs(session, now) >= holdTargets[step]) then finishHold(session) end
        end

        ::continue::
    end
end

-- Asks the patient, unless they are down. True when the work may go on
---@param session PumpSession
---@return string answer @ "accept", or why not
local function askPatient(session)
    if (not session.awake) then return "accept" end

    -- The medic's client needs the session to be able to stop it
    publish(session)

    local timeout = settings.requestTimeout * 1000
    local status, answer = Z.callback.request(session.patient, "zyke_status:AskPump", {timeout = timeout + 3000, status = true}, session.id, GetCharacterName(session.medic))
    if (not status or status.ok ~= true) then return GetPlayerPed(session.patient) == 0 and "gone" or "timeout" end
    if (answer == "refused") then return "refused" end
    if (answer ~= "accept") then return "timeout" end

    return "accept"
end

-- Uses the kit up from the slot it was used from, or the first one when it is no longer there or the session started
-- without the item
---@param session PumpSession
---@return boolean used
local function useKit(session)
    if (not session.needsKit or not settings.items.kit) then return true end

    if (session.kitSlot and Z.removeFromSlot(session.medic, settings.items.kit, 1, session.kitSlot)) then return true end

    local item = Z.getPlayerItems(session.medic, settings.items.kit, {firstOnly = true})

    return item ~= nil and Z.removeFromSlot(session.medic, settings.items.kit, 1, item.slot)
end

---@param session PumpSession
local function runSession(session)
    local answer = askPatient(session)

    if (not isLive(session)) then return end
    if (answer ~= "accept") then return endSession(session, answer) end

    local reason = getStopReason(session.medic, session.patient, settings.reach + reachSlack)
    if (reason) then return endSession(session, reason) end

    session.step = "position"

    publish(session)

    -- The medic's client walks them to the patient's head and kneels, then answers
    local status, isReady = Z.callback.request(session.medic, "zyke_status:PumpPosition", {timeout = positionTimeout, status = true}, session.id, session.patient)

    if (not isLive(session)) then return end
    if (not status or status.ok ~= true or isReady ~= true) then return endSession(session, "unreachable") end

    reason = getStopReason(session.medic, session.patient, settings.reach + reachSlack)
    if (reason) then return endSession(session, reason) end

    if (not useKit(session)) then return endSession(session, "noKit") end

    session.step = "tube"
    session.activeAt = GetGameTimer()

    publish(session)
    monitor(session)
end

-- Whether the medic may pump the patient's stomach now
---@param medicId integer
---@param patientId integer
---@param needsJob boolean
---@param needsKit boolean
---@return string? reason @ A locale key, nil when it may start
local function getStartRefusal(medicId, patientId, needsJob, needsKit)
    if (not settings.enabled) then return "pumpDisabled" end
    if (needsJob and not Z.isJob(medicId, settings.jobs)) then return "pumpWrongJob" end
    if (medicId == patientId or GetPlayerPed(patientId) == 0) then return "pumpNoPatient" end
    if (IsPumpBusy(medicId) or IsPumpBusy(patientId)) then return "pumpBusy" end
    if (Z.isPlayerDead(medicId)) then return "pumpCantNow" end
    if (needsKit and settings.items.kit and not Z.hasItem(medicId, settings.items.kit, 1)) then return "pumpNoKit" end

    local stopReason = getStopReason(medicId, patientId, settings.reach)
    if (stopReason == "tooFar") then return "pumpTooFar" end
    if (stopReason == "gone") then return "pumpNoPatient" end
    if (stopReason) then return "pumpInVehicle" end

    return nil
end

-- Starts a stomach pump, also from other resources. options.needsJob and options.needsKit default to true
---@param medicId integer
---@param patientId integer
---@param options? {needsJob?: boolean, needsKit?: boolean, kitSlot?: integer}
---@return boolean started
---@return string? reason @ A locale key when it did not start
function StartStomachPump(medicId, patientId, options)
    local medic, patient = math.tointeger(tonumber(medicId)), math.tointeger(tonumber(patientId))
    if (not medic or not patient) then return false, "pumpNoPatient" end

    if (type(options) ~= "table") then options = {} end

    local needsJob, needsKit = options.needsJob ~= false, options.needsKit ~= false
    local refusal = getStartRefusal(medic, patient, needsJob, needsKit)
    if (refusal) then return false, refusal end

    sessionCounter += 1

    ---@type PumpSession
    local session = {
        id = ("%d:%d"):format(medic, sessionCounter),
        medic = medic,
        patient = patient,
        awake = isAwake(patient),
        kitSlot = options.kitSlot,
        needsKit = needsKit,
        step = "request",
        busyUntil = 0,
        heldMs = 0,
        funnel = "hand",
        flushes = 0,
        tint = 0.0,
        charcoalGiven = false,
        act = 0,
        gag = 0,
        taken = {},
        activeAt = GetGameTimer(),
        pressedAt = {},
    }

    sessions[medic] = session
    patients[patient] = medic

    if (session.awake) then Z.notify(medic, "pumpAsking") end

    CreateThread(function()
        runSession(session)
    end)

    return true
end

exports("StartStomachPump", StartStomachPump)

-- Stops a running stomach pump, by the medic's or the patient's server ID
---@param plyId integer
---@return boolean stopped
function StopStomachPump(plyId)
    plyId = tonumber(plyId) or -1

    local session = sessions[plyId] or sessions[patients[plyId] or -1]
    if (not session) then return false end

    endSession(session, "interrupted")

    return true
end

exports("StopStomachPump", StopStomachPump)

-- The player in reach of the medic to pump, the server picks them itself: the nearest one who is down or overdosed,
-- else the nearest
---@param medicId integer
---@return integer? patientId
local function findPatient(medicId)
    local medicPed = GetPlayerPed(medicId)
    if (medicPed == 0) then return nil end

    local coords, bucket = GetEntityCoords(medicPed), GetPlayerRoutingBucket(medicId)
    local closestId, closestDistance, isClosestAwake = nil, settings.reach, true

    for _, player in ipairs(GetPlayers()) do
        local plyId = tonumber(player) --[[@as integer]]
        local ped = GetPlayerPed(plyId)

        if (plyId ~= medicId and ped ~= 0 and GetPlayerRoutingBucket(plyId) == bucket) then
            local distance = #(GetEntityCoords(ped) - coords)

            if (distance <= settings.reach) then
                local awake = isAwake(plyId)
                local isBetter = awake == isClosestAwake and distance <= closestDistance or (isClosestAwake and not awake)

                if (isBetter) then closestId, closestDistance, isClosestAwake = plyId, distance, awake end
            end
        end
    end

    return closestId
end

---@param plyId integer
---@param item? Item
local function useKitItem(plyId, item)
    local patientId = findPatient(plyId)
    if (not patientId) then return Z.notify(plyId, "pumpNoPatient") end

    local isStarted, reason = StartStomachPump(plyId, patientId, {kitSlot = item and item.slot})
    if (not isStarted and reason) then Z.notify(plyId, reason) end
end

---@param sessionId string
---@param key string
---@param isDown boolean
RegisterNetEvent("zyke_status:PumpKey", function(sessionId, key, isDown)
    local session = sessions[source]
    if (not session or session.id ~= sessionId) then return end
    if (session.busyUntil > GetGameTimer()) then return end
    if (key ~= "work" and key ~= "drain" and key ~= "charcoal" and key ~= "finish") then return end

    -- A release only ends a hold that is on, so only presses are limited
    if (isDown == true) then
        local now = GetGameTimer()
        if (now - (session.pressedAt[key] or -pressGapMs) < pressGapMs) then return end

        session.pressedAt[key] = now
        session.activeAt = now
    end

    if (key == "work" and holdTargets[session.step]) then return onWork(session, isDown == true) end
    if (isDown ~= true) then return end

    -- Stopping early is a press of finish in every step the tube is in, the tube comes out
    if (key == "finish" and session.step ~= "choose") then return endSession(session, "medicStopped") end

    onPress(session, key)
end)

-- The patient pulls the tube out and away, only one who is awake can
---@param sessionId string
RegisterNetEvent("zyke_status:PumpPullAway", function(sessionId)
    local session = sessions[patients[source] or -1]
    if (not session or session.id ~= sessionId or not session.awake) then return end

    endSession(session, "patientStopped")
end)

CreateThread(function()
    while (not HasLoaderFinished) do Wait(0) end

    if (not settings.enabled or not settings.items.kit) then return end

    if (not Z.doesItemExist(settings.items.kit)) then print(("^3[%s] Configured item '%s' does not exist in your inventory, add it from extras/items^7"):format(ResName, settings.items.kit)) end

    Z.registerUsableItem(settings.items.kit, useKitItem)
end)

-- The medic or the patient leaves the server or the character
---@param plyId integer
local function endForLeaver(plyId)
    local session = sessions[plyId] or sessions[patients[plyId] or -1]
    if (session) then endSession(session, plyId == session.medic and "interrupted" or "gone") end
end

AddEventHandler("playerDropped", function()
    endForLeaver(source)
end)

---@param plyId integer
AddEventHandler("zyke_lib:OnCharacterLogout", function(plyId)
    endForLeaver(plyId)
end)

---@param resourceName string
AddEventHandler("onResourceStop", function(resourceName)
    if (resourceName ~= ResName) then return end

    for _, session in pairs(sessions) do
        Player(session.medic).state:set("zyke_status:pump", nil, true)
    end
end)