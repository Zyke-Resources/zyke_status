-- Shipped defaults, change them in game with /effectcreator. What is saved there is kept in the database and wins over this file
Config.Status.caffeine = {
    ["base"] = {
        value = {
            -- Per hour 180.0 takes 20 seconds to drain 1%, which is ~33 minutes for 100%
            drain = 180.0
        },
        visual = {preset = "caffeine", from = 5.0, full = 100.0, power = 1.0},
        effect = {
            {threshold = 5.00, movementSpeed = 1.05},
            {threshold = 10.0, movementSpeed = 1.08},
            {threshold = 20.0, movementSpeed = 1.1},
            {threshold = 30.0, movementSpeed = 1.15, cameraShaking = {value = "HAND_SHAKE", intensity = 0.06}},
            {threshold = 40.0, movementSpeed = 1.2, damage = 1, cameraShaking = {value = "HAND_SHAKE", intensity = 0.14}},
            {threshold = 50.0, movementSpeed = 1.3, damage = 2, cameraShaking = {value = "HAND_SHAKE", intensity = 0.22}},
        },
    }
}