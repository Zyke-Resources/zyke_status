return {
    ["noPermission"] = {msg = "Vous n'avez pas la permission de faire cela.", type = "error"},
    ["noSelfIdentifier"] = {msg = "Impossible de trouver l'identifiant de votre personnage.", type = "error"},
    ["noTargetIdentifier"] = {msg = "Impossible de trouver l'identifiant du personnage.", type = "error"},
    ["invalidTargetId"] = {msg = "ID cible invalide.", type = "error"},
    ["playerHealed"] = {msg = "Le joueur a été soigné.", type = "success"},
    ["noServerHeal"] = {msg = "Vous ne pouvez pas soigner le serveur.", type = "error"},
    ["playerStatusFrozen"] = {msg = "Le statut du joueur a été gelé.", type = "success"},
    ["playerStatusUnfrozen"] = {msg = "Le statut du joueur a été dégelé.", type = "success"},
    ["noServerFreeze"] = {msg = "Vous ne pouvez pas geler le serveur.", type = "error"},
    ["statusesReset"] = {msg = "Tous les statuts du joueur ont été réinitialisés.", type = "success"},

    ["stress1"] = {msg = "Vous vous sentez un peu stressé.", type = "info"},
    ["stress2"] = {msg = "Vous vous sentez assez stressé.", type = "error"},
    ["stress3"] = {msg = "Vous vous sentez très stressé.", type = "error"},
    ["stress4"] = {msg = "Vous vous sentez extrêmement stressé.", type = "error"},
    ["stress5"] = {msg = "Vous êtes dans un état de stress critique.", type = "error"},
    ["stressRelieved"] = {msg = "Vous vous sentez un peu plus calme.", type = "success"},
    ["stressLevel"] = {msg = "Votre niveau de stress est de %s%%.", type = "info"},
    ["checkStressHelp"] = "Afficher votre niveau de stress actuel",

    ["hunger1"] = {msg = "Votre estomac commence à gargouiller.", type = "info"},
    ["hunger2"] = {msg = "Vous avez très faim.", type = "error"},
    ["hunger3"] = {msg = "Vous mourez de faim.", type = "error"},
    ["hunger4"] = {msg = "Vous êtes en train de mourir de famine.", type = "error"},

    ["withdrawal1"] = {msg = "Vous sentez une envie monter.", type = "info"},
    ["withdrawal2"] = {msg = "Votre manque devient difficile à ignorer.", type = "error"},
    ["withdrawal3"] = {msg = "Vous êtes en état de manque.", type = "error"},

    ["cold1"] = {msg = "Vous commencez à avoir froid.", type = "info"},
    ["cold2"] = {msg = "Vous grelottez de froid.", type = "error"},
    ["cold3"] = {msg = "Le froid vous transperce.", type = "error"},
    ["cold4"] = {msg = "Votre corps s'engourdit à cause du froid.", type = "error"},
    ["cold5"] = {msg = "Vous êtes en train de mourir de froid.", type = "error"},
    ["coldRelieved"] = {msg = "Vous vous réchauffez un peu.", type = "success"},

    ["poisoning1"] = {msg = "Vous avez l'estomac retourné.", type = "info"},
    ["poisoning2"] = {msg = "Vous avez la nausée.", type = "error"},
    ["poisoning3"] = {msg = "Vous vous sentez gravement empoisonné.", type = "error"},
    ["poisoning4"] = {msg = "Votre corps lâche sous l'effet du poison.", type = "error"},

    ["fumes1"] = {msg = "Les vapeurs vous brûlent la gorge.", type = "info"},
    ["fumes2"] = {msg = "Les vapeurs vous font pleurer les yeux.", type = "error"},
    ["fumes3"] = {msg = "Vous vous étouffez avec les vapeurs.", type = "error"},

    -- Dev command stuff
    ["invalidAmount"] = {msg = "Montant invalide.", type = "error"},
    ["incorrectAction"] = {msg = "Action incorrecte", type = "error"},
    ["statusSaved"] = {msg = "Le statut a été sauvegardé dans la base de données.", type = "success"},
}