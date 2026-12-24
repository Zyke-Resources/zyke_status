-- This solution allows us to add decimals for health & armor without the need to track the leftover decimals
-- This is meant to solve the issue of adding to a stat in quick iterations with small values

-- Since Gta requires us to give whole numbers, the only way to accurateley give an entity health & armor, you need to manually track the leftover decimals
-- Via the export, we automatically handle all of this for you

-- This is slightly primitive because it doesn't do outside checks for checking if the decimal should even be added, e.g if your armor was removed and we cache a decimal that should not exist

local stats = {
	["health"] = 0.0,
	["armor"] = 0.0,
}

---@param stat "health" | "armor"
---@param amount number
---@param max? number @The max value you can reach
function AddToStat(stat, amount, max)
	if (not stats[stat]) then return end -- Make sure we can even process this stat
	if (max) then max = math.floor(max) end -- If we don't floor, it will just set the value to the Gta max when using the natives with a decimal

	-- The sum decides which way it rounds, a small loss can leave a larger gain positive
	local newVal = stats[stat] + amount
	local whole = newVal > 0.0 and math.floor(newVal) or math.ceil(newVal)

	stats[stat] = newVal - whole

	-- If the value is between -1.0 and 1.0, we can't process it and just leave it for now
	if (newVal < 1.0 and newVal > -1.0) then
		return
	end

	local ply = PlayerPedId()

	if (stat == "health") then
		local currHealth = GetEntityHealth(ply)

		-- If more than max, don't process it
		if (max and currHealth >= max) then
			stats[stat] = 0.0
			return
		end

		local newHealth = currHealth + whole

		-- If we provide a max, and we can still apply the new value, make sure that we don't exceed the set max
		if (max) then
			newHealth = math.min(newHealth, max)
		end

		SetEntityHealth(ply, newHealth)

		return
	elseif (stat == "armor") then
		local currArmor = GetPedArmour(ply)

		-- If more than max, don't process it
		if (max and currArmor >= max) then
			stats[stat] = 0.0
			return
		end

		local newArmor = currArmor + whole

		-- If we provide a max, and we can still apply the new value, make sure that we don't exceed the set max
		if (max) then
			newArmor = math.min(newArmor, max)
		end

		SetPedArmour(ply, newArmor)

		return
	end
end

exports("AddToStat", AddToStat)