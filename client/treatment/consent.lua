-- Asking a player to agree to a treatment: a panel with an accept and a refuse key and a countdown. The stomach pump and
-- rehab ask through it

local keys = Config.Treatment.consentKeys

---@type {id: string, answer?: string}?
local consent = nil

-- What the refuse key does while nothing is asked, such as pulling away from the stomach pump
---@type fun()[]
local refuseFallbacks = {}

---@param handler fun()
function AddRefuseKeyFallback(handler)
    refuseFallbacks[#refuseFallbacks + 1] = handler
end

-- Shows the question until it is answered, the time runs out or it is cancelled
---@param id string
---@param title string
---@param body string
---@param seconds number
---@return "accept" | "refused" | "timeout" | "cancelled" answer
function AskTreatmentConsent(id, title, body, seconds)
    local asked = {id = id}
    local endsAt = GetGameTimer() + seconds * 1000
    local items = {
        {label = T("treat:accept"), command = "+zyke_status_treat_accept"},
        {label = T("treat:refuse"), command = "+zyke_status_treat_refuse"},
    }
    local shownSeconds

    consent = asked

    while (consent == asked and not asked.answer and GetGameTimer() < endsAt) do
        local secondsLeft = math.ceil((endsAt - GetGameTimer()) / 1000)

        if (secondsLeft ~= shownSeconds) then
            shownSeconds = secondsLeft

            Z.keybinds.show(items, {title = title, detail = T("treat:secondsLeft", {secondsLeft}), hint = body})
        end

        Wait(100)
    end

    if (consent == asked) then
        consent = nil

        Z.keybinds.hide(items)
    end

    if (asked.answer == "accept" or asked.answer == "refused" or asked.answer == "cancelled") then return asked.answer end

    return "timeout"
end

-- Ends the question with the given id unanswered, when what it asked about went away
---@param id string
function CancelTreatmentConsent(id)
    if (consent and consent.id == id and not consent.answer) then consent.answer = "cancelled" end
end

---@param answer "accept" | "refused"
local function answerConsent(answer)
    if (consent and not consent.answer) then
        consent.answer = answer

        return
    end

    if (answer ~= "refused") then return end

    for i = 1, #refuseFallbacks do
        refuseFallbacks[i]()
    end
end

Z.registerKey("zyke_status_treat_accept", keys.accept, T("keymap:treatAccept"), function() answerConsent("accept") end)
Z.registerKey("zyke_status_treat_refuse", keys.refuse, T("keymap:treatRefuse"), function() answerConsent("refused") end)