return {
    ["noPermission"] = {msg = "Du har inte behörighet att göra detta.", type = "error"},
    ["noSelfIdentifier"] = {msg = "Kunde inte hitta din karaktärs identifierare.", type = "error"},
    ["noTargetIdentifier"] = {msg = "Kunde inte hitta karaktärens identifierare.", type = "error"},
    ["invalidTargetId"] = {msg = "Ogiltigt mål-ID.", type = "error"},
    ["playerHealed"] = {msg = "Spelaren har blivit botad.", type = "success"},
    ["noServerHeal"] = {msg = "Du kan inte bota servern.", type = "error"},
    ["playerStatusFrozen"] = {msg = "Spelarens status har frysts.", type = "success"},
    ["playerStatusUnfrozen"] = {msg = "Spelarens status har tinats.", type = "success"},
    ["noServerFreeze"] = {msg = "Du kan inte frysa servern.", type = "error"},
    ["statusesReset"] = {msg = "Alla spelarens statusvärden har återställts.", type = "success"},

    ["stress1"] = {msg = "Du känner dig lite stressad.", type = "info"},
    ["stress2"] = {msg = "Du känner dig ganska stressad.", type = "error"},
    ["stress3"] = {msg = "Du känner dig väldigt stressad.", type = "error"},
    ["stress4"] = {msg = "Du känner dig extremt stressad.", type = "error"},
    ["stress5"] = {msg = "Du känner dig kritiskt stressad.", type = "error"},
    ["stressRelieved"] = {msg = "Du känner dig lite lugnare.", type = "success"},
    ["stressLevel"] = {msg = "Din stressnivå är %s%%.", type = "info"},
    ["checkStressHelp"] = "Kolla din nuvarande stressnivå",

    ["hunger1"] = {msg = "Din mage börjar kurra.", type = "info"},
    ["hunger2"] = {msg = "Du är väldigt hungrig.", type = "error"},
    ["hunger3"] = {msg = "Du svälter.", type = "error"},
    ["hunger4"] = {msg = "Du håller på att dö av svält.", type = "error"},

    ["withdrawal1"] = {msg = "Du börjar känna ett sug.", type = "info"},
    ["withdrawal2"] = {msg = "Suget blir svårt att ignorera.", type = "error"},
    ["withdrawal3"] = {msg = "Du har abstinens.", type = "error"},

    ["cold1"] = {msg = "Du börjar frysa.", type = "info"},
    ["cold2"] = {msg = "Du huttrar av kylan.", type = "error"},
    ["cold3"] = {msg = "Du fryser ordentligt.", type = "error"},
    ["cold4"] = {msg = "Kroppen domnar av kylan.", type = "error"},
    ["cold5"] = {msg = "Du håller på att frysa ihjäl.", type = "error"},
    ["coldRelieved"] = {msg = "Du känner dig lite varmare.", type = "success"},

    ["poisoning1"] = {msg = "Det vänder sig i magen.", type = "info"},
    ["poisoning2"] = {msg = "Du mår illa.", type = "error"},
    ["poisoning3"] = {msg = "Du känner dig svårt förgiftad.", type = "error"},
    ["poisoning4"] = {msg = "Kroppen håller på att ge upp av giftet.", type = "error"},

    ["fumes1"] = {msg = "Ångorna svider i halsen.", type = "info"},
    ["fumes2"] = {msg = "Ögonen tåras av ångorna.", type = "error"},
    ["fumes3"] = {msg = "Du kvävs av ångorna.", type = "error"},

    -- Dev command stuff
    ["invalidAmount"] = {msg = "Ogiltigt belopp.", type = "error"},
    ["incorrectAction"] = {msg = "Felaktig åtgärdsinmatning", type = "error"},
    ["statusSaved"] = {msg = "Status har sparats i databasen.", type = "success"},
}