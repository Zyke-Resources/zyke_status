-- The rehab menu: a doctor enrols nearby patients, checks them in, runs a body check without a lab and discharges them,
-- a patient sees their own course. The server decides everything, this file only shows it (server/treatment/rehab.lua)

local settings = Config.Treatment.rehab

local isMenuOpen = false

-- Locale keys by course and by test
local modeKeys = {stay = "rehab:mode:stay", visits = "rehab:mode:visits"}
local ownHintKeys = {stay = "rehab:ownHint:stay", visits = "rehab:ownHint:visits"}
local testKeys = {urine = "rehab:test:urine", blood = "rehab:test:blood", card = "rehab:test:card", record = "rehab:test:record"}

---@param hours number
---@return string
local function formatAgo(hours)
    if (hours < 1.0) then return T("rehab:ago:recent") end
    if (hours < 48.0) then return T("rehab:ago:hours", {math.floor(hours)}) end

    return T("rehab:ago:days", {math.floor(hours / 24)})
end

---@param summary table
---@return string
local function describeProgress(summary)
    if (summary.mode == "stay") then return T("rehab:progress:stay", {summary.hoursDone, summary.hoursTotal}) end

    return T("rehab:progress:visits", {summary.visits, summary.visitsTotal})
end

-- The lines every view of a course shows
---@param summary table
---@return ContextMetadata[]
local function getCourseLines(summary)
    local lines = {
        {label = T("rehab:line:course"), value = T(modeKeys[summary.mode])},
        {label = T("rehab:line:place"), value = summary.place},
        {label = T("rehab:line:progress"), value = describeProgress(summary), progress = summary.progress},
        {label = T("rehab:line:care"), value = summary.careActive and T("rehab:care:on") or T("rehab:care:off")},
        {label = T("rehab:line:daysLeft"), value = T("rehab:days", {summary.daysLeft})},
    }

    if (summary.mode == "visits") then
        lines[#lines + 1] = {label = T("rehab:line:careLeft"), value = T("rehab:hours", {summary.careHoursLeft})}
        lines[#lines + 1] = {label = T("rehab:line:nextVisit"), value = summary.nextVisitHours > 0 and T("rehab:hours", {summary.nextVisitHours}) or T("rehab:now")}
    end

    if (summary.doctorName ~= "") then lines[#lines + 1] = {label = T("rehab:line:doctor"), value = summary.doctorName} end

    return lines
end

-- A patient's own course, to read only
---@param summary table
local function openOwnCourse(summary)
    Z.openContext({
        title = T("rehab:ownTitle"),
        description = describeProgress(summary),
        icon = "healing",
        options = {
            {title = T(modeKeys[summary.mode]), description = T(ownHintKeys[summary.mode]), icon = "event_note", readOnly = true, progress = summary.progress, metadata = getCourseLines(summary)},
        },
    })
end

---@param patient table
---@return ContextOption[]
local function getTestOptions(patient)
    local options = {}

    for i = 1, #patient.uses do
        local use = patient.uses[i]

        options[#options + 1] = {title = T("rehab:use", {formatAgo(use.hoursAgo)}), description = T("rehab:foundBy", {T(testKeys[use.test])}), icon = "warning", iconColor = "var(--red, #e5484d)", readOnly = true}
    end

    for i = 1, #patient.tests do
        local test = patient.tests[i]
        local result = test.found > 0 and T("rehab:result:found", {test.found}) or test.positive and T("rehab:result:positive") or T("rehab:result:clean")

        options[#options + 1] = {title = T("rehab:testLine", {T(testKeys[test.kind]), formatAgo(test.hoursAgo)}), description = result, icon = "science", readOnly = true}
    end

    if (#options == 0) then options[1] = {title = T("rehab:noTests"), description = T("rehab:noTestsHint"), icon = "science", readOnly = true} end

    return options
end

---@param patient table
---@param labRunning boolean
---@return ContextOption option
local function getPatientOption(patient, labRunning)
    local options = {}

    if (patient.mode == "visits") then
        local reason = not patient.online and T("rehab:offline") or patient.visits >= patient.visitsTotal and T("rehab:visitsDone") or patient.nextVisitHours > 0 and T("rehab:nextVisitIn", {patient.nextVisitHours}) or nil

        options[#options + 1] = {title = T("rehab:checkIn"), description = T("rehab:checkInHint"), icon = "how_to_reg", disabled = reason ~= nil, disabledTooltip = reason, args = {action = "checkIn", identifier = patient.identifier}}
    end

    if (not labRunning) then
        options[#options + 1] = {title = T("rehab:bodyCheck"), description = T("rehab:bodyCheckHint"), icon = "monitor_heart", disabled = not patient.online, disabledTooltip = T("rehab:offline"), args = {action = "bodyCheck", identifier = patient.identifier}}
    end

    options[#options + 1] = {title = T("rehab:tests"), description = T("rehab:testsHint", {#patient.uses}), icon = "science", menu = {title = T("rehab:tests"), description = patient.name, options = getTestOptions(patient)}}
    options[#options + 1] = {title = T("rehab:discharge"), description = T("rehab:dischargeHint"), icon = "logout", args = {action = "discharge", identifier = patient.identifier}}

    local lines = getCourseLines(patient)
    lines[#lines + 1] = {label = T("rehab:line:useFound"), value = #patient.uses}

    return {
        title = patient.name,
        description = ("%s, %s"):format(T(modeKeys[patient.mode]), describeProgress(patient)),
        icon = #patient.uses > 0 and "warning" or "person",
        progress = patient.progress,
        metadata = lines,
        menu = {title = patient.name, description = patient.place, options = options},
    }
end

---@param data table
---@return ContextOption[]
local function getEnrolOptions(data)
    local options = {}
    local stay, visits = settings.courses.stay, settings.courses.visits

    for i = 1, #data.nearby do
        local player = data.nearby[i]

        options[#options + 1] = {
            title = player.name,
            description = player.enrolled and T("rehab:alreadyIn") or T("rehab:chooseCourse"),
            icon = "person_add",
            disabled = player.enrolled,
            disabledTooltip = T("rehab:alreadyIn"),
            menu = {
                title = player.name,
                description = T("rehab:chooseCourse"),
                options = {
                    {title = T("rehab:mode:stay"), description = T("rehab:stayHint", {stay.hours, data.place}), icon = "hotel", args = {action = "enrol", patientId = player.id, mode = "stay"}},
                    {title = T("rehab:mode:visits"), description = T("rehab:visitsHint", {visits.visits, visits.gapHours}), icon = "event_repeat", args = {action = "enrol", patientId = player.id, mode = "visits"}},
                },
            },
        }
    end

    if (#options == 0) then options[1] = {title = T("rehab:nobodyNear"), description = T("rehab:nobodyNearHint"), icon = "person_off", readOnly = true} end

    return options
end

---@param data table
---@return table? choice
local function openDoctorMenu(data)
    local patients = {}

    for i = 1, #data.patients do
        patients[#patients + 1] = getPatientOption(data.patients[i], data.labRunning)
    end

    if (#patients == 0) then patients[1] = {title = T("rehab:noPatients"), icon = "group_off", readOnly = true} end

    local options = {
        {title = T("rehab:enrol"), description = T("rehab:enrolHint"), icon = "person_add", menu = {title = T("rehab:enrol"), description = data.place, options = getEnrolOptions(data)}},
        {title = T("rehab:patients"), description = T("rehab:patientsHint", {#data.patients}), icon = "groups", menu = {title = T("rehab:patients"), description = data.place, options = patients}},
    }

    if (data.own) then options[#options + 1] = {title = T("rehab:ownTitle"), description = describeProgress(data.own), icon = "healing", readOnly = true, metadata = getCourseLines(data.own)} end

    return Z.openContext({title = T("rehab:title"), description = data.place, icon = "healing", options = options})
end

---@param choice any
local function runChoice(choice)
    if (type(choice) ~= "table") then return end

    if (choice.action == "enrol") then
        Z.callback.request("zyke_status:RehabEnrol", {timeout = (settings.requestTimeout + 10) * 1000}, choice.patientId, choice.mode)

        return
    end

    Z.callback.request("zyke_status:RehabAction", nil, choice.action, choice.identifier)
end

function OpenRehabMenu()
    if (isMenuOpen) then return end

    isMenuOpen = true

    -- With a timeout, so an answer that never comes does not leave the menu shut until a relog
    local data = Z.callback.request("zyke_status:GetRehabMenu", {timeout = 10000})

    if (not data) then
        isMenuOpen = false

        return Z.notify("rehabDisabled")
    end

    if (not data.isDoctor or not data.place) then
        isMenuOpen = false

        if (data.own) then return openOwnCourse(data.own) end

        return Z.notify(data.isDoctor and "rehabNotAtPlace" or "rehabNotEnrolled")
    end

    local choice = openDoctorMenu(data)

    isMenuOpen = false

    runChoice(choice)
end

RegisterNetEvent("zyke_status:OpenRehab", OpenRehabMenu)

-- The doctor asks the patient to start a course
---@param doctorName string
---@param mode RehabMode
---@param placeLabel string
---@return "accept" | "refused" | "timeout" answer
Z.callback.register("zyke_status:AskRehab", function(doctorName, mode, placeLabel)
    local body = mode == "stay" and T("rehab:askStay", {doctorName, settings.courses.stay.hours, placeLabel}) or T("rehab:askVisits", {doctorName, settings.courses.visits.visits})
    local answer = AskTreatmentConsent("rehab", T("rehab:askTitle"), body, settings.requestTimeout)

    return answer == "cancelled" and "timeout" or answer
end)

CreateThread(function()
    if (not settings.enabled) then return end

    while (not HasLoaderFinished) do Wait(10) end

    for i = 1, #settings.places do
        local place = settings.places[i]
        local desk = place.desk

        if (desk) then
            Z.interact.add("rehab:" .. place.id, {
                coords = desk --[[@as vector3]],
                reach = 1.8,
                options = {
                    {id = "open", label = T("rehab:desk"), icon = "fa-solid fa-notes-medical", onSelect = function() OpenRehabMenu() end},
                },
            })
        end
    end
end)