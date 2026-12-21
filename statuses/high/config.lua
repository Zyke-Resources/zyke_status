-- Shipped defaults, change them in game with /effectcreator. What is saved there is kept in the database and wins over this file
Config.Status.high = {
    -- Base (fallback for unknown drug highs): light altered perception with moderate impairment at high values
    ["base"] = {
        value = {
            drain = 108.0,
        },
        visual = {preset = "softBlue", from = 8.0, full = 100.0},
        effect = {
            {threshold = 35.0, walkingStyle = "move_m@buzzed"},
            {threshold = 65.0, blurryVision = true, swerve = {strength = 0.25}, shakyAim = {strength = 0.25}},
            {threshold = 85.0, walkingStyle = "move_m@drunk@slightlydrunk", swerve = {strength = 0.45}, shakyAim = {strength = 0.45}},
        },
    },

    -- THC: cannabis high with altered senses, relaxation, coordination loss, and paranoia at high values
    ["thc"] = {
        value = {
            drain = 180.0,
        },
        arc = {onset = 20, onsetStart = 0.25, peak = 420, comedown = 480, comedownLevel = 0.45},
        visual = {preset = "thc", from = 3.0, full = 100.0},
        effect = {
            {threshold = 8.0, face = "mood_happy_1", needs = {hunger = 25.0, thirst = 12.0}},
            {threshold = 20.0, walkingStyle = "move_m@buzzed", cameraShaking = {value = "FAMILY5_DRUG_TRIP_SHAKE", intensity = 0.08}, needs = {hunger = 45.0, thirst = 20.0}},
            {threshold = 45.0, cameraShaking = {value = "FAMILY5_DRUG_TRIP_SHAKE", intensity = 0.18}, swerve = {strength = 0.2}, shakyAim = {strength = 0.2}, needs = {hunger = 65.0, thirst = 30.0}},
            {threshold = 65.0, walkingStyle = "move_m@drunk@slightlydrunk", face = "mood_drunk_1", cameraShaking = {value = "FAMILY5_DRUG_TRIP_SHAKE", intensity = 0.3}, swerve = {strength = 0.35}, shakyAim = {strength = 0.35}, needs = {hunger = 80.0, thirst = 35.0}},
            {threshold = 80.0, cameraShaking = {value = "FAMILY5_DRUG_TRIP_SHAKE", intensity = 0.42}, swerve = {strength = 0.5}, shakyAim = {strength = 0.5}, paranoia = {sound = "whispers", volume = 0.3, cooldown = {45, 90}}, needs = {stress = 60.0}},
            {threshold = 95.0, cameraShaking = {value = "FAMILY5_DRUG_TRIP_SHAKE", intensity = 0.55}, walkingStyle = "move_m@drunk@a", swerve = {strength = 0.65}, shakyAim = {strength = 0.65}, paranoia = {sound = "both", volume = 0.45, cooldown = {30, 60}}, needs = {stress = 85.0}},
        },
    },

    -- Synthetic cannabinoids: spice/K2 style high with harsher panic, psychosis, and health danger
    ["synthetic_cannabinoid"] = {
        value = {
            drain = 216.0,
        },
        arc = {onset = 10, onsetStart = 0.35, peak = 240, comedown = 240, comedownLevel = 0.4},
        visual = {preset = "spice", from = 5.0, full = 100.0},
        effect = {
            {threshold = 25.0, walkingStyle = "move_m@buzzed", shakyAim = {strength = 0.2}, needs = {thirst = 25.0, stress = 45.0}},
            {threshold = 45.0, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.25}, blurryVision = true, swerve = {strength = 0.35}, shakyAim = {strength = 0.4}, paranoia = {sound = "whispers", volume = 0.45, cooldown = {35, 70}}, needs = {thirst = 40.0, stress = 70.0}},
            {threshold = 65.0, walkingStyle = "move_m@drunk@a", blockJumping = true, swerve = {strength = 0.6}, shakyAim = {strength = 0.65}, paranoia = {sound = "both", volume = 0.65, cooldown = {20, 45}}, needs = {thirst = 55.0, stress = 95.0}},
            {threshold = 85.0, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.45}, blockSprinting = true, swerve = {strength = 0.8}, shakyAim = {strength = 0.85}, paranoia = {sound = "both", volume = 0.8, cooldown = {14, 30}}, needs = {stress = 120.0}, damage = 0.75},
            {threshold = 100.0, damage = 2.0},
        },
    },

    -- Nicotine: short stimulant buzz that becomes dizzy and nauseating when stacked
    ["nicotine"] = {
        value = {
            drain = 252.0,
        },
        arc = {onset = 4, onsetStart = 0.45, peak = 60, comedown = 90, comedownLevel = 0.3},
        visual = {preset = "nicotine", from = 3.0, full = 75.0},
        effect = {
            {threshold = 5.0, movementSpeed = 1.02},
            {threshold = 15.0, movementSpeed = 1.04},
            {threshold = 30.0, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.05}},
            {threshold = 50.0, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.1}, shakyAim = {strength = 0.18}},
            {threshold = 70.0, blurryVision = true, shakyAim = {strength = 0.35}},
        },
    },

    -- Cocaine: stimulant high with energy, sensory intensity, anxiety, paranoia, and cardiac danger
    ["cocaine"] = {
        value = {
            drain = 288.0,
        },
        arc = {onset = 15, onsetStart = 0.35, peak = 210, comedown = 240, comedownLevel = 0.4},
        visual = {preset = "cocaine", from = 3.0, full = 100.0},
        effect = {
            {threshold = 5.0, movementSpeed = 1.08, face = "mood_excited_1"},
            {threshold = 20.0, movementSpeed = 1.15, cameraShaking = {value = "HAND_SHAKE", intensity = 0.06}, shakyAim = {strength = 0.12}, needs = {thirst = 20.0}},
            {threshold = 40.0, movementSpeed = 1.2, cameraShaking = {value = "HAND_SHAKE", intensity = 0.15}, shakyAim = {strength = 0.25}, needs = {thirst = 35.0, stress = 50.0}},
            {threshold = 65.0, cameraShaking = {value = "HAND_SHAKE", intensity = 0.3}, shakyAim = {strength = 0.45}, paranoia = {sound = "steps", volume = 0.45, cooldown = {35, 70}}, needs = {thirst = 50.0, stress = 80.0}},
            {threshold = 85.0, cameraShaking = {value = "HAND_SHAKE", intensity = 0.5}, shakyAim = {strength = 0.65}, paranoia = {sound = "both", volume = 0.65, cooldown = {20, 40}}, needs = {thirst = 65.0, stress = 115.0}, damage = 0.5},
            {threshold = 100.0, damage = 2.0},
        },
    },

    -- Crack: shorter and harsher cocaine high with quicker danger escalation
    ["crack"] = {
        value = {
            drain = 432.0,
        },
        arc = {onset = 5, onsetStart = 0.45, peak = 90, comedown = 120, comedownLevel = 0.35},
        visual = {preset = "crack", from = 3.0, full = 95.0},
        effect = {
            {threshold = 5.0, movementSpeed = 1.12, rush = {duration = {4, 6}, flash = 0.35, shake = 0.5}, face = "mood_excited_1"},
            {threshold = 20.0, movementSpeed = 1.18, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.08}, shakyAim = {strength = 0.2}, needs = {thirst = 30.0, stress = 55.0}},
            {threshold = 40.0, movementSpeed = 1.2, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.22}, shakyAim = {strength = 0.4}, paranoia = {sound = "steps", volume = 0.5, cooldown = {25, 55}}, needs = {thirst = 50.0, stress = 90.0}},
            {threshold = 65.0, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.4}, blurryVision = true, shakyAim = {strength = 0.65}, paranoia = {sound = "both", volume = 0.75, cooldown = {15, 32}}, needs = {thirst = 70.0, stress = 130.0}, damage = 0.75},
            {threshold = 90.0, shakyAim = {strength = 0.8}, paranoia = {sound = "both", volume = 0.85, cooldown = {10, 22}}, damage = 1.5},
            {threshold = 100.0, damage = 3.0},
        },
    },

    -- Meth: long stimulant high with restlessness, paranoia, hallucinations, and body strain
    ["meth"] = {
        value = {
            drain = 144.0,
        },
        arc = {onset = 25, onsetStart = 0.3, peak = 720, comedown = 720, comedownLevel = 0.55},
        visual = {preset = "meth", from = 3.0, full = 100.0},
        effect = {
            {threshold = 5.0, movementSpeed = 1.08},
            {threshold = 20.0, movementSpeed = 1.15, shakyAim = {strength = 0.15}, needs = {thirst = 25.0}},
            {threshold = 45.0, movementSpeed = 1.2, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.15}, shakyAim = {strength = 0.3}, paranoia = {sound = "steps", volume = 0.45, cooldown = {35, 70}}, needs = {thirst = 40.0, stress = 55.0}},
            {threshold = 65.0, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.3}, shakyAim = {strength = 0.5}, paranoia = {sound = "both", volume = 0.65, cooldown = {22, 45}}, needs = {thirst = 55.0, stress = 80.0}},
            {threshold = 85.0, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.45}, blurryVision = true, shakyAim = {strength = 0.7}, paranoia = {sound = "both", volume = 0.85, cooldown = {12, 26}}, needs = {thirst = 70.0, stress = 110.0}, damage = 0.75},
            {threshold = 100.0, damage = 2.0},
        },
    },

    -- Amphetamine: speed/amphetamine high with energy, focus, a clenched jaw, jitter, and high-dose strain
    ["amphetamine"] = {
        value = {
            drain = 216.0,
        },
        arc = {onset = 35, onsetStart = 0.25, peak = 540, comedown = 540, comedownLevel = 0.5},
        visual = {preset = "amphetamine", from = 3.0, full = 100.0},
        effect = {
            {threshold = 5.0, movementSpeed = 1.05, face = "mood_excited_1"},
            {threshold = 20.0, movementSpeed = 1.1, body = {overheat = 0.6, thirst = 15.0}},
            {threshold = 45.0, movementSpeed = 1.15, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.08}, shakyAim = {strength = 0.18}, needs = {stress = 40.0}, reaction = {force = true, facial = {dict = "facials@gen_male@base", clip = "effort_1"}, loop = {delay = {12000, 25000}}}},
            {threshold = 70.0, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.25}, shakyAim = {strength = 0.38}, paranoia = {sound = "steps", volume = 0.4, cooldown = {40, 80}}, needs = {stress = 65.0}},
            {threshold = 95.0, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.35}, shakyAim = {strength = 0.55}, paranoia = {sound = "both", volume = 0.6, cooldown = {22, 45}}, needs = {stress = 90.0}, damage = 0.75},
        },
    },

    -- MDMA: warm euphoric rush that peaks and comes down, a clenched jaw, thirst, and overheating when dancing in the heat
    ["mdma"] = {
        value = {
            drain = 144.0,
        },
        -- Seconds, see the README "Drug experiences"
        arc = {onset = 45, onsetStart = 0.2, peak = 600, comedown = 600, comedownLevel = 0.5},
        visual = {preset = "mdma", from = 3.0, full = 100.0},
        effect = {
            {threshold = 5.0, notification = {value = "mdma1", play = "start"}, movementSpeed = 1.03, face = "mood_happy_1", needs = {stress = -35.0}},
            {threshold = 20.0, movementSpeed = 1.08, trip = {palette = "warm", strength = 0.2, speed = 8.0}, body = {overheat = 1.0, thirst = 30.0}, needs = {stress = -55.0}},
            {threshold = 45.0, movementSpeed = 1.12, body = {overheat = 1.3, thirst = 45.0}, shakyAim = {strength = 0.18}, needs = {stress = -45.0}, reaction = {force = true, facial = {dict = "facials@gen_male@base", clip = "effort_1"}, loop = {delay = {12000, 25000}}}},
            {threshold = 70.0, movementSpeed = 1.15, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.15}, body = {overheat = 1.6, thirst = 60.0}, shakyAim = {strength = 0.38}},
            {threshold = 90.0, notification = {value = "mdmaTooMuch", play = "start"}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.3}, shakyAim = {strength = 0.55}, needs = {stress = 65.0}, damage = 0.75},
            {threshold = 100.0, damage = 1.5},
        },
    },

    -- LSD: a long trip that comes up slowly, colours pulsing over the world and visions at the peak, then a slow comedown
    ["lsd"] = {
        value = {
            drain = 72.0,
        },
        arc = {onset = 120, onsetStart = 0.15, peak = 900, comedown = 900, comedownLevel = 0.5},
        visual = {preset = "lsd", from = 3.0, full = 95.0},
        effect = {
            {threshold = 5.0, notification = {value = "lsd1", play = "start"}},
            {threshold = 20.0, trip = {palette = "acid", strength = 0.35, speed = 7.0}, face = "mood_happy_1"},
            {threshold = 45.0, trip = {palette = "acid", strength = 0.6, speed = 6.0, visions = 0.1}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.08}, swerve = {strength = 0.2}, shakyAim = {strength = 0.25}},
            {threshold = 70.0, notification = {value = "lsdPeak", play = "start"}, trip = {palette = "acid", strength = 0.85, speed = 5.0, visions = 0.25}, walkingStyle = "move_m@buzzed", blurryVision = true, swerve = {strength = 0.45}, shakyAim = {strength = 0.45}, paranoia = {sound = "whispers", volume = 0.45, cooldown = {40, 80}}, needs = {thirst = 18.0}},
            {threshold = 90.0, trip = {palette = "acid", strength = 1.0, speed = 4.0, visions = 0.4}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2}, swerve = {strength = 0.7}, shakyAim = {strength = 0.7}, paranoia = {sound = "both", volume = 0.6, cooldown = {25, 50}}, needs = {thirst = 25.0, stress = 55.0}, blockJumping = true, stumble = 0.1},
        },
    },

    -- 2C-B: a lighter, shorter and more colourful trip than LSD, with the warm body of MDMA
    ["phenethylamine"] = {
        value = {
            drain = 108.0,
        },
        arc = {onset = 60, onsetStart = 0.2, peak = 600, comedown = 480, comedownLevel = 0.55},
        visual = {preset = "2cb", from = 3.0, full = 95.0},
        effect = {
            {threshold = 5.0, notification = {value = "phenethylamine1", play = "start"}, face = "mood_happy_1"},
            {threshold = 20.0, trip = {palette = "nexus", strength = 0.35, speed = 6.0}, movementSpeed = 1.04, needs = {stress = -30.0}},
            {threshold = 45.0, trip = {palette = "nexus", strength = 0.6, speed = 5.0, visions = 0.05}, movementSpeed = 1.06, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.05}, body = {overheat = 0.6, thirst = 15.0}, shakyAim = {strength = 0.18}},
            {threshold = 70.0, trip = {palette = "nexus", strength = 0.8, speed = 4.5, visions = 0.15}, walkingStyle = "move_m@buzzed", blurryVision = true, swerve = {strength = 0.3}, shakyAim = {strength = 0.35}},
            {threshold = 90.0, trip = {palette = "nexus", strength = 0.95, speed = 4.0, visions = 0.25}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.15}, swerve = {strength = 0.5}, shakyAim = {strength = 0.55}, needs = {stress = 45.0}, stumble = 0.08},
        },
    },

    -- Psilocybin: a mushroom trip that comes up slowly, softer colours and a breathing, wobbling world at the peak
    ["psilocybin"] = {
        value = {
            drain = 90.0,
        },
        arc = {onset = 120, onsetStart = 0.1, peak = 900, comedown = 900, comedownLevel = 0.5},
        visual = {preset = "mushrooms", from = 3.0, full = 95.0},
        effect = {
            {threshold = 20.0, trip = {palette = "soft", strength = 0.3, speed = 9.0}, face = "mood_happy_1", needs = {stress = -35.0}},
            {threshold = 45.0, trip = {palette = "soft", strength = 0.55, speed = 8.0, visions = 0.08}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.05}, swerve = {strength = 0.2}, shakyAim = {strength = 0.2}, needs = {stress = -25.0}},
            {threshold = 70.0, trip = {palette = "soft", strength = 0.75, speed = 7.0, visions = 0.2}, walkingStyle = "move_m@buzzed", blurryVision = true, swerve = {strength = 0.45}, shakyAim = {strength = 0.4}, paranoia = {sound = "whispers", volume = 0.35, cooldown = {45, 90}}},
            {threshold = 90.0, trip = {palette = "soft", strength = 0.9, speed = 6.0, visions = 0.3}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2}, swerve = {strength = 0.65}, shakyAim = {strength = 0.6}, paranoia = {sound = "whispers", volume = 0.5, cooldown = {30, 60}}, needs = {stress = 50.0}},
        },
    },

    -- DMT: a minutes-long breakthrough that hits within seconds, sits you down and shows you things
    ["dmt"] = {
        value = {
            drain = 900.0,
        },
        arc = {onset = 8, onsetStart = 0.3, peak = 60, comedown = 90, comedownLevel = 0.5},
        visual = {preset = "dmt", from = 3.0, full = 80.0},
        effect = {
            {threshold = 5.0, trip = {palette = "breakthrough", strength = 0.5, speed = 3.0}},
            {threshold = 30.0, trip = {palette = "breakthrough", strength = 0.8, speed = 2.5, visions = 0.3}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.15}, swerve = {strength = 0.5}, shakyAim = {strength = 0.5}, blockSprinting = true},
            {threshold = 60.0, trip = {palette = "breakthrough", strength = 1.0, speed = 2.0, visions = 0.6}, slump = {pose = "sit", duration = {35, 60}, cooldown = {60, 90}, tunnel = 0.0, notification = "dmtBreakthrough"}, swerve = {strength = 0.8}, shakyAim = {strength = 0.8}, blockJumping = true},
            {threshold = 90.0, blurryVision = true, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.3}},
        },
    },

    -- Salvia: an abrupt few minutes where the world turns sideways and pulls you to the ground
    ["salvia"] = {
        value = {
            drain = 720.0,
        },
        arc = {onset = 4, onsetStart = 0.4, peak = 75, comedown = 90, comedownLevel = 0.35},
        visual = {preset = "salvia", from = 3.0, full = 75.0},
        effect = {
            {threshold = 5.0, rush = {duration = {5, 7}, fall = 0.3, flash = 0.4, shake = 1.0}},
            {threshold = 20.0, trip = {palette = "breakthrough", strength = 0.6, speed = 2.5, visions = 0.3}, swerve = {strength = 0.45}, shakyAim = {strength = 0.45}, paranoia = {sound = "whispers", volume = 0.5, cooldown = {18, 35}}},
            {threshold = 45.0, walkingStyle = "move_m@buzzed", cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.25}, swerve = {strength = 0.75}, shakyAim = {strength = 0.7}, paranoia = {sound = "whispers", volume = 0.7, cooldown = {12, 24}}, blockSprinting = true},
            {threshold = 70.0, trip = {palette = "breakthrough", strength = 0.9, speed = 2.0, visions = 0.5}, slump = {pose = "lie", duration = {25, 45}, cooldown = {60, 90}, notification = "salviaFall"}, blockJumping = true},
        },
    },

    -- Ketamine: floaty and detached, then the k-hole: you sink to the ground, awake but unable to move
    ["ketamine"] = {
        value = {
            drain = 180.0,
        },
        arc = {onset = 20, onsetStart = 0.4, peak = 300, comedown = 300, comedownLevel = 0.7},
        -- The detached look grows with the dose and gives way to the k-hole from 60
        visual = {
            {preset = "ketamine", points = {{3.0, 0.0}, {10.0, 0.22}, {20.0, 0.36}, {45.0, 0.62}, {65.0, 0.78}, {85.0, 0.45}, {100.0, 0.35}}},
            {preset = "khole", points = {{60.0, 0.0}, {70.0, 0.45}, {90.0, 0.85}, {100.0, 1.0}}},
        },
        effect = {
            {threshold = 5.0, face = "mood_drunk_1"},
            {threshold = 20.0, walkingStyle = "move_m@buzzed", trip = {palette = "kitty", strength = 0.25, speed = 10.0}, swerve = {strength = 0.25}, shakyAim = {strength = 0.25}},
            {threshold = 45.0, notification = {value = "ketamine1", play = "start"}, walkingStyle = "move_m@drunk@slightlydrunk", blurryVision = true, blockSprinting = true, movementSpeed = 0.92, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.15}, swerve = {strength = 0.55}, shakyAim = {strength = 0.55}},
            {threshold = 70.0, slump = {pose = "sit", duration = {45, 75}, cooldown = {40, 80}, tunnel = 0.85, notification = "ketamineHole"}, blockJumping = true, stumble = 0.14, swerve = {strength = 0.85}, shakyAim = {strength = 0.8}},
            {threshold = 90.0, slump = {pose = "lie", duration = {60, 90}, cooldown = {30, 60}, tunnel = 0.95, notification = "ketamineHole"}, damage = 0.5},
        },
    },

    -- PCP: dissociative high with strength/agitation, paranoia, and dangerous behavior at high values
    ["pcp"] = {
        value = {
            drain = 144.0,
        },
        arc = {onset = 25, onsetStart = 0.3, peak = 480, comedown = 480, comedownLevel = 0.55},
        visual = {preset = "pcp", from = 3.0, full = 95.0},
        effect = {
            {threshold = 5.0, strength = 1.1, face = "mood_angry_1"},
            {threshold = 20.0, walkingStyle = "move_m@buzzed", strength = 1.15, shakyAim = {strength = 0.2}, needs = {stress = 45.0}},
            {threshold = 45.0, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2}, strength = 1.2, trip = {palette = "warm", strength = 0.3, speed = 3.0}, swerve = {strength = 0.35}, shakyAim = {strength = 0.4}, paranoia = {sound = "whispers", volume = 0.5, cooldown = {30, 60}}, needs = {thirst = 30.0, stress = 70.0}},
            {threshold = 70.0, walkingStyle = "move_m@drunk@a", blurryVision = true, strength = 1.25, swerve = {strength = 0.65}, shakyAim = {strength = 0.65}, paranoia = {sound = "both", volume = 0.7, cooldown = {18, 38}}, needs = {thirst = 45.0, stress = 95.0}},
            {threshold = 90.0, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.45}, swerve = {strength = 0.85}, shakyAim = {strength = 0.85}, paranoia = {sound = "both", volume = 0.85, cooldown = {12, 25}}, needs = {stress = 120.0}, damage = 1.0},
        },
    },

    -- N2O: each balloon is a 30 second head rush, bent sound and a white-out, with a chance to fall over
    ["n2o"] = {
        value = {
            drain = 3600.0,
        },
        visual = {preset = "nitrous", from = 3.0, full = 80.0},
        effect = {
            {threshold = 5.0, rush = {duration = {6, 9}, fall = 0.15, flash = 0.6, shake = 0.8}, face = "mood_happy_1"},
            {threshold = 20.0, walkingStyle = "move_m@drunk@slightlydrunk", blurryVision = true, swerve = {strength = 0.45}, shakyAim = {strength = 0.45}},
            {threshold = 40.0, rush = {duration = {8, 10}, fall = 0.35, flash = 0.85, shake = 1.2}, walkingStyle = "move_m@drunk@a", stumble = 0.12, swerve = {strength = 0.75}, shakyAim = {strength = 0.7}},
            {threshold = 70.0, walkingStyle = "move_m@drunk@verydrunk", blockSprinting = true, blockJumping = true, stumble = 0.25, damage = 0.4},
            {threshold = 100.0, damage = 2.0},
        },
    },

    -- Poppers: a 30-60 second vasodilator head rush and pounding pulse
    ["nitrite"] = {
        value = {
            -- Drains a 30.0 sniff in about 45 seconds
            drain = 2400.0,
        },
        visual = {preset = "poppers", from = 3.0, full = 70.0},
        effect = {
            {threshold = 5.0, notification = {value = "nitrite1", play = "start"}, rush = {duration = {6, 10}, fall = 0.1, flash = 0.5, shake = 0.6}, face = "mood_excited_1"},
            {threshold = 30.0, walkingStyle = "move_m@buzzed", cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2}, swerve = {strength = 0.35}, shakyAim = {strength = 0.35}},
            {threshold = 60.0, rush = {duration = {8, 10}, fall = 0.3, flash = 0.8, shake = 1.0}, blurryVision = true, stumble = 0.1, swerve = {strength = 0.65}, shakyAim = {strength = 0.6}, damage = 0.3},
        },
    },

    -- Opioids: heroin/oxy style high with euphoria, sedation, and respiratory danger at high values
    ["opioid"] = {
        value = {
            drain = 108.0,
        },
        arc = {onset = 30, onsetStart = 0.25, peak = 600, comedown = 600, comedownLevel = 0.55},
        visual = {preset = "opioid", from = 3.0, full = 95.0},
        effect = {
            {threshold = 5.0, walkingStyle = "move_m@buzzed", needs = {stress = -35.0}},
            {threshold = 20.0, blurryVision = true, shakyAim = {strength = 0.2}, needs = {stress = -55.0}},
            {threshold = 40.0, walkingStyle = "move_m@drunk@slightlydrunk", blockSprinting = true, swerve = {strength = 0.35}, shakyAim = {strength = 0.4}, needs = {stress = -70.0}},
            {threshold = 65.0, walkingStyle = "move_m@drunk@a", blockJumping = true, stumble = 0.12, swerve = {strength = 0.6}, shakyAim = {strength = 0.65}, damage = 0.5},
            {threshold = 85.0, walkingStyle = "move_m@drunk@verydrunk", swerve = {strength = 0.85}, shakyAim = {strength = 0.85}, damage = 1.5},
            {threshold = 100.0, damage = 3.0},
        },
    },

    -- Lean: codeine and promethazine sipped from a cup, a slow heavy sedation that drags the body and turns into
    -- breathing trouble when stacked
    ["lean"] = {
        value = {
            drain = 72.0,
        },
        arc = {onset = 50, onsetStart = 0.2, peak = 720, comedown = 720, comedownLevel = 0.55},
        visual = {preset = "lean", from = 3.0, full = 100.0},
        effect = {
            {threshold = 5.0, movementSpeed = 0.96},
            {threshold = 20.0, walkingStyle = "move_m@buzzed", movementSpeed = 0.93, shakyAim = {strength = 0.15}},
            {threshold = 40.0, walkingStyle = "move_m@drunk@slightlydrunk", blurryVision = true, movementSpeed = 0.9, swerve = {strength = 0.3}, shakyAim = {strength = 0.35}},
            {threshold = 60.0, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.1}, blockSprinting = true, stumble = 0.08, movementSpeed = 0.88, swerve = {strength = 0.55}, shakyAim = {strength = 0.55}},
            {threshold = 80.0, walkingStyle = "move_m@drunk@a", cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2}, blockJumping = true, stumble = 0.15, swerve = {strength = 0.8}, shakyAim = {strength = 0.75}, damage = 0.5},
            {threshold = 95.0, damage = 2.0},
        },
    },

    -- Fentanyl: severe opioid high; dangerous effects begin early and escalate with every dose up to the overdose at 60
    ["fentanyl"] = {
        value = {
            drain = 180.0,
        },
        arc = {onset = 8, onsetStart = 0.45, peak = 240, comedown = 300, comedownLevel = 0.5},
        visual = {preset = "fentanyl", from = 3.0, full = 58.0},
        effect = {
            {threshold = 5.0, walkingStyle = "move_m@buzzed", cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.05}, shakyAim = {strength = 0.2}, needs = {stress = -45.0}},
            {threshold = 15.0, walkingStyle = "move_m@drunk@slightlydrunk", cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.12}, blockSprinting = true, swerve = {strength = 0.35}, shakyAim = {strength = 0.4}, needs = {stress = -65.0}, damage = 0.5},
            {threshold = 25.0, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2}, stumble = 0.08, swerve = {strength = 0.6}, shakyAim = {strength = 0.6}, damage = 1.0},
            {threshold = 35.0, walkingStyle = "move_m@drunk@verydrunk", cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.28}, blockJumping = true, blurryVision = true, stumble = 0.15, swerve = {strength = 0.85}, shakyAim = {strength = 0.85}, damage = 1.5},
            {threshold = 45.0, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.36}, damage = 2.0},
            {threshold = 52.0, damage = 3.0},
        },
    },

    -- Benzodiazepine: calming/sedative high with blackout-style motor impairment at high values
    ["benzodiazepine"] = {
        value = {
            drain = 108.0,
        },
        arc = {onset = 45, onsetStart = 0.2, peak = 660, comedown = 660, comedownLevel = 0.55},
        visual = {preset = "benzo", from = 3.0, full = 100.0},
        effect = {
            {threshold = 10.0, needs = {stress = -45.0}},
            {threshold = 20.0, walkingStyle = "move_m@buzzed", shakyAim = {strength = 0.15}, needs = {stress = -55.0}},
            {threshold = 45.0, walkingStyle = "move_m@drunk@slightlydrunk", blockSprinting = true, swerve = {strength = 0.35}, shakyAim = {strength = 0.35}, needs = {stress = -75.0}},
            {threshold = 70.0, walkingStyle = "move_m@drunk@a", blockJumping = true, blurryVision = true, stumble = 0.12, swerve = {strength = 0.7}, shakyAim = {strength = 0.65}, needs = {stress = -90.0}},
            {threshold = 95.0, swerve = {strength = 0.9}, shakyAim = {strength = 0.85}, damage = 0.75},
        },
    },

    -- GHB: euphoric like drink at first, then heavy and sleepy, then the blackout
    ["ghb"] = {
        value = {
            drain = 180.0,
        },
        arc = {onset = 30, onsetStart = 0.3, peak = 360, comedown = 300, comedownLevel = 0.45},
        visual = {preset = "ghb", from = 3.0, full = 90.0},
        effect = {
            {threshold = 5.0, movementSpeed = 1.03, face = "mood_happy_1", needs = {stress = -35.0}},
            {threshold = 25.0, notification = {value = "ghb1", play = "start"}, walkingStyle = "move_m@buzzed", swerve = {strength = 0.25}, shakyAim = {strength = 0.25}, needs = {stress = -50.0}},
            {threshold = 45.0, walkingStyle = "move_m@drunk@slightlydrunk", blurryVision = true, movementSpeed = 0.95, face = "mood_drunk_1", swerve = {strength = 0.5}, shakyAim = {strength = 0.5}},
            {threshold = 65.0, notification = {value = "ghb2", play = "start"}, walkingStyle = "move_m@drunk@a", blockSprinting = true, stumble = 0.12, swerve = {strength = 0.75}, shakyAim = {strength = 0.75}, damage = 0.5},
            {threshold = 80.0, blockJumping = true, blackout = {duration = {30, 50}, cooldown = {240, 360}, chance = 0.8}, swerve = {strength = 0.9}, shakyAim = {strength = 0.9}, damage = 1.0},
            {threshold = 95.0, damage = 1.5},
        },
    },

    -- Inhalants: a harsh rush with dizziness and a fall, then heavy impairment and oxygen/toxicity danger
    ["inhalant"] = {
        value = {
            drain = 720.0,
        },
        visual = {preset = "inhalant", from = 3.0, full = 95.0},
        effect = {
            {threshold = 5.0, rush = {duration = {5, 8}, fall = 0.25, flash = 0.5, shake = 1.0}},
            {threshold = 20.0, walkingStyle = "move_m@buzzed", swerve = {strength = 0.35}, shakyAim = {strength = 0.35}},
            {threshold = 45.0, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2}, blurryVision = true, rush = {duration = {6, 9}, fall = 0.45, flash = 0.7, shake = 1.2}, swerve = {strength = 0.65}, shakyAim = {strength = 0.6}},
            {threshold = 70.0, walkingStyle = "move_m@drunk@verydrunk", blockSprinting = true, blockJumping = true, slump = {pose = "lie", duration = {15, 25}, cooldown = {60, 120}, chance = 0.4, tunnel = 0.6}, swerve = {strength = 0.85}, shakyAim = {strength = 0.8}, damage = 1.0},
            {threshold = 95.0, damage = 2.0},
        },
    },

    -- Mephedrone: a short, sharp stimulant high whose comedown makes you want more
    ["cathinone"] = {
        value = {
            drain = 300.0,
        },
        arc = {onset = 20, onsetStart = 0.4, peak = 180, comedown = 240, comedownLevel = 0.45},
        visual = {preset = "mephedrone", from = 3.0, full = 100.0},
        effect = {
            {threshold = 5.0, movementSpeed = 1.05, face = "mood_excited_1"},
            -- Played on the way down, the urge to redose
            {threshold = 15.0, notification = {value = "cathinoneCraving2", play = "stop"}, movementSpeed = 1.08},
            {threshold = 30.0, notification = {value = "cathinoneCraving", play = "stop"}, movementSpeed = 1.12, body = {overheat = 0.8, thirst = 20.0}, shakyAim = {strength = 0.2}, needs = {stress = 45.0}, reaction = {force = true, facial = {dict = "facials@gen_male@base", clip = "effort_1"}, loop = {delay = {12000, 25000}}}},
            {threshold = 55.0, movementSpeed = 1.15, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.15}, trip = {palette = "warm", strength = 0.2, speed = 7.0}, shakyAim = {strength = 0.4}, paranoia = {sound = "steps", volume = 0.45, cooldown = {30, 60}}, needs = {stress = 75.0}},
            {threshold = 80.0, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.35}, blurryVision = true, shakyAim = {strength = 0.65}, paranoia = {sound = "both", volume = 0.7, cooldown = {18, 35}}, needs = {stress = 110.0}, damage = 0.75},
            {threshold = 100.0, damage = 1.5},
        },
    },
}