return {
    ["noPermission"] = {msg = "K tomuto nemáte oprávnění.", type = "error"},
    ["noSelfIdentifier"] = {msg = "Nepodařilo se najít identifikátor vaší postavy.", type = "error"},
    ["noTargetIdentifier"] = {msg = "Nepodařilo se najít identifikátor postavy.", type = "error"},
    ["invalidTargetId"] = {msg = "Neplatné ID cíle.", type = "error"},
    ["playerHealed"] = {msg = "Hráč byl vyléčen.", type = "success"},
    ["noServerHeal"] = {msg = "Server nelze léčit.", type = "error"},
    ["playerStatusFrozen"] = {msg = "Stav hráče byl zmrazen.", type = "success"},
    ["playerStatusUnfrozen"] = {msg = "Stav hráče byl rozmrazen.", type = "success"},
    ["noServerFreeze"] = {msg = "Server nelze zmrazit.", type = "error"},
    ["statusesReset"] = {msg = "Všechny stavy hráče byly resetovány.", type = "success"},

    ["stress1"] = {msg = "Cítíte se trochu ve stresu.", type = "info"},
    ["stress2"] = {msg = "Cítíte se dost ve stresu.", type = "error"},
    ["stress3"] = {msg = "Cítíte se velmi ve stresu.", type = "error"},
    ["stress4"] = {msg = "Cítíte se extrémně ve stresu.", type = "error"},
    ["stress5"] = {msg = "Cítíte se kriticky ve stresu.", type = "error"},
    ["stressRelieved"] = {msg = "Cítíte se o něco klidněji.", type = "success"},
    ["stressLevel"] = {msg = "Vaše úroveň stresu je %s%%.", type = "info"},
    ["checkStressHelp"] = "Zobrazí vaši aktuální úroveň stresu",

    ["hunger1"] = {msg = "Žaludek vám začíná kručet.", type = "info"},
    ["hunger2"] = {msg = "Cítíte velký hlad.", type = "error"},
    ["hunger3"] = {msg = "Hladovíte.", type = "error"},
    ["hunger4"] = {msg = "Umíráte hlady.", type = "error"},

    ["withdrawal1"] = {msg = "Začínáte pociťovat silnou touhu.", type = "info"},
    ["withdrawal2"] = {msg = "Vaši touhu je čím dál těžší ignorovat.", type = "error"},
    ["withdrawal3"] = {msg = "Trpíte abstinenčními příznaky.", type = "error"},

    ["cold1"] = {msg = "Začíná vám být zima.", type = "info"},
    ["cold2"] = {msg = "Třesete se zimou.", type = "error"},
    ["cold3"] = {msg = "Mrznete.", type = "error"},
    ["cold4"] = {msg = "Tělo vám zimou ztrácí cit.", type = "error"},
    ["cold5"] = {msg = "Umrzáte.", type = "error"},
    ["coldRelieved"] = {msg = "Je vám o něco tepleji.", type = "success"},

    ["poisoning1"] = {msg = "Zvedá se ti žaludek.", type = "info"},
    ["poisoning2"] = {msg = "Je ti zle od žaludku.", type = "error"},
    ["poisoning3"] = {msg = "Cítíš se vážně otrávený.", type = "error"},
    ["poisoning4"] = {msg = "Tvé tělo pod jedem selhává.", type = "error"},

    ["fumes1"] = {msg = "Výpary tě pálí v krku.", type = "info"},
    ["fumes2"] = {msg = "Z výparů ti slzí oči.", type = "error"},
    ["fumes3"] = {msg = "Dusíš se výpary.", type = "error"},

    -- Dev command stuff
    ["invalidAmount"] = {msg = "Neplatná částka.", type = "error"},
    ["incorrectAction"] = {msg = "Nesprávný vstup akce", type = "error"},
    ["statusSaved"] = {msg = "Stav byl uložen do databáze.", type = "success"},
}