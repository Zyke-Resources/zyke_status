import { asPercent } from "../controls/FxSlider";
import type { useStrings, Translate } from "../Translation";
import { reactionKind } from "./reactions";
import { schema } from "./schema";
import type { EffectAction } from "./types";

const round = (value: unknown) => String(Math.round(Number(value) * 100) / 100);

// "+60", so it reads as a change
export const asChange = (value: number) => `${value > 0 ? "+" : ""}${value}`;

// The few words a clip shows on the timeline
export const summaryOf = ({ type, value }: EffectAction, T: Translate, strings: ReturnType<typeof useStrings>): string => {
    const named = (group: string) => (strings[`fx:${group}:${value.value}`] ? T(`fx:${group}:${value.value}`) : String(value.value ?? ""));

    if (type === "movementSpeed" || type === "stumble") return asPercent(Number(value.value));
    if (type === "strength") return `${round(value.value)}×`;
    if (type === "damage") return T("fx:unit:perSecond", [round(value.value)]);
    if (type === "walkingStyle") return named("walk");
    if (type === "face") return named("face");
    if (type === "cameraShaking") return asPercent(Number(value.intensity ?? 1));
    if (type === "trip") return asPercent(Number(value.strength ?? 0.5));
    if (type === "swerve" || type === "shakyAim") return asPercent(Number(value.strength ?? 0.5));
    if (type === "paranoia") return T(`fx:hears:${value.sound ?? "both"}`);

    if (type === "needs") {
        return ["hunger", "thirst", "stress"]
            .filter((need) => value[need])
            .map((need) => `${T(`fx:status:${need}`)} ${asChange(Number(value[need]))}`)
            .join(", ");
    }

    if (type === "reaction") return T(`fx:reaction:${reactionKind(value)}`);
    if (type === "body") return `${round(value.overheat ?? 0)}×`;
    if (type === "slump") return strings[`fx:pose:${value.pose}`] ? T(`fx:pose:${value.pose}`) : String(value.pose ?? "");

    if (type === "notification") {
        const entry = strings[String(value.value)];

        return typeof entry === "object" ? entry.msg : (entry ?? String(value.value));
    }

    return schema[type].fields.length > 0 ? "" : T("fx:on");
};
