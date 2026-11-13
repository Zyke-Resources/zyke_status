local cmdArray = GetFreeCommandNames(Config.Settings.commands.checkStress)

-- Registered again on a language change, so the chat suggestion follows the player's language
local function registerCheckStressCommand()
    Z.registerCommand(cmdArray, function()
        if (not Cache.statuses) then return end

        Z.notify("stressLevel", math.floor(GetRawStatus({"stress", "stress"}).value + 0.5))
    end, T("checkStressHelp"))
end

if (#cmdArray > 0) then
    registerCheckStressCommand()
    Z.onLanguageChange(registerCheckStressCommand)
end