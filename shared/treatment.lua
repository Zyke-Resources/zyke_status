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
            accept = "Y",
            refuse = "U",
        },
    },
}