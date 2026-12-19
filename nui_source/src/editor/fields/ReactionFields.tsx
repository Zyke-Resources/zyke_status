import FxSlider, { asPercent } from "../controls/FxSlider";
import { reactionKind, reactionKinds, reactions } from "../effects/reactions";
import type { ActionValue } from "../effects/types";
import { useTranslation } from "../Translation";
import ChoiceField from "./ChoiceField";
import FxSwitch from "./FxSwitch";
import NumberField from "./NumberField";

interface Sound {
    name: unknown;
    volume?: number;
    distance?: number;
}

interface Clip {
    dict: string;
    clip: string;
}

// What the body does on its own: one of ours, or any animation and sound
const ReactionFields = ({ value, onChange }: { value: ActionValue; onChange: (value: ActionValue) => void }) => {
    const T = useTranslation();
    const { animation, sound, loop, force } = value as { animation?: Clip; sound?: Sound; loop?: { delay: number | [number, number] }; force?: boolean };
    const kind = reactionKind(value);
    const delay = loop && (Array.isArray(loop.delay) ? loop.delay : [loop.delay, loop.delay]);

    const pick = (next: string) => onChange({ ...(next === "custom" ? { animation: { dict: "", clip: "" } } : structuredClone(reactions[next])), loop, force });
    const repeat = (low: number, high: number) => onChange({ ...value, loop: { delay: [Math.round(low * 1000), Math.round(high * 1000)] } });
    const setClip = (change: Partial<Clip>) => onChange({ ...value, animation: { dict: "", clip: "", ...animation, ...change } });
    const setSound = (change: Partial<Sound>) => onChange({ ...value, sound: { name: "", volume: 0.3, distance: 10, ...sound, ...change } });

    return (
        <>
            <ChoiceField value={kind} choices={reactionKinds.map((entry) => ({ value: entry, label: T(`fx:reaction:${entry}`) }))} onChange={pick} />
            {kind === "custom" && (
                <>
                    <label className="fx-field">
                        <span>{T("fx:field:dict")}</span>
                        <input className="fx-input" value={animation?.dict ?? ""} spellCheck={false} onChange={(event) => setClip({ dict: event.target.value.trim() })} />
                    </label>
                    <label className="fx-field">
                        <span>{T("fx:field:clip")}</span>
                        <input className="fx-input" value={animation?.clip ?? ""} spellCheck={false} onChange={(event) => setClip({ clip: event.target.value.trim() })} />
                    </label>
                    <label className="fx-field">
                        <span>{T("fx:field:sound")}</span>
                        <input className="fx-input" value={typeof sound?.name === "string" ? sound.name : ""} placeholder="cough_m1.wav" spellCheck={false} onChange={(event) => setSound({ name: event.target.value.trim() })} />
                    </label>
                </>
            )}
            {sound && (
                <>
                    <FxSlider label={T("fx:field:volume")} value={sound.volume ?? 0.3} min={0} max={1} format={asPercent} onChange={(volume) => setSound({ volume })} />
                    <FxSlider label={T("fx:field:distance")} value={sound.distance ?? 10} min={1} max={50} step={1} format={(metres) => `${metres} m`} onChange={(distance) => setSound({ distance })} />
                </>
            )}
            <FxSwitch label={T("fx:field:repeat")} checked={!!delay} onChange={(on) => (on ? repeat(15, 30) : onChange({ ...value, loop: undefined }))} />
            {delay && (
                <div className="fx-row">
                    <NumberField value={delay[0] / 1000} min={0.5} max={3600} unit="s" onChange={(low) => repeat(low, Math.max(low, delay[1] / 1000))} />
                    <span>-</span>
                    <NumberField value={delay[1] / 1000} min={0.5} max={3600} unit="s" onChange={(high) => repeat(Math.min(high, delay[0] / 1000), high)} />
                </div>
            )}
            <FxSwitch label={T("fx:field:force")} checked={force === true} onChange={(next) => onChange({ ...value, force: next || undefined })} />
        </>
    );
};

export default ReactionFields;
