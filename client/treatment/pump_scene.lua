-- What every client near a stomach pump sees, from the medic's state bag zyke_status:pump: the funnel and the bottle in
-- the medic's hands, the bucket and the open bag on the ground, and the tube from the patient's mouth to the funnel,
-- coloured by what runs through it. The props are this client's own, never networked

---@class PumpBag
---@field id string
---@field patient integer @ Server ID
---@field awake boolean
---@field step PumpStep
---@field holding boolean
---@field heldMs integer
---@field targetMs? integer
---@field funnel "hand" | "bucket"
---@field flushes integer
---@field maxFlushes integer
---@field tint number
---@field charcoalGiven boolean
---@field act integer
---@field actName? string
---@field gag integer

---@class PumpScene
---@field medic integer @ Server ID
---@field bag PumpBag
---@field receivedAt integer @ GetGameTimer() the bag came
---@field props table<string, integer>
---@field bucketCoords? vector3

local props = PumpProps

-- Metres from the medic within which the scene is drawn
local drawRange = 40.0
-- Pieces the tube is drawn in
local tubeSegments = 10

---@type table<integer, PumpScene> @ By the medic's server ID
local scenes = {}

---@param scene PumpScene
---@return integer heldMs @ The held step's time as the bag says it, run on while the key is down
local function getHeldMs(scene)
    local bag = scene.bag
    if (not bag.holding) then return bag.heldMs end

    return bag.heldMs + GetGameTimer() - scene.receivedAt
end

-- How far the held step is, 0.0 to 1.0
---@param scene PumpScene
---@return number progress
function GetPumpProgress(scene)
    local target = scene.bag.targetMs
    if (not target or target <= 0) then return 0.0 end

    return math.min(1.0, getHeldMs(scene) / target)
end

---@param key "funnel" | "charcoal"
---@return PumpPropSpec spec
local function pickSpec(key)
    local final = props.final[key]

    return IsModelInCdimage(joaat(final.model)) and final or props.standIn[key]
end

---@param model string
---@param coords vector3
---@return integer object
local function spawnLocal(model, coords)
    local hash = joaat(model)

    Z.loadModel(hash)

    local object = CreateObject(hash, coords.x, coords.y, coords.z, false, false, false)

    SetEntityCollision(object, false, false)
    SetModelAsNoLongerNeeded(hash)

    return object
end

---@param object integer
---@param ped integer
---@param spec PumpPropSpec
---@param extraPitch? number @ Degrees added to the rotation's x, the bottle tipping
local function attachToHand(object, ped, spec, extraPitch)
    local offset, rotation = spec.offset, spec.rotation

    AttachEntityToEntity(object, ped, GetPedBoneIndex(ped, spec.bone), offset.x, offset.y, offset.z, rotation.x + (extraPitch or 0.0), rotation.y, rotation.z, true, false, false, false, 2, true)
end

---@param scene PumpScene
---@param name string
local function removeProp(scene, name)
    local object = scene.props[name]
    if (not object) then return end

    if (DoesEntityExist(object)) then DeleteEntity(object) end

    scene.props[name] = nil
end

---@param scene PumpScene
local function clearScene(scene)
    for name in pairs(scene.props) do
        removeProp(scene, name)
    end

    scene.bucketCoords = nil
end

-- The middle of the patient's lips, where the tube goes in
---@param ped integer
---@return vector3 mouth
function GetPumpMouth(ped)
    local upper = GetPedBoneCoords(ped, props.lipBones[1], 0.0, 0.0, 0.0)
    local lower = GetPedBoneCoords(ped, props.lipBones[2], 0.0, 0.0, 0.0)

    return (upper + lower) * 0.5
end

-- From the patient's mouth along the medic's facing, as the ground props are placed
---@param mouth vector3
---@param heading number @ The medic's
---@param offset vector3
---@return vector3 coords
local function fromMouth(mouth, heading, offset)
    local radians = math.rad(heading)
    local forward = vector3(-math.sin(radians), math.cos(radians), 0.0)
    local right = vector3(math.cos(radians), math.sin(radians), 0.0)

    return mouth + right * offset.x + forward * offset.y + vector3(0.0, 0.0, offset.z)
end

-- The bucket stands on the ground beside the patient's face, placed once so it does not slide as the head moves
---@param scene PumpScene
---@param medicPed integer
---@param patientPed integer
local function placeBucket(scene, medicPed, patientPed)
    if (scene.props.bucket) then return end

    local coords = fromMouth(GetPumpMouth(patientPed), GetEntityHeading(medicPed), props.bucket.offset)
    local hasGround, groundZ = GetGroundZFor_3dCoord(coords.x, coords.y, coords.z + 0.5, false)

    scene.bucketCoords = vector3(coords.x, coords.y, hasGround and groundZ or coords.z)

    local bucket = spawnLocal(props.bucket.model, scene.bucketCoords)

    SetEntityHeading(bucket, GetEntityHeading(medicPed))
    PlaceObjectOnGroundProperly(bucket)
    FreezeEntityPosition(bucket, true)

    scene.props.bucket = bucket

    local bagCoords = GetOffsetFromEntityInWorldCoords(medicPed, props.bag.offset.x, props.bag.offset.y, props.bag.offset.z)
    local kitBag = spawnLocal(props.bag.model, bagCoords)

    SetEntityHeading(kitBag, GetEntityHeading(medicPed) + props.bag.rotation.z)
    PlaceObjectOnGroundProperly(kitBag)
    FreezeEntityPosition(kitBag, true)

    scene.props.kitBag = kitBag
end

-- The funnel in the medic's right hand, or resting on the bucket while the stomach drains
---@param scene PumpScene
---@param medicPed integer
local function updateFunnel(scene, medicPed)
    local spec = pickSpec("funnel")

    if (not scene.props.funnel) then scene.props.funnel = spawnLocal(spec.model, GetEntityCoords(medicPed)) end

    local funnel = scene.props.funnel

    if (scene.bag.funnel == "bucket" and scene.props.bucket) then
        local rest = props.funnelOnBucket

        if (IsEntityAttachedToEntity(funnel, medicPed) or not IsEntityAttached(funnel)) then
            AttachEntityToEntity(funnel, scene.props.bucket, 0, rest.offset.x, rest.offset.y, rest.offset.z, rest.rotation.x, rest.rotation.y, rest.rotation.z, false, false, false, false, 2, true)
        end

        return
    end

    if (not IsEntityAttachedToEntity(funnel, medicPed)) then attachToHand(funnel, medicPed, spec) end
end

-- The bottle in the left hand for the flushes, tipping as it pours, or the charcoal tub for the charcoal
---@param scene PumpScene
---@param medicPed integer
local function updateLeftHand(scene, medicPed)
    local isCharcoal = scene.bag.step == "charcoal"
    local name = isCharcoal and "charcoal" or "bottle"
    local other = isCharcoal and "bottle" or "charcoal"
    local spec = isCharcoal and pickSpec("charcoal") or props.bottle

    removeProp(scene, other)

    if (not scene.props[name]) then scene.props[name] = spawnLocal(spec.model, GetEntityCoords(medicPed)) end

    local isPouring = scene.bag.step == "pour" or isCharcoal

    attachToHand(scene.props[name], medicPed, spec, isPouring and props.bottleTilt * GetPumpProgress(scene) or 0.0)
end

---@param from number[]
---@param to number[]
---@param share number
---@return number[] colour
local function mixColour(from, to, share)
    return {
        math.floor(from[1] + (to[1] - from[1]) * share),
        math.floor(from[2] + (to[2] - from[2]) * share),
        math.floor(from[3] + (to[3] - from[3]) * share),
        math.floor(from[4] + (to[4] - from[4]) * share),
    }
end

-- What the tube shows: water going down, the stomach coming back up, charcoal, or the last of it standing in the tube
---@param scene PumpScene
---@return number[] colour
local function getTubeColour(scene)
    local bag, colours = scene.bag, props.tubeColours

    if (bag.step == "drain") then return mixColour(colours.water, colours.murky, bag.tint) end
    if (bag.step == "charcoal" and bag.holding) then return colours.charcoal end
    if (bag.step == "pour" and bag.holding) then return colours.water end
    if (bag.charcoalGiven) then return mixColour(colours.empty, colours.charcoal, 0.6) end

    return colours.empty
end

---@param a vector3
---@param b vector3
---@return vector3 normal @ Of unit length
local function getSide(a, b)
    local side = vector3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
    local length = #side
    if (length < 0.0001) then return vector3(0.0, 0.0, 1.0) end

    return side / length
end

---@param a vector3
---@param b vector3
---@param c vector3
---@param colour number[]
local function drawTriangle(a, b, c, colour)
    DrawPoly(a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z, colour[1], colour[2], colour[3], colour[4])
    DrawPoly(c.x, c.y, c.z, b.x, b.y, b.z, a.x, a.y, a.z, colour[1], colour[2], colour[3], colour[4])
end

-- A tube hanging between two points, drawn as a strip that faces the camera
---@param from vector3
---@param to vector3
---@param colour number[]
local function drawTube(from, to, colour)
    local camera = GetFinalRenderedCamCoord()
    local halfWidth = props.tubeWidth * 0.5
    local previous, previousSide

    for i = 0, tubeSegments do
        local t = i / tubeSegments
        local point = from + (to - from) * t - vector3(0.0, 0.0, props.tubeSag * 4.0 * t * (1.0 - t))

        if (previous) then
            local along = point - previous
            local side = getSide(along, camera - point) * halfWidth
            local lastSide = previousSide or side

            drawTriangle(previous - lastSide, previous + lastSide, point + side, colour)
            drawTriangle(previous - lastSide, point + side, point - side, colour)

            previousSide = side
        end

        previous = point
    end
end

---@param scene PumpScene
---@param medicPed integer
---@param patientPed integer
local function drawScene(scene, medicPed, patientPed)
    local step = scene.bag.step
    if (step == "request" or step == "position") then return end

    placeBucket(scene, medicPed, patientPed)
    updateFunnel(scene, medicPed)
    updateLeftHand(scene, medicPed)

    if (step == "tubeOut") then return end

    local funnel = scene.props.funnel
    if (not funnel or not DoesEntityExist(funnel)) then return end

    local top = GetOffsetFromEntityInWorldCoords(funnel, props.tubeTop.x, props.tubeTop.y, props.tubeTop.z)

    drawTube(GetPumpMouth(patientPed), top, getTubeColour(scene))
end

---@return boolean hasScenes
local function runScenes()
    local hasScenes = false
    local myCoords = GetEntityCoords(PlayerPedId())

    for medic, scene in pairs(scenes) do
        local medicPlayer = GetPlayerFromServerId(medic)
        local patientPlayer = GetPlayerFromServerId(scene.bag.patient)
        local medicPed = medicPlayer ~= -1 and GetPlayerPed(medicPlayer) or 0
        local patientPed = patientPlayer ~= -1 and GetPlayerPed(patientPlayer) or 0

        if (medicPed == 0 or patientPed == 0 or #(GetEntityCoords(medicPed) - myCoords) > drawRange) then
            clearScene(scene)
        else
            hasScenes = true

            drawScene(scene, medicPed, patientPed)
        end
    end

    return hasScenes
end

local isRunning = false

local function startLoop()
    if (isRunning) then return end

    isRunning = true

    CreateThread(function()
        while (next(scenes)) do
            Wait(runScenes() and 0 or 500)
        end

        isRunning = false
    end)
end

---@param medic integer
---@return PumpScene? scene
function GetPumpScene(medic)
    return scenes[medic]
end

-- The scene this client's player is the patient of
---@return PumpScene? scene
---@return integer? medic
function GetOwnPatientScene()
    local myId = GetPlayerServerId(PlayerId())

    for medic, scene in pairs(scenes) do
        if (scene.bag.patient == myId) then return scene, medic end
    end

    return nil, nil
end

---@param bagName string
---@param value? PumpBag
AddStateBagChangeHandler("zyke_status:pump", nil, function(bagName, _, value)
    local medic = tonumber(bagName:match("^player:(%d+)$"))
    if (not medic) then return end

    local scene = scenes[medic]

    if (not value) then
        if (scene) then clearScene(scene) end

        scenes[medic] = nil

        return
    end

    -- A new session of the same medic starts from nothing
    if (scene and scene.bag.id ~= value.id) then clearScene(scene) end

    local previous = scene and scene.bag.id == value.id and scene.bag or nil

    if (not previous) then
        scenes[medic] = {medic = medic, props = {}, bag = value, receivedAt = GetGameTimer()}
    else
        scene.bag, scene.receivedAt = value, GetGameTimer()
    end

    OnPumpBag(medic, value, previous)
    startLoop()
end)

---@param resourceName string
AddEventHandler("onResourceStop", function(resourceName)
    if (resourceName ~= ResName) then return end

    for _, scene in pairs(scenes) do
        clearScene(scene)
    end
end)