return {
    ["noPermission"] = {msg = "You don't have permission to do this.", type = "error"},
    ["noSelfIdentifier"] = {msg = "Could not find your character identifier.", type = "error"},
    ["noTargetIdentifier"] = {msg = "Could not find character identifier.", type = "error"},
    ["invalidTargetId"] = {msg = "Your target id was invalid.", type = "error"},
    ["playerHealed"] = {msg = "Player has been healed.", type = "success"},
    ["noServerHeal"] = {msg = "You can not heal the server.", type = "error"},
    ["playerStatusFrozen"] = {msg = "Player's status has been frozen.", type = "success"},
    ["playerStatusUnfrozen"] = {msg = "Player's status has been unfrozen.", type = "success"},
    ["noServerFreeze"] = {msg = "You can not freeze the server.", type = "error"},
    ["statusesReset"] = {msg = "All statuses for the player have been reset.", type = "success"},

    ["stress1"] = {msg = "You are feeling a bit stressed.", type = "info"},
    ["stress2"] = {msg = "You are feeling quite stressed.", type = "error"},
    ["stress3"] = {msg = "You are feeling very stressed.", type = "error"},
    ["stress4"] = {msg = "You are feeling extremely stressed.", type = "error"},
    ["stress5"] = {msg = "You are feeling critically stressed.", type = "error"},
    ["stressRelieved"] = {msg = "You feel a bit calmer.", type = "success"},
    ["stressLevel"] = {msg = "Your stress level is %s%%.", type = "info"},
    ["checkStressHelp"] = "Check your current stress level",

    ["hunger1"] = {msg = "Your stomach is starting to growl.", type = "info"},
    ["hunger2"] = {msg = "You are feeling very hungry.", type = "error"},
    ["hunger3"] = {msg = "You are starving.", type = "error"},
    ["hunger4"] = {msg = "You are dying of starvation.", type = "error"},

    ["withdrawal1"] = {msg = "You feel a craving coming on.", type = "info"},
    ["withdrawal2"] = {msg = "Your cravings are getting hard to ignore.", type = "error"},
    ["withdrawal3"] = {msg = "You are going through withdrawal.", type = "error"},

    ["cold1"] = {msg = "You are starting to feel cold.", type = "info"},
    ["cold2"] = {msg = "You are shivering from the cold.", type = "error"},
    ["cold3"] = {msg = "You are freezing.", type = "error"},
    ["cold4"] = {msg = "Your body is going numb from the cold.", type = "error"},
    ["cold5"] = {msg = "You are freezing to death.", type = "error"},
    ["coldRelieved"] = {msg = "You feel a bit warmer.", type = "success"},

    ["poisoning1"] = {msg = "Your stomach is turning.", type = "info"},
    ["poisoning2"] = {msg = "You feel sick to your stomach.", type = "error"},
    ["poisoning3"] = {msg = "You feel badly poisoned.", type = "error"},
    ["poisoning4"] = {msg = "Your body is giving out from the poison.", type = "error"},

    ["fumes1"] = {msg = "The fumes sting your throat.", type = "info"},
    ["fumes2"] = {msg = "Your eyes are watering from the fumes.", type = "error"},
    ["fumes3"] = {msg = "You are choking on the fumes.", type = "error"},

    -- Dev command stuff
    ["invalidAmount"] = {msg = "Invalid amount.", type = "error"},
    ["incorrectAction"] = {msg = "Incorrect action input", type = "error"},
    ["statusSaved"] = {msg = "Status has been saved to database.", type = "success"},
}