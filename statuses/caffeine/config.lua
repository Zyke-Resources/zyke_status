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
            {threshold = 20.0, movementSpeed = 1.1, needs = {thirst = 15.0}},
            {threshold = 30.0, movementSpeed = 1.15, cameraShaking = {value = "HAND_SHAKE", intensity = 0.06}, shakyAim = {strength = 0.18}, needs = {thirst = 25.0, stress = 35.0}},
            {threshold = 40.0, movementSpeed = 1.2, damage = 1, cameraShaking = {value = "HAND_SHAKE", intensity = 0.14}, shakyAim = {strength = 0.35}, needs = {thirst = 40.0, stress = 55.0}},
            {threshold = 50.0, movementSpeed = 1.3, damage = 2, cameraShaking = {value = "HAND_SHAKE", intensity = 0.22}, shakyAim = {strength = 0.55}, needs = {thirst = 55.0, stress = 75.0}},
        },
    }
}