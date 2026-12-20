import type { Field } from "../effects/schema";
import { asChange } from "../effects/summary";
import { useCreator } from "../CreatorContext";
import FxSlider, { asPercent, asTimes } from "../controls/FxSlider";
import { presetLabel } from "../lookTools";
import { presetNames } from "../../presets";
import { useStrings, useTranslation, type Translate } from "../Translation";
import ChoiceField from "./ChoiceField";
import FxSwitch from "./FxSwitch";
import NumberField from "./NumberField";
import TextField from "./TextField";

interface ActionFieldProps {
    field: Field;
    value: unknown;
    // For a panel that is already titled so
    hidesLabel: boolean;
    onChange: (value: unknown) => void;
}

const formats = (T: Translate) => ({
    percent: asPercent,
    times: asTimes,
    perSecond: (value: number) => T("fx:unit:perSecond", [value.toFixed(1)]),
    perHour: (value: number) => T("fx:unit:perHour", [value]),
    change: (value: number) => T("fx:unit:perHour", [asChange(value)]),
    seconds: (value: number) => T("fx:seconds", [value]),
});

// One setting of an action, drawn by its kind
const ActionField = ({ field, value, hidesLabel, onChange }: ActionFieldProps) => {
    const T = useTranslation();
    const strings = useStrings();
    const { effects } = useCreator();
    const label = T(field.label);

    if (field.kind === "slider") {
        return <FxSlider label={label} value={Number(value ?? field.normal ?? field.min)} min={field.min} max={field.max} step={field.step} normal={field.normal} format={formats(T)[field.format]} onChange={onChange} />;
    }

    if (field.kind === "range") {
        const [low, high] = Array.isArray(value) ? (value as number[]) : value === undefined ? field.normal : [Number(value), Number(value)];

        return (
            <div className="fx-field">
                <span>{label}</span>
                <div className="fx-row">
                    <NumberField value={low} min={field.min} max={field.max} unit="s" onChange={(next) => onChange([next, Math.max(next, high)])} />
                    <span>-</span>
                    <NumberField value={high} min={field.min} max={field.max} unit="s" onChange={(next) => onChange([Math.min(low, next), next])} />
                </div>
            </div>
        );
    }

    if (field.kind === "switch") return <FxSwitch label={label} checked={(value ?? field.normal) === true} onChange={onChange} />;
    if (field.kind === "text") return <TextField label={label} value={typeof value === "string" ? value : ""} onChange={onChange} />;

    if (field.kind === "choice") {
        const choices = field.options.map((option) => ({ value: option, label: T(`fx:${field.group}:${option}`) }));

        return <ChoiceField label={hidesLabel ? undefined : label} value={String(value ?? field.normal ?? "")} choices={choices} isOpen={field.isOpen} onChange={onChange} />;
    }

    if (field.kind === "palette") {
        const choices = effects.palettes.map(({ name, colours }) => ({ value: name, label: <i className="fx-stripes" title={presetLabel(name)} style={{ background: `linear-gradient(to right, ${colours.map((colour, index) => `${colour} ${(index / colours.length) * 100}% ${((index + 1) / colours.length) * 100}%`).join()})` }} /> }));

        return <ChoiceField label={label} value={String(value ?? "")} choices={choices} onChange={onChange} />;
    }

    // Poses can be added in the config, those have no translation
    if (field.kind === "pose") {
        const choices = effects.poses.map((name) => ({ value: name, label: strings[`fx:pose:${name}`] ? T(`fx:pose:${name}`) : presetLabel(name) }));

        return <ChoiceField label={label} value={String(value ?? field.normal ?? "")} choices={choices} onChange={onChange} />;
    }

    return (
        <label className="fx-field">
            <span>{label}</span>
            <select className="fx-input" value={String(value ?? "")} onChange={(event) => onChange(event.target.value || undefined)}>
                <option value="">{T("fx:none")}</option>
                {presetNames().map((name) => (
                    <option key={name} value={name}>
                        {presetLabel(name)}
                    </option>
                ))}
            </select>
        </label>
    );
};

export default ActionField;
