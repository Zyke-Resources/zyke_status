# [> Download](https://github.com/ZykeWasTaken/zyke_status/releases/latest)

# Information

This resource is a work-in-progress status system meant to elevate how your character processes hunger, thirst, stress, addictions, highs and much more. It also has a versatile and dynamic effect system to queue and stack effects to prevent interruptions when using different resources requiring different effects.

Full backwards compatibility is available for ESX, QBCore, Qbox & Kora to avoid having to change other resources to fit our needs.

The idea of this resource was manifested by our current developments for zyke_consumables. We needed an alternative that could handle all the statuses and effects we would like to have, along with a queue system to not fight what should be active between consumables and our smoking resource.

## Setup

We have a first iteration of an installation guide available in our documentation, found [here](https://docs.zykeresources.com/free-resources/status/setup). If there is anything missing, or it doesn't work properly, don't hesitate to contact us on Discord and we will swiftly resolve it.

## Links

-   [Discord](https://discord.zykeresources.com)
-   [Documentation](https://docs.zykeresources.com/free-resources/status)
-   [Store](https://zykeresources.com)

## Kora

zyke_status turns kora_core's own hunger and thirst drain off while it runs, and back on when it stops. Two Kora settings still work against it, so change them:

-   `kora_core/config.lua`: set `Config.needs.hungerDamage` and `Config.needs.thirstDamage` to `0`. Otherwise kora_core hurts the player each time hunger or thirst reaches 0, on top of zyke_status's own effects.
-   `kora_hud/config.lua`: set `Config.stress.enabled` to `false`. kora_hud's stress gain writes straight to the player data, where zyke_status never sees it and overwrites it. zyke_status's own driving and shooting stress (`smallResources` in `shared/config.lua`) can take its place.

# Body record

A status only says how drunk or high a character is right now, and a high disappears once it wears off. A drug or alcohol test should also find what was taken hours or days ago. So zyke_status keeps a record of every dose a character takes, and offers one shared way to work out how much of a substance a test would still find.

-   It belongs to the character and is saved with the statuses: on logout and every `threadInterval.databaseSave` seconds, in the `dose_log` column of the `zyke_status` table. It survives relogs, character switches and restarts. Like the statuses, doses taken in the last few minutes before zyke_status itself restarts are lost, because nothing is saved when the resource stops.
-   Heals, revives, `/heal`, the txAdmin heal, `ResetStatuses`, `SoftResetStatuses` and removing from a status never touch it. A healed player still tests positive. Only `ClearDoseLog` wipes it.
-   It is kept on the server only and never sent to players.
-   Freezing a player's statuses does not pause it: doses fade by the clock.

## What counts as a dose

Only the statuses listed in the config are recorded, by default `drunk`, `caffeine`, `poisoning` and every `high` substance. A `high` substance is recorded under its own name (`thc`, `cocaine`, `lean` ...), so substances a server adds need no setup.

| How the status changes | Recorded |
| --- | --- |
| `AddToStatus`, and everything that goes through it: `AutoToStatus` with a positive amount, `BulkAction` "add", `/status ... add`, the ESX `esx_status:add` events and the compatibility events | Yes, the amount asked for, even when the status was already full |
| `SetStatusValue` to a higher value, `BulkAction` "set", ESX `esx_status:set` | Yes, the difference between the old value and the value asked for |
| `SetStatusValue` to a lower value, `RemoveFromStatus`, `AutoToStatus` with a negative amount, the drain over time, heals and resets | No |

Doses of the same substance within 60 seconds are added together into one entry, so a drink sipped over a minute is one dose.

## Size

Each entry is a name, an amount and a time, about 50 bytes when saved. Entries older than the keep time are dropped. A character holds at most 200 entries, about 10 KB, never more than about 15 KB even with long substance names. Past 200 entries the two doses of one substance that are closest in time are merged into one, at their amount-weighted time, so the total amount taken stays the same.

## Config

In `shared/config.lua`, under `Config.Settings.bodyRecord`:

| Option | Default | What it does |
| --- | --- | --- |
| `enabled` | `true` | With `false` nothing is recorded or saved, `GetDoseLog` returns an empty list and the levels are 0. A record saved earlier stays in the database untouched |
| `timeScale` | `8.0` | Test windows are written in real-world hours and divided by this. With 8, a real 6 hours passes in 45 minutes and a real 2 days in 6 hours |
| `keepHours` | `1008.0` | Real-world hours a dose is kept, also divided by `timeScale`. 1008 is 6 weeks, the longest urine tests, which is 126 hours of server time with the default scale |
| `statuses` | `drunk`, `high`, `caffeine`, `poisoning` | Which statuses count as doses |

## Exports for developers

All exports are server side.

```lua
-- Every dose of a character, oldest first: {name = "thc", amount = 12.5, time = os.time() of the dose}
local doses = exports.zyke_status:GetDoseLog(plyId)

-- How much of one substance a test would find right now, on the same 0-100 scale as the statuses
-- It can go above 100 after heavy use, because every dose adds to it
local thc = exports.zyke_status:GetBodyLevel(plyId, "thc", {delay = 0.5, halfLife = 30})

-- The same for many substances in one call, keyed by name, use this for a test panel
local levels = exports.zyke_status:GetBodyLevels(plyId, {
    thc = {halfLife = 30},
    cocaine = {delay = 1, halfLife = 12},
    drunk = {perHour = 15},
})

-- The same over a dose list you keep, at a moment you choose
-- A sealed sample keeps the list from when it was taken and is analysed later with it
local level = exports.zyke_status:ComputeBodyLevel(doses, "thc", {halfLife = 30}, takenAt)
local panel = exports.zyke_status:ComputeBodyLevels(doses, {thc = {halfLife = 30}}, takenAt)

-- Wipes a character's record, by server ID, or by character identifier when the character is offline
exports.zyke_status:ClearDoseLog(plyId)
```

A curve says how a test sees a substance fade. Its times are real-world hours, which `timeScale` shortens:

-   `delay`: hours after a dose before it shows at all. From then on it counts in full.
-   `halfLife`: hours for each dose to halve. Doses add up, so regular use takes longer to clear, the way a daily smoker stays positive for weeks.
-   `perHour`: status points the whole level loses per hour in a straight line, however many doses are in it, the way the body clears alcohol. Two drinks take twice as long to clear as one.
-   With neither, every dose counts in full until the record drops it. `halfLife` wins when both are set.

The dose list given to `ComputeBodyLevel` must be oldest first, as `GetDoseLog` returns it. Each export call from another resource sends its arguments over, so with a long dose list one `ComputeBodyLevels` call is much cheaper than a `ComputeBodyLevel` call per substance (0.7 ms against 14 to 25 ms for 25 substances and 200 doses on our test server).

zyke_status does not see characters being deleted. On ESX, esx_multicharacter deletes the character's row in the `zyke_status` table along with the rest of its data, record included. With another character menu that can give a deleted character's identifier to a new character, call `ClearDoseLog` with the identifier when a character is deleted.

# Poisoning & Fumes

Two illness statuses designed for external resources to apply. Neither deals health damage on its own, leaving damage handling to the calling resource so players are never hurt twice.

| Status | Effects | Full Drain |
| --- | --- | --- |
| `poisoning` | `5+`: nausea (wobbly screen). `20+`: stumbling and vomiting every 50-100s with retching audio (on foot only, keeping seated players in their seats). `45+`: blurred vision, camera shake, slower movement, no sprinting. `70+`: stronger effects and no jumping | ~17 min |
| `fumes` | Chemical fumes (such as at a lab station). `10+`: coughing every 15-35s (`zyke_sounds` cough audio) and green haze. `35+`: blurred vision. `65+`: camera shake and no sprinting. Uses no body animation so players keep their station animation | 10 min |

`fumes` is not a `high` and is excluded from the body record (inhalant drug highs use `high.inhalant`).

```lua
-- Check if a status type is registered before applying it, allowing a fallback if missing
if (exports.zyke_status:HasStatus("poisoning")) then
    exports.zyke_status:AddToStatus(plyId, {"poisoning"}, 25.0)
end

-- Clear poisoning (for example, with activated charcoal)
exports.zyke_status:RemoveFromStatus(plyId, {"poisoning"}, 100.0)
```

A status `reaction` animation accepts `onFoot = true` to skip the animation while the player is in a vehicle; the sound still plays.

# Planned TODO

## Outside Use
-	Elevate the documentation & exports for outside use of the resource. Currently it's difficult to get started with just the guidance of our documentation for developers wanting to integrate this into their own resources.

## More Statuses
-   Anxiety, pains and whatnot that is suggested or thought of will be added in the near future.
