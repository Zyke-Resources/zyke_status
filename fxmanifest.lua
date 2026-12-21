fx_version "cerulean"
game "gta5"
lua54 "yes"
author "https://discord.zykeresources.com"
version "1.1.0"

-- The visual layer, built from nui_source
ui_page "nui/index.html"

files {
    "nui/**/*",
    "locales/*.lua",

    -- Loader recognition
    "client/**/*",
    "shared/**/*",
    "dev/client/**/*",
    "effect_manager/**/*",
    "statuses/**/*",
    "shortcuts/**/*",
    "compatibility/**/*",

    "stream/zyke_status_props.ytyp",
}

data_file "DLC_ITYP_REQUEST" "stream/zyke_status_props.ytyp"

-- zyke_lib systems this resource uses, zyke_lib only waits for these while it starts
zyke_systems {
    "death",
    "framework",
    "interaction",
    "inventory",
    "notification",
    "target",
}

-- Shows each player the language they picked, see zyke_lib's README
zyke_player_language "yes"

-- Other resources look for this before they hand zyke_status a dose that lands later (QueueDose)
zyke_delayed_doses "yes"

shared_script "@zyke_lib/imports.lua"

loader {
    "server:@oxmysql/lib/MySQL.lua",
    "server:@zyke_lib/versionchecker.lua",

    -- Shared files
    "shared/config.lua",
    "shared/treatment.lua",
    "shared/treatment_props.lua",
    "shared/visuals.lua",
    "shared/drug_effects.lua",
    "shared/functions.lua",
    "shared/felt_value.lua",
    "shared/combinations.lua",

    -- Server only
    "server/database.lua",
    "server/main.lua",

    -- Statuses, we register these early because they have no dependencies except the Cache existing
    "server/register_statuses.lua",
    "shared:statuses/registry.lua",
    "shared/status_effects.lua",
    "shared/effect_defaults.lua",

    "server/functions.lua",
    "server/body_record.lua",
    "server/delayed_doses.lua",
    "server/addiction_use.lua",

    "server/events.lua",
    "server/freeze_status.lua",
    "server/decrease_notification.lua",

    "server/direct_effects/functions.lua",
    "server/direct_effects/events.lua",

    "server/overdose.lua",
    "server/drug_effects.lua",
    "server/needs.lua",

    "dev/server/main.lua",
    "shortcuts/server.lua",
    "compatibility/server.lua",

    "server/utils/command_utils.lua",
    "server/commands/heal.lua",
    "server/commands/freeze_status.lua",

    "server/reaction_sounds.lua",

    "server/treatment/common.lua",
    "server/treatment/pump.lua",
    "server/treatment/rehab.lua",

    "server/effect_reader.lua",
    "server/looks.lua",
    "server/effect_basics.lua",
    "server/status_effects.lua",

    "server/initialize.lua",

    -- Client only
    "client/main.lua",
    "client/visuals.lua",
    "client/looks.lua",

    "client/functions.lua",
    "client/events.lua",
    "client/commands/check_stress.lua",

    "client:effect_manager/queue.lua",
    "client:effect_manager/timing.lua",
    "client:effect_manager/visual_doses.lua",
    "client:effect_manager/main.lua",
    "client:effect_manager/hold.lua",
    "client:effect_manager/effects/screenEffect.lua",
    "client:effect_manager/effects/movementSpeed.lua",
    "client:effect_manager/effects/walkingStyle.lua",
    "client:effect_manager/effects/blurryVision.lua",
    "client:effect_manager/effects/cameraShaking.lua",
    "client:effect_manager/effects/strength.lua",
    "client:effect_manager/effects/blockJumping.lua",
    "client:effect_manager/effects/blockSprinting.lua",
    "client:effect_manager/effects/stumble.lua",
    "client:effect_manager/effects/reaction.lua",
    "client:effect_manager/effects/slump.lua",
    "client:effect_manager/effects/blackout.lua",
    "client:effect_manager/effects/trip.lua",
    "client:effect_manager/effects/rush.lua",
    "client:effect_manager/effects/body.lua",
    "client:effect_manager/effects/face.lua",
    "client:effect_manager/effects/swerve.lua",
    "client:effect_manager/effects/shakyAim.lua",
    "client:effect_manager/effects/paranoia.lua",

    "client/overdose.lua",
    "client/status_effects.lua",
    "client/treatment/pump_scene.lua",
    "client/treatment/consent.lua",
    "client/treatment/pump.lua",
    "client/treatment/rehab.lua",

    "client/small_resources/driving.lua",
    "client/small_resources/shooting.lua",
    "client/small_resources/stat_decimals.lua",

    "client:statuses/cold/clothing.lua",
    "client:statuses/cold/client.lua",

    "dev/client/hud.lua",
    "shortcuts/client.lua",
    "compatibility/client.lua",
}

provides {
    "esx_status"
}

dependency "zyke_lib"