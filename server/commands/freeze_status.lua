-- We first check if you are registering this command already to avoid overwriting it
-- Do note that if you register this command after it, it will overwrite us
-- We do catch all the standard events to make sure that it works with most servers

local cmdArray = GetFreeCommandNames(Config.Settings.commands.freezeStatus)

if (#cmdArray > 0) then
	---@param plyId PlayerId -- Invoker
	---@param args string[]
	Z.registerCommand(cmdArray, function(plyId, args)
		local isInvokerServer = plyId == 0
		local targetId, failReason = ParseCommandTarget(plyId, args)

		if (failReason) then
			if (isInvokerServer) then
				print("Failed to execute command, reason:", T(failReason))
			else
				Z.notify(plyId, failReason)
			end

			return
		end

		if (not targetId) then return end

		if (targetId == 0) then
			if (isInvokerServer) then
				print(T("noServerFreeze"))
			else
				Z.notify(plyId, "noServerFreeze")
			end

			return
		end

		-- Check if player is already frozen, toggle accordingly
		local isFrozen = RestorePlayerFreezeStatus(targetId)

		if (isFrozen) then
			UnfreezeStatus(targetId)

			if (isInvokerServer) then
				print("Player's status has been unfrozen.")
			else
				Z.notify(plyId, "playerStatusUnfrozen")
			end
		else
			FreezeStatus(targetId)

			if (isInvokerServer) then
				print("Player's status has been frozen.")
			else
				Z.notify(plyId, "playerStatusFrozen")
			end
		end
	end, "Freeze/unfreeze a target's status updates", {
		{"target", "Target id, me or empty for self"},
	}, {
		permission = Config.Settings.commands.freezeStatus.permission,
		errorMsg = "noPermission"
	})
end