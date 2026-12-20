import type { ActionType, ActionValue } from "./types";

// What each action can be set to, in the order its panel shows it. The server clamps the same numbers again

export type Field =
    | { kind: "slider"; key: string; label: string; min: number; max: number; step?: number; normal?: number; format: "percent" | "times" | "perSecond" | "seconds" | "perHour" | "change" }
    // Two numbers the game picks between, in seconds
    | { kind: "range"; key: string; label: string; min: number; max: number; normal: [number, number] }
    // Known values by their locale key. `isOpen` takes any other name too
    | { kind: "choice"; key: string; label: string; group: string; options: string[]; isOpen?: boolean; normal?: string }
    | { kind: "switch"; key: string; label: string; normal: boolean }
    | { kind: "text"; key: string; label: string }
    | { kind: "palette" | "pose" | "preset"; key: string; label: string; normal?: string };

interface ActionSchema {
    colour: string;
    start: ActionValue;
    fields: Field[];
}

const walks = [
    "move_m@buzzed", "move_m@drunk@slightlydrunk", "move_m@drunk@a", "move_m@drunk@verydrunk", "move_m@sad@a", "move_m@injured", "move_m@hurry@a", "move_m@confident",
];
const faces = ["mood_happy_1", "mood_excited_1", "mood_drunk_1", "mood_angry_1", "mood_stressed_1", "mood_injured_1", "mood_sleeping_1"];
const shakes = ["DRUNK_SHAKE", "HAND_SHAKE", "FAMILY5_DRUG_TRIP_SHAKE", "SKY_DIVING_SHAKE", "VIBRATE_SHAKE"];

const chance: Field = { kind: "slider", key: "chance", label: "fx:field:chance", min: 0, max: 1, normal: 1, format: "percent" };
const cooldown: Extract<Field, { kind: "range" }> = { kind: "range", key: "cooldown", label: "fx:field:cooldown", min: 1, max: 3600, normal: [60, 120] };

// Worse above 0, better below
const need = (key: string): Field => ({ kind: "slider", key, label: `fx:status:${key}`, min: -200, max: 200, step: 5, normal: 0, format: "change" });

export const schema: Record<ActionType, ActionSchema> = {
    movementSpeed: { colour: "#42a5f5", start: { value: 1.1 }, fields: [{ kind: "slider", key: "value", label: "fx:speed", min: 0.5, max: 1.49, normal: 1, format: "percent" }] },
    strength: { colour: "#ef5350", start: { value: 1.5 }, fields: [{ kind: "slider", key: "value", label: "fx:strength", min: 0.1, max: 5, step: 0.1, normal: 1, format: "times" }] },
    walkingStyle: { colour: "#26c6da", start: { value: walks[0] }, fields: [{ kind: "choice", key: "value", label: "fx:action:walkingStyle", group: "walk", options: walks, isOpen: true }] },
    cameraShaking: {
        colour: "#ffa726",
        start: { value: shakes[0], intensity: 0.2 },
        fields: [
            { kind: "choice", key: "value", label: "fx:field:kind", group: "shake", options: shakes, isOpen: true },
            { kind: "slider", key: "intensity", label: "fx:strength", min: 0, max: 2, normal: 1, format: "percent" },
        ],
    },
    blurryVision: { colour: "#9fa8da", start: { value: true }, fields: [] },
    blockSprinting: { colour: "#8d6e63", start: { value: true }, fields: [] },
    blockJumping: { colour: "#a1887f", start: { value: true }, fields: [] },
    stumble: { colour: "#ff8a65", start: { value: 0.15 }, fields: [{ kind: "slider", key: "value", label: "fx:field:chance", min: 0, max: 3, step: 0.05, format: "percent" }] },
    damage: { colour: "#e53935", start: { value: 0.5 }, fields: [{ kind: "slider", key: "value", label: "fx:action:damage", min: 0, max: 10, step: 0.1, format: "perSecond" }] },
    notification: {
        colour: "#fdd835",
        start: { value: "", type: "info", play: "start" },
        fields: [
            { kind: "text", key: "value", label: "fx:field:text" },
            { kind: "choice", key: "type", label: "fx:field:tone", group: "tone", options: ["info", "success", "error"], normal: "info" },
            { kind: "choice", key: "play", label: "fx:field:play", group: "play", options: ["start", "stop"], normal: "start" },
            { kind: "switch", key: "force", label: "fx:field:force", normal: false },
        ],
    },
    reaction: { colour: "#66bb6a", start: { force: true, facial: { dict: "facials@gen_male@base", clip: "effort_1" }, loop: { delay: [12000, 25000] } }, fields: [] },
    face: { colour: "#ec407a", start: { value: faces[0] }, fields: [{ kind: "choice", key: "value", label: "fx:action:face", group: "face", options: faces, isOpen: true }] },
    trip: {
        colour: "#ab47bc",
        start: { palette: "acid", strength: 0.5, speed: 6, visions: 0 },
        fields: [
            { kind: "palette", key: "palette", label: "fx:palette" },
            { kind: "slider", key: "strength", label: "fx:strength", min: 0, max: 1, normal: 0.5, format: "percent" },
            { kind: "slider", key: "speed", label: "fx:field:pulse", min: 1, max: 20, step: 0.5, normal: 6, format: "seconds" },
            { kind: "slider", key: "visions", label: "fx:field:visions", min: 0, max: 1, normal: 0, format: "percent" },
        ],
    },
    rush: {
        colour: "#fff176",
        start: { duration: [5, 8], fall: 0.1, flash: 0.5, shake: 0.8 },
        fields: [
            { kind: "range", key: "duration", label: "fx:test:time", min: 1, max: 60, normal: [5, 10] },
            { kind: "slider", key: "flash", label: "fx:knob:flash", min: 0, max: 1, normal: 0.7, format: "percent" },
            { kind: "slider", key: "shake", label: "fx:action:cameraShaking", min: 0, max: 3, normal: 1, format: "percent" },
            { kind: "slider", key: "fall", label: "fx:field:fall", min: 0, max: 1, normal: 0, format: "percent" },
            { kind: "preset", key: "tint", label: "fx:action:screenEffect" },
        ],
    },
    slump: {
        colour: "#7e57c2",
        start: { pose: "sit", duration: [20, 40], cooldown: [60, 120], chance: 0.5 },
        fields: [
            { kind: "pose", key: "pose", label: "fx:field:pose", normal: "sit" },
            { kind: "range", key: "duration", label: "fx:test:time", min: 1, max: 600, normal: [40, 70] },
            cooldown,
            chance,
            { kind: "slider", key: "tunnel", label: "fx:knob:tunnel", min: 0, max: 1, normal: 0.8, format: "percent" },
            { kind: "switch", key: "muffle", label: "fx:field:muffle", normal: true },
            { kind: "text", key: "notification", label: "fx:field:text" },
        ],
    },
    blackout: {
        colour: "#90a4ae",
        start: { duration: [20, 40], cooldown: [240, 360], chance: 0.5 },
        fields: [{ kind: "range", key: "duration", label: "fx:test:time", min: 1, max: 600, normal: [30, 50] }, { ...cooldown, normal: [300, 600] }, chance, { kind: "pose", key: "pose", label: "fx:field:pose", normal: "lie" }],
    },
    body: {
        colour: "#ff7043",
        start: { overheat: 1, thirst: 20 },
        fields: [
            { kind: "slider", key: "overheat", label: "fx:field:overheat", min: 0, max: 5, step: 0.1, normal: 0, format: "times" },
            { kind: "slider", key: "thirst", label: "fx:status:thirst", min: 0, max: 200, step: 5, normal: 0, format: "perHour" },
        ],
    },
    needs: { colour: "#9ccc65", start: { hunger: 60 }, fields: [need("hunger"), need("thirst"), need("stress")] },
    swerve: { colour: "#29b6f6", start: { strength: 0.5 }, fields: [{ kind: "slider", key: "strength", label: "fx:strength", min: 0, max: 1, normal: 0.5, format: "percent" }] },
    shakyAim: { colour: "#ffca28", start: { strength: 0.5 }, fields: [{ kind: "slider", key: "strength", label: "fx:strength", min: 0, max: 1, normal: 0.5, format: "percent" }] },
    paranoia: {
        colour: "#78909c",
        start: { sound: "both", volume: 0.6, cooldown: [30, 90] },
        fields: [
            { kind: "choice", key: "sound", label: "fx:field:hears", group: "hears", options: ["both", "steps", "whispers"], normal: "both" },
            { kind: "slider", key: "volume", label: "fx:field:volume", min: 0, max: 1, normal: 0.6, format: "percent" },
            { ...cooldown, normal: [30, 90] },
        ],
    },
    screenEffect: {
        colour: "#4f8bff",
        start: { value: "softBlue", intensity: 1 },
        fields: [
            { kind: "preset", key: "value", label: "fx:action:screenEffect" },
            { kind: "slider", key: "intensity", label: "fx:strength", min: 0, max: 2, normal: 1, format: "percent" },
        ],
    },
};

// In the order the Add tab shows them
export const actionGroups: { id: string; types: ActionType[] }[] = [
    { id: "move", types: ["movementSpeed", "walkingStyle", "stumble", "swerve", "blockSprinting", "blockJumping"] },
    { id: "body", types: ["notification", "reaction", "face", "damage", "strength", "body", "needs"] },
    { id: "senses", types: ["cameraShaking", "shakyAim", "blurryVision", "paranoia", "trip"] },
    { id: "moments", types: ["rush", "slump", "blackout"] },
];

// Damage would hurt the admin, and the server changes needs too slowly to feel
export const canTry = (type: ActionType) => type !== "damage" && type !== "needs";

// One of a kind at a time does the job, so a second one has nothing to add
export const hasValue = (type: ActionType) => schema[type].fields.length > 0 || type === "reaction";
