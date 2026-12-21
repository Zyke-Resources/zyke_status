---@class PlayerStatus
---@field value number @0-100
---@field dosedAt? OsTime @ Last dose, only on timed statuses
---@field since? OsTime @ First dose since the value was last empty, only on timed statuses

---@class AddictionStatus
---@field value number @100-0, satisfaction
---@field addiction number @0-100
---@field inStomach? number @ Points that doses still in the stomach added, a pump can give them back

-- For the ease of structuring, fetching and modifying values, the non-multi statuses will be added in values: [status].values[status]
-- For multi values, only the subvalues will exist in values
---@class PlayerStatuses
---@field values table<StatusName, PlayerStatus | AddictionStatus>

---@class ExistingStatus
---@field multi? boolean @Supports multiple instances of the same status type, ex. addiction to multiple substances
---@field baseValues table
---@field onTick? function
---@field onAdd function
---@field onRemove function
---@field onSet? function @Only used for backwards compatibility with some base values, we use onReset or onAdd/onRemove
---@field onReset function
---@field onSoftReset? function @Soft resets that are not complete, for example, addiciton resets satisfaction level but remains addiction
---@field subStatuses table<SecondaryName, boolean> @Keep track of all existing sub statuses, all static statuses will be added instantly, but dynamic statuses are added as they are loaded/added/set

-- Entry in statuses/registry.lua
---@class StatusType
---@field multi? boolean @One entry per substance, ex. high.cocaine
---@field reversed? boolean @Starts at 100.0 and counts down, ex. hunger
---@field values? table<string, any> @Extra values every entry holds next to `value`
---@field timed? boolean @Keeps when each entry was dosed, for effects that follow the time since a dose

-- Hook overrides for RegisterStatusType, omitted hooks use the defaults
---@class StatusFunctions
---@field onTick? function | false
---@field onAdd? function
---@field onRemove? function
---@field onSet? function | false
---@field onReset? function
---@field onSoftReset? function

---@class DirectEffectInput : DirectEffect
---@field name QueueKey

---@class DirectEffect
---@field value number | integer | string | boolean | RichEffectValue
---@field duration number -- Seconds

---@class ServerCache
---@field statuses table<PlayerId, table<StatusName, PlayerStatuses>>
---@field existingStatuses table<StatusName, ExistingStatus>
---@field directEffects table<PlayerId, table<QueueKey, DirectEffect[]>>
---@field doseLogs table<PlayerId, Dose[]> @Only loaded characters, none while the body record is off

-- One entry of the body record, doses of one name within a minute share an entry
---@class Dose
---@field name string @drunk, caffeine or the high sub-status name, ex. thc
---@field amount number @Status points asked for, before clamping to 100
---@field time OsTime @os.time() of the dose, an entry of several keeps the first one's time
---@field swallowed? number @Status points taken by mouth, nil for a dose that never went through the stomach
---@field keep? number @Share of the stomach's part left after a pump or charcoal took some, 1.0 when nil

-- How one test sees a substance fade, in real-world hours that Config.Settings.bodyRecord.timeScale shortens
---@class BodyCurve
---@field delay? number @Hours after a dose before it counts at all, 0 by default
---@field halfLife? number @Hours for each dose to halve, wins over perHour when both are set
---@field perHour? number @Status points the whole level loses per hour in a straight line, alcohol's curve

---@class ClientCache
---@field statuses table<StatusName, PlayerStatuses> | nil @nil when unloaded
---@field directEffects table<QueueKey, EffectValueInput> | nil @nil when unloaded
---@field directEffectsTotalDuration number | nil @nil when unloaded
---@field statusFrozen boolean

---@alias PlayerId integer
---@alias Character table
---@alias CharacterIdentifier string
---@alias Vector3Table {x: number, y: number, z: number}
---@alias Vehicle integer
---@alias Prop integer
---@alias Ped integer
---@alias Blip integer
---@alias Distance number
---@alias ScaleformHandle integer
---@alias NetId integer
---@alias Plate string
---@alias FailReason string
---@alias Success boolean
---@alias StatusName string @Deprecated
---@alias SubStatusName string @Deprecated
---@alias PrimaryName string
---@alias SecondaryName string
---@alias StatusNames {[1]: PrimaryName, [2]?: SecondaryName} @Defaults 2nd idx to primary if nil
---@alias OsTime integer
---@alias OsClock number

---@class RehabPlace
---@field id string
---@field label string
---@field coords vector3
---@field radius number
---@field desk vector3 | false @ A point there opens the rehab menu