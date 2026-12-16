-- The downed player of an overdose, the server decides when it starts and ends

local settings = Config.Overdose

-- Seconds before the first reminder that the player needs help, and between the next ones
local firstReminder = 8
local reminderInterval = 60

local overdoseCounter = 0

---@param kind string
local function holdDown(kind, id)
    local firstPose = settings.poses[kind] or "lie"

    StartHold("overdose", {
        pose = firstPose,
        muffle = true,
        drift = true,
        tunnel = 1.0,
    })

    CreateThread(function()
        local startedAt = GetGameTimer()
        local nextReminder = startedAt + firstReminder * 1000

        while (overdoseCounter == id and GetActiveHold() == "overdose") do
            local now = GetGameTimer()

            if (now - startedAt > settings.poseSeconds * 1000) then
                SetHoldPose("overdose", "lie")
            end

            if (now >= nextReminder) then
                nextReminder = now + reminderInterval * 1000

                Z.notify("overdoseDowned")
            end

            Wait(1000)
        end
    end)
end

---@param statusName string
---@param kind string
---@param mode "down" | "kill"
RegisterNetEvent("zyke_status:ApplyOverdose", function(statusName, kind, mode)
    overdoseCounter += 1

    Z.notify(kind == "stimulant" and "overdoseStimulant" or "overdoseDepressant")
    TriggerEvent("zyke_status:OnOverdose", statusName, kind)

    if (mode == "kill") then
        SetEntityHealth(PlayerPedId(), 0)

        return
    end

    holdDown(kind, overdoseCounter)
end)

---@param reason string
RegisterNetEvent("zyke_status:ClearOverdose", function(reason)
    overdoseCounter += 1

    TriggerEvent("zyke_status:OnOverdoseEnd", reason)

    if (reason == "died") then
        EndHold("overdose", "died", true)

        return
    end

    EndHold("overdose", reason)

    if (reason == "revived" or reason == "healed") then
        Z.notify("overdoseRevived")
    elseif (reason == "recovered") then
        Z.notify("overdoseRecovered")
    end
end)

-- Nobody helped in time, the death script takes over from here
RegisterNetEvent("zyke_status:OverdoseDie", function()
    overdoseCounter += 1

    EndHold("overdose", "died", true)
    SetEntityHealth(PlayerPedId(), 0)
end)

---@return boolean
exports("IsOverdosed", function()
    return GetActiveHold() == "overdose"
end)