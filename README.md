# [> Download](https://github.com/ZykeWasTaken/zyke_status/releases/latest)

# Information

This resource is a work-in-progress status system meant to elevate how your character processes hunger, thirst, stress, addictions, highs and much more. It also has a versatile and dynamic effect system to queue and stack effects to prevent interruptions when using different resources requiring different effects.

Full backwards compatibility is available for ESX, QBCore, Qbox & Kora to avoid having to change other resources to fit our needs.

The idea of this resource was manifested by our current developments for zyke_consumables. We needed an alternative that could handle all the statuses and effects we would like to have, along with a queue system to not fight what should be active between consumables and our smoking resource.

## Setup

We have a first iteration of an installation guide available in our documentation, found [here](https://docs.zykeresources.com/free-resources/status/setup). If there is anything missing, or it doesn't work properly, don't hesitate to contact us on Discord and we will swiftly resolve it.

## Installation

**Needs:** `oxmysql`, the newest `zyke_lib` (update it together with zyke_status) and ESX, QBCore, Qbox or Kora.

**Optional:** `zyke_sounds` for the cough, retch and reaction sounds, `zyke_toxlab` for lab tests in rehab (without it the rehab menu has a body check instead) and `zyke_mushrooms` for the charcoal tub prop of the stomach pump.

1. Remove `esx_status` if you run it, zyke_status provides it.
2. Start zyke_status after `oxmysql`, your framework, `zyke_lib` and, if you use it, `zyke_sounds`, and before the resources that use it:

```cfg
ensure oxmysql
ensure es_extended # or qb-core
ensure zyke_lib
ensure zyke_status
```

3. There is no SQL file to import. On start zyke_status creates the tables `zyke_status`, `zyke_status_effects`, `zyke_status_looks` and, with rehab on, `zyke_status_rehab`, and adds new columns to a table an older version made.
4. For the [stomach pump](#stomach-pump), add the items in `extras/items/` to your inventory. Without the kit item zyke_status prints a warning on every start: add it, set `Config.Treatment.stomachPump.enabled = false`, or set `items.kit = false` and start pumps from your own script.
5. Check `shared/config.lua` and `shared/treatment.lua`: the treatment jobs are `ambulance` and the one rehab place is Pillbox Hill.

| Command | Who | What it does |
| --- | --- | --- |
| `/stress` | Everyone | Shows their own stress |
| `/rehab` | Everyone | A doctor manages patients, a patient sees their own course, see [Rehab](#rehab) |
| `/heal`, `/healing [id]` | `command`, `admin`, `superadmin`, `owner` | Heals a player's statuses |
| `/status_freeze [id]` | `command`, `admin`, `superadmin`, `owner` | Pauses a player's statuses, run it again to resume |
| `/effectcreator`, `/statuseditor`, `/status:editor`, `/statusadmin` | `command`, `admin`, `superadmin`, `owner` | Opens the [Effect Creator](#effect-creator) |
| `/status`, `/stat <primary> <secondary> <add\|remove> <amount>` | `command` | Changes your own statuses, for testing |
| `/status_clear`, `/sclear [id]` | `command` | Resets a player's statuses |
| `/status_save` | `command` | Saves your own statuses now |

`/heal`, `/status_freeze`, `/stress`, `/rehab` and the Effect Creator commands are only registered when no other resource already has the name, unless `overwrite = true` for them in the config.

A git clone has no `nui/`: run `pnpm install && pnpm build` in `nui_source/` first.

## Updating from 1.0.0

What changes on a server, also one without any of our drug resources:

-   **Highs add addiction while `zyke_drugs_core` is started**, from every resource that adds a `high`, such as a joint from `zyke_smoking` or your own script. Without `zyke_drugs_core` highs add none, as before. With the shipped numbers heavy use brings withdrawal, see [Addiction from use](#addiction-from-use). `Config.AddictionUse.enabled = false` in `statuses/addiction/config.lua` turns it off.
-   **Treatment is new:** the `/rehab` command, the `zyke_status_rehab` table, the `stomach_pump_kit` and `activated_charcoal` items, and key bindings to answer a treatment (`Y`, `U`) and to work the pump (`E`, `G`, `H`, `X`), which players can rebind.
-   The `zyke_status` table gets a `queued_doses` column.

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

-   It belongs to the character and is saved with the statuses: on logout and every `threadInterval.databaseSave` seconds, in the `dose_log` column of the `zyke_status` table. It survives relogs, character switches and restarts. Like the statuses, doses taken in the last few minutes before zyke_status itself restarts are lost, because nothing is saved when the resource stops. A txAdmin restart or shutdown of the whole server saves first.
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

## Swallowed doses

A dose taken by mouth sits in the stomach before it reaches the blood, and a stomach pump can still take that part out (see [Treatment](#treatment)). The record marks such a dose:

-   Every dose of a substance in `Config.Treatment.stomach.swallowed` (`shared/treatment.lua`), by default alcohol, lean, GHB, benzodiazepines, MDMA, 2C-B and psilocybin.
-   Any other dose given through `exports.zyke_status:AddSwallowedDose(plyId, statusNames, amount)`, which is `AddToStatus` for a pill or an edible of a drug that is also smoked or snorted.

A resource that knows a dose did not go down the throat, such as a snorted line of a substance in that list, says so with `AddToStatus(plyId, statusNames, amount, false, false)`. The fourth argument is `skipEnsuring`, the fifth is whether the dose was swallowed: `true`, `false`, or nothing to leave it to the list, and the sixth is `false` for a high that is [not a use of its own](#addiction-from-use). `zyke_drugs_core` sets it from the product's form.

`absorbMinutes` says how many real minutes a swallowed dose takes to reach the blood: a third of it is still in the stomach at half that time, and none at the end. Status values and effects are not delayed by it; it only decides what a pump can still remove.

```lua
-- Status points still in the stomach, by substance: {ghb = 12.4, drunk = 3.1}
local contents = exports.zyke_status:GetStomachContents(plyId)
```

A swallowed dose is saved with two more keys, `swallowed` (the points taken by mouth) and `keep` (the share of the stomach's part a pump left). Two doses of one name within the 60 seconds only add together when both were swallowed or both were not.

### Doses that land later

A resource that delays a high, such as a pill's onset or an edible building up, hands the dose over once instead of waiting itself:

```lua
-- Nothing for 90 seconds, then it builds up over 120 more
exports.zyke_status:QueueDose(plyId, {"high", "thc"}, 30.0, {delay = 90, ramp = 120, swallowed = true})
```

`zyke_status` then adds it in small parts as they come due, each through `AddToStatus`, so the status, the record and the tests only ever see what has landed. Until then a swallowed one is in the stomach: `GetStomachContents` counts it, and a pump or the charcoal takes its share before it lands. The queue is saved with the character (column `queued_doses`, added on start), and the wait stands still while they are offline or their statuses are frozen. `delay` and `ramp` are at most an hour. A server that runs resources made for an older `zyke_status` can check `GetResourceMetadata("zyke_status", "zyke_delayed_doses", 0) == "yes"` first; `zyke_drugs_core` does.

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

# Addiction from use

While `zyke_drugs_core` is started, using a drug adds to its addiction. Without it a `high` adds none, and only the addiction other resources add themselves counts. With it every `high` dose counts, whether it came from `zyke_drugs_core`, `zyke_smoking`, `zyke_lean` or another resource. The numbers are `Config.AddictionUse` in `statuses/addiction/config.lua`: per drug, `points` is what one normal dose adds (0 never addicts) and `dose` is the high that counts as one normal dose. `enabled = false` turns it all off.

-   **It counts uses, not calls.** Points follow the size of the dose, so a joint smoked over ten puffs or an edible building up counts once, a weak dose counts for less and a strong one for more. Doses of one drug within `sittingSeconds` (180) are one sitting, which counts at most `mostUses` (2) normal doses.
-   **Not a use:** a high added with `false` as the sixth argument of `AddToStatus` (or `isUse = false` in `QueueDose`). `zyke_drugs_core` passes it for the cuts in a product and for bench dust and fumes.
-   **A resource that adds the addiction itself**, such as `zyke_consumables`' `nicotine` and `cocaine` rewards, is noticed the first time it does, and its highs of that drug add nothing on top. Its own amounts apply.
-   **A stomach pump** gives back the points of what it takes out of the stomach, and a dose pumped before it landed never adds any. It does so too when `zyke_drugs_core` has stopped since.
-   Drugs not in the list, such as nicotine or ketamine, add nothing by themselves.

With the shipped numbers and the addiction thresholds and drain above them in the same file:

| Drug | Points | Uses until addicted, 5 minutes apart | 10 minutes apart |
| --- | --- | --- | --- |
| Cannabis | 4 | 27 | never |
| Cocaine | 4 | 5 | 8 |
| Meth, crack, opioids, fentanyl, lean, cathinone | 8 | 4 | 7 |
| Benzodiazepines, GHB | 6 | 6 | never |
| MDMA, amphetamine | 5 | 9 | never |
| LSD, psilocybin, DMT, salvia | 0 | never | never |

One use every 30 minutes, or two back to back once an hour, never addicts with any of them.

# Treatment

EMS treatment for drug use. Everything is set in `shared/treatment.lua`, the state is the server's.

## Stomach pump

A medic flushes out what a patient swallowed and has not absorbed yet: pills, edibles, lean, GHB, alcohol, anything the [body record marks as swallowed](#swallowed-doses). What already reached the blood stays, so the earlier the pump, the more it takes.

1.  The medic, with a job in `stomachPump.jobs` (`ambulance` by default), uses a `stomach_pump_kit` next to the patient. The server picks the nearest player in `reach`. A patient who is awake is asked and can refuse. One who is down or overdosed is not asked, but can pull the tube out if they come round. The medic can stop with the finish key from then on, while the patient is asked or on the walk over too. A pump the medic leaves alone for `idleSeconds` on a patient who is down ends by itself.
2.  The medic walks to the patient's head and kneels. An awake patient goes down on their knees over the bucket.
3.  **Tube.** Hold the work key to feed the tube down. An awake patient gags now and then: the panel and their face show it a moment ahead, and pushing through a gag slips the tube back. The kit is used up here.
4.  **Flushes.** Hold the work key to pour the bottle into the funnel, then lower the funnel to the bucket and the stomach runs back out. The tube shows what comes back, and the panel says how murky it was. Each flush takes `flushShare` of what is still in the stomach, so flush until it runs clear. A kit holds `flushes` of them.
5.  **Charcoal** (optional, `items.charcoal`). Poured down the tube last, it binds `charcoalShare` of what is left and takes `charcoalPoisoning` off a poisoning. The item is used up once it has been poured. No more flushes after it.
6.  **Tube out**, with the finish key. The same key stops early at any step.

The patient retches into the bucket at every drain, sees a sick screen layer, gets `stress` per step and can pull the tube out with their refuse key. What is taken out is removed from the statuses and from the body record, so a later test finds less.

The funnel is our own `zyke_status_lavage_funnel` (`stream/`, built by `tools/build_funnel.py`). The funnel and charcoal tub models are set in `shared/treatment_props.lua`: `final` when the model exists, the GTA stand-in otherwise (the charcoal tub comes with `zyke_mushrooms`). Items for your inventory are in `extras/items/`.

```lua
-- Server: start a pump without the item, such as from a hospital menu. needsJob and needsKit default to true
local started, reason = exports.zyke_status:StartStomachPump(medicId, patientId, {needsKit = false})

exports.zyke_status:IsPumping(plyId) -- medic or patient
exports.zyke_status:StopStomachPump(plyId) -- by the medic's or the patient's ID

-- What a pump took out, in status points by substance
AddEventHandler("zyke_status:OnStomachPumped", function(patientId, medicId, taken, flushes, charcoalGiven) end)
```

## Rehab

A doctor enrols a patient in a course at a rehab place. While the care works, the withdrawal is eased but still comes,
and an addiction (`statuses/addiction/config.lua`) falls while the patient stays clean. There is nothing to earn and nothing to repeat: a
course is time spent, and check-ins can not come closer together than the config allows.

- **Stay.** The patient stays at the place for `courses.stay.hours` of played time. The care works only while they are
  inside its radius, and leaving pauses the stay.
- **Check-ins.** The patient checks in with a doctor `courses.visits.visits` times, at least `gapHours` apart. Each
  check-in, the enrolment included, gives `careHours` of care wherever the patient is.

While the care works, satisfaction drains at `withdrawalDrain` of its speed and stops at `withdrawalFloor`, so the
first withdrawal stages still come and the worst does not. Every addiction past its threshold loses `addictionDrain`
points per hour of care, until it drops below the threshold and drains away by itself. A dose during the course (any
`high`, and `drunk` with `countAlcohol`) pauses that fall for `relapsePauseHours`. A course that is not finished after
`maxDays` runs out. Courses are kept per character in the `zyke_status_rehab` table and outlast restarts.

Doctors (`rehab.jobs`) open the menu with `/rehab` inside a place in `rehab.places`, or at its `desk` point: enrol a
patient standing with them (who is asked first), see every patient's progress, check one in, discharge one. A patient
who runs `/rehab` sees their own course.

**Relapses.** The doctor does not see a dose when it happens. A drug test of the patient finds the doses of the course
taken in the test's window before the sample (`revealHours`, divided by the body record's `timeScale` like the tests),
and only of the substances the test found: a positive cannabis screen does not show cocaine use. zyke_toxlab names them
on every report and card; an older version does not, and then a positive test finds every dose in its window:

- With zyke_toxlab, every printed urine or blood report and every dip card read on an enrolled patient counts. Nothing
  has to be set up: zyke_status listens to `zyke_toxlab:OnReportPrinted` and `zyke_toxlab:OnInstantRead`. A positive
  test from a sample taken before the enrolment is left out.
- Without zyke_toxlab, the menu has a body check, which reads the body record.

The doctor who enrolled the patient is told when a test finds something, and the menu lists the tests and what they
found. A sample analysed or printed again stays one test. Another lab script reports its tests with `RecordRehabTest`.

```lua
-- Server
exports.zyke_status:EnrolRehab(plyId, "visits", {place = "pillbox", doctorId = doctorId}) -- without asking, the script asked
exports.zyke_status:DischargeRehab(plyIdOrIdentifier)
exports.zyke_status:CheckInRehab(plyId) -- the gap between check-ins still holds
-- "urine", "blood", "card" or "record". The list of substances found is optional, without it every dose in the window is
exports.zyke_status:RecordRehabTest(plyIdOrIdentifier, "urine", isPositive, takenAt, {"cocaine"})
local course, careActive = exports.zyke_status:GetRehab(plyIdOrIdentifier) -- found and hidden doses alike
exports.zyke_status:IsInRehab(plyIdOrIdentifier)

AddEventHandler("zyke_status:OnRehabEnrolled", function(identifier, plyId, course) end)
AddEventHandler("zyke_status:OnRehabDischarged", function(identifier, reason, course) end) -- "completed", "expired" or "discharged"
AddEventHandler("zyke_status:OnRehabUseFound", function(identifier, testKind, found, course) end)
```

Only addictions in the `addiction` status are treated. Drug use adds to them by itself, see
[Addiction from use](#addiction-from-use). A resource can also add to one directly, such as
`exports.zyke_status:AddToStatus(plyId, {"addiction", "cocaine"}, 2.0)`.

The patient answers the stomach pump and rehab with `consentKeys`.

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

# Visual Layer

`zyke_status` renders all screen effects on its own WebGL overlay instead of GTA's native timecycle modifiers, postfx, or screen blur. Native GTA effects share only one or two global slots, causing stacked highs to overwrite each other and letting external scripts wipe active effects. The WebGL layer stacks any number of effects cleanly and cannot be cleared by other resources.

-   **Game frame compositing:** Reads the live game picture to blur, warp, split, smear, and colour-grade the world, then composites vignettes, patterns, grain, light leaks, flashes, eyelids, and blackouts on top.
-   **Staged intensity:** Each preset stages its parameters across its strength curve so low doses show early cues (clarity, mild warmth, light trails) while higher strengths bring in heavier effects (structured patterns, narrow tunnels, full-closure nods). Same-category effects combine within safe bounds so stacked drugs stay readable.
-   **Performance & layering:** Hidden and idle when no effect is active or while the pause menu is open. Redraws follow the game's frame rate, so a high refresh rate monitor does not pay for repeats of the same picture. Each client also measures what a look costs its graphics card, and draws it smaller and then less often when it takes more than `gpuLimit`. Renders below other NUI resources so HUDs, inventories, and phones stay clear. Native GTA HUD elements (such as the minimap) are part of the game frame and warp with the world.
-   **Compatibility fallback:** Clients on GTA V Enhanced or with DLSS enabled automatically fall back to tints, vignettes, patterns, and flashes because the game frame cannot be read there.
-   **Building the NUI:** Built from `nui_source` into `nui` using `pnpm install` and `pnpm build`.

## Configuration

The config format below sets the shipped defaults. To change them on your server, use the [Effect Creator](#effect-creator) instead.

A status's visuals track its felt value (including its `arc`; see [Dose Arcs](#dose-arcs)) rather than stepping at thresholds. Effects fade in from `from`, scale with each dose, and peak at `full` (set to the overdose threshold for overdose-capable highs).

```lua
-- Fades in from 3 and reaches full strength at 58 (just below the 60 overdose point)
visual = {preset = "fentanyl", from = 3.0, full = 58.0},
```

A status can also combine multiple layers using `points` (`{value, strength}` pairs) to hand off between stages:

```lua
visual = {
    {preset = "drunkLight", points = {{8.0, 0.0}, {20.0, 0.45}, {30.0, 0.75}, {42.0, 0.0}}},
    {preset = "drunk", points = {{24.0, 0.0}, {35.0, 0.55}, {50.0, 0.8}, {65.0, 0.0}}},
    {preset = "drunkHeavy", points = {{45.0, 0.0}, {60.0, 0.6}, {100.0, 1.0}}},
},
```

| Layer Key | Default | Description |
| --- | --- | --- |
| `preset` | | Preset name, or a legacy timecycle name mapped in `Config.Visuals.timecycles` |
| `from`, `full` | | Felt value range for start and peak strength (`full` is lower than `from` for draining statuses like thirst) |
| `max` | `1.0` | Maximum strength reached at `full` |
| `power` | `Config.Visuals.dosePower` | Curve exponent: below `1.0` makes early doses more noticeable; `1.0` scales linearly |
| `points` | | Custom `{value, strength}` curve replacing `from` and `full` |

Statuses without `visual` that define threshold `screenEffect = {value, intensity}` entries continue to work: thresholds convert into staged points (`intensity * 0.75`, easing toward `1.0` above that), fading in slightly before the first threshold and handing off to later presets. When `visual` is present, threshold `screenEffect` entries are ignored. Camera shakes and trips interpolate smoothly between thresholds, and blurry vision scales with the status's visual strength.

Legacy GTA timecycle names are mapped to presets in `Config.Visuals.timecycles` (`shared/visuals.lua`). Unrecognized names render `Config.Visuals.unknown` and log a single warning.

| `Config.Visuals` Option | Default | Description |
| --- | --- | --- |
| `gamePicture` | `"auto"` | Set to `false` to force the fallback overlay for all clients |
| `pictureScale` | `1.0` | Resolution scale for looks that use the game picture, for every player |
| `gpuLimit` | `0.06` | Largest share of a player's graphics card the looks may take (`0.06` is about 7 of 120 FPS). Measured per client: fast cards keep the full picture, slower ones draw it smaller and then less often. `false` turns the limit off |
| `dosePower` | `0.45` | Default `power` curve for `visual` layers between `from` and `full` |
| `timecycles` | | Map of legacy GTA timecycle names to visual presets |
| `unknown` | `"softBlue"` | Fallback preset for unrecognized names |
| `colours` | | Named hex colours referenced by trip palettes |

## Effect Creator

Admins set up every drug, status and mix in game with `/effectcreator`, `/statuseditor`, `/status:editor` or `/statusadmin` (`Config.Settings.commands.lookCreator`, which also sets who may save, reset and test them). No config editing is needed, and everything previews live on the admin's own screen.

| Tab | What it holds |
| --- | --- |
| Drugs | Every `high`, plus the fallback for drugs without settings of their own |
| Statuses | Drunk, hunger, thirst, stress, cold, caffeine, fumes, poisoning and addictions |
| Mixes | What happens when two or more of them are active together |
| Screen | Screen effects on their own, for use in mixes, configs and other resources |

-   **Dose timeline:** Screen layers and player effects share one timeline that runs from no dose to a full one. Drag an effect to where it should start, drag its end to stop it early, double-click a row to add another step, or copy and paste. `Ctrl+Z` undoes.
-   **Player effects:** Speed, walking style, stumbling, swerving, no sprint or jump, notifications, reactions (animation, facial and sound), facial mood, damage, strength, hunger, thirst and stress, camera shake, shaky aim, blurry vision, paranoia, trips, rushes, slumps, blackouts and body heat.
-   **Screen layers:** Any preset below, or a custom layer built from every slider. Each has its own strength, speed, colours and rhythm (steady, pulse, heartbeat, flicker or waves). Up to 8 per effect.
-   **Settings:** How fast it wears off, its come-up and comedown, when it overdoses, and the addiction values.
-   **Duplicate:** Copying a drug makes a new one with its own name, such as `high.blue_magic`. Items and scripts use it by that name right away: `exports.zyke_status:AddToStatus(plyId, {"high", "blue_magic"}, 25.0)`.
-   **Back to default:** Puts a drug, status or mix back to the one we ship.
-   **Testing:** Walk around with the effect on, show it on another player, or see it the way clients on the fallback overlay do. Damage is left out of tests.
-   **Sharing:** Copy an effect as text and import it on another server.

### What is saved, and updates

Every drug, status and mix is in the database. On the first start, zyke_status adds all the ones we ship by itself, so there is no SQL file to import. They come from the config files, including anything you changed in those before.

-   **Changed by you:** Stays exactly as you saved it, whatever an update brings. It is used in place of its config entry as a whole.
-   **Not changed:** Follows the config files, so an update that improves a drug also reaches your server.
-   **New in an update:** Added on the next start.

Changes reach every player as soon as they are saved, with no restart.

| Table | Holds |
| --- | --- |
| `zyke_status_effects` | Every drug, status and mix: ours, the ones you changed and the ones you added |
| `zyke_status_looks` | Screen effects from the Screen tab |

Both tables are created automatically. Starting values, the overdose outcome, poses, trip palettes and the on/off switches in `Config.Settings.effects` stay in the config files.

A screen effect from the Screen tab gets a name that works wherever a preset name does:

```lua
visual = {preset = "neon_night", from = 3.0, full = 58.0},

exports.zyke_status:AddVisual("my_resource:high", "neon_night", {strength = 0.8})
```

Each layer is limited to three flashes a second, because faster flashing can trigger seizures. Several flashing layers in one effect can still add up to more, so avoid stacking them.

## Developer Exports

All visual layer exports are client side. Layers automatically clear when removed, when `duration` expires, or when the owning resource stops.

```lua
-- Add or replace a layer by id
exports.zyke_status:AddVisual("my_resource:high", "lsd", {
    strength = 0.8, -- 0.0 to 1.0 (default: 1.0)
    fadeIn = 3.0, -- Seconds (default: 1.5)
    fadeOut = 5.0, -- Seconds (default: 1.5)
    duration = 60.0, -- Seconds (default: none)
    colour = "#ff4fd8", -- Hex or {r, g, b} overriding the preset's tint, wash, or flash colour
    palette = {"#ff4fd8", "#5dff7a"}, -- Colour cycle for trip and colourPulse
    speed = 1.0, -- Motion speed multiplier
    seed = 1, -- Deterministic seed for random blinks and swells
})

-- Update an active layer in place (fades over `fade` seconds, default: 1.0)
exports.zyke_status:SetVisual("my_resource:high", {strength = 0.3, fade = 2.0})

-- Fade out and remove a layer (uses its own fadeOut if no duration is passed)
exports.zyke_status:RemoveVisual("my_resource:high", 2.0)

-- Inspect current state: {ready, picture, reason, layers = {[id] = preset}, strengths = {[id] = strength}}
-- `picture` is false when the client is using the fallback overlay
local visuals = exports.zyke_status:GetVisuals()

-- Fires when zyke_status restarts and the WebGL page is ready for layers to be re-added
AddEventHandler("zyke_status:OnVisualsReady", function() end)
```

## Presets

| Category | Preset Names |
| --- | --- |
| Drugs | `thc`, `spice`, `nicotine`, `cocaine`, `crack`, `meth`, `amphetamine`, `mdma`, `lsd`, `mushrooms`, `dmt`, `salvia`, `ketamine`, `khole`, `pcp`, `nitrous`, `poppers`, `opioid`, `lean`, `fentanyl`, `benzo`, `ghb`, `inhalant`, `mephedrone`, `2cb` |
| Statuses | `drunkLight`, `drunk`, `drunkHeavy`, `caffeine`, `cold`, `withdrawal`, `hunger`, `thirst`, `fumes`, `stress`, `poisoned` |
| Legacy Timecycle Looks | `acidFilm`, `blueStorm`, `whiteHaze`, `bikerSepia`, `noir`, `brightMono`, `empGlitch`, `dullFilm`, `redHeat`, `blueDark`, `purpleTint`, `redTint`, `brightCorners`, `warmFaded`, `yellowLens`, `softBlue`, `deepBlue`, `gasHaze`, `wobbly`, `deadman`, `redMist` |
| Primitive Effects | `blur`, `radialBlur`, `zoomBlur`, `breathe`, `wobble`, `melt`, `doubleVision`, `chromatic`, `kaleidoscope`, `fractal`, `trails`, `hueShift`, `desaturate`, `saturate`, `contrast`, `brighten`, `darken`, `lens`, `wash`, `colourPulse`, `vignette`, `tunnel`, `snow`, `grain`, `lightLeaks`, `flash`, `strobe`, `blink`, `blackout`, `whiteout`, `blurPulse`, `rush`, `trip`, `heat` |

# Drug Experiences

Highs go beyond screen filters, adding physical holds, audio scenes, multi-stage dose arcs, drug combinations, and overdoses. Per-substance settings live in `statuses/high/config.lua`, while combinations, overdoses, and shared effect tuning live in `shared/drug_effects.lua`. These are the shipped defaults, and the [Effect Creator](#effect-creator) changes them in game. Every new key is optional, so older configs continue to load without changes.

## Effect Types

New threshold keys available to any status alongside `screenEffect`, `walkingStyle`, and existing effects. Each can be toggled server-wide under `Config.Settings.effects`.

| Key | Behavior | Format |
| --- | --- | --- |
| `slump` | Forces a sitting or lying pose with movement, look, and controls locked (chat, pause, and push-to-talk remain enabled), muffled audio, slow camera drift, and tunnel vision. Ends after `duration` and can repeat after `cooldown` while active. Visible to other players | `{pose = "sit" or "lie", duration = {40, 70}, cooldown = {60, 120}, chance = 1.0, tunnel = 0.8, muffle = true, drift = true, notification = "slumpStart"}` (seconds; `notification = false` for none) |
| `blackout` | Fades to black, drops the player to the ground while game time continues, flashes a brief glimpse halfway through, then wakes them with the last remembered time and the current time | `{duration = {30, 50}, cooldown = {300, 600}, chance = 1.0, pose = "lie"}` |
| `trip` | Pulses colour washes over the world on top of the status's visual layer (blending when two highs overlap) and spawns client-only hallucinations (animals fading in at the edge of view, or nearby pedestrians briefly appearing as animals) | `{palette = "acid", strength = 0.6, speed = 6.0, visions = 0.1}` (`speed` in seconds per colour; `visions` chance rolled every 12s) |
| `rush` | Short burst of distorted audio, white flashes, camera wobble, and a chance to fall over on foot. Triggers on threshold entry and again on every new dose (such as each balloon) | `{duration = {6, 9}, fall = 0.3, flash = 0.8, shake = 1.0, tint = "redTint"}` (`tint` is an optional visual preset) |
| `body` | Tracks stimulant body heat. Dancing (any played animation on foot) or running indoors or in hot clear weather builds heat; at `100`, the player overheats (blurred vision, stumbling, health and thirst drain) until resting. `thirst` also drains thirst per hour on the server | `{overheat = 1.0, thirst = 30.0}` |
| `needs` | Raises or lowers hunger, thirst and stress for as long as the effect is active, worked out on the server every 10 seconds. Above `0` a need gets worse, below `0` it gets better. Where a status has several, the last one reached that changes a need counts, and different statuses add up | `{hunger = 60.0, thirst = 0.0, stress = -40.0}` (percent per hour) |
| `swerve` | Keeps tugging the wheel from side to side while the player drives faster than 18 km/h, harder and faster with more strength. It adds to their own steering, so they have to keep correcting | `{strength = 0.5}` |
| `shakyAim` | The crosshair wanders while the player aims, and stays still when they do not | `{strength = 0.5}` |
| `paranoia` | Plays footsteps that come closer or whispers behind the player. Only that player hears them, and they stay in place when the player turns around | `{sound = "both", "steps" or "whispers", volume = 0.6, cooldown = {30, 90}}` (seconds) |
| `face` | Sets the idle facial mood (such as a grin or heavy eyelids) | `"mood_happy_1"` (clip from `facials@gen_male@base`) |

Additional threshold options:

-   `reaction.facial`: `{dict = "facials@gen_male@base", clip = "effort_1"}` plays a facial animation over any active body clip (such as MDMA jaw clenching).
-   `notification.play = "stop"`: fires when the status drops back below the threshold (such as the mephedrone comedown redose urge).

Shared settings in `Config.DrugEffects` control the audio scenes (set any to `false` to disable), the tunnel vision preset, hold poses, trip palettes, vision models, and overheating rates.

## Dose Arcs

Highs can define an `arc` beside `value` and `effect` so thresholds follow elapsed time since dosing instead of raw value alone:

```lua
-- Seconds: starts at 15% of value, reaches 100% after 120s, holds for 900s after the last dose,
-- then fades to 50% over 900s while the underlying value drains normally
arc = {onset = 120, onsetStart = 0.15, peak = 900, comedown = 900, comedownLevel = 0.5},
```

The server timestamps every dose of a `high` or `drunk` (`dosedAt`, plus `since` for the first dose from `0`), so arcs persist across relogs. Health damage, overdoses, and the body record always use the raw value.

## Substances

| Substance | Summary |
| --- | --- |
| `thc` | Munchies and dry mouth from low doses, swerving and shaky aim at `45+`, and mild paranoia plus anxiety at `80+` |
| `synthetic_cannabinoid` | Harsh panic, stress, dry mouth, swerving, shaky aim, and paranoia from `45+` |
| `ketamine` | Floaty and detached with swerving and shaky aim from `20+`; `70+` triggers a k-hole (seated and immobilized for 45-75s); `90+` forces lying down |
| `mdma` | 45s onset, warm stress-relieving pulses, grin, jaw clench, faster movement, shaky aim from `45+`, thirst drain, overheating while dancing in the heat, and stress at `90+` |
| `lsd` | 2-minute onset, dose-scaled colour pulses, swerving and shaky aim from `45+`, peak hallucinations and whispers at `70+`, and a gradual comedown |
| `phenethylamine` (2C-B) | Lighter, shorter, stress-relieving colourful trip paired with MDMA-style body warmth, shaky aim from `45+`, and swerving from `70+` |
| `psilocybin` | Slow, soft stress-relieving trip with breathing and wobbling visuals, swerving and shaky aim from `45+`, and soft whispers at `70+` |
| `dmt` | Hits within seconds with intense colours, visions, swerving, and shaky aim; `60+` sits the player down for the breakthrough |
| `ghb` | Alcohol-like and relaxing at low doses, then heavy swerving, shaky aim, and sedation; `80+` triggers blackouts |
| `n2o` | Every balloon triggers a short rush with swerving, shaky aim, and a chance to fall over |
| `nitrite` (poppers) | 30-60s vasodilator head rush with pulsing tunnel vision, reflex heartbeat, and brief swerving and shaky aim at `30+` |
| `inhalant` | Harsher rush, swerving, shaky aim, and fall risk, progressing to lying down at high values |
| `salvia` | Tilted perspective, rush, swerving, shaky aim, and whispers, followed by lying on the ground |
| `opioid`, `lean`, `fentanyl`, `benzodiazepine` | Heavy sedation with swerving and shaky aim; `opioid`, `fentanyl`, and `benzodiazepine` also relieve stress |
| `cathinone` (mephedrone) | Short, sharp stimulant with jaw clenching, shaky aim, stress, paranoia from `55+`, and a comedown prompt to redose |
| `pcp`, `amphetamine`, `cocaine`, `crack`, `meth` | Stimulant energy, facial moods, shaky aim, stress, and escalating paranoia (plus swerving on `pcp`, dry mouth on `cocaine`, `crack`, `meth`, and `pcp`, a short rush for `crack`, and jaw clenching plus thirst for `amphetamine`) |

## Combinations

The config format below sets the shipped defaults. To change them on your server, use the [Effect Creator](#effect-creator) instead.

Defined in `Config.Combinations`. A combination activates when all listed `statuses` (or at least `count` of them) are at or above `min`. While active, its `effect` queues like a threshold, `notification` fires once on start, `damage` multiplies threshold health damage, and `overdose` multiplies overdose load.

| Combination | Statuses | Effect |
| --- | --- | --- |
| `candyFlip` | LSD + MDMA | Warm, bright, euphoric trip |
| `kittyFlip` | Ketamine + MDMA | Floaty, high-heat trip with swerving and shaky aim (damage x1.25) |
| `nexusFlip` | 2C-B + MDMA | Vibrant club psychedelic |
| `hippieFlip` | Mushrooms + MDMA | Warm psychedelic trip |
| `stonerKitty` | Ketamine + cannabis | Couch-lock with periodic seated slumps, swerving, and shaky aim |
| `ghbAlcohol` | GHB + `drunk` | Blackouts with heavy swerving and shaky aim (damage x2, overdose x1.8) |
| `opioidBenzo`, `ghbDepressant` | Any two of opioid, fentanyl, lean, benzodiazepine (and GHB) | Heavy respiratory risk with strong swerving and shaky aim (damage x2, overdose x1.75) |
| `ketamineAlcohol` | Ketamine + `drunk` | Lying slumps with heavy swerving and shaky aim (damage x1.5, overdose x1.4) |
| `speedball` | Cocaine or crack + an opioid | Severe strain with swerving, shaky aim, and stress (damage x1.75, overdose x1.5) |
| `stimulantStack` | Any two of cocaine, crack, meth, amphetamine, MDMA, mephedrone | Shaking, shaky aim, paranoia, stress, and overheating (damage x1.5, overdose x1.35) |
| `poppersAlcohol` | Poppers + `drunk` | Intense rush with high fall chance, swerving, and shaky aim (damage x1.5) |

## Overdoses

Overdoses are evaluated server side from `Config.Overdose`. Each substance in `Config.Overdose.substances` defines an `at` value, and its load is `(value / at) * highestActiveOverdoseMultiplier`. Players receive a warning at `warnAt` (`0.8`) and overdose at `1.0`. For example, GHB at `55` is safe alone (`0.61`), but overdoses when combined with alcohol (`0.61 * 1.8 = 1.1`).

Outcome is controlled by `Config.Overdose.mode`:

-   `"down"` (default): The player collapses (lying for depressants, convulsing first for stimulants) and cannot move until revived. If nobody helps within `waitForHelp` seconds (a stomach pump on the patient holds that clock, for up to `pumpHold` seconds in total per overdose, and a finished pump leaves at least `pumpGrace` seconds on it, with all pumps of one overdose adding at most that many), `afterWaiting` chooses between `"kill"` (hands off to your death script) and `"recover"` (lets them wake up). If `zyke_lib` finds no death script, `afterWaitingWithoutDeathScript` (default `"recover"`) is used instead.
-   `"kill"`: Sets health to `0` so your death script handles it immediately.

Reviving reduces every listed substance so its effective load (including active combinations) drops to `reviveTo` (`0.5`), preventing an immediate re-overdose, and grants `reviveGrace` (`120`s) of immunity to slumps and blackouts. Revives are triggered by:

-   Your death script via `zyke_lib` (`Z.medical.onRevive` and `onRespawn`), plus built-in heal hooks (`HealPlayer`, `/heal`, txAdmin, `wasabi_ambulance_v2`).
-   Any server script using the exports or event below:

```lua
-- Revive an overdosed player (returns false if they are not overdosed)
exports.zyke_status:ReviveOverdose(plyId)
TriggerEvent("zyke_status:ReviveOverdose", plyId) -- Server-only event equivalent

exports.zyke_status:IsOverdosed(plyId) -- boolean
exports.zyke_status:GetOverdose(plyId) -- {status = "high.ghb", kind = "depressant", since = os.time()} or nil
exports.zyke_status:GetOverdoseLoad(plyId) -- 0.0+, where 1.0 triggers an overdose

-- Server events for tracking overdoses (for example, EMS alerts)
AddEventHandler("zyke_status:OnOverdose", function(plyId, status, kind) end)
AddEventHandler("zyke_status:OnOverdoseEnd", function(plyId, reason) end) -- "revived", "recovered", "healed", "reset", "died", "left", "dropped"
```

The client receives `zyke_status:OnOverdose` and `zyke_status:OnOverdoseEnd` (without `plyId`), exposes `exports.zyke_status:IsOverdosed()`, and syncs `Player(plyId).state["zyke_status:overdose"]` as `{status, kind}` while active.

## Hold, Phase & Heat Exports

```lua
-- Server: end a player's slump or blackout early (returns false if none is active)
exports.zyke_status:WakePlayer(plyId)

-- Client: end the local player's slump/blackout, or query the active hold ("slump", "blackout", "overdose", or nil)
exports.zyke_status:EndSlump()
exports.zyke_status:GetActiveHold()

-- Client: query a high's current phase ("onset", "peak", or "comedown") and felt value
local phase, felt = exports.zyke_status:GetHighPhase("lsd")

-- Client: query stimulant body heat (60 warns, 100+ overheats)
local heat = exports.zyke_status:GetBodyHeat()
```

`Player(plyId).state["zyke_status:hold"]` mirrors the active hold type for any client or server script to read.

# Developer reference

Every export and event, by side. Server IDs are `plyId`. A status is named by a list `{primary, secondary}`: `hunger`, `thirst`, `stress`, `drunk`, `caffeine`, `cold`, `fumes` and `poisoning` have no secondary (`{"stress"}`), while `high` and `addiction` take the substance (`{"high", "cocaine"}`). Values run from 0 to 100. `hunger` and `thirst` count down from 100 (full).

Changing or reading a player who has no character loaded does nothing and answers with zero or nothing.

## Changing statuses (server)

```lua
exports.zyke_status:AddToStatus(plyId, names, amount, skipEnsuring?, isSwallowed?, isUse?)
exports.zyke_status:AddSwallowedDose(plyId, names, amount)
exports.zyke_status:QueueDose(plyId, names, amount, options?) -- boolean
exports.zyke_status:RemoveFromStatus(plyId, names, amount, skipEnsuring?)
exports.zyke_status:SetStatusValue(plyId, names, value, skipEnsuring?)
exports.zyke_status:AutoToStatus(plyId, names, amount, skipEnsuring?) -- adds, or removes when negative
exports.zyke_status:BulkAction(plyId, {{"add", names, amount}, {"remove", names, amount}, {"set", names, value}})
exports.zyke_status:ResetStatuses(plyId) -- back to the starting values
exports.zyke_status:SoftResetStatuses(plyId) -- what a heal resets, addiction levels stay
exports.zyke_status:HealPlayer(plyId) -- soft reset, ends an overdose and tells the client
exports.zyke_status:FreezeStatus(plyId) -- statuses stop changing by themselves, kept per character
exports.zyke_status:UnfreezeStatus(plyId)
exports.zyke_status:AddDirectEffect(plyId, {{name = "walkingStyle", value = "move_m@drunk@a", duration = 30}}, activationThreshold?)
```

-   `skipEnsuring`: leave it `false` or out. `true` skips creating a substance the player has never had.
-   `AddDirectEffect` runs player effects for a time without any status, by the effect names in [Effect Types](#effect-types) and `walkingStyle`, `screenEffect`, `movementSpeed` and the rest of the threshold keys. `duration` is in seconds. `activationThreshold` holds them back until that many seconds of effects are stacked, `"prev"` keeps the one set before.

### Give a drug effect

```lua
-- A line of cocaine: the high, the body record and the addiction all follow
exports.zyke_status:AddToStatus(plyId, {"high", "cocaine"}, 20.0)
```

### Swallowed, or a use

The fifth argument of `AddToStatus` says whether the dose went down the throat, where a [stomach pump](#stomach-pump) can still reach it: `true`, `false`, or nothing to leave it to `Config.Treatment.stomach.swallowed`. The sixth is `false` for a high that is not a use of its own, such as what a product is cut with, which then adds no [addiction](#addiction-from-use).

```lua
-- A THC edible: swallowed
exports.zyke_status:AddSwallowedDose(plyId, {"high", "thc"}, 30.0)
-- A snorted line of something that is swallowed by default
exports.zyke_status:AddToStatus(plyId, {"high", "mdma"}, 20.0, false, false)
-- The amphetamine a line was cut with: in the blood, but not a use
exports.zyke_status:AddToStatus(plyId, {"high", "amphetamine"}, 4.0, false, false, false)
```

### A dose that lands later

`QueueDose` takes `{delay, ramp, swallowed, isUse}`: seconds before anything lands, seconds it then builds up over (each at most 3600), and the two flags above. It answers `false` when the player has no statuses loaded or the status or amount is not one. With no delay and no ramp the dose lands at once. See [Doses that land later](#doses-that-land-later).

```lua
if (GetResourceMetadata("zyke_status", "zyke_delayed_doses", 0) == "yes") then
    exports.zyke_status:QueueDose(plyId, {"high", "mdma"}, 25.0, {delay = 45, swallowed = true})
end
```

## Reading statuses (server)

```lua
exports.zyke_status:GetStatus(plyId, names) -- number, 0.0 when they don't have it
exports.zyke_status:GetRawStatus(plyId, names) -- the stored entry ({value = ...}, or {addiction, value}), and whether it exists
exports.zyke_status:GetAllRawStatuses(plyId) -- every status: {high = {values = {cocaine = {value = 20.0}}}, ...}
exports.zyke_status:HasStatus("poisoning") -- whether this server has the status type
exports.zyke_status:GetHunger(plyId) -- also GetThirst, GetStress, GetDrunk
exports.zyke_status:IsAddicted(plyId, "cocaine") -- addicted, addiction level
exports.zyke_status:IsPlayerFrozen(plyId) -- boolean
exports.zyke_status:GetFrozenPlayers() -- {[plyId] = {plyId, identifier, frozenAt}}
```

### The stomach, the blood and addiction

```lua
-- Status points still in the stomach, by substance, such as {ghb = 12.4}
local stomach = exports.zyke_status:GetStomachContents(plyId)

-- What a test would find now, by the body record, see Body record for the curve
local cocaine = exports.zyke_status:GetBodyLevel(plyId, "cocaine", {halfLife = 12})

-- What is affecting them now
local high = exports.zyke_status:GetStatus(plyId, {"high", "cocaine"})

local isAddicted, level = exports.zyke_status:IsAddicted(plyId, "cocaine")
```

The other body record exports, `GetDoseLog`, `GetBodyLevels`, `ComputeBodyLevel`, `ComputeBodyLevels` and `ClearDoseLog`, are under [Body record](#exports-for-developers).

## Treatment and overdoses (server)

```lua
exports.zyke_status:StartStomachPump(medicId, patientId, {needsJob = true, needsKit = true, kitSlot = nil}) -- started, reason
exports.zyke_status:StopStomachPump(plyId) -- boolean
exports.zyke_status:IsPumping(plyId) -- boolean

exports.zyke_status:EnrolRehab(plyId, "stay" | "visits", {place = "pillbox", doctorId = doctorId}) -- enrolled, reason
exports.zyke_status:CheckInRehab(plyId) -- checked in, reason
exports.zyke_status:DischargeRehab(plyIdOrIdentifier) -- boolean
exports.zyke_status:RecordRehabTest(plyIdOrIdentifier, kind, positive, takenAt?, substances?) -- number of uses found
exports.zyke_status:GetRehab(plyIdOrIdentifier) -- course or nil, care active
exports.zyke_status:IsInRehab(plyIdOrIdentifier) -- boolean

exports.zyke_status:IsOverdosed(plyId) -- boolean
exports.zyke_status:GetOverdose(plyId) -- {status, kind, since} or nil
exports.zyke_status:GetOverdoseLoad(plyId) -- 1.0 and over is an overdose
exports.zyke_status:ReviveOverdose(plyId) -- false when they were not overdosed
exports.zyke_status:WakePlayer(plyId) -- ends a slump or blackout, false when in neither
```

The reason of a refused pump or check-in is a locale key, show it with your own `Z.notify` or translate it. `EnrolRehab` answers `notLoaded`, `badMode`, `noPlayer`, `enrolled` or `badPlace`, and enrols without asking the player.

### Register a rehab test

A lab script of your own reports each test once it has a result, with the time the sample was taken. `kind` is `"urine"`, `"blood"`, `"card"` or `"record"` and sets how far back it sees (`rehab.revealHours`). `substances` lists what the test found, leave it out when your test does not name them.

```lua
local found = exports.zyke_status:RecordRehabTest(identifier, "urine", true, takenAt, {"cocaine"})
```

## Client exports

```lua
exports.zyke_status:GetRawStatus(names) -- the player's own entry, and whether it exists
exports.zyke_status:GetAllRawStatuses()
exports.zyke_status:GetHunger() -- also GetThirst, GetStress, GetDrunk
exports.zyke_status:GetHighPhase("lsd") -- phase, felt value
exports.zyke_status:IsOverdosed()
exports.zyke_status:GetActiveHold() -- "slump", "blackout", "overdose" or nil
exports.zyke_status:EndSlump() -- boolean
exports.zyke_status:GetBodyHeat()
exports.zyke_status:AddToStat("health" | "armor", amount, max?) -- fractions of a point add up and apply once whole
```

The screen effect exports (`AddVisual`, `SetVisual`, `RemoveVisual`, `GetVisuals`) are under [Developer Exports](#developer-exports).

The player effects behind the statuses can also be queued by hand. Each entry has a key (an effect such as `walkingStyle` or `movementSpeed`) and an id of your own, and the strongest entry of a key wins:

```lua
exports.zyke_status:AddToQueue("walkingStyle", "my_resource", nil, "move_m@drunk@a") -- errors when the id is already queued
exports.zyke_status:UpdateQueueValue("walkingStyle", "my_resource", "move_m@buzzed")
exports.zyke_status:RemoveFromQueue("walkingStyle", "my_resource")
exports.zyke_status:RemoveFromQueueBulk({{"walkingStyle", "my_resource"}, {"swerve", "my_resource"}})
exports.zyke_status:ClearEffectQueueKey("walkingStyle") -- every entry of the key, other resources' too
exports.zyke_status:GetExistingQueueKeys()
```

## Events

Server, listen with `AddEventHandler`:

| Event | Arguments | When |
| --- | --- | --- |
| `zyke_status:OnStomachPumped` | `patientId, medicId, taken, flushes, charcoalGiven` | A pump ends after at least one flush or the charcoal. `taken` is status points by substance |
| `zyke_status:OnRehabEnrolled` | `identifier, plyId, course` | A course starts |
| `zyke_status:OnRehabDischarged` | `identifier, reason, course` | A course ends: `completed`, `expired` or `discharged` |
| `zyke_status:OnRehabUseFound` | `identifier, testKind, found, course` | A test finds use during a course |
| `zyke_status:OnOverdose` | `plyId, statusName, kind` | An overdose starts |
| `zyke_status:OnOverdoseEnd` | `plyId, reason` | It ends: `revived`, `recovered`, `healed`, `reset`, `died`, `left` or `dropped` |
| `zyke_status:OnPlayerStatusFrozen` | `plyId` | Statuses freeze, also when a frozen character loads |
| `zyke_status:OnPlayerStatusUnfrozen` | `plyId` | They resume, or the frozen character logs out |

`TriggerEvent("zyke_status:ReviveOverdose", plyId)` on the server revives an overdose.

Client, listen with `AddEventHandler`:

| Event | Arguments | When |
| --- | --- | --- |
| `zyke_status:OnStatusFetched` | | The character's statuses have arrived |
| `zyke_status:OnDirectEffectsUpdated` | `effects, removed, totalDuration, activationThreshold` | The direct effects change |
| `zyke_status:OnPlayerStatusFrozen`, `zyke_status:OnPlayerStatusUnfrozen` | | As above, for this player |
| `zyke_status:OnOverdose` | `statusName, kind` | This player overdoses |
| `zyke_status:OnOverdoseEnd` | `reason` | It ends |
| `zyke_status:OnQueueUpdated` | | The effect queue changes |
| `zyke_status:OnVisualsReady` | | The visual layer is ready again after a restart |

With `backwardsCompatibility` on, the `esx_status` events (`esx_status:set`, `add`, `remove` and `getStatus`, on the 0 to 1000000 scale) and the QBCore hunger, thirst and stress events and metadata work as they did.

## Adding a new substance

Any name under `high` works at once with the fallback settings: `AddToStatus(plyId, {"high", "blue_magic"}, 25.0)`. To give it its own:

1. Settings: duplicate a drug in the [Effect Creator](#effect-creator), or add `Config.Status.high["blue_magic"]` in `statuses/high/config.lua`.
2. Addiction: `Config.AddictionUse.drugs.blue_magic = {points = 4.0, dose = 20.0}` in `statuses/addiction/config.lua`, else it never addicts.
3. Overdose: `["high.blue_magic"] = {at = 100.0, kind = "depressant"}` in `Config.Overdose.substances` (`shared/drug_effects.lua`), else it never overdoses by itself.
4. Swallowed: add it to `Config.Treatment.stomach.swallowed` when every dose of it is eaten or drunk.
5. As a product with `zyke_drugs_core` metadata, add the name to `ZykeDrugs.substances`, see its README.
6. To have `zyke_toxlab` find it, add it to its `Config.Substances`, see its README.

## Older versions

zyke_status 1.0.0 and older ignore the fifth and sixth arguments of `AddToStatus`, and do not have `AddSwallowedDose`, `QueueDose`, `GetStomachContents`, the treatment exports or their events. Calling a missing export errors, so a resource that also runs on an older server checks `GetResourceMetadata("zyke_status", "zyke_delayed_doses", 0) == "yes"` first.

# Planned TODO

## More Statuses
-   Anxiety, pains and whatnot that is suggested or thought of will be added in the near future.
