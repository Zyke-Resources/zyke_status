-- Shipped defaults, change them in game with /effectcreator. What is saved there is kept in the database and wins over this file
Config.Status.stress = {
    ["base"] = {
        value = {
            -- Per hour 25.0 calms you down from 100% in ~4 hours
            drain = 25.0,
        },
        -- Notifies the player when something lowers their stress, such as a vape, an item or the hud:server:RelieveStress event
        -- The passive drain over time never notifies, remove this block to disable it
        decrease = {
            notification = {value = "stressRelieved"}, -- Same format as the threshold notifications below
            minAmount = 1.0, -- Smallest drop that notifies
            cooldown = 15, -- Seconds between notifications, so a vape session does not notify on every hit
        },
        -- Gradually impair vision with a blurry & saturating screen effect with some camera shaking
        -- The first few thresholds are manageable, you'll see that you are getting some effects but won't affect gameplay
        -- When you reach roughly the mid-point of the maximum threshold, it'll really kick off and restrict you
        -- You can adjust this as needed, current lows shows some imparment with highs really messing with you
        effect = {
            {
                threshold = 10.0,
                screenEffect = {value = "stress", intensity = 0.1},
                cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.05},
                notification = {value = "stress1", play = "start"}
            },
            {
                threshold = 20.0,
                screenEffect = {value = "stress", intensity = 0.3},
                cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.1},
                shakyAim = {strength = 0.12},
                notification = {value = "stress2", play = "start"}
            },
            {
                threshold = 30.0,
                screenEffect = {value = "stress", intensity = 0.5},
                cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2},
                shakyAim = {strength = 0.28},
                notification = {value = "stress3", play = "start"}
            },
            {
                threshold = 50.0,
                screenEffect = {value = "stress", intensity = 0.8},
                cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.8},
                shakyAim = {strength = 0.45},
                notification = {value = "stress4", play = "start"}
            },
            {
                threshold = 70.0,
                screenEffect = {value = "stress", intensity = 1.5},
                cameraShaking = {value = "DRUNK_SHAKE", intensity = 1.5},
                shakyAim = {strength = 0.65},
                notification = {value = "stress5", play = "start"}
                -- notification = {value = "You are feeling critically stressed.", type = "warning", play = "start"} -- We also allow direct notification messages without any translations
            },
        }
    }
}