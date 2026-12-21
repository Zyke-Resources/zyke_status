-- The visual layer: zyke_status draws every screen effect itself, on a WebGL page over the game, see the README
-- "Visual layer". GTA's own screen effects (timecycle modifiers, postfx, screen blur) are never used, so any number of
-- effects stack and no other script can clear them

Config.Visuals = {
    -- "auto" blurs, warps and grades the game's picture when the player's client can read it, and falls back to tints,
    -- vignettes, patterns and flashes for that player when it can not (GTA V Enhanced, or DLSS)
    -- false gives every player the fallback
    gamePicture = "auto",
    -- Share of the screen's resolution every look with the game's picture is drawn at, for every player
    pictureScale = 1.0,
    -- The most of a player's graphics card the looks may take, 0.06 is about 7 of 120 FPS. Each client measures itself: a
    -- fast card always shows the full picture, a slower one draws it smaller first and then less often. false never does
    gpuLimit = 0.06,
    -- How a status's look grows between its `from` and `full` (see `visual` in the README): 1.0 grows evenly, below
    -- 1.0 a first dose shows more and later doses still add to it
    dosePower = 0.45,
    -- Timecycle modifier names configs used before the visual layer, each draws the preset next to it
    -- A preset name works anywhere a timecycle name did, see the README for the list
    timecycles = {
        DaxTrip03 = "acidFilm",
        MP_Arena_theme_storm = "blueStorm",
        BarryFadeOut = "whiteHaze",
        BikerFilter = "bikerSepia",
        NG_filmnoir_BW01 = "noir",
        NG_filmic11 = "brightMono",
        ArenaEMP_Blend = "empGlitch",
        phone_cam11 = "dullFilm",
        DanceIntensity02 = "redHeat",
        WeaponUpgrade = "blueDark",
        InchPurple02 = "purpleTint",
        BeastLaunch01 = "redTint",
        BeastLaunch02 = "brightCorners",
        NG_filmic15 = "warmFaded",
        glasses_yellow = "yellowLens",
        Dax_TripBlend01 = "softBlue",
        glasses_Darkblue = "deepBlue",
        jewel_gas = "gasHaze",
        drug_wobbly = "wobbly",
        Drug_deadman = "deadman",
        rply_vignette = "vignette",
        REDMIST_blend = "redMist",
        glasses_pink = {preset = "lens", colour = "#ff4fd8"},
        glasses_green = {preset = "lens", colour = "#5dff7a"},
        glasses_blue = {preset = "lens", colour = "#4f8bff"},
        glasses_orange = {preset = "lens", colour = "#ff9a3c"},
        glasses_purple = {preset = "lens", colour = "#a45cff"},
        glasses_red = {preset = "lens", colour = "#ff4040"},
    },
    -- Drawn for a name that is neither a preset nor in the list above
    unknown = "softBlue",
    -- Colours of the trip palettes in Config.DrugEffects.trip.palettes, a palette may also name "#rrggbb" colours
    colours = {
        glasses_pink = "#ff4fd8",
        glasses_green = "#5dff7a",
        glasses_blue = "#4f8bff",
        glasses_orange = "#ff9a3c",
        glasses_purple = "#a45cff",
        glasses_yellow = "#ffe14a",
        glasses_red = "#ff4040",
        glasses_Darkblue = "#3c50ff",
    },
}