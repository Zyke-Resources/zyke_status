-- Shipped defaults, change them in game with /effectcreator. What is saved there is kept in the database and wins over this file

-- Settings specifically for addiction
-- `addiction` is how addicted you are, below the threshold it drains by itself, at or above it you are addicted and it stays until treated
-- `value` is your satisfaction, it stays at 100.0 while you are not addicted and drains while you are, each use restores it
-- Treat an addiction by removing from it, ex. exports.zyke_status:RemoveFromStatus(plyId, {"addiction", "nicotine"}, 100.0)
Config.Status.addiction = {
    ["base"] = { -- Base value if nothing else is defined
        addiction = {
            drain = 36.0, -- Per hour while below the threshold, 36.0 clears 36.0 per hour
            threshold = 20.0,
            clearOnHeal = false, -- Clears the addiction on heals & revives, otherwise only the satisfaction is restored
        },
        value = {
            drain = 36.0, -- Per hour while addicted, 36.0 empties it in ~2.8 hours
            restore = 10.0, -- Satisfaction restored per point of addiction added, a use adding 3.0 addiction restores 30.0
        },
        -- Satisfaction thresholds, lower is worse
        effect = {
            {
                threshold = 60.0,
                notification = {value = "withdrawal1", play = "start"},
                needs = {stress = 35.0},
            },
            {
                threshold = 35.0,
                notification = {value = "withdrawal2", play = "start"},
                cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.1},
                shakyAim = {strength = 0.2},
                needs = {stress = 50.0},
                walkingStyle = "move_m@sad@a",
            },
            {
                threshold = 15.0,
                notification = {value = "withdrawal3", play = "start"},
                screenEffect = {value = "withdrawal", intensity = 0.5},
                cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.25},
                shakyAim = {strength = 0.45},
                needs = {stress = 75.0},
                blockSprinting = true,
            },
        },
    },
    ["thc"] = { -- Harder to get addicted, milder withdrawal
        addiction = {
            drain = 36.0,
            threshold = 30.0,
            clearOnHeal = false,
        },
        value = {
            drain = 28.8,
            restore = 10.0,
        },
        effect = {
            {
                threshold = 50.0,
                notification = {value = "withdrawal1", play = "start"},
            },
            {
                threshold = 20.0,
                notification = {value = "withdrawal2", play = "start"},
                needs = {stress = 35.0},
                walkingStyle = "move_m@sad@a",
            },
            {
                threshold = 5.0,
                notification = {value = "withdrawal3", play = "start"},
                screenEffect = {value = "withdrawal", intensity = 0.3},
                needs = {stress = 50.0},
            },
        },
    },
    ["nicotine"] = { -- Easy to get addicted, quick cravings with mild withdrawal
        addiction = {
            drain = 7.2,
            threshold = 15.0,
            clearOnHeal = false,
        },
        value = {
            drain = 72.0,
            restore = 10.0,
        },
        effect = {
            {
                threshold = 60.0,
                notification = {value = "withdrawal1", play = "start"},
                needs = {stress = 35.0},
            },
            {
                threshold = 30.0,
                notification = {value = "withdrawal2", play = "start"},
                cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.08},
                shakyAim = {strength = 0.15},
                needs = {stress = 50.0},
            },
            {
                threshold = 10.0,
                notification = {value = "withdrawal3", play = "start"},
                screenEffect = {value = "withdrawal", intensity = 0.4},
                cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.15},
                shakyAim = {strength = 0.3},
                needs = {stress = 65.0},
            },
        },
    },
    ["cocaine"] = { -- Strong cravings, the crash leaves you sluggish
        addiction = {
            drain = 14.4,
            threshold = 15.0,
            clearOnHeal = false,
        },
        value = {
            drain = 90.0,
            restore = 10.0,
        },
        effect = {
            {
                threshold = 60.0,
                notification = {value = "withdrawal1", play = "start"},
                needs = {stress = 40.0},
            },
            {
                threshold = 35.0,
                notification = {value = "withdrawal2", play = "start"},
                shakyAim = {strength = 0.25},
                needs = {stress = 60.0},
                walkingStyle = "move_m@sad@a",
                movementSpeed = 0.95,
            },
            {
                threshold = 15.0,
                notification = {value = "withdrawal3", play = "start"},
                screenEffect = {value = "withdrawal", intensity = 0.6},
                cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2},
                shakyAim = {strength = 0.5},
                needs = {stress = 85.0},
                movementSpeed = 0.9,
                blockSprinting = true,
            },
        },
    },
}