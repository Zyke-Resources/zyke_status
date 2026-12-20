-- The shipped statuses and mixes as rows of the zyke_status_effects table, which holds all of them from the first start on
-- Each row keeps the hash of what was shipped, so one nobody changed can follow an update and a changed one is left alone

-- The same text for the same content, as json.encode gives the keys in any order
---@param value any
---@return string
local function toText(value)
    if (type(value) == "number") then return ("%.10g"):format(value) end
    if (type(value) == "string") then return ("%q"):format(value) end
    if (type(value) ~= "table") then return tostring(value) end

    local parts = {}

    for key, entry in pairs(value) do
        parts[#parts + 1] = tostring(key) .. "=" .. toText(entry)
    end

    table.sort(parts)

    return "{" .. table.concat(parts, ",") .. "}"
end

---@param value table
---@return string
local function getHash(value)
    local text = toText(value)
    local hash = 5381

    for i = 1, #text do
        hash = (hash * 33 + text:byte(i)) & 0xffffffffffff
    end

    return ("%012x"):format(hash)
end

---@param kind "status" | "mix"
---@param name string
---@param basic StatusEffect | EffectMix
---@return boolean saved
function StoreEffectBasic(kind, name, basic)
    return MySQL.query.await("INSERT INTO `zyke_status_effects` (`kind`, `name`, `data`, `shipped`) VALUES (?, ?, ?, ?) ON DUPLICATE KEY UPDATE `data` = VALUES(`data`), `shipped` = VALUES(`shipped`), `updated_by` = NULL", {kind, name, json.encode(basic), getHash(basic)}) ~= nil
end

-- Adds the basics the table lacks, and brings those nobody changed up to date with the config files
---@param kind "status" | "mix"
---@param basics table<string, StatusEffect | EffectMix>
---@param rows {kind: string, name: string, data: string, shipped?: string}[]
---@return table<string, table> changed @ Decoded rows that differ from what is shipped, by name
function SyncEffectBasics(kind, basics, rows)
    local changed, found = {}, {}

    for i = 1, #rows do
        local row = rows[i]
        if (row.kind ~= kind) then goto continue end

        local basic = basics[row.name]
        local value = json.decode(row.data) or {}
        local hash = getHash(value)

        found[row.name] = true

        if (basic and hash == getHash(basic)) then goto continue end

        if (hash ~= row.shipped) then
            changed[row.name] = value
        elseif (basic) then
            StoreEffectBasic(kind, row.name, basic)
        else
            -- No longer shipped, and nobody made it their own
            MySQL.query.await("DELETE FROM `zyke_status_effects` WHERE `kind` = ? AND `name` = ?", {kind, row.name})
        end

        ::continue::
    end

    for name, basic in pairs(basics) do
        if (not found[name]) then StoreEffectBasic(kind, name, basic) end
    end

    return changed
end