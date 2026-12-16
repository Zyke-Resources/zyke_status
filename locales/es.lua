return {
    ["noPermission"] = {msg = "No tienes permiso para hacer esto.", type = "error"},
    ["noSelfIdentifier"] = {msg = "No se pudo encontrar el identificador de tu personaje.", type = "error"},
    ["noTargetIdentifier"] = {msg = "No se pudo encontrar el identificador del personaje.", type = "error"},
    ["invalidTargetId"] = {msg = "ID de objetivo no válido.", type = "error"},
    ["playerHealed"] = {msg = "El jugador ha sido curado.", type = "success"},
    ["noServerHeal"] = {msg = "No puedes curar al servidor.", type = "error"},
    ["playerStatusFrozen"] = {msg = "El estado del jugador ha sido congelado.", type = "success"},
    ["playerStatusUnfrozen"] = {msg = "El estado del jugador ha sido descongelado.", type = "success"},
    ["noServerFreeze"] = {msg = "No puedes congelar al servidor.", type = "error"},
    ["statusesReset"] = {msg = "Se han restablecido todos los estados del jugador.", type = "success"},

    ["stress1"] = {msg = "Te sientes un poco estresado.", type = "info"},
    ["stress2"] = {msg = "Te sientes bastante estresado.", type = "error"},
    ["stress3"] = {msg = "Te sientes muy estresado.", type = "error"},
    ["stress4"] = {msg = "Te sientes extremadamente estresado.", type = "error"},
    ["stress5"] = {msg = "Te sientes críticamente estresado.", type = "error"},
    ["stressRelieved"] = {msg = "Te sientes un poco más tranquilo.", type = "success"},
    ["stressLevel"] = {msg = "Tu nivel de estrés es del %s%%.", type = "info"},
    ["checkStressHelp"] = "Consulta tu nivel de estrés actual",

    ["hunger1"] = {msg = "Tu estómago empieza a rugir.", type = "info"},
    ["hunger2"] = {msg = "Sientes mucha hambre.", type = "error"},
    ["hunger3"] = {msg = "Te estás muriendo de hambre.", type = "error"},
    ["hunger4"] = {msg = "Estás al borde de la muerte por inanición.", type = "error"},

    ["withdrawal1"] = {msg = "Empiezas a sentir ansias.", type = "info"},
    ["withdrawal2"] = {msg = "Cada vez te cuesta más ignorar las ansias.", type = "error"},
    ["withdrawal3"] = {msg = "Estás sufriendo el síndrome de abstinencia.", type = "error"},

    ["cold1"] = {msg = "Empiezas a tener frío.", type = "info"},
    ["cold2"] = {msg = "Estás temblando de frío.", type = "error"},
    ["cold3"] = {msg = "Te estás congelando.", type = "error"},
    ["cold4"] = {msg = "Tu cuerpo se entumece por el frío.", type = "error"},
    ["cold5"] = {msg = "Te estás muriendo de frío.", type = "error"},
    ["coldRelieved"] = {msg = "Entras un poco en calor.", type = "success"},

    ["poisoning1"] = {msg = "Se te revuelve el estómago.", type = "info"},
    ["poisoning2"] = {msg = "Tienes náuseas.", type = "error"},
    ["poisoning3"] = {msg = "Te sientes gravemente envenenado.", type = "error"},
    ["poisoning4"] = {msg = "Tu cuerpo está cediendo al veneno.", type = "error"},

    ["fumes1"] = {msg = "Los vapores te queman la garganta.", type = "info"},
    ["fumes2"] = {msg = "Te lloran los ojos por los vapores.", type = "error"},
    ["fumes3"] = {msg = "Te estás ahogando con los vapores.", type = "error"},

    -- Dev command stuff
    ["invalidAmount"] = {msg = "Cantidad no válida.", type = "error"},
    ["incorrectAction"] = {msg = "Entrada de acción incorrecta", type = "error"},
    ["statusSaved"] = {msg = "El estado ha sido guardado en la base de datos.", type = "success"},
}