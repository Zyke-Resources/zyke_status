-- Models, clips and attach points of the stomach pump. A model in `final` is used once it streams, `standIn` until then,
-- picked on each client with IsModelInCdimage. The server reads only the clip lengths, which both tables share

---@class PumpPropSpec
---@field model string
---@field bone? integer @ Ped bone, nil for a prop that stands on the ground
---@field offset vector3 @ From the bone, or from the patient's mouth along the medic's heading for one on the ground
---@field rotation vector3

---@class PumpClip
---@field dict string
---@field clip string
---@field flag integer
---@field duration? integer @ Milliseconds the server keeps the hands busy for

PumpProps = {
    final = {
        -- The lavage funnel with its tube end, held in the right fist with the mouth up
        funnel = {model = "zyke_status_lavage_funnel", bone = 57005, offset = vector3(0.10, 0.02, -0.02), rotation = vector3(-80.0, 0.0, 0.0)},
        -- The charcoal tub, poured from in the left hand
        charcoal = {model = "zyke_shroom_charcoal_tub", bone = 18905, offset = vector3(0.12, 0.03, 0.03), rotation = vector3(-90.0, 0.0, 0.0)},
    },
    standIn = {
        funnel = {model = "prop_cs_paper_cup", bone = 57005, offset = vector3(0.10, 0.02, -0.02), rotation = vector3(180.0, 0.0, 0.0)},
        charcoal = {model = "prop_cs_pills", bone = 18905, offset = vector3(0.12, 0.03, 0.03), rotation = vector3(-90.0, 0.0, 0.0)},
    },
    -- GTA's own, the same in both
    bottle = {model = "prop_ld_flow_bottle", bone = 18905, offset = vector3(0.12, 0.02, 0.02), rotation = vector3(-100.0, 0.0, 0.0)},
    -- Degrees the bottle tips over as a flush pours, from upright in the hand to empty
    bottleTilt = 115.0,
    -- On the ground, from the patient's mouth: x to the medic's right, y away from the medic, z up
    bucket = {model = "prop_cs_bucket_s", offset = vector3(0.0, 0.25, -0.05), rotation = vector3(0.0, 0.0, 0.0)},
    -- The funnel resting on the bucket's rim while the stomach drains, from the bucket
    funnelOnBucket = {offset = vector3(0.08, 0.0, 0.20), rotation = vector3(180.0, 0.0, 0.0)},
    -- The open bag beside the medic's knee, from the medic
    bag = {model = "prop_med_bag_01b", offset = vector3(0.45, 0.15, -0.98), rotation = vector3(0.0, 0.0, 90.0)},

    -- The tube's end inside the funnel, from the funnel
    tubeTop = vector3(0.0, 0.0, -0.05),
    -- Metres the tube sags below a straight line, at its middle
    tubeSag = 0.18,
    -- Metres across, as drawn
    tubeWidth = 0.012,
    -- Colours of what runs through the tube, {r, g, b, a}
    tubeColours = {
        empty = {225, 232, 235, 90},
        water = {190, 220, 235, 130},
        murky = {120, 92, 52, 200},
        charcoal = {22, 20, 20, 230},
    },

    -- Upper lip and lower lip, the tube enters between them
    lipBones = {61839, 20623},

    clips = {
        kneel = {dict = "amb@medic@standing@kneel@base", clip = "base", flag = 1},
        -- The funnel taken off the bucket or set down on it
        reach = {dict = "pickup_object", clip = "pickup_low", flag = 48, duration = 1800},
        -- The tube eased out of the throat
        tubeOut = {dict = "amb@medic@standing@tendtodead@exit", clip = "exit", flag = 48, duration = 1500},
        -- The patient on their knees over the bucket, held at its bent over frame between retches
        patientKneel = {dict = "anim@scripted@freemode@throw_up_toilet@male@", clip = "vomit", flag = 2},
        -- Where in the clip the head hangs over the bowl, and where a retch plays from and to
        patientHoldPhase = 0.18,
        patientRetchPhase = {0.18, 0.55},
        -- Face pulled in a gag, played over any clip
        gagFace = {dict = "facials@gen_male@base", clip = "effort_1"},
    },

    sounds = {
        pour = {"pouring.ogg"},
        cough = {
            male = {"cough_m1.wav", "cough_m2.ogg", "cough_m3.ogg", "cough_m4.ogg", "cough_m5.ogg"},
            female = {"cough_f1.wav", "cough_f2.wav", "cough_f3.wav", "cough_f4.wav", "cough_f5.wav", "cough_f6.wav"},
        },
    },
}