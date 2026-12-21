-- Shipped defaults, change them in game with /effectcreator. What is saved there is kept in the database and wins over this file

-- Food or mushroom poisoning: nausea and vomiting first, then blurred sight, shaking and heavy legs
-- There is no damage on purpose, whatever poisons the player (such as zyke_mushrooms) deals its own
Config.Status.poisoning = {
    ["base"] = {
        value = {
            -- Per hour 360.0 clears a full poisoning in ~17 minutes
            drain = 360.0,
        },
        effect = {
            {
                threshold = 5.0,
                notification = {value = "poisoning1", play = "start"},
                screenEffect = {value = "poisoned", intensity = 0.4},
            },
            {
                threshold = 20.0,
                notification = {value = "poisoning2", play = "start"},
                screenEffect = {value = "poisoned", intensity = 0.7},
                stumble = 0.1,
                shakyAim = {strength = 0.2},
                needs = {thirst = 40.0},
                -- Throws up once, then again every 50-100 seconds while poisoned, the clip carries its own retching sounds
                -- force keeps it queued when a dose skips past this threshold
                reaction = {
                    force = true,
                    animation = {dict = "anim@scripted@freemode@throw_up_toilet@male@", clip = "vomit", flag = 0, stop = 7000, onFoot = true},
                    loop = {delay = {50000, 100000}},
                },
            },
            {
                threshold = 45.0,
                notification = {value = "poisoning3", play = "start"},
                screenEffect = {value = "poisoned", intensity = 1.0},
                cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.25},
                blurryVision = true,
                -- Stays for the thresholds above, the highest movementSpeed of all active effects wins
                movementSpeed = 0.8,
                blockSprinting = true,
                stumble = 0.15,
                shakyAim = {strength = 0.45},
                swerve = {strength = 0.35},
                needs = {thirst = 70.0, stress = 45.0},
            },
            {
                threshold = 70.0,
                notification = {value = "poisoning4", play = "start"},
                screenEffect = {value = "deadman", intensity = 0.8},
                cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.45},
                blurryVision = true,
                blockSprinting = true,
                blockJumping = true,
                stumble = 0.2,
                shakyAim = {strength = 0.7},
                swerve = {strength = 0.6},
                needs = {thirst = 100.0, stress = 65.0},
            },
        },
    }
}