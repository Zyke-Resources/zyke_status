-- Small helpers the treatment files share

-- The character's full name, the player's name when the framework has none
---@param plyId integer
---@return string name
function GetCharacterName(plyId)
    local identifier = Z.getIdentifier(plyId)
    local character = identifier and Z.getCharacter(identifier)
    if (type(character) == "table" and character.firstname) then return ("%s %s"):format(character.firstname, character.lastname or "") end

    return GetPlayerName(plyId) or tostring(plyId)
end