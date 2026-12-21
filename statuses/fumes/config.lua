-- Shipped defaults, change them in game with /effectcreator. What is saved there is kept in the database and wins over this file

-- Breathing in chemical fumes, such as at a lab station: coughing and stinging, watering eyes
-- Not a high, a drug's inhalant high is the high status. There is no damage and no body animation, so a player at work
-- keeps the station's clip while they cough
Config.Status.fumes = {
    ["base"] = {
        value = {
            -- Per hour 600.0 clears the lungs from full in 10 minutes of fresh air
            drain = 600.0,
        },
        effect = {
            {
                threshold = 10.0,
                notification = {value = "fumes1", play = "start"},
                screenEffect = {value = "fumes", intensity = 0.4},
                reaction = {
                    force = true,
                    sound = {
                        name = {
                            male = {"cough_m1.wav", "cough_m2.ogg", "cough_m3.ogg", "cough_m4.ogg", "cough_m5.ogg"},
                            female = {"cough_f1.wav", "cough_f2.wav", "cough_f3.wav", "cough_f4.wav", "cough_f5.wav", "cough_f6.wav"},
                        },
                        volume = 0.35,
                        distance = 8.0,
                    },
                    loop = {delay = {15000, 35000}},
                },
            },
            {
                threshold = 35.0,
                notification = {value = "fumes2", play = "start"},
                screenEffect = {value = "fumes", intensity = 0.7},
                blurryVision = true,
                shakyAim = {strength = 0.2},
            },
            {
                threshold = 65.0,
                notification = {value = "fumes3", play = "start"},
                screenEffect = {value = "fumes", intensity = 1.0},
                cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2},
                blurryVision = true,
                blockSprinting = true,
                shakyAim = {strength = 0.45},
                swerve = {strength = 0.3},
            },
        },
    }
}