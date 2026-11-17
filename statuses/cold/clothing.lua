-- Weighs how warm an outfit is from the game's shop data: tags such as JACKET, the shop menu and the arms a top forces
-- Base game and addon clothing has no shop data, so the arms the player wears give the sleeve length

local clothing = Config.Status.cold.base.clothing

local freemodeGenders = {
    [joaat("mp_m_freemode_01")] = "m",
    [joaat("mp_f_freemode_01")] = "f",
}

-- Arm coverage of each base game arms drawable (component 3)
local sleeveCoverage = {
    m = {[0] = 0.35, [1] = 1.0, [2] = 0.1, [3] = 1.0, [4] = 1.0, [5] = 0.0, [6] = 1.0, [8] = 0.6, [11] = 0.35, [12] = 1.0, [14] = 1.0, [15] = 0.0},
    f = {[0] = 0.35, [1] = 1.0, [2] = 0.2, [3] = 1.0, [4] = 0.0, [5] = 1.0, [6] = 1.0, [7] = 1.0, [8] = 1.0, [9] = 0.35, [11] = 0.0, [12] = 0.35, [14] = 0.35, [15] = 0.0},
}

-- Base game drawables that mean nothing is worn there
local bareDrawables = {
    m = {top = 15, undershirt = 15, feet = 34},
    f = {top = 15, undershirt = 14, feet = 35},
}

-- Shop menus (locate) of shorts, skirts, swimwear and underwear
local bareLegMenus = {[30] = true, [39] = true, [40] = true, [41] = true, [111] = true, [112] = true, [291] = true}

-- Shop menus of parkas, coats and puffer jackets
local heavyCoatMenus = {[168] = true, [206] = true, [250] = true, [260] = true}

local tagNames = {
    heavyCoat = {"LUXE_COAT", "OVERCOAT_JBIB"},
    jacket = {"JACKET", "HOODED_JACKET"},
    closedJacket = {"CLOSED_JACKET", "JACKET_ONLY"},
    hoodUp = {"HOOD_UP"},
    gloves = {"GLOVES"},
    bareLegs = {"SHORTS", "SKIRT"},
    bareFeet = {"BARE_FEET"},
    balaclava = {"SKI_MASK"},
    scarf = {"SCARF", "JACKET_SCARF", "LUXE_SCARF", "HEADSCARF"},
}

---@type table<string, integer[]>
local tags = {}
for name, list in pairs(tagNames) do
    tags[name] = {}

    for i = 1, #list do
        tags[name][i] = joaat(list[i])
    end
end

-- Forced base game arms carry the hash of the text "0"
local baseForcedHash = joaat("0")

---@param ped Ped
---@param componentId integer
---@return integer shopHash @0 for base game and addon clothing
local function getShopHash(ped, componentId)
    local drawable = GetPedDrawableVariation(ped, componentId)

    return GetHashNameForComponent(ped, componentId, drawable, GetPedTextureVariation(ped, componentId))
end

---@param ped Ped
---@param componentId integer
---@param drawable integer
---@return boolean
local function wearsBaseDrawable(ped, componentId, drawable)
    if (GetPedDrawableVariationCollectionName(ped, componentId) ~= "") then return false end

    return GetPedDrawableVariation(ped, componentId) == drawable
end

---@param shopHash integer
---@param componentId integer
---@param tagHashes integer[]
---@return boolean
local function hasTag(shopHash, componentId, tagHashes)
    if (shopHash == 0) then return false end

    for i = 1, #tagHashes do
        if (DoesShopPedApparelHaveRestrictionTag(shopHash, tagHashes[i], componentId)) then return true end
    end

    return false
end

-- The shop menu the clothing is sold in, GET_SHOP_PED_COMPONENT fills a struct of 8 byte fields with locate as the third
---@param shopHash integer
---@return integer | nil
local function getShopMenu(shopHash)
    if (shopHash == 0) then return nil end

    local struct = string.rep("\0", 8 * 25)

    Citizen.InvokeNative(0x74C0E2A57EC66760, shopHash, struct)

    if (string.unpack("<i4", struct, 9) ~= shopHash) then return nil end

    return string.unpack("<i4", struct, 17)
end

-- How much of the arms the top covers, from the arms a DLC top forces, or else the arms the player wears
---@param ped Ped
---@param gender "m" | "f"
---@param topHash integer
---@return number @0.0 bare to 1.0 long sleeves
local function getSleeveCoverage(ped, gender, topHash)
    local coverage = sleeveCoverage[gender]

    if (topHash ~= 0) then
        for i = 0, GetShopPedApparelForcedComponentCount(topHash) - 1 do
            local forcedHash, forcedDrawable, forcedType = GetForcedComponent(topHash, i)
            if (forcedType == 3 and forcedHash == baseForcedHash and coverage[forcedDrawable]) then return coverage[forcedDrawable] end
        end
    end

    if (GetPedDrawableVariationCollectionName(ped, 3) ~= "") then return 0.5 end

    return coverage[GetPedDrawableVariation(ped, 3)] or 0.5
end

---@param topHash integer
---@return number
local function getJacketWarmth(topHash)
    if (topHash == 0) then return 0 end
    if (heavyCoatMenus[getShopMenu(topHash)] or hasTag(topHash, 11, tags.heavyCoat)) then return clothing.heavyCoat end
    if (not hasTag(topHash, 11, tags.jacket)) then return 0 end

    return hasTag(topHash, 11, tags.closedJacket) and clothing.closedJacket or clothing.jacket
end

-- Warmth points of what the ped wears, from 0 to 100
---@param ped Ped
---@return number
function GetOutfitWarmth(ped)
    local gender = freemodeGenders[GetEntityModel(ped)]
    if (not gender) then return clothing.otherPeds end

    local bare = bareDrawables[gender]
    local topHash = getShopHash(ped, 11)
    local legsHash = getShopHash(ped, 4)
    local maskHash = getShopHash(ped, 1)
    local noTop = wearsBaseDrawable(ped, 11, bare.top)
    local undershirt = not wearsBaseDrawable(ped, 8, bare.undershirt)
    local sleeves = getSleeveCoverage(ped, gender, topHash)
    local bareLegs = hasTag(legsHash, 4, tags.bareLegs) or bareLegMenus[getShopMenu(legsHash)]
    local barefoot = wearsBaseDrawable(ped, 6, bare.feet) or hasTag(getShopHash(ped, 6), 6, tags.bareFeet)
    local hoodUp = hasTag(topHash, 11, tags.hoodUp)
    local balaclava = hasTag(maskHash, 1, tags.balaclava)
    local closedJacket = hasTag(topHash, 11, tags.closedJacket)
    local scarf = hasTag(getShopHash(ped, 7), 7, tags.scarf) or hasTag(maskHash, 1, tags.scarf)

    -- A tank or crop top still covers part of the torso, no top with nothing under it covers none
    local torso = (noTop and not undershirt) and 0.0 or (sleeves == 0.0 and 0.6 or 1.0)
    local warmth = clothing.torso * torso + clothing.sleeves * sleeves + clothing.legs * (bareLegs and 0.25 or 1.0)

    if (not barefoot) then warmth += clothing.feet end
    if (hasTag(getShopHash(ped, 3), 3, tags.gloves)) then warmth += clothing.hands end
    if (hoodUp or balaclava or GetPedPropIndex(ped, 0) >= 0) then warmth += clothing.head end
    if (scarf or balaclava or closedJacket) then warmth += clothing.neck end
    if (undershirt and not noTop) then warmth += clothing.undershirt end

    return math.min(100, warmth + getJacketWarmth(topHash))
end