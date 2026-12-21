QueriesExecuted = false

local queries = {
	[[
		CREATE TABLE IF NOT EXISTS `zyke_status` (
			`identifier` VARCHAR(255) NOT NULL,
			`data` MEDIUMTEXT NOT NULL DEFAULT "{}",
			`direct_effects` MEDIUMTEXT NOT NULL DEFAULT "{}",
			`frozen` BOOLEAN NOT NULL DEFAULT FALSE,
			`dose_log` TEXT NULL,
			`queued_doses` TEXT NULL,
			UNIQUE (`identifier`)
		);
	]]
}

local totalQueries = #queries
for i = 1, #queries do
	MySQL.query.await(queries[i])
	Z.debug("^3Executed query: " .. i .. "/" .. totalQueries .. ".^7")
end

-- Tables created before a column was added lack it, MySQL has no ADD COLUMN IF NOT EXISTS
---@param name string
---@param addQuery string
local function ensureColumn(name, addQuery)
	local hasColumn = MySQL.scalar.await("SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'zyke_status' AND COLUMN_NAME = ?", {name}) > 0
	if (hasColumn) then return end

	MySQL.query.await(addQuery)
	Z.debug("^3Added " .. name .. " column to zyke_status.^7")
end

ensureColumn("frozen", "ALTER TABLE `zyke_status` ADD COLUMN `frozen` BOOLEAN NOT NULL DEFAULT FALSE")
ensureColumn("dose_log", "ALTER TABLE `zyke_status` ADD COLUMN `dose_log` TEXT NULL")
ensureColumn("queued_doses", "ALTER TABLE `zyke_status` ADD COLUMN `queued_doses` TEXT NULL")

Z.debug("^2Database initialized successfully.^7")

QueriesExecuted = true