-- Shipped defaults, change them in game with /effectcreator. What is saved there is kept in the database and wins over this file
Config.Status.drunk = {
    ["base"] = {
        value = {
            drain = 360.0
        },
        -- Tipsy, drunk and very drunk looks, each fading into the next as the drinks add up
        visual = {
            {preset = "drunkLight", points = {{8.0, 0.0}, {20.0, 0.45}, {30.0, 0.75}, {42.0, 0.0}}},
            {preset = "drunk", points = {{24.0, 0.0}, {35.0, 0.55}, {50.0, 0.8}, {65.0, 0.0}}},
            {preset = "drunkHeavy", points = {{45.0, 0.0}, {60.0, 0.6}, {100.0, 1.0}}},
        },
        effect = {
            {threshold = 10.0, walkingStyle = "move_m@buzzed"},
            {threshold = 20.0, walkingStyle = "move_m@drunk@slightlydrunk"},
            {threshold = 30.0, walkingStyle = "move_m@drunk@a", blurryVision = true},
            {threshold = 50.0, walkingStyle = "move_m@drunk@verydrunk"},
        },
    }
}