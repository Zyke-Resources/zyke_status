Config.Status.high = {
    -- Base (fallback for unknown drug highs): light altered perception with moderate impairment at high values
    ["base"] = {
        value = {
            drain = 108.0,
        },
        effect = {
            {threshold = 15.0, screenEffect = {value = "Dax_TripBlend01", intensity = 0.5}},
            {threshold = 35.0, screenEffect = {value = "Dax_TripBlend01", intensity = 0.6}, walkingStyle = "move_m@buzzed"},
            {threshold = 65.0, screenEffect = {value = "Dax_TripBlend01", intensity = 0.8}, blurryVision = true},
            {threshold = 85.0, screenEffect = {value = "Dax_TripBlend01", intensity = 1.0}, walkingStyle = "move_m@drunk@slightlydrunk"},
        },
    },

    -- THC: cannabis high with altered senses, relaxation, coordination loss, and paranoia at high values
    ["thc"] = {
        value = {
            drain = 180.0,
        },
        effect = {
            {threshold = 10.0, screenEffect = {value = "glasses_yellow", intensity = 0.6}},
            {threshold = 25.0, screenEffect = {value = "glasses_yellow", intensity = 0.8}, walkingStyle = "move_m@buzzed"},
            {threshold = 45.0, screenEffect = {value = "glasses_yellow", intensity = 0.8}, blurryVision = true},
            {threshold = 65.0, screenEffect = {value = "glasses_yellow", intensity = 1.0}, walkingStyle = "move_m@drunk@slightlydrunk"},
            {threshold = 80.0, screenEffect = {value = "glasses_yellow", intensity = 1.1}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2}, walkingStyle = "move_m@drunk@a"},
            {threshold = 95.0, screenEffect = {value = "glasses_yellow", intensity = 1.2}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.35}, blurryVision = true},
        },
    },

    -- Synthetic cannabinoids: spice/K2 style high with harsher panic, psychosis, and health danger
    ["synthetic_cannabinoid"] = {
        value = {
            drain = 216.0,
        },
        effect = {
            {threshold = 10.0, screenEffect = {value = "MP_Arena_theme_storm", intensity = 0.8}},
            {threshold = 25.0, screenEffect = {value = "MP_Arena_theme_storm", intensity = 1.0}, walkingStyle = "move_m@buzzed"},
            {threshold = 45.0, screenEffect = {value = "MP_Arena_theme_storm", intensity = 1.0}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.25}, blurryVision = true},
            {threshold = 65.0, screenEffect = {value = "MP_Arena_theme_storm", intensity = 1.0}, walkingStyle = "move_m@drunk@a", blockJumping = true},
            {threshold = 85.0, screenEffect = {value = "MP_Arena_theme_storm", intensity = 1.0}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.45}, blockSprinting = true, damage = 0.75},
            {threshold = 100.0, damage = 2.0},
        },
    },

    -- Nicotine: short stimulant buzz that becomes dizzy and nauseating when stacked
    ["nicotine"] = {
        value = {
            drain = 252.0,
        },
        effect = {
            {threshold = 5.0, screenEffect = {value = "NG_filmic15", intensity = 0.45}, movementSpeed = 1.02},
            {threshold = 15.0, screenEffect = {value = "NG_filmic15", intensity = 0.6}, movementSpeed = 1.04},
            {threshold = 30.0, screenEffect = {value = "NG_filmic15", intensity = 0.7}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.05}},
            {threshold = 50.0, screenEffect = {value = "NG_filmic15", intensity = 0.7}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.1}},
            {threshold = 70.0, screenEffect = {value = "NG_filmic15", intensity = 0.8}, blurryVision = true},
        },
    },

    -- Cocaine: stimulant high with energy, sensory intensity, anxiety, paranoia, and cardiac danger
    ["cocaine"] = {
        value = {
            drain = 288.0,
        },
        effect = {
            {threshold = 5.0, screenEffect = {value = "DanceIntensity02", intensity = 0.6}, movementSpeed = 1.08, face = "mood_excited_1"},
            {threshold = 20.0, screenEffect = {value = "DanceIntensity02", intensity = 0.9}, movementSpeed = 1.15},
            {threshold = 40.0, screenEffect = {value = "DanceIntensity02", intensity = 1.0}, movementSpeed = 1.2, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.05}},
            {threshold = 65.0, screenEffect = {value = "DanceIntensity02", intensity = 1.1}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2}},
            {threshold = 85.0, screenEffect = {value = "DanceIntensity02", intensity = 1.3}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.35}, damage = 0.5},
            {threshold = 100.0, damage = 2.0},
        },
    },

    -- Crack: shorter and harsher cocaine high with quicker danger escalation
    ["crack"] = {
        value = {
            drain = 432.0,
        },
        effect = {
            {threshold = 5.0, screenEffect = {value = "DaxTrip03", intensity = 0.8}, movementSpeed = 1.12, rush = {duration = {4, 6}, flash = 0.35, shake = 0.5}, face = "mood_excited_1"},
            {threshold = 20.0, screenEffect = {value = "DaxTrip03", intensity = 1.0}, movementSpeed = 1.18, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.08}},
            {threshold = 40.0, screenEffect = {value = "DaxTrip03", intensity = 1.1}, movementSpeed = 1.2, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.22}},
            {threshold = 65.0, screenEffect = {value = "DaxTrip03", intensity = 1.35}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.4}, blurryVision = true, damage = 0.75},
            {threshold = 90.0, damage = 1.5},
            {threshold = 100.0, damage = 3.0},
        },
    },

    -- Meth: long stimulant high with restlessness, paranoia, hallucinations, and body strain
    ["meth"] = {
        value = {
            drain = 144.0,
        },
        effect = {
            {threshold = 5.0, screenEffect = {value = "DaxTrip03", intensity = 0.6}, movementSpeed = 1.08},
            {threshold = 20.0, screenEffect = {value = "DaxTrip03", intensity = 0.9}, movementSpeed = 1.15},
            {threshold = 45.0, screenEffect = {value = "DaxTrip03", intensity = 1.1}, movementSpeed = 1.2, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.15}},
            {threshold = 65.0, screenEffect = {value = "DaxTrip03", intensity = 1.3}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.3}},
            {threshold = 85.0, screenEffect = {value = "DaxTrip03", intensity = 1.4}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.45}, blurryVision = true, damage = 0.75},
            {threshold = 100.0, damage = 2.0},
        },
    },

    -- Amphetamine: speed/amphetamine high with energy, focus, a clenched jaw, jitter, and high-dose strain
    ["amphetamine"] = {
        value = {
            drain = 216.0,
        },
        effect = {
            {threshold = 5.0, screenEffect = {value = "DanceIntensity02", intensity = 0.5}, movementSpeed = 1.05, face = "mood_excited_1"},
            {threshold = 20.0, screenEffect = {value = "DanceIntensity02", intensity = 0.7}, movementSpeed = 1.1, body = {overheat = 0.6, thirst = 15.0}},
            {threshold = 45.0, screenEffect = {value = "DanceIntensity02", intensity = 0.9}, movementSpeed = 1.15, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.08}, reaction = {force = true, facial = {dict = "facials@gen_male@base", clip = "effort_1"}, loop = {delay = {12000, 25000}}}},
            {threshold = 70.0, screenEffect = {value = "DanceIntensity02", intensity = 1.0}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.25}},
            {threshold = 95.0, screenEffect = {value = "DanceIntensity02", intensity = 1.0}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.35}, damage = 0.75},
        },
    },

    -- MDMA: warm euphoric rush that peaks and comes down, a clenched jaw, thirst, and overheating when dancing in the heat
    ["mdma"] = {
        value = {
            drain = 144.0,
        },
        -- Seconds, see the README "Drug experiences"
        arc = {onset = 45, onsetStart = 0.2, peak = 600, comedown = 600, comedownLevel = 0.5},
        effect = {
            {threshold = 5.0, notification = {value = "mdma1", play = "start"}, screenEffect = {value = "DanceIntensity02", intensity = 0.4}, movementSpeed = 1.03, face = "mood_happy_1"},
            {threshold = 20.0, screenEffect = {value = "DanceIntensity02", intensity = 0.7}, movementSpeed = 1.08, trip = {palette = "warm", strength = 0.2, speed = 8.0}, body = {overheat = 1.0, thirst = 30.0}},
            {threshold = 45.0, screenEffect = {value = "DanceIntensity02", intensity = 0.9}, movementSpeed = 1.12, body = {overheat = 1.3, thirst = 45.0}, reaction = {force = true, facial = {dict = "facials@gen_male@base", clip = "effort_1"}, loop = {delay = {12000, 25000}}}},
            {threshold = 70.0, screenEffect = {value = "DanceIntensity02", intensity = 1.0}, movementSpeed = 1.15, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.15}, body = {overheat = 1.6, thirst = 60.0}},
            {threshold = 90.0, notification = {value = "mdmaTooMuch", play = "start"}, screenEffect = {value = "DanceIntensity02", intensity = 1.2}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.3}, damage = 0.75},
            {threshold = 100.0, damage = 1.5},
        },
    },

    -- LSD: a long trip that comes up slowly, colours pulsing over the world and visions at the peak, then a slow comedown
    ["lsd"] = {
        value = {
            drain = 72.0,
        },
        arc = {onset = 120, onsetStart = 0.15, peak = 900, comedown = 900, comedownLevel = 0.5},
        effect = {
            {threshold = 5.0, notification = {value = "lsd1", play = "start"}, screenEffect = {value = "Dax_TripBlend01", intensity = 0.5}},
            {threshold = 20.0, screenEffect = {value = "DaxTrip03", intensity = 0.6}, trip = {palette = "acid", strength = 0.35, speed = 7.0}, face = "mood_happy_1"},
            {threshold = 45.0, screenEffect = {value = "DaxTrip03", intensity = 0.9}, trip = {palette = "acid", strength = 0.6, speed = 6.0, visions = 0.1}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.08}},
            {threshold = 70.0, notification = {value = "lsdPeak", play = "start"}, screenEffect = {value = "DaxTrip03", intensity = 1.1}, trip = {palette = "acid", strength = 0.85, speed = 5.0, visions = 0.25}, walkingStyle = "move_m@buzzed", blurryVision = true},
            {threshold = 90.0, screenEffect = {value = "DaxTrip03", intensity = 1.3}, trip = {palette = "acid", strength = 1.0, speed = 4.0, visions = 0.4}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2}, blockJumping = true, stumble = 0.1},
        },
    },

    -- 2C-B: a lighter, shorter and more colourful trip than LSD, with the warm body of MDMA
    ["phenethylamine"] = {
        value = {
            drain = 108.0,
        },
        arc = {onset = 60, onsetStart = 0.2, peak = 600, comedown = 480, comedownLevel = 0.55},
        effect = {
            {threshold = 5.0, notification = {value = "phenethylamine1", play = "start"}, screenEffect = {value = "Dax_TripBlend01", intensity = 0.5}, face = "mood_happy_1"},
            {threshold = 20.0, screenEffect = {value = "Dax_TripBlend01", intensity = 0.8}, trip = {palette = "nexus", strength = 0.35, speed = 6.0}, movementSpeed = 1.04},
            {threshold = 45.0, trip = {palette = "nexus", strength = 0.6, speed = 5.0, visions = 0.05}, movementSpeed = 1.06, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.05}, body = {overheat = 0.6, thirst = 15.0}},
            {threshold = 70.0, screenEffect = {value = "DaxTrip03", intensity = 0.8}, trip = {palette = "nexus", strength = 0.8, speed = 4.5, visions = 0.15}, walkingStyle = "move_m@buzzed", blurryVision = true},
            {threshold = 90.0, screenEffect = {value = "DaxTrip03", intensity = 1.0}, trip = {palette = "nexus", strength = 0.95, speed = 4.0, visions = 0.25}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.15}, stumble = 0.08},
        },
    },

    -- Psilocybin: a mushroom trip that comes up slowly, softer colours and a breathing, wobbling world at the peak
    ["psilocybin"] = {
        value = {
            drain = 90.0,
        },
        arc = {onset = 120, onsetStart = 0.1, peak = 900, comedown = 900, comedownLevel = 0.5},
        effect = {
            {threshold = 5.0, screenEffect = {value = "Dax_TripBlend01", intensity = 0.7}},
            {threshold = 20.0, screenEffect = {value = "Dax_TripBlend01", intensity = 0.9}, trip = {palette = "soft", strength = 0.3, speed = 9.0}, face = "mood_happy_1"},
            {threshold = 45.0, screenEffect = {value = "Dax_TripBlend01", intensity = 1.1}, trip = {palette = "soft", strength = 0.55, speed = 8.0, visions = 0.08}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.05}},
            {threshold = 70.0, screenEffect = {value = "drug_wobbly", intensity = 0.7}, trip = {palette = "soft", strength = 0.75, speed = 7.0, visions = 0.2}, walkingStyle = "move_m@buzzed", blurryVision = true},
            {threshold = 90.0, screenEffect = {value = "drug_wobbly", intensity = 1.0}, trip = {palette = "soft", strength = 0.9, speed = 6.0, visions = 0.3}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2}},
        },
    },

    -- DMT: a minutes-long breakthrough that hits within seconds, sits you down and shows you things
    ["dmt"] = {
        value = {
            drain = 900.0,
        },
        arc = {onset = 8, onsetStart = 0.3, peak = 60, comedown = 90, comedownLevel = 0.5},
        effect = {
            {threshold = 5.0, screenEffect = {value = "DaxTrip03", intensity = 0.8}, trip = {palette = "breakthrough", strength = 0.5, speed = 3.0}},
            {threshold = 30.0, screenEffect = {value = "DaxTrip03", intensity = 1.1}, trip = {palette = "breakthrough", strength = 0.8, speed = 2.5, visions = 0.3}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.15}, blockSprinting = true},
            {threshold = 60.0, screenEffect = {value = "DaxTrip03", intensity = 1.4}, trip = {palette = "breakthrough", strength = 1.0, speed = 2.0, visions = 0.6}, slump = {pose = "sit", duration = {35, 60}, cooldown = {60, 90}, tunnel = 0.0, notification = "dmtBreakthrough"}, blockJumping = true},
            {threshold = 90.0, blurryVision = true, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.3}},
        },
    },

    -- Salvia: an abrupt few minutes where the world turns sideways and pulls you to the ground
    ["salvia"] = {
        value = {
            drain = 720.0,
        },
        effect = {
            {threshold = 5.0, screenEffect = {value = "ArenaEMP_Blend", intensity = 0.8}, rush = {duration = {5, 7}, fall = 0.3, flash = 0.4, shake = 1.0}},
            {threshold = 20.0, screenEffect = {value = "ArenaEMP_Blend", intensity = 1.1}, trip = {palette = "breakthrough", strength = 0.6, speed = 2.5, visions = 0.3}},
            {threshold = 45.0, screenEffect = {value = "ArenaEMP_Blend", intensity = 1.3}, walkingStyle = "move_m@buzzed", cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.25}, blockSprinting = true},
            {threshold = 70.0, screenEffect = {value = "ArenaEMP_Blend", intensity = 1.45}, trip = {palette = "breakthrough", strength = 0.9, speed = 2.0, visions = 0.5}, slump = {pose = "lie", duration = {25, 45}, cooldown = {60, 90}, notification = "salviaFall"}, blockJumping = true},
        },
    },

    -- Ketamine: floaty and detached, then the k-hole: you sink to the ground, awake but unable to move
    ["ketamine"] = {
        value = {
            drain = 180.0,
        },
        arc = {onset = 20, onsetStart = 0.4, peak = 300, comedown = 300, comedownLevel = 0.7},
        effect = {
            {threshold = 5.0, screenEffect = {value = "phone_cam11", intensity = 0.5}, face = "mood_drunk_1"},
            {threshold = 20.0, screenEffect = {value = "phone_cam11", intensity = 0.8}, walkingStyle = "move_m@buzzed", trip = {palette = "kitty", strength = 0.25, speed = 10.0}},
            {threshold = 45.0, notification = {value = "ketamine1", play = "start"}, screenEffect = {value = "phone_cam11", intensity = 1.1}, walkingStyle = "move_m@drunk@slightlydrunk", blurryVision = true, blockSprinting = true, movementSpeed = 0.92, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.15}},
            {threshold = 70.0, screenEffect = {value = "phone_cam11", intensity = 1.2}, slump = {pose = "sit", duration = {45, 75}, cooldown = {40, 80}, tunnel = 0.85, notification = "ketamineHole"}, blockJumping = true, stumble = 0.14},
            {threshold = 90.0, screenEffect = {value = "phone_cam11", intensity = 1.2}, slump = {pose = "lie", duration = {60, 90}, cooldown = {30, 60}, tunnel = 0.95, notification = "ketamineHole"}, damage = 0.5},
        },
    },

    -- PCP: dissociative high with strength/agitation, paranoia, and dangerous behavior at high values
    ["pcp"] = {
        value = {
            drain = 144.0,
        },
        effect = {
            {threshold = 5.0, screenEffect = {value = "BikerFilter", intensity = 0.6}, strength = 1.1, face = "mood_angry_1"},
            {threshold = 20.0, screenEffect = {value = "BikerFilter", intensity = 0.8}, walkingStyle = "move_m@buzzed", strength = 1.15},
            {threshold = 45.0, screenEffect = {value = "BikerFilter", intensity = 1.0}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2}, strength = 1.2, trip = {palette = "warm", strength = 0.3, speed = 3.0}},
            {threshold = 70.0, screenEffect = {value = "BikerFilter", intensity = 1.3}, walkingStyle = "move_m@drunk@a", blurryVision = true, strength = 1.25},
            {threshold = 90.0, screenEffect = {value = "BikerFilter", intensity = 1.4}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.45}, damage = 1.0},
        },
    },

    -- N2O: each balloon is a 30 second head rush, bent sound and a white-out, with a chance to fall over
    ["n2o"] = {
        value = {
            drain = 3600.0,
        },
        effect = {
            {threshold = 5.0, screenEffect = {value = "BeastLaunch02", intensity = 0.7}, rush = {duration = {6, 9}, fall = 0.15, flash = 0.6, shake = 0.8}, face = "mood_happy_1"},
            {threshold = 20.0, screenEffect = {value = "BeastLaunch02", intensity = 0.9}, walkingStyle = "move_m@drunk@slightlydrunk", blurryVision = true},
            {threshold = 40.0, screenEffect = {value = "BeastLaunch02", intensity = 1.1}, rush = {duration = {8, 10}, fall = 0.35, flash = 0.85, shake = 1.2}, walkingStyle = "move_m@drunk@a", stumble = 0.12},
            {threshold = 70.0, screenEffect = {value = "BeastLaunch02", intensity = 1.35}, walkingStyle = "move_m@drunk@verydrunk", blockSprinting = true, blockJumping = true, stumble = 0.25, damage = 0.4},
            {threshold = 100.0, damage = 2.0},
        },
    },

    -- Poppers: a 30-60 second head rush with a red flush and a pounding head
    ["nitrite"] = {
        value = {
            -- Drains a 30.0 sniff in about 45 seconds
            drain = 2400.0,
        },
        effect = {
            {threshold = 5.0, notification = {value = "nitrite1", play = "start"}, screenEffect = {value = "BeastLaunch01", intensity = 0.8}, rush = {duration = {6, 10}, fall = 0.1, flash = 0.5, shake = 0.6, tint = "BeastLaunch01"}, face = "mood_excited_1"},
            {threshold = 30.0, screenEffect = {value = "BeastLaunch01", intensity = 1.1}, walkingStyle = "move_m@buzzed", cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2}},
            {threshold = 60.0, screenEffect = {value = "BeastLaunch01", intensity = 1.3}, rush = {duration = {8, 10}, fall = 0.3, flash = 0.8, shake = 1.0, tint = "BeastLaunch01"}, blurryVision = true, stumble = 0.1, damage = 0.3},
        },
    },

    -- Opioids: heroin/oxy style high with euphoria, sedation, and respiratory danger at high values
    ["opioid"] = {
        value = {
            drain = 108.0,
        },
        effect = {
            {threshold = 5.0, screenEffect = {value = "InchPurple02", intensity = 0.6}, walkingStyle = "move_m@buzzed"},
            {threshold = 20.0, screenEffect = {value = "InchPurple02", intensity = 0.8}, blurryVision = true},
            {threshold = 40.0, screenEffect = {value = "InchPurple02", intensity = 1.0}, walkingStyle = "move_m@drunk@slightlydrunk", blockSprinting = true},
            {threshold = 65.0, screenEffect = {value = "InchPurple02", intensity = 1.3}, walkingStyle = "move_m@drunk@a", blockJumping = true, stumble = 0.12, damage = 0.5},
            {threshold = 85.0, screenEffect = {value = "InchPurple02", intensity = 1.4}, walkingStyle = "move_m@drunk@verydrunk", damage = 1.5},
            {threshold = 100.0, damage = 3.0},
        },
    },

    -- Lean: codeine and promethazine sipped from a cup, a slow heavy sedation that drags the body and turns into
    -- breathing trouble when stacked
    ["lean"] = {
        value = {
            drain = 72.0,
        },
        effect = {
            {threshold = 5.0, screenEffect = {value = "InchPurple02", intensity = 0.35}, movementSpeed = 0.96},
            {threshold = 20.0, screenEffect = {value = "InchPurple02", intensity = 0.55}, walkingStyle = "move_m@buzzed", movementSpeed = 0.93},
            {threshold = 40.0, screenEffect = {value = "InchPurple02", intensity = 0.75}, walkingStyle = "move_m@drunk@slightlydrunk", blurryVision = true, movementSpeed = 0.9},
            {threshold = 60.0, screenEffect = {value = "InchPurple02", intensity = 0.95}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.1}, blockSprinting = true, stumble = 0.08, movementSpeed = 0.88},
            {threshold = 80.0, screenEffect = {value = "InchPurple02", intensity = 1.15}, walkingStyle = "move_m@drunk@a", cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2}, blockJumping = true, stumble = 0.15, damage = 0.5},
            {threshold = 95.0, damage = 2.0},
        },
    },

    -- Fentanyl: severe opioid high; dangerous effects begin early and escalate quickly
    ["fentanyl"] = {
        value = {
            drain = 180.0,
        },
        effect = {
            {threshold = 5.0, screenEffect = {value = "BarryFadeOut", intensity = 1.0}, walkingStyle = "move_m@buzzed", cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.1}},
            {threshold = 10.0, screenEffect = {value = "BarryFadeOut", intensity = 1.3}, walkingStyle = "move_m@drunk@slightlydrunk", blockSprinting = true, stumble = 0.12, damage = 1.0},
            {threshold = 20.0, screenEffect = {value = "BarryFadeOut", intensity = 1.35}, walkingStyle = "move_m@drunk@verydrunk", blockJumping = true, blurryVision = true, damage = 2.0},
            {threshold = 35.0, damage = 3.0},
            {threshold = 50.0, damage = 4.0},
        },
    },

    -- Benzodiazepine: calming/sedative high with blackout-style motor impairment at high values
    ["benzodiazepine"] = {
        value = {
            drain = 108.0,
        },
        effect = {
            {threshold = 5.0, screenEffect = {value = "phone_cam11", intensity = 0.5}},
            {threshold = 20.0, screenEffect = {value = "phone_cam11", intensity = 0.7}, walkingStyle = "move_m@buzzed"},
            {threshold = 45.0, screenEffect = {value = "phone_cam11", intensity = 1.0}, walkingStyle = "move_m@drunk@slightlydrunk", blockSprinting = true},
            {threshold = 70.0, screenEffect = {value = "phone_cam11", intensity = 1.2}, walkingStyle = "move_m@drunk@a", blockJumping = true, blurryVision = true, stumble = 0.12},
            {threshold = 95.0, screenEffect = {value = "phone_cam11", intensity = 1.35}, damage = 0.75},
        },
    },

    -- GHB: euphoric like drink at first, then heavy and sleepy, then the blackout
    ["ghb"] = {
        value = {
            drain = 180.0,
        },
        arc = {onset = 30, onsetStart = 0.3},
        effect = {
            {threshold = 5.0, screenEffect = {value = "InchPurple02", intensity = 0.5}, movementSpeed = 1.03, face = "mood_happy_1"},
            {threshold = 25.0, notification = {value = "ghb1", play = "start"}, screenEffect = {value = "InchPurple02", intensity = 0.7}, walkingStyle = "move_m@buzzed"},
            {threshold = 45.0, screenEffect = {value = "InchPurple02", intensity = 0.9}, walkingStyle = "move_m@drunk@slightlydrunk", blurryVision = true, movementSpeed = 0.95, face = "mood_drunk_1"},
            {threshold = 65.0, notification = {value = "ghb2", play = "start"}, screenEffect = {value = "InchPurple02", intensity = 1.1}, walkingStyle = "move_m@drunk@a", blockSprinting = true, stumble = 0.12, damage = 0.5},
            {threshold = 80.0, screenEffect = {value = "InchPurple02", intensity = 1.3}, blockJumping = true, blackout = {duration = {30, 50}, cooldown = {240, 360}, chance = 0.8}, damage = 1.0},
            {threshold = 95.0, damage = 1.5},
        },
    },

    -- Inhalants: a harsh rush with dizziness and a fall, then heavy impairment and oxygen/toxicity danger
    ["inhalant"] = {
        value = {
            drain = 720.0,
        },
        effect = {
            {threshold = 5.0, screenEffect = {value = "BikerFilter", intensity = 0.8}, rush = {duration = {5, 8}, fall = 0.25, flash = 0.5, shake = 1.0}},
            {threshold = 20.0, screenEffect = {value = "BikerFilter", intensity = 0.9}, walkingStyle = "move_m@buzzed"},
            {threshold = 45.0, screenEffect = {value = "BikerFilter", intensity = 1.1}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.2}, blurryVision = true, rush = {duration = {6, 9}, fall = 0.45, flash = 0.7, shake = 1.2}},
            {threshold = 70.0, screenEffect = {value = "BikerFilter", intensity = 1.2}, walkingStyle = "move_m@drunk@verydrunk", blockSprinting = true, blockJumping = true, slump = {pose = "lie", duration = {15, 25}, cooldown = {60, 120}, chance = 0.4, tunnel = 0.6}, damage = 1.0},
            {threshold = 95.0, screenEffect = {value = "BikerFilter", intensity = 1.3}, damage = 2.0},
        },
    },

    -- Mephedrone: a short, sharp stimulant high whose comedown makes you want more
    ["cathinone"] = {
        value = {
            drain = 300.0,
        },
        arc = {onset = 20, onsetStart = 0.4, peak = 180, comedown = 240, comedownLevel = 0.45},
        effect = {
            {threshold = 5.0, screenEffect = {value = "DanceIntensity02", intensity = 0.5}, movementSpeed = 1.05, face = "mood_excited_1"},
            -- Played on the way down, the urge to redose
            {threshold = 15.0, notification = {value = "cathinoneCraving2", play = "stop"}, movementSpeed = 1.08},
            {threshold = 30.0, notification = {value = "cathinoneCraving", play = "stop"}, screenEffect = {value = "DanceIntensity02", intensity = 0.8}, movementSpeed = 1.12, body = {overheat = 0.8, thirst = 20.0}, reaction = {force = true, facial = {dict = "facials@gen_male@base", clip = "effort_1"}, loop = {delay = {12000, 25000}}}},
            {threshold = 55.0, screenEffect = {value = "DanceIntensity02", intensity = 1.0}, movementSpeed = 1.15, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.15}, trip = {palette = "warm", strength = 0.2, speed = 7.0}},
            {threshold = 80.0, screenEffect = {value = "DanceIntensity02", intensity = 1.2}, cameraShaking = {value = "DRUNK_SHAKE", intensity = 0.35}, blurryVision = true, damage = 0.75},
            {threshold = 100.0, damage = 1.5},
        },
    },
}