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
}