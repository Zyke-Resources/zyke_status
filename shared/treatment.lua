-- EMS treatment for drug use: the stomach, the stomach pump, rehab and what heavy use shows on a face. Read the README,
-- Treatment, before changing anything here

Config.Treatment = {
    -- What a swallowed dose does in the stomach. Only swallowed doses can be pumped out, and only the part that has not
    -- reached the blood yet
    stomach = {
        -- Substances that are always swallowed, every dose of them counts as one. Other doses count only when the resource
        -- giving them calls exports.zyke_status:AddSwallowedDose, such as a pill or an edible of a drug that is also smoked
        swallowed = {
            drunk = true,
            lean = true,
            ghb = true,
            benzodiazepine = true,
            mdma = true,
            phenethylamine = true,
            psilocybin = true,
        },
        -- Real minutes until a swallowed dose has all reached the blood. Most of it goes early, a third is still in the
        -- stomach at half the time, so the earlier the pump the more it takes
        absorbMinutes = {
            default = 25,
            ghb = 12,
            lean = 15,
            drunk = 20,
            mdma = 30,
            psilocybin = 30,
        },
    },
    -- The keys a patient answers a treatment with: the stomach pump, rehab
    consentKeys = {
        accept = "Y",
        refuse = "U",
    },
    -- A medic flushes a patient's stomach through a tube: tube down, flushes until the return runs clear, charcoal last
    stomachPump = {
        enabled = true,
        -- Jobs that may pump a stomach, by job name, or {name = "ambulance", minGrade = 1}
        jobs = {"ambulance"},
        -- One kit is used up when the tube goes in, false for none. The charcoal is optional, false to leave the step out
        items = {
            kit = "stomach_pump_kit",
            charcoal = "activated_charcoal",
        },
        -- Metres from the medic to the patient
        reach = 2.5,
        -- Seconds the patient has to answer, a patient who is down or overdosed is not asked
        requestTimeout = 20,
        -- Seconds a medic may leave the work undone on a patient who is down before the pump ends by itself
        idleSeconds = 60,
        -- Seconds of holding the work key for each step
        tubeSeconds = 6.0,
        pourSeconds = 3.0,
        charcoalSeconds = 3.0,
        -- Seconds the stomach drains into the bucket
        drainSeconds = 3.5,
        -- A kit holds water for this many flushes
        flushes = 6,
        -- Share of what is still in the stomach each flush takes out, and the charcoal takes of the rest
        flushShare = 0.35,
        charcoalShare = 0.6,
        -- Poisoning points the charcoal takes away
        charcoalPoisoning = 60.0,
        -- Status points in the stomach at which the return looks as murky as it gets
        murkyAt = 15.0,
        -- Seconds between gags of a patient who is awake while the tube goes down, the tube slips back on a gag
        gagEvery = {1.4, 2.6},
        -- Seconds of feeding lost when the tube is pushed through a gag
        gagSlip = 1.5,
        -- Stress the patient gets from each step done to them
        stress = 4.0,
        keys = {
            work = "E",
            drain = "G",
            charcoal = "H",
            finish = "X",
        },
    },
    -- A doctor enrols a patient for a stay at a rehab place or a course of check-ins. While the care runs the withdrawal
    -- is eased but still comes, and an addiction falls while the patient stays clean. Using again pauses the fall, and the
    -- treating doctor finds out through a drug test. Read the README, Rehab
    rehab = {
        enabled = true,
        -- Jobs that may enrol, check in, test and discharge patients, by job name, or {name = "ambulance", minGrade = 1}
        jobs = {"ambulance"},
        -- Where courses are run. Enrolling, check-ins and body checks happen inside one, and a stay is spent there. A desk
        -- adds a point that opens the rehab menu, the command opens it anywhere inside
        places = {
            {id = "pillbox", label = "Pillbox Hill Medical Center", coords = vector3(307.17, -590.81, 43.28), radius = 40.0, desk = false},
        },
        command = {
            command = {"rehab"}, -- Doctors manage their patients with it, a patient sees their own course
            overwrite = false, -- By default, we only register the command if nothing else does
        },
        -- Metres from the doctor to the patient for enrolling, check-ins and body checks
        reach = 3.0,
        -- Seconds the patient has to answer
        requestTimeout = 30,
        courses = {
            -- The patient stays at the place for these real hours, played time only. The care runs while they are inside
            stay = {
                hours = 2.0,
                -- Addiction points taken off per real hour of care while clean
                addictionDrain = 20.0,
                -- The withdrawal drains at this share of its speed, and stops at the floor instead of going lower
                withdrawalDrain = 0.35,
                withdrawalFloor = 25.0,
            },
            -- The patient checks in with a doctor this many times, at least gapHours apart. Each check-in gives care for
            -- careHours wherever the patient is, played time only
            visits = {
                visits = 4,
                gapHours = 12.0,
                careHours = 12.0,
                addictionDrain = 6.0,
                withdrawalDrain = 0.6,
                withdrawalFloor = 18.0,
            },
        },
        -- Real days after enrolling a course that was not finished runs out
        maxDays = 14,
        -- Real hours after a dose the addiction stops falling. The withdrawal is still eased
        relapsePauseHours = 6.0,
        -- Hours back from a sample that a test finds a dose taken during the course, divided by the body record's
        -- timeScale like the tests. A record check is the body check a doctor runs when zyke_toxlab is not running
        revealHours = {
            urine = 72.0,
            blood = 24.0,
            card = 72.0,
            record = 72.0,
        },
        -- Whether drinking counts as using again
        countAlcohol = false,
    },
}