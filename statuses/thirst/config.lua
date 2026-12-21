-- Shipped defaults, change them in game with /effectcreator. What is saved there is kept in the database and wins over this file
Config.Status.thirst = {
    ["base"] = {
        value = {
            -- Per hour 36.0 takes 100 seconds to drain 1%, which is ~167 minutes for 100%
            drain = 36.0,
        },
        effect = {
            {
                -- Minor shaking & screen effect
                threshold = 20.0,
                screenEffect = {value = "thirst", intensity = 0.25},
                cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2}
            },
            {
                -- Noticeable shaking & screen effect
                -- Due to dehydration, block sprinting & jumping
                -- Walking style is more sluggish
                threshold = 10.0,
                screenEffect = {value = "thirst", intensity = 0.5},
                cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.35},
                shakyAim = {strength = 0.2},
                blockSprinting = true,
                blockJumping = true,
                walkingStyle = "move_m@sad@a"
            },
            {
                -- Complete dehydration
                -- Very noticeable shaking & screen effect, impaired vision
                -- Taking slow damage
                threshold = 0.0,
                screenEffect = {value = "thirst", intensity = 1.0},
                cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.75},
                shakyAim = {strength = 0.45},
                swerve = {strength = 0.25},
                needs = {stress = 40.0},
                damage = 0.25
            },
        }
    }
}