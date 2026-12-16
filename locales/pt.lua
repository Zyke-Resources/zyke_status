return {
    ["noPermission"] = {msg = "Não tens permissão para fazer isto.", type = "error"},
    ["noSelfIdentifier"] = {msg = "Não foi possível encontrar o identificador da tua personagem.", type = "error"},
    ["noTargetIdentifier"] = {msg = "Não foi possível encontrar o identificador da personagem.", type = "error"},
    ["invalidTargetId"] = {msg = "ID de alvo inválido.", type = "error"},
    ["playerHealed"] = {msg = "O jogador foi curado.", type = "success"},
    ["noServerHeal"] = {msg = "Não podes curar o servidor.", type = "error"},
    ["playerStatusFrozen"] = {msg = "O estado do jogador foi congelado.", type = "success"},
    ["playerStatusUnfrozen"] = {msg = "O estado do jogador foi descongelado.", type = "success"},
    ["noServerFreeze"] = {msg = "Não podes congelar o servidor.", type = "error"},
    ["statusesReset"] = {msg = "Todos os estados do jogador foram repostos.", type = "success"},

    ["stress1"] = {msg = "Sentes-te um pouco stressado.", type = "info"},
    ["stress2"] = {msg = "Sentes-te bastante stressado.", type = "error"},
    ["stress3"] = {msg = "Sentes-te muito stressado.", type = "error"},
    ["stress4"] = {msg = "Sentes-te extremamente stressado.", type = "error"},
    ["stress5"] = {msg = "Sentes-te criticamente stressado.", type = "error"},
    ["stressRelieved"] = {msg = "Sentes-te um pouco mais calmo.", type = "success"},
    ["stressLevel"] = {msg = "O teu nível de stress é de %s%%.", type = "info"},
    ["checkStressHelp"] = "Verifica o teu nível de stress atual",

    ["hunger1"] = {msg = "O teu estômago começa a roncar.", type = "info"},
    ["hunger2"] = {msg = "Estás com muita fome.", type = "error"},
    ["hunger3"] = {msg = "Estás a morrer de fome.", type = "error"},
    ["hunger4"] = {msg = "Estás à beira da morte por fome.", type = "error"},

    ["withdrawal1"] = {msg = "Começas a sentir uma vontade intensa.", type = "info"},
    ["withdrawal2"] = {msg = "A vontade está a ficar difícil de ignorar.", type = "error"},
    ["withdrawal3"] = {msg = "Estás com sintomas de abstinência.", type = "error"},

    ["cold1"] = {msg = "Começas a sentir frio.", type = "info"},
    ["cold2"] = {msg = "Estás a tremer de frio.", type = "error"},
    ["cold3"] = {msg = "Estás a congelar.", type = "error"},
    ["cold4"] = {msg = "O teu corpo está a ficar dormente com o frio.", type = "error"},
    ["cold5"] = {msg = "Estás a morrer de frio.", type = "error"},
    ["coldRelieved"] = {msg = "Sentes-te um pouco mais quente.", type = "success"},

    ["poisoning1"] = {msg = "O teu estômago está às voltas.", type = "info"},
    ["poisoning2"] = {msg = "Estás enjoado.", type = "error"},
    ["poisoning3"] = {msg = "Sentes-te gravemente envenenado.", type = "error"},
    ["poisoning4"] = {msg = "O teu corpo está a ceder ao veneno.", type = "error"},

    ["fumes1"] = {msg = "Os vapores ardem-te na garganta.", type = "info"},
    ["fumes2"] = {msg = "Os teus olhos lacrimejam com os vapores.", type = "error"},
    ["fumes3"] = {msg = "Estás a sufocar com os vapores.", type = "error"},

    -- Dev command stuff
    ["invalidAmount"] = {msg = "Quantia inválida.", type = "error"},
    ["incorrectAction"] = {msg = "Entrada de ação incorreta", type = "error"},
    ["statusSaved"] = {msg = "O estado foi guardado na base de dados.", type = "success"},
}