-- A use of a drug adds to its addiction, by the numbers in Config.AddictionUse. AddToStatus hands every high dose over,
-- whether zyke_drugs_core, zyke_smoking, zyke_lean or another resource gave it, and the points follow how much of a
-- normal dose it was, so a use split into puffs or a slow build up counts once. Counts only while zyke_drugs_core is
-- started, points given before it stopped can still be refunded

local stomach = Config.Treatment.stomach

---@class DrugSitting
---@field startedAt OsTime
---@field uses number @ Normal doses counted since

-- The doses of each drug a player is taking right now
---@type table<PlayerId, table<string, DrugSitting>>
local sittings = {}

-- Resources that add a drug's addiction themselves, such as zyke_consumables' cocaine reward. Their highs of that drug
-- are not counted a second time
---@type table<string, table<string, boolean>>
local ownCounters = {}

-- Set while the points of a use are added, so they are not read as another resource's own count
local isCounting = false

---@param plyId PlayerId
---@param name string
---@return AddictionStatus?
local function getAddiction(plyId, name)
    return GetPlayerBaseStatusTable(plyId, "addiction")?.values[name]
end

-- Told of every addiction AddToStatus adds
---@param name string
function NoteOwnAddiction(name)
    local resource = GetInvokingResource()
    if (isCounting or not resource or resource == ResName) then return end

    ownCounters[resource] = ownCounters[resource] or {}
    ownCounters[resource][name] = true
end

-- Adds the addiction of one high dose
---@param plyId PlayerId
---@param name string @ Substance
---@param amount number @ Status points of the high
---@param isSwallowed? boolean @ As AddToStatus' isSwallowed
function CountDrugUse(plyId, name, amount, isSwallowed)
    local settings = Config.AddictionUse
    if (not settings or not settings.enabled or not (amount > 0.0)) then return end
    if (not Z.isResourceStarted("zyke_drugs_core")) then return end

    local drug = settings.drugs[name]
    if (not drug or not ((drug.points or 0.0) > 0.0 and (drug.dose or 0.0) > 0.0)) then return end

    local resource = GetInvokingResource()
    if (resource and ownCounters[resource]?[name]) then return end

    local now = os.time()

    sittings[plyId] = sittings[plyId] or {}

    local sitting = sittings[plyId][name]

    if (not sitting or now - sitting.startedAt >= settings.sittingSeconds) then
        sitting = {startedAt = now, uses = 0.0}
        sittings[plyId][name] = sitting
    end

    local uses = math.min(amount / drug.dose, settings.mostUses - sitting.uses)
    if (uses <= 0.0) then return end

    sitting.uses += uses

    local points = uses * drug.points

    isCounting = true
    AddToStatus(plyId, {"addiction", name}, points)
    isCounting = false

    if (isSwallowed == nil) then isSwallowed = stomach.swallowed[name] == true end

    -- Kept on the entry, which is saved with the statuses, so a pump can give these points back
    local entry = isSwallowed and getAddiction(plyId, name)

    if (entry) then entry.inStomach = (entry.inStomach or 0.0) + points end
end

-- What a stomach pump takes out never reached the blood, so the points it added go again, never more than were added
---@param plyId PlayerId
---@param name string
---@param amount number @ Status points of the high taken out of the stomach
function RefundDrugUse(plyId, name, amount)
    local drug = Config.AddictionUse?.drugs[name]
    local entry = drug and getAddiction(plyId, name)
    if (not entry or not entry.inStomach or not ((drug.dose or 0.0) > 0.0)) then return end

    local points = math.min(amount / drug.dose * drug.points, entry.inStomach, entry.addiction)
    if (not (points > 0.0)) then return end

    entry.inStomach -= points

    RemoveFromStatus(plyId, {"addiction", name}, points, true, true)
end

---@param plyId PlayerId
function UnloadDrugSittings(plyId)
    sittings[plyId] = nil
end