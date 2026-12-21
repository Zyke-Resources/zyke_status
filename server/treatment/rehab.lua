-- Rehab: a doctor enrols a patient for a stay or a course of check-ins. Courses are kept by character in the
-- zyke_status_rehab table, so they outlast restarts and logouts. statuses/addiction/server.lua asks GetRehabCare on each
-- tick, AddToStatus tells NoteRehabDose of every dose, and a drug test from zyke_toxlab, or the doctor's body check
-- without it, shows the treating doctor what was used during the course

---@alias RehabMode "stay" | "visits"
---@alias RehabTestKind "urine" | "blood" | "card" | "record"

---@class RehabRelapse
---@field name string @ The substance, as the body record names it
---@field time integer @ os.time() of the last dose of it, doses close together count as one
---@field first? integer @ os.time() of the first of those doses, a sample taken after it can find them
---@field found? RehabTestKind @ The test that found it, the doctor sees only found ones

---@class RehabTest
---@field kind RehabTestKind
---@field at integer @ os.time() the sample was taken
---@field positive boolean
---@field found integer @ Doses of the course it found

---@class RehabCourse
---@field identifier string
---@field name string
---@field mode RehabMode
---@field place string @ Config place id
---@field enrolledAt integer
---@field doctor string @ Identifier of the doctor who enrolled the patient
---@field doctorName string
---@field stayed number @ Seconds spent at the place, for a stay
---@field visits integer @ Check-ins done, the enrolment is the first
---@field lastVisit integer
---@field careLeft number @ Seconds of care left from the last check-in, for visits
---@field lastDose? integer
---@field relapses RehabRelapse[]
---@field tests RehabTest[]

---@class RehabCare
---@field drainScale number
---@field floor number
---@field addictionPerSecond number

local settings = Config.Treatment.rehab
local timeScale = Config.Settings.bodyRecord.timeScale

-- Seconds between the checks of where enrolled players are
local beatSeconds = 5

-- Beats between saves of the time spent in care
local saveEvery = 12

-- Doses of one substance this many seconds apart count as one use
local mergeSeconds = 600

-- Kept per course, the oldest go first
local maxRelapses = 30
local maxTests = 20

-- Metres around the doctor that the menu lists players from
local listRange = 8.0

local pauseSeconds = settings.relapsePauseHours * 3600
local expireSeconds = settings.maxDays * 86400

---@type table<string, RehabCourse>
local courses = {}

-- Character identifiers of the players online, by player
---@type table<integer, string>
local online = {}

-- Whether a patient on a stay is at the place right now, by identifier
---@type table<string, boolean>
local presence = {}

---@type table<string, boolean>
local dirty = {}

-- Patients being asked right now
---@type table<integer, boolean>
local asking = {}

---@type table<string, RehabPlace>
local placesById = {}

for i = 1, #settings.places do
    placesById[settings.places[i].id] = settings.places[i]
end

-- The care each kind of course gives, while clean and while the patient used lately
---@type table<RehabMode, {clean: RehabCare, used: RehabCare}>
local cares = {}

for mode, course in pairs(settings.courses) do
    cares[mode] = {
        clean = {drainScale = course.withdrawalDrain, floor = course.withdrawalFloor, addictionPerSecond = course.addictionDrain / 3600},
        used = {drainScale = course.withdrawalDrain, floor = course.withdrawalFloor, addictionPerSecond = 0.0},
    }
end

local hasLoaded = false

---@param course RehabCourse
local function saveCourse(course)
    dirty[course.identifier] = nil

    MySQL.query("INSERT INTO `zyke_status_rehab` (`identifier`, `data`) VALUES (?, ?) ON DUPLICATE KEY UPDATE `data` = VALUES(`data`)", {course.identifier, json.encode(course)})
end

-- A course from the database with every field there, nil when it can not be read
---@param identifier string
---@param data any
---@return RehabCourse? course
local function readCourse(identifier, data)
    if (type(data) ~= "table" or not settings.courses[data.mode] or type(data.enrolledAt) ~= "number") then return nil end

    return {
        identifier = identifier,
        name = tostring(data.name or identifier),
        mode = data.mode,
        place = tostring(data.place),
        enrolledAt = data.enrolledAt,
        doctor = tostring(data.doctor),
        doctorName = tostring(data.doctorName),
        stayed = tonumber(data.stayed) or 0.0,
        visits = tonumber(data.visits) or 1,
        lastVisit = tonumber(data.lastVisit) or data.enrolledAt,
        careLeft = tonumber(data.careLeft) or 0.0,
        lastDose = tonumber(data.lastDose),
        relapses = type(data.relapses) == "table" and data.relapses or {},
        tests = type(data.tests) == "table" and data.tests or {},
    }
end

local function loadCourses()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `zyke_status_rehab` (
            `identifier` VARCHAR(255) NOT NULL,
            `data` MEDIUMTEXT NOT NULL,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`identifier`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;
    ]])

    local rows = MySQL.query.await("SELECT `identifier`, `data` FROM `zyke_status_rehab`") or {}

    for i = 1, #rows do
        local course = readCourse(rows[i].identifier, json.decode(rows[i].data))

        if (course) then
            courses[course.identifier] = course
        else
            print(("^3[%s] The rehab course of %s could not be read and is left out^7"):format(ResName, rows[i].identifier))
        end
    end

    hasLoaded = true
end

---@param plyId integer
---@return RehabCourse? course
local function getCourse(plyId)
    local identifier = online[plyId]

    return identifier and courses[identifier]
end

-- A player by identifier, nil while offline
---@param identifier string
---@return integer? plyId
local function getOnlinePlayer(identifier)
    for plyId, onlineIdentifier in pairs(online) do
        if (onlineIdentifier == identifier) then return plyId end
    end

    return nil
end

-- A course by player or identifier
---@param target integer | string
---@return RehabCourse? course
local function findCourse(target)
    if (type(target) == "number") then return getCourse(target) end

    return courses[target]
end

---@param plyId integer
---@return RehabPlace? place
local function getPlaceOf(plyId)
    local ped = GetPlayerPed(plyId)
    if (ped == 0) then return nil end

    local coords = GetEntityCoords(ped)

    for i = 1, #settings.places do
        local place = settings.places[i]

        if (#(coords - place.coords) <= place.radius) then return place end
    end

    return nil
end

---@param course RehabCourse
---@return boolean
local function isCareActive(course)
    if (course.mode == "stay") then return presence[course.identifier] == true end

    return course.careLeft > 0.0
end

-- What the care does for a player's withdrawal and addiction right now, nil while they have none
---@param plyId integer
---@return RehabCare? care
function GetRehabCare(plyId)
    local course = getCourse(plyId)
    if (not course or not isCareActive(course)) then return nil end

    local isClean = not course.lastDose or os.time() - course.lastDose >= pauseSeconds

    return isClean and cares[course.mode].clean or cares[course.mode].used
end

---@param course RehabCourse
---@param reason "completed" | "expired" | "discharged"
local function endCourse(course, reason)
    courses[course.identifier] = nil
    presence[course.identifier] = nil
    dirty[course.identifier] = nil

    MySQL.query("DELETE FROM `zyke_status_rehab` WHERE `identifier` = ?", {course.identifier})

    local plyId = getOnlinePlayer(course.identifier)
    if (plyId) then Z.notify(plyId, reason == "completed" and "rehabCompleted" or reason == "expired" and "rehabExpired" or "rehabDischarged") end

    TriggerEvent("zyke_status:OnRehabDischarged", course.identifier, reason, course)
end

-- Starts a course, without asking anyone
---@param plyId integer
---@param mode RehabMode
---@param place RehabPlace
---@param doctorId? integer
---@return RehabCourse course
local function startCourse(plyId, mode, place, doctorId)
    local now = os.time()

    ---@type RehabCourse
    local course = {
        identifier = online[plyId],
        name = GetCharacterName(plyId),
        mode = mode,
        place = place.id,
        enrolledAt = now,
        doctor = doctorId and Z.getIdentifier(doctorId) or "script",
        doctorName = doctorId and GetCharacterName(doctorId) or "",
        stayed = 0.0,
        visits = 1,
        lastVisit = now,
        careLeft = mode == "visits" and settings.courses.visits.careHours * 3600 or 0.0,
        relapses = {},
        tests = {},
    }

    courses[course.identifier] = course

    saveCourse(course)

    Z.notify(plyId, mode == "stay" and "rehabEnrolledStay" or "rehabEnrolledVisits")
    TriggerEvent("zyke_status:OnRehabEnrolled", course.identifier, plyId, course)

    return course
end

-- A list of substance names as the set recordTest reads, nil when a lab does not say what it found
---@param names any
---@return table<string, boolean>? substances
local function toSet(names)
    if (type(names) ~= "table") then return nil end

    local substances = {}

    for i = 1, #names do
        substances[names[i]] = true
    end

    return substances
end

-- Marks the course's doses in the window before a sample as found, and keeps the test
---@param course RehabCourse
---@param kind RehabTestKind
---@param takenAt integer
---@param positive boolean
---@param substances? table<string, boolean> @ Only doses of these are found, every dose when left out
---@return integer found
local function recordTest(course, kind, takenAt, positive, substances)
    local from = takenAt - settings.revealHours[kind] * 3600 / timeScale
    local found = 0

    for i = 1, #course.relapses do
        local relapse = course.relapses[i]

        local isNamed = not substances or substances[relapse.name] == true

        if (positive and isNamed and not relapse.found and relapse.time >= from and (relapse.first or relapse.time) <= takenAt) then
            relapse.found = kind
            found += 1
        end
    end

    -- A sample analysed again, or printed twice, is still one test
    local test

    for i = 1, #course.tests do
        if (course.tests[i].kind == kind and course.tests[i].at == takenAt) then test = course.tests[i] end
    end

    if (test) then
        test.positive = test.positive or positive
        test.found += found
    else
        course.tests[#course.tests + 1] = {kind = kind, at = takenAt, positive = positive, found = found}

        if (#course.tests > maxTests) then table.remove(course.tests, 1) end
    end

    saveCourse(course)

    if (found > 0) then
        local doctorId = getOnlinePlayer(course.doctor)
        if (doctorId) then Z.notify(doctorId, "rehabUseFound", course.name) end

        TriggerEvent("zyke_status:OnRehabUseFound", course.identifier, kind, found, course)
    end

    return found
end

-- Every dose of a player goes through here, a drug dose during a course is a relapse
---@param plyId integer
---@param statusNames StatusNames
function NoteRehabDose(plyId, statusNames)
    local course = getCourse(plyId)
    if (not course) then return end

    local primary, name = statusNames[1], nil

    if (primary == "high") then
        name = statusNames[2]
    elseif (primary == "drunk" and settings.countAlcohol) then
        name = "drunk"
    end

    if (not name) then return end

    local now = os.time()

    course.lastDose = now
    dirty[course.identifier] = true

    -- Not only the last one, a cut product doses two substances in turns
    for i = #course.relapses, 1, -1 do
        local relapse = course.relapses[i]

        if (relapse.name == name and not relapse.found and now - relapse.time < mergeSeconds) then
            relapse.first = relapse.first or relapse.time
            relapse.time = now

            return
        end
    end

    course.relapses[#course.relapses + 1] = {name = name, time = now}

    if (#course.relapses > maxRelapses) then table.remove(course.relapses, 1) end
end

-- One beat of an online patient's course: the time at the place, the care running out, the course ending
---@param plyId integer
---@param course RehabCourse
---@param now integer
local function updateCourse(plyId, course, now)
    if (course.mode == "stay") then
        local place = getPlaceOf(plyId)
        local isInside = place ~= nil and place.id == course.place

        if (isInside ~= (presence[course.identifier] == true)) then
            presence[course.identifier] = isInside

            Z.notify(plyId, isInside and "rehabStayResumed" or "rehabStayPaused")
        end

        if (not isInside) then return end

        course.stayed += beatSeconds
        dirty[course.identifier] = true

        if (course.stayed >= settings.courses.stay.hours * 3600) then endCourse(course, "completed") end

        return
    end

    if (course.careLeft <= 0.0) then return end

    course.careLeft = math.max(0.0, course.careLeft - beatSeconds)
    dirty[course.identifier] = true

    if (course.careLeft > 0.0) then return end

    if (course.visits >= settings.courses.visits.visits) then return endCourse(course, "completed") end

    Z.notify(plyId, "rehabCareRanOut")
end

local function monitor()
    local beat = 0

    while (true) do
        Wait(beatSeconds * 1000)

        local now = os.time()

        for plyId, identifier in pairs(online) do
            local course = courses[identifier]

            if (course) then updateCourse(plyId, course, now) end
        end

        -- A course runs out while its patient is away too, so the doctor's list stays true. Collected first: ending one
        -- runs other scripts' handlers, and a course they add would break the walk
        local expired = {}

        for _, course in pairs(courses) do
            if (now - course.enrolledAt >= expireSeconds) then expired[#expired + 1] = course end
        end

        for i = 1, #expired do
            -- A handler may have discharged it meanwhile
            if (courses[expired[i].identifier] == expired[i]) then endCourse(expired[i], "expired") end
        end

        beat += 1

        if (beat >= saveEvery) then
            beat = 0

            for identifier in pairs(dirty) do
                if (courses[identifier]) then saveCourse(courses[identifier]) end
            end
        end
    end
end

---@param identifier string
local function saveIfDirty(identifier)
    if (dirty[identifier] and courses[identifier]) then saveCourse(courses[identifier]) end
end

---@param plyId integer
local function forgetPlayer(plyId)
    local identifier = online[plyId]
    if (not identifier) then return end

    saveIfDirty(identifier)

    online[plyId] = nil
    presence[identifier] = nil
end

-- Why a doctor can not work on a patient here, nil when they can
---@param doctorId integer
---@param patientId integer
---@return string? reason, RehabPlace? place
local function getDoctorRefusal(doctorId, patientId)
    if (not Z.isJob(doctorId, settings.jobs)) then return "rehabWrongJob" end

    local place = getPlaceOf(doctorId)
    if (not place) then return "rehabNotAtPlace" end
    if (not online[patientId] or patientId == doctorId) then return "rehabNoPatient" end

    local doctorPed, patientPed = GetPlayerPed(doctorId), GetPlayerPed(patientId)
    if (patientPed == 0 or GetPlayerRoutingBucket(doctorId) ~= GetPlayerRoutingBucket(patientId)) then return "rehabNoPatient" end
    if (#(GetEntityCoords(doctorPed) - GetEntityCoords(patientPed)) > settings.reach) then return "rehabTooFar" end

    return nil, place
end

---@param patientId integer
---@param doctorId integer
---@param mode RehabMode
---@param place RehabPlace
---@return boolean accepted
local function askPatient(patientId, doctorId, mode, place)
    local timeout = settings.requestTimeout * 1000

    asking[patientId] = true

    local status, answer = Z.callback.request(patientId, "zyke_status:AskRehab", {timeout = timeout + 3000, status = true}, GetCharacterName(doctorId), mode, place.label)

    asking[patientId] = nil

    return status ~= nil and status.ok == true and answer == "accept"
end

-- The doctor's menu enrols a nearby patient, who is asked first
---@param doctorId integer
---@param patientId integer
---@param mode RehabMode
---@return string? notice
local function enrolFromMenu(doctorId, patientId, mode)
    if (not settings.courses[mode]) then return nil end

    local reason, place = getDoctorRefusal(doctorId, patientId)
    if (reason or not place) then return reason end
    if (getCourse(patientId)) then return "rehabAlreadyEnrolled" end
    if (asking[patientId]) then return "rehabBusy" end
    if (Z.isPlayerDead(patientId) or IsOverdosed(patientId)) then return "rehabCantNow" end

    local patient, doctor = online[patientId], Z.getIdentifier(doctorId)

    Z.notify(doctorId, "rehabAsking")

    if (not askPatient(patientId, doctorId, mode, place)) then return "rehabRefused" end

    -- The answer took a while, either may have switched character, the two may have moved apart or someone else
    -- enrolled the patient
    if (online[patientId] ~= patient) then return "rehabNoPatient" end
    if (Z.getIdentifier(doctorId) ~= doctor) then return nil end

    reason = getDoctorRefusal(doctorId, patientId)
    if (reason) then return reason end
    if (getCourse(patientId)) then return "rehabAlreadyEnrolled" end

    startCourse(patientId, mode, place, doctorId)

    return "rehabEnrolled"
end

---@param course RehabCourse
---@param now integer
---@return string? reason, number? hoursLeft
local function getCheckInRefusal(course, now)
    if (course.mode ~= "visits") then return "rehabNoVisits" end
    if (course.visits >= settings.courses.visits.visits) then return "rehabVisitsDone" end

    local waitSeconds = settings.courses.visits.gapHours * 3600 - (now - course.lastVisit)
    if (waitSeconds > 0) then return "rehabTooSoon", math.ceil(waitSeconds / 360) / 10 end

    return nil
end

---@param course RehabCourse
---@param now integer
local function checkIn(course, now)
    course.visits += 1
    course.lastVisit = now
    course.careLeft = settings.courses.visits.careHours * 3600

    saveCourse(course)
end

---@return boolean
local function isLabRunning()
    return GetResourceState("zyke_toxlab") == "started"
end

-- A body check reads the body record, for a server without zyke_toxlab
---@param course RehabCourse
---@param now integer
---@return integer found
local function bodyCheck(course, now)
    local from = now - settings.revealHours.record * 3600 / timeScale
    local isPositive = false

    for i = 1, #course.relapses do
        if (course.relapses[i].time >= from) then isPositive = true end
    end

    return recordTest(course, "record", now, isPositive)
end

-- A doctor's action on a course from the menu
---@param doctorId integer
---@param action "checkIn" | "bodyCheck" | "discharge"
---@param identifier string
---@return string? notice, any detail
local function actFromMenu(doctorId, action, identifier)
    if (not Z.isJob(doctorId, settings.jobs)) then return "rehabWrongJob" end
    if (not getPlaceOf(doctorId)) then return "rehabNotAtPlace" end

    local course = courses[identifier]
    if (not course) then return "rehabNoCourse" end

    if (action == "discharge") then
        endCourse(course, "discharged")

        return "rehabDischargedDoctor", course.name
    end

    local patientId = getOnlinePlayer(identifier)
    if (not patientId) then return "rehabNoPatient" end

    local reason = getDoctorRefusal(doctorId, patientId)
    if (reason) then return reason end

    local now = os.time()

    if (action == "checkIn") then
        local refusal, hoursLeft = getCheckInRefusal(course, now)
        if (refusal) then return refusal, hoursLeft end

        checkIn(course, now)
        Z.notify(patientId, "rehabCheckedInPatient")

        return "rehabCheckedIn", course.name
    end

    if (action == "bodyCheck") then
        if (isLabRunning()) then return "rehabUseLab" end

        return bodyCheck(course, now) > 0 and "rehabBodyCheckFound" or "rehabBodyCheckClean"
    end

    return nil
end

---@param seconds number
---@return number hours @ To one decimal
local function toHours(seconds)
    return math.floor(seconds / 360 + 0.5) / 10
end

-- What the menu shows of a course, the doctor's view also lists the tests and the use they found
---@param course RehabCourse
---@param now integer
---@param forDoctor boolean
---@return table summary
local function summarise(course, now, forDoctor)
    local mode = settings.courses[course.mode]
    local place = placesById[course.place]
    local summary = {
        identifier = course.identifier,
        name = course.name,
        mode = course.mode,
        place = place and place.label or course.place,
        doctorName = course.doctorName,
        enrolledDays = math.floor((now - course.enrolledAt) / 8640 + 0.5) / 10,
        daysLeft = math.max(0, math.floor((course.enrolledAt + expireSeconds - now) / 8640 + 0.5) / 10),
        careActive = isCareActive(course),
        online = getOnlinePlayer(course.identifier) ~= nil,
    }

    if (course.mode == "stay") then
        summary.progress = math.min(100, math.floor(course.stayed / (mode.hours * 36)))
        summary.hoursDone, summary.hoursTotal = toHours(course.stayed), mode.hours
    else
        summary.progress = math.min(100, math.floor(course.visits / mode.visits * 100))
        summary.visits, summary.visitsTotal = course.visits, mode.visits
        summary.careHoursLeft = toHours(course.careLeft)
        summary.nextVisitHours = math.max(0, toHours(mode.gapHours * 3600 - (now - course.lastVisit)))
    end

    if (not forDoctor) then return summary end

    summary.tests, summary.uses = {}, {}

    for i = #course.tests, 1, -1 do
        local test = course.tests[i]

        summary.tests[#summary.tests + 1] = {kind = test.kind, hoursAgo = toHours(now - test.at), positive = test.positive, found = test.found}
    end

    for i = #course.relapses, 1, -1 do
        local relapse = course.relapses[i]

        if (relapse.found) then summary.uses[#summary.uses + 1] = {hoursAgo = toHours(now - relapse.time), test = relapse.found} end
    end

    return summary
end

---@param doctorId integer
---@return {id: integer, name: string, enrolled: boolean}[] players
local function listNearby(doctorId)
    local doctorPed = GetPlayerPed(doctorId)
    local coords, bucket = GetEntityCoords(doctorPed), GetPlayerRoutingBucket(doctorId)
    local list = {}

    for plyId in pairs(online) do
        local ped = GetPlayerPed(plyId)

        if (plyId ~= doctorId and ped ~= 0 and GetPlayerRoutingBucket(plyId) == bucket and #(GetEntityCoords(ped) - coords) <= listRange) then
            list[#list + 1] = {id = plyId, name = GetCharacterName(plyId), enrolled = getCourse(plyId) ~= nil}
        end
    end

    return list
end

---@param plyId integer
Z.callback.register("zyke_status:GetRehabMenu", function(plyId)
    if (not settings.enabled or not hasLoaded) then return nil end

    local now = os.time()
    local own = getCourse(plyId)
    local data = {own = own and summarise(own, now, false)}

    if (not Z.isJob(plyId, settings.jobs)) then return data end

    local place = getPlaceOf(plyId)

    data.isDoctor = true
    data.place = place and place.label
    data.labRunning = isLabRunning()
    data.patients = {}

    if (not place) then return data end

    data.nearby = listNearby(plyId)

    for _, course in pairs(courses) do
        data.patients[#data.patients + 1] = summarise(course, now, true)
    end

    table.sort(data.patients, function(a, b) return a.name < b.name end)

    return data
end)

---@param plyId integer
---@param patientId integer
---@param mode RehabMode
Z.callback.register("zyke_status:RehabEnrol", function(plyId, patientId, mode)
    if (not settings.enabled or not hasLoaded or type(patientId) ~= "number") then return end

    local notice = enrolFromMenu(plyId, patientId, mode)
    if (notice) then Z.notify(plyId, notice) end
end)

---@param plyId integer
---@param action "checkIn" | "bodyCheck" | "discharge"
---@param identifier string
Z.callback.register("zyke_status:RehabAction", function(plyId, action, identifier)
    if (not settings.enabled or not hasLoaded or type(identifier) ~= "string") then return end
    if (action ~= "checkIn" and action ~= "bodyCheck" and action ~= "discharge") then return end

    local notice, detail = actFromMenu(plyId, action, identifier)
    if (notice) then Z.notify(plyId, notice, detail) end
end)

-- Whether a substance a report names counts as use in a course
---@param name string
---@return boolean isUse
local function isUse(name)
    if (name == "drunk") then return settings.countAlcohol end

    return name ~= "caffeine"
end

-- A printed lab report of a patient's blood or urine. zyke_toxlab names the substances behind each row that found
-- something, a report without the names counts every dose in its window
---@param report table @ ToxReportRecord
AddEventHandler("zyke_toxlab:OnReportPrinted", function(report)
    if (type(report) ~= "table" or (report.sampleType ~= "blood" and report.sampleType ~= "urine")) then return end

    local course = courses[report.donor]
    if (not course or type(report.takenAt) ~= "number" or report.takenAt < course.enrolledAt) then return end

    local isPositive, isVague = false, false
    local substances = {}
    local sections = report.analysis and report.analysis.sections or {}

    for i = 1, #sections do
        local section = sections[i]
        -- Read for a report without the names, the general panel is not a drug test there
        local isCounted = section.kind == "screen" or section.kind == "confirm" or section.kind == "special" or (section.kind == "alcohol" and settings.countAlcohol)

        for j = 1, #(section.rows or {}) do
            local row = section.rows[j]

            -- A screen row says positive, the other rows say detected
            if (row.detected ~= true and row.result ~= "positive") then goto continue end

            if (type(row.substances) == "table") then
                for k = 1, #row.substances do
                    if (isUse(row.substances[k])) then
                        substances[row.substances[k]] = true
                        isPositive = true
                    end
                end
            elseif (isCounted) then
                isPositive, isVague = true, true
            end

            ::continue::
        end
    end

    recordTest(course, report.sampleType, report.takenAt, isPositive, not isVague and substances or nil)
end)

-- A dip card read on a patient's urine
---@param sampleId string
---@param positive table<string, boolean>
---@param readerId integer
---@param names? string[] @ The substances behind the positive strips, an older zyke_toxlab leaves it out
AddEventHandler("zyke_toxlab:OnInstantRead", function(sampleId, positive, readerId, names)
    if (not isLabRunning()) then return end

    local sample = exports["zyke_toxlab"]:GetSample(sampleId)
    if (not sample) then return end

    local course = courses[sample.donor]
    if (not course or sample.takenAt < course.enrolledAt) then return end

    local isPositive = false

    for _, isStripPositive in pairs(positive or {}) do
        if (isStripPositive) then isPositive = true end
    end

    recordTest(course, "card", sample.takenAt, isPositive, toSet(names))
end)

-- Enrols a player without asking, for a script that asked them itself. place is a Config place id, the first place
-- when left out
---@param plyId integer
---@param mode RehabMode
---@param options? {place?: string, doctorId?: integer}
---@return boolean enrolled, string? reason
exports("EnrolRehab", function(plyId, mode, options)
    if (not hasLoaded) then return false, "notLoaded" end
    if (not settings.courses[mode]) then return false, "badMode" end
    if (not online[plyId]) then return false, "noPlayer" end
    if (getCourse(plyId)) then return false, "enrolled" end

    if (type(options) ~= "table") then options = {} end

    local place = options.place and placesById[options.place] or settings.places[1]
    if (not place) then return false, "badPlace" end

    startCourse(plyId, mode, place, options.doctorId)

    return true
end)

-- Ends a course early, by player or character identifier
---@param target integer | string
---@return boolean discharged
exports("DischargeRehab", function(target)
    local course = findCourse(target)
    if (not course) then return false end

    endCourse(course, "discharged")

    return true
end)

-- A check-in of a course of visits, without a doctor at hand. The gap between check-ins still holds
---@param plyId integer
---@return boolean checkedIn, string? reason
exports("CheckInRehab", function(plyId)
    local course = getCourse(plyId)
    if (not course) then return false, "rehabNoCourse" end

    local now = os.time()
    local reason = getCheckInRefusal(course, now)
    if (reason) then return false, reason end

    checkIn(course, now)

    return true
end)

-- A drug test from another lab script. Doses of the course in the test's window are found when it is positive
---@param target integer | string
---@param kind RehabTestKind
---@param positive boolean
---@param takenAt? integer @ os.time() of the sample, now when left out
---@param substances? string[] @ The zyke_status names the test found, only their doses are found. Any when left out
---@return integer found
exports("RecordRehabTest", function(target, kind, positive, takenAt, substances)
    local course = findCourse(target)
    if (not course or not settings.revealHours[kind]) then return 0 end

    return recordTest(course, kind, tonumber(takenAt) or os.time(), positive == true, toSet(substances))
end)

-- A copy of a course with everything in it, found and hidden use alike, by player or character identifier
---@param target integer | string
---@return RehabCourse? course, boolean careActive
exports("GetRehab", function(target)
    local course = findCourse(target)
    if (not course) then return nil, false end

    return Z.table.copy(course), isCareActive(course)
end)

---@param target integer | string
---@return boolean
exports("IsInRehab", function(target)
    return findCourse(target) ~= nil
end)

---@param plyId integer
AddEventHandler("zyke_lib:OnCharacterSelect", function(plyId)
    online[plyId] = Z.getIdentifier(plyId)
end)

---@param plyId integer
AddEventHandler("zyke_lib:OnCharacterLogout", function(plyId)
    forgetPlayer(plyId)
end)

AddEventHandler("playerDropped", function()
    forgetPlayer(source)
end)

local function saveDirtyCourses()
    for identifier in pairs(dirty) do
        saveIfDirty(identifier)
    end
end

---@param resourceName string
AddEventHandler("onResourceStop", function(resourceName)
    if (resourceName ~= ResName) then return end

    saveDirtyCourses()
end)

-- A server quit never stops the resources, txAdmin's notice comes before it
AddEventHandler("txAdmin:events:serverShuttingDown", saveDirtyCourses)

CreateThread(function()
    if (not settings.enabled) then return end

    while (not HasLoaderFinished) do Wait(0) end

    loadCourses()

    local players = Z.getPlayers()

    for i = 1, #players do
        online[players[i]] = Z.getIdentifier(players[i])
    end

    local commands = GetFreeCommandNames(settings.command)

    if (#commands > 0) then
        ---@param plyId integer
        Z.registerCommand(commands, function(plyId)
            if (plyId == 0) then return end

            TriggerClientEvent("zyke_status:OpenRehab", plyId)
        end, T("rehab:command"))
    end

    monitor()
end)