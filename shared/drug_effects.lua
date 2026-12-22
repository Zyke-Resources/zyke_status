-- Drug experiences: combinations, overdoses and the settings of the slump, blackout, trip, rush and body effects
-- Status names here are "high.<substance>" for a high and the plain name for any other status, ex. "drunk"
-- Combinations and which substances overdose can be changed in game with /effectcreator, what is saved there wins over this file

Config.DrugEffects = {
    -- Audio scenes the effects start, any GTA audio scene name works, false turns that sound change off
    audio = {
        -- Slumps and overdoses, the world goes dull and distant
        muffle = "MP_LEADERBOARD_SCENE",
        -- Blackouts, the world goes quiet
        blackout = "CHARACTER_CHANGE_IN_SKY_SCENE",
        -- Rushes, the sound drops out and rings
        rush = "DEATH_SCENE",
    },
    -- Preset of the visual layer for tunnel vision, on top of the status's own screen effect
    tunnel = "tunnel",
    -- Poses a slump, blackout or overdose holds, a pose without an exit gets up through a short ragdoll
    poses = {
        sit = {
            loop = {dict = "amb@world_human_stupor@male@base", clip = "base"},
            exit = {dict = "amb@world_human_stupor@male@exit", clip = "exit"},
            -- Falls over first instead of sinking down slowly
            collapse = false,
        },
        lie = {
            loop = {dict = "amb@world_human_bum_slumped@male@laying_on_right_side@base", clip = "base"},
            collapse = true,
        },
        writhe = {
            loop = {dict = "combat@damage@writhe", clip = "writhe_loop"},
            collapse = true,
        },
    },
    trip = {
        -- Colours a trip pulses through in order, by the palette name a trip effect gives
        -- Each is a name from Config.Visuals.colours or a "#rrggbb" colour
        palettes = {
            acid = {"glasses_pink", "glasses_green", "glasses_blue", "glasses_orange", "glasses_purple", "glasses_yellow"},
            soft = {"glasses_green", "glasses_yellow", "glasses_blue"},
            candy = {"glasses_pink", "glasses_purple", "glasses_orange", "glasses_red"},
            nexus = {"glasses_pink", "glasses_blue", "glasses_purple"},
            warm = {"glasses_orange", "glasses_yellow", "glasses_red"},
            breakthrough = {"glasses_purple", "glasses_Darkblue", "glasses_pink", "glasses_green"},
            kitty = {"glasses_blue", "glasses_purple"},
        },
        -- Hallucinations, only the tripping player sees them: an animal that fades in and out, or a passer-by that
        -- turns into one for a moment
        visions = {
            models = {"a_c_deer", "a_c_coyote", "a_c_boar", "a_c_mtlion", "a_c_chimp", "a_c_cow", "a_c_retriever"},
            -- Seconds between rolls for a vision, the trip's `visions` value is the chance of each roll
            interval = 12,
            -- Seconds a vision stays
            duration = 4.0,
        },
    },
    body = {
        -- Overheating builds while dancing or running in the heat: inside a building, or outside on a hot clear day
        hotWeathers = {"EXTRASUNNY", "CLEAR"},
        -- Hours of the game clock that count as day for the hot weathers
        dayHours = {10, 18},
        -- Heat gained every 2 seconds of exertion in the heat, times the body effect's `overheat`, and lost every 2
        -- seconds of rest, overheating starts at 100
        gain = 4.0,
        cooling = 6.0,
        -- Thirst taken every 10 seconds while overheated, health lost every second
        thirst = 1.5,
        damage = 0.5,
    },
}

-- Two or more statuses taken together, active while each named status is at least `min`
-- `count` makes any that many of the statuses enough, ex. two of a list of stimulants
-- `effect` is queued like a status threshold while the combination lasts, `notification` plays when it starts
-- `damage` multiplies the damage of its statuses' thresholds, `overdose` multiplies how close its statuses are to an
-- overdose (see Config.Overdose)
Config.Combinations = {
    -- LSD and MDMA: the trip turns warm, bright and loving
    candyFlip = {
        statuses = {"high.lsd", "high.mdma"},
        min = 15.0,
        notification = "comboCandyFlip",
        effect = {trip = {palette = "candy", strength = 0.75, speed = 5.0, visions = 0.15}, face = "mood_happy_1"},
    },
    -- Ketamine and MDMA: a floaty dance that runs hot
    kittyFlip = {
        statuses = {"high.ketamine", "high.mdma"},
        min = 15.0,
        notification = "comboKittyFlip",
        effect = {trip = {palette = "kitty", strength = 0.45, speed = 9.0}, body = {overheat = 1.5}, swerve = {strength = 0.35}, shakyAim = {strength = 0.35}},
        damage = 1.25,
    },
    -- 2C-B and MDMA: the club psychedelic
    nexusFlip = {
        statuses = {"high.phenethylamine", "high.mdma"},
        min = 15.0,
        notification = "comboNexusFlip",
        effect = {trip = {palette = "nexus", strength = 0.7, speed = 6.0, visions = 0.1}, face = "mood_happy_1"},
    },
    -- Mushrooms and MDMA: a warm trip
    hippieFlip = {
        statuses = {"high.psilocybin", "high.mdma"},
        min = 15.0,
        notification = "comboHippieFlip",
        effect = {trip = {palette = "warm", strength = 0.6, speed = 7.0, visions = 0.08}},
    },
    -- Ketamine and cannabis: couch-lock, you sit down whenever you stop moving
    stonerKitty = {
        statuses = {"high.ketamine", "high.thc"},
        min = 25.0,
        notification = "comboStonerKitty",
        effect = {slump = {pose = "sit", duration = {20, 35}, cooldown = {60, 120}, chance = 0.5}, swerve = {strength = 0.45}, shakyAim = {strength = 0.45}},
    },
    -- GHB and alcohol: the classic way to black out and stop breathing
    ghbAlcohol = {
        statuses = {"high.ghb", "drunk"},
        min = 10.0,
        notification = "comboGhbAlcohol",
        effect = {blackout = {duration = {30, 50}, cooldown = {240, 360}, chance = 0.6}, swerve = {strength = 0.75}, shakyAim = {strength = 0.7}},
        damage = 2.0,
        overdose = 1.8,
    },
    -- Two depressants that slow the breathing together
    opioidBenzo = {
        statuses = {"high.opioid", "high.fentanyl", "high.lean", "high.benzodiazepine"},
        count = 2,
        min = 10.0,
        notification = "comboDepressants",
        effect = {swerve = {strength = 0.7}, shakyAim = {strength = 0.65}},
        damage = 2.0,
        overdose = 1.75,
    },
    -- GHB with an opioid or a benzodiazepine
    ghbDepressant = {
        statuses = {"high.ghb", "high.opioid", "high.fentanyl", "high.lean", "high.benzodiazepine"},
        count = 2,
        min = 10.0,
        notification = "comboDepressants",
        effect = {swerve = {strength = 0.75}, shakyAim = {strength = 0.7}},
        damage = 2.0,
        overdose = 1.75,
    },
    -- Ketamine and alcohol
    ketamineAlcohol = {
        statuses = {"high.ketamine", "drunk"},
        min = 20.0,
        notification = "comboKetamineAlcohol",
        effect = {slump = {pose = "lie", duration = {25, 40}, cooldown = {120, 200}, chance = 0.5}, swerve = {strength = 0.75}, shakyAim = {strength = 0.75}},
        damage = 1.5,
        overdose = 1.4,
    },
    -- Cocaine and an opioid
    speedball = {
        statuses = {"high.cocaine", "high.crack", "high.opioid", "high.fentanyl"},
        count = 2,
        min = 15.0,
        notification = "comboSpeedball",
        effect = {swerve = {strength = 0.45}, shakyAim = {strength = 0.55}, needs = {stress = 50.0}},
        damage = 1.75,
        overdose = 1.5,
    },
    -- Any two stimulants stacked
    stimulantStack = {
        statuses = {"high.cocaine", "high.crack", "high.meth", "high.amphetamine", "high.mdma", "high.cathinone"},
        count = 2,
        min = 20.0,
        notification = "comboStimulants",
        effect = {cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.3}, body = {overheat = 1.5}, shakyAim = {strength = 0.55}, paranoia = {sound = "both", volume = 0.6, cooldown = {18, 38}}, needs = {stress = 55.0}},
        damage = 1.5,
        overdose = 1.35,
    },
    -- Poppers and alcohol: the blood pressure drops and you may faint
    poppersAlcohol = {
        statuses = {"high.nitrite", "drunk"},
        min = 10.0,
        notification = "comboPoppersAlcohol",
        effect = {rush = {duration = {6, 9}, fall = 0.8, flash = 0.9}, swerve = {strength = 0.6}, shakyAim = {strength = 0.55}},
        damage = 1.5,
    },
}

-- Overdoses: a player whose load reaches 1.0 collapses
-- A substance's load is its value divided by its `at`, combinations multiply it, the highest load counts
-- Only the statuses listed here can overdose, a status in a combination without an entry only raises the others
Config.Overdose = {
    enabled = true,
    -- "down" keeps the player unconscious on the ground until revived, "kill" sets their health to 0 for your death
    -- script to handle like any other death
    mode = "down",
    -- Seconds a downed player waits for help
    waitForHelp = 300,
    -- Seconds in total a stomach pump can hold that wait, counted over every pump of the same overdose
    pumpHold = 180,
    -- Seconds the wait has left at least once a stomach pump is finished, so the medic can still get the patient up. All
    -- pumps of the same overdose together add at most this many
    pumpGrace = 60,
    -- What happens when nobody helped in time: "kill" hands them to your death script, "recover" lets them come to
    afterWaiting = "kill",
    -- The same when zyke_lib found no death script on the server, then nobody could revive them
    afterWaitingWithoutDeathScript = "recover",
    -- A revive brings every substance listed below down to this share of its `at`
    reviveTo = 0.5,
    -- Load at which the player is warned
    warnAt = 0.8,
    -- Seconds after a revive in which no slump or blackout puts the player down again
    reviveGrace = 120,
    substances = {
        ["high.ghb"] = {at = 90.0, kind = "depressant"},
        ["high.opioid"] = {at = 95.0, kind = "depressant"},
        ["high.fentanyl"] = {at = 60.0, kind = "depressant"},
        ["high.lean"] = {at = 100.0, kind = "depressant"},
        ["high.benzodiazepine"] = {at = 100.0, kind = "depressant"},
        ["high.ketamine"] = {at = 100.0, kind = "depressant"},
        ["high.cocaine"] = {at = 100.0, kind = "stimulant"},
        ["high.crack"] = {at = 95.0, kind = "stimulant"},
        ["high.meth"] = {at = 100.0, kind = "stimulant"},
        ["high.amphetamine"] = {at = 100.0, kind = "stimulant"},
        ["high.mdma"] = {at = 100.0, kind = "stimulant"},
        ["high.cathinone"] = {at = 100.0, kind = "stimulant"},
    },
    -- Pose held while downed, by kind
    poses = {
        depressant = "lie",
        stimulant = "writhe",
    },
    -- Seconds a downed player holds that pose before lying still
    poseSeconds = 15,
}