return {
    ["noPermission"] = {msg = "Du hast keine Berechtigung dafür.", type = "error"},
    ["noSelfIdentifier"] = {msg = "Deine Charakter-ID konnte nicht gefunden werden.", type = "error"},
    ["noTargetIdentifier"] = {msg = "Die Charakter-ID konnte nicht gefunden werden.", type = "error"},
    ["invalidTargetId"] = {msg = "Ungültige Ziel-ID.", type = "error"},
    ["playerHealed"] = {msg = "Spieler wurde geheilt.", type = "success"},
    ["noServerHeal"] = {msg = "Du kannst den Server nicht heilen.", type = "error"},
    ["playerStatusFrozen"] = {msg = "Spielerstatus wurde eingefroren.", type = "success"},
    ["playerStatusUnfrozen"] = {msg = "Spielerstatus wurde aufgetaut.", type = "success"},
    ["noServerFreeze"] = {msg = "Du kannst den Server nicht einfrieren.", type = "error"},
    ["statusesReset"] = {msg = "Alle Statuswerte des Spielers wurden zurückgesetzt.", type = "success"},

    ["stress1"] = {msg = "Du fühlst dich etwas gestresst.", type = "info"},
    ["stress2"] = {msg = "Du fühlst dich ziemlich gestresst.", type = "error"},
    ["stress3"] = {msg = "Du fühlst dich sehr gestresst.", type = "error"},
    ["stress4"] = {msg = "Du fühlst dich extrem gestresst.", type = "error"},
    ["stress5"] = {msg = "Du fühlst dich kritisch gestresst.", type = "error"},
    ["stressRelieved"] = {msg = "Du fühlst dich etwas ruhiger.", type = "success"},
    ["stressLevel"] = {msg = "Dein Stresslevel liegt bei %s%%.", type = "info"},
    ["checkStressHelp"] = "Zeigt dein aktuelles Stresslevel an",

    ["hunger1"] = {msg = "Dein Magen beginnt zu knurren.", type = "info"},
    ["hunger2"] = {msg = "Du hast großen Hunger.", type = "error"},
    ["hunger3"] = {msg = "Du verhungerst.", type = "error"},
    ["hunger4"] = {msg = "Du stirbst vor Hunger.", type = "error"},

    ["withdrawal1"] = {msg = "Du spürst, wie ein Verlangen aufkommt.", type = "info"},
    ["withdrawal2"] = {msg = "Dein Verlangen lässt sich kaum noch ignorieren.", type = "error"},
    ["withdrawal3"] = {msg = "Du hast Entzugserscheinungen.", type = "error"},

    ["cold1"] = {msg = "Dir wird langsam kalt.", type = "info"},
    ["cold2"] = {msg = "Du zitterst vor Kälte.", type = "error"},
    ["cold3"] = {msg = "Du frierst erbärmlich.", type = "error"},
    ["cold4"] = {msg = "Dein Körper wird taub vor Kälte.", type = "error"},
    ["cold5"] = {msg = "Du erfrierst.", type = "error"},
    ["coldRelieved"] = {msg = "Dir ist wieder etwas wärmer.", type = "success"},

    ["poisoning1"] = {msg = "Dir dreht sich der Magen um.", type = "info"},
    ["poisoning2"] = {msg = "Dir ist speiübel.", type = "error"},
    ["poisoning3"] = {msg = "Du fühlst dich schwer vergiftet.", type = "error"},
    ["poisoning4"] = {msg = "Dein Körper gibt unter dem Gift nach.", type = "error"},

    ["fumes1"] = {msg = "Die Dämpfe brennen dir im Hals.", type = "info"},
    ["fumes2"] = {msg = "Deine Augen tränen von den Dämpfen.", type = "error"},
    ["fumes3"] = {msg = "Du erstickst fast an den Dämpfen.", type = "error"},

    -- Dev command stuff
    ["invalidAmount"] = {msg = "Ungültiger Betrag.", type = "error"},
    ["incorrectAction"] = {msg = "Falsche Aktionseingabe", type = "error"},
    ["statusSaved"] = {msg = "Status wurde in der Datenbank gespeichert.", type = "success"},
}