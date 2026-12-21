-- Shipped defaults, change them in game with /effectcreator. What is saved there is kept in the database and wins over this file

-- How cold the player is, from 0 (warm) to 100 (freezing)
-- Every few seconds the player's outfit is weighed against the weather, and the value moves towards where that settles
-- A t-shirt in a blizzard keeps getting colder, a puffer jacket in light snow keeps you warm
Config.Status.cold = {
    ["base"] = {
        -- Opt-in, set to true to let players get cold, while false nothing about cold runs at all
        enabled = false,
        -- Seconds between each check of the outfit and the surroundings
        interval = 10,
        value = {
            -- Your cold settles at the warmth points your outfit is short of the weather, times this
            -- With 1.5, a t-shirt and jeans (50 points) in snow (70 points) settles at 30
            settle = 1.5,
            -- Per hour while you are dressed nowhere near warm enough, less when the gap is smaller
            -- 600.0 takes a shirtless player in a blizzard from 0 to 90 in 9 minutes
            gain = 600.0,
            -- Per hour while you are outdoors and dressed for the weather
            warmUp = 180.0,
            -- Per hour inside, in a vehicle with a roof, or next to a fire
            shelterWarmUp = 600.0,
        },
        -- Warmth points needed to stay comfortable, compare these with the clothing points below
        environment = {
            -- Weathers that are not listed need no warmth at all
            weather = {
                BLIZZARD = 90,
                XMAS = 75,
                SNOW = 70,
                SNOWLIGHT = 60,
                SNOW_HALLOWEEN = 60,
                THUNDER = 25,
                RAIN = 20,
                RAIN_HALLOWEEN = 20,
                HALLOWEEN = 20,
                CLEARING = 15,
                FOGGY = 10,
                OVERCAST = 10,
                CLOUDS = 5,
            },
            -- Added at night, the hours are in-game time
            night = {chill = 15, from = 21, to = 6},
            -- Added for every 100 metres above `from`, the top of Mount Chiliad is at about 800 metres
            altitude = {from = 300.0, chillPer100 = 5},
            water = {
                -- Share of the outfit's warmth left while soaked, after swimming
                soakedWarmth = 0.25,
                -- Seconds to dry off after leaving the water
                dryTime = 180,
            },
        },
        -- Warmth points of each part of an outfit, an outfit covering everything adds up to 100
        clothing = {
            torso = 25,
            sleeves = 15,
            legs = 15,
            feet = 5,
            -- Gloves
            hands = 5,
            -- A hat, helmet, raised hood or balaclava
            head = 5,
            -- A scarf, face scarf, balaclava or closed jacket
            neck = 5,
            -- A shirt under the top
            undershirt = 5,
            -- Added for a jacket worn as the top, the highest one that fits counts
            jacket = 8,
            closedJacket = 12,
            -- Parkas, coats and puffer jackets
            heavyCoat = 20,
            -- Players using a ped model without the freemode clothing
            otherPeds = 60,
        },
        -- Places that warm you up whatever you wear
        shelter = {
            interiors = true,
            -- Vehicles with a roof, a convertible only counts with its roof up
            vehicles = {
                enabled = true,
                -- Vehicle classes without a roof: 8 motorcycles, 13 cycles, 14 boats
                openClasses = {8, 13, 14},
                -- Other vehicles without a roof, quad bikes are found without being listed
                openModels = {"bifta", "dune", "bfinjection", "tractor", "mower"},
            },
            heatSources = {
                -- Metres
                radius = 4.0,
                -- Fires burning in the world, such as a burning car
                fires = true,
                props = {
                    "prop_beach_fire",
                    "prop_hobo_stove_01",
                    "prop_patio_heater_01",
                },
            },
        },
        -- Notifies the player when something lowers their cold, such as a hot drink using the RemoveFromStatus export
        -- Warming up by itself never notifies, remove this block to disable it
        decrease = {
            notification = {value = "coldRelieved"},
            minAmount = 5.0,
            cooldown = 30,
        },
        effect = {
            {
                -- Shivering a little
                threshold = 15.0,
                notification = {value = "cold1", play = "start"},
                cameraShaking = {value = "SKY_DIVING_SHAKE", intensity = 0.15},
            },
            {
                threshold = 30.0,
                notification = {value = "cold2", play = "start"},
                cameraShaking = {value = "SKY_DIVING_SHAKE", intensity = 0.3},
                screenEffect = {value = "cold", intensity = 0.3},
                shakyAim = {strength = 0.15},
            },
            {
                -- Slower and unable to sprint
                threshold = 50.0,
                notification = {value = "cold3", play = "start"},
                cameraShaking = {value = "SKY_DIVING_SHAKE", intensity = 0.45},
                screenEffect = {value = "cold", intensity = 0.5},
                shakyAim = {strength = 0.35},
                needs = {hunger = 18.0},
                movementSpeed = 0.9,
                blockSprinting = true,
            },
            {
                threshold = 70.0,
                notification = {value = "cold4", play = "start"},
                cameraShaking = {value = "SKY_DIVING_SHAKE", intensity = 0.6},
                screenEffect = {value = "cold", intensity = 0.7},
                shakyAim = {strength = 0.55},
                needs = {hunger = 30.0, stress = 40.0},
                movementSpeed = 0.85,
                blockSprinting = true,
                blockJumping = true,
                blurryVision = true,
            },
            {
                -- Hypothermia, slowly losing health
                threshold = 90.0,
                notification = {value = "cold5", play = "start"},
                cameraShaking = {value = "SKY_DIVING_SHAKE", intensity = 0.8},
                screenEffect = {value = "cold", intensity = 1.1},
                shakyAim = {strength = 0.75},
                swerve = {strength = 0.3},
                needs = {hunger = 36.0, stress = 55.0},
                movementSpeed = 0.8,
                blockSprinting = true,
                blockJumping = true,
                blurryVision = true,
                damage = 0.5,
            },
        },
    }
}