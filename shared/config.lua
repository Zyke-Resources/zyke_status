Config = Config or {}

Config.Settings = {
    debug = false,
    decimalAccuracy = 6,
    backwardsCompatibility = {
        -- Offers backwards compatibility with ESX & QBCore, however, it does create unsecure events (Not by us, we simply mimick what they do)
        enabled = true,
        -- To combat some systems simply not nil-checking, we provide a set of default data to ensure there is no error
        -- Yes, this is not a good solution, but this has to be done to avoid troubleshooting other people's codes and creating snippets for them
        -- It is disabled by default because it should not be used, but can be enabled if you are having errors with fetching statuses sometimes
        dummyReturn = false,

        -- QBCore & Qbox Specific
        -- You can manage this directly within our system if you want
        -- But to simplify our setup guide, we don't take control of these by default

        -- QBCore: https://github.com/qbcore-framework/qb-smallresources/blob/main/server/consumables.lua#L213
        -- Qbox: https://github.com/Qbox-project/qbx_smallresources/blob/main/qbx_consumables/server.lua#L182
        addThirstEvent = false,

        -- QBCore: https://github.com/qbcore-framework/qb-smallresources/blob/main/server/consumables.lua#L220
        -- Qbox: https://github.com/Qbox-project/qbx_smallresources/blob/main/qbx_consumables/server.lua#L159
        addHungerEvent = false,
    },
    playerInstanceUpdate = {
        -- How often we should update the player instance, all in seconds
        -- This is usually not needed and we avoid it as it is very resource intensive due to the side effects
        -- But if your hud doesn't catch the default events and rely on the player object, you may need to change these
        -- The hudOverriding takes priority over the frameworks
        -- A framework missing here uses 300
        frameworks = {
            QB = 300,
            QBX = 300,
            ESX = 60,
            -- kora_hud shows the needs saved in the player data, so they are saved on every update
            KORA = 1
        },
        hudOverriding = {
            -- Override how often we trigger the update for specific huds automatically, since they don't catch events
            ["tom_hud"] = 1,
            ["izzy-hudv6"] = 1,
            ["17mov_Hud"] = 1,
            ["ts_hud"] = 1,
            ["vms_hud"] = 1,
            ["mHud"] = 1,
            ["ZSX_UIV2"] = 1,
            ["envi-hud"] = 1,
            ["codem-venicehud"] = 1
        }
    },
    stressEvents = {
        -- A lot of huds & status management systems already manage stress, and we catch the common events they send out
        -- Because of this, we may create duplicate events resulting in twice the gain & relieve
        -- To combat this, you can easily disable these events that we catch
        -- However, if your server is not already catching these, you can keep these enabled
        gainStress = false,
        relieveStress = false
    },
    threadInterval = {
        baseInterval = 30, -- seconds, how often we update the players, recommendation is to keep at 30
        databaseSave = 180, -- seconds, recommendation is to keep at 180
    },
    -- Unlisted jobs use 1.0. Set 0.0 to disable stress gain or 0.5 to halve it
    smallResources = {
        ["driving"] = {
            enabled = false,
            minSpeed = 100.0, -- Minimum average speed to trigger, in km/h
            jobMultipliers = {
                -- ["police"] = 0.5,
            },
            gainAmount = {min = 0.1, max = 0.5} -- Every 10s, 1 decimal max
        },
        ["shooting"] = {
            -- If you want to change this gain for any reason, you can modify client/small_resources/shooting.lua
            -- We process the stress in 2000ms batches to preserve performance
            -- We process shots in 400ms intervals, meaning repeated shots like an assault rifle will not trigger stress massively faster than a pistol, just slightly
            -- You can change these values in client/small_resources/shooting.lua

            -- NOTE that if you want to use this, you must have the event gated behind "stressEvents.gainStress" enabled
            -- We disable it by default for reasons explained above, if you are not getting stressed as you expect, enable the stress event and it will work
            enabled = true,
            jobMultipliers = {
                ["police"] = 0.25, -- Preserves the existing 75% stress reduction
            },
            gainAmount = {min = 0.1, max = 0.5} -- Shot * gainAmount
        }
    },
    directEffects = {
        accuracyMerge = 0.1, -- If your new value is within 0.1 (inclusive) of the value you are checking it again, merge them to avoid large sets of iteraitons, only relevant for number values
    },
    -- A record of what went into each character's body and when, for drug tests that look further back than the current levels
    -- Heals, revives and resets leave it alone, see the README for the exports
    bodyRecord = {
        enabled = true, -- Set to false to stop recording, the exports then return nothing
        -- Tests are written in real-world hours and divided by this, with 8 a real 6 hours passes in 45 minutes
        timeScale = 8.0,
        -- Real-world hours a dose is kept, also divided by timeScale, 1008 (6 weeks) covers the longest urine tests
        keepHours = 1008.0,
        -- Statuses whose adds count as doses, a multi status like high records each substance under its own name
        statuses = {
            drunk = true,
            high = true,
            caffeine = true,
            poisoning = true,
        },
    },
    -- Toggle individual status effects without editing each status config
    -- Set to false to disable it
    -- For example, setting damage to false will completely stop every effect from damaging you, no matter what
    effects = {
        blockJumping = true,
        blockSprinting = true,
        blurryVision = true,
        cameraShaking = true,
        damage = true,
        movementSpeed = true,
        notification = true,
        reaction = true,
        screenEffect = true,
        strength = true,
        stumble = true,
        walkingStyle = true,
        -- The drug experiences, see shared/drug_effects.lua and the README, a key missing here counts as true
        slump = true,
        blackout = true,
        trip = true,
        rush = true,
        body = true,
        face = true,
    },
    commands = {
        heal = {
            command = {"heal", "healing"}, -- The command name, if you want to use a different name, you can change it here, or add in more after it
            permission = {"command", "admin", "superadmin", "owner"},
            overwrite = false, -- By default, we only register the command if nothing else does, set to true if you want us to register it (it can still be overwritten by other resources starting after us)
        },
        freezeStatus = {
            command = {"status_freeze"}, -- The command name, if you want to use a different name, you can change it here, or add in more after it
            permission = {"command", "admin", "superadmin", "owner"},
            overwrite = false, -- By default, we only register the command if nothing else does, set to true if you want us to register it (it can still be overwritten by other resources starting after us)
        },
        checkStress = {
            command = {"stress"}, -- Lets every player check their own stress level, add more names after it if you want aliases
            overwrite = false, -- By default, we only register the command if nothing else does, set to true if you want us to register it (it can still be overwritten by other resources starting after us)
        }
    }
}

-- Every `drain` in the status configs is per hour, ex. 36.0 drains 36% of the value each hour
-- Don't touch
Config.Status = {}

-- Create a manual hierarchy for effects, this way we can choose the strongest effect, the strongest being the one at the top
-- If you are experiencing 3 screen effects, we want to map these effects in here to find out which one is the strongest to show it
-- A little tedious, but it allows us to have an accurate effect
-- If your effects are not in here, it will just choose the first one in your active queue list
-- To clarify: You don't need to manage this list, but it is recommended
Config.EffectHierarchy = {
    ["screenEffect"] = {
        "DaxTrip03", -- https://forge.plebmasters.de/timecyclemods/DaxTrip03 (High contrast and warm/bright colors, film, acid-trip-like)
        "MP_Arena_theme_storm", -- https://forge.plebmasters.de/timecyclemods/MP_Arena_theme_storm (Blue fog effect, HEAVILY limits visuals, might remove)
        "BarryFadeOut", -- https://forge.plebmasters.de/timecycleMods/BarryFadeOut (White & bright effect, blurry, HEAVILY limits visuals, might remove)
        "BikerFilter", -- https://forge.plebmasters.de/timecyclemods/BikerFilter (Drunk effect)
        "NG_filmnoir_BW01", -- https://forge.plebmasters.de/timecycleMods/NG_filmnoir_BW01 (Black and white, darker)
        "NG_filmic11", -- https://forge.plebmasters.de/timecyclemods/NG_filmic11 (Black and white, with some bright on white)
        "ArenaEMP_Blend", -- https://forge.plebmasters.de/timecyclemods/ArenaEMP_Blend (Green/blue tint flickering glass)
        "phone_cam11", -- https://forge.plebmasters.de/timecycleMods/phone_cam11 (Less colors, darker, less constrast, film)
        "DanceIntensity02", -- https://forge.plebmasters.de/timecycleMods/DanceIntensity02 (Intrense red-orangeish color, lower contrast)
        "WeaponUpgrade", -- https://forge.plebmasters.de/timecycleMods/WeaponUpgrade (Heavy blue tint, darker)
        "InchPurple02", -- https://forge.plebmasters.de/timecyclemods/InchPurple02 (Slightly darker, purple tint)
        "BeastLaunch01", -- https://forge.plebmasters.de/timecyclemods/BeastLaunch01 (Slightly darker & red-ish)
        "BeastLaunch02", -- https://forge.plebmasters.de/timecyclemods/BeastLaunch02 (Slightly darker on corners, slightly brighter & white-ish)
        "NG_filmic15", -- https://forge.plebmasters.de/timecyclemods/NG_filmic15 (Low contrast, orange-redish)
        "glasses_yellow", -- https://forge.plebmasters.de/timecyclemods/glasses_yellow (Basic yellow, slightly green on screen bottom)
        "Dax_TripBlend01", -- https://forge.plebmasters.de/timecycleMods/Dax_TripBlend01 (Very subtle blue tint, slightly less contrast)
    },
    ["walkingStyle"] = {
        "move_m@drunk@verydrunk",
        "move_m@drunk@a",
        "move_m@drunk@slightlydrunk",
        "move_m@buzzed",
    }

    -- Add other effects that could be recognized
}