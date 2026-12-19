import type { ParamKey } from "../../params";
import { customPreset, type LookLayer } from "../../looks/types";
import FxSlider, { asPercent } from "../controls/FxSlider";
import { knobsOf } from "../lookTools";
import { useTranslation } from "../Translation";

const groups: { id: string; keys: ParamKey[] }[] = [
    { id: "warp", keys: ["blur", "radial", "zoom", "breathe", "wobble", "drift", "double", "chroma", "kaleido", "trails"] },
    { id: "grade", keys: ["saturation", "contrast", "brightness", "hue", "hueCycle", "tint", "wash", "pulse"] },
    { id: "light", keys: ["vignette", "tunnel", "pattern", "leaks", "grain", "snow", "flash", "blink", "blackout"] },
];

// Knobs that go both ways
const signed: ParamKey[] = ["zoom", "saturation", "contrast", "brightness", "hue", "hueCycle"];

interface KnobSlidersProps {
    layer: LookLayer;
    onChange: (mix: LookLayer["mix"]) => void;
}

// A custom layer sets each knob itself, a preset's layer turns the preset's own knobs up or down
const KnobSliders = ({ layer, onChange }: KnobSlidersProps) => {
    const T = useTranslation();
    const isCustom = layer.preset === customPreset;
    const own = knobsOf(layer.preset);
    const normal = isCustom ? 0 : 1;

    const set = (key: ParamKey, value: number) => {
        const mix = { ...layer.mix, [key]: value };

        if (value === normal) delete mix[key];

        onChange(Object.keys(mix).length > 0 ? mix : undefined);
    };

    const shown = groups.map((group) => ({ ...group, keys: isCustom ? group.keys : group.keys.filter((key) => own.includes(key)) })).filter((group) => group.keys.length > 0);

    return (
        <>
            {shown.map((group) => (
                <section key={group.id} className="fx-section">
                    <h3>{T(`fx:knobs:${group.id}`)}</h3>
                    {group.keys.map((key) => (
                        <FxSlider
                            key={key}
                            label={T(`fx:knob:${key}`)}
                            value={layer.mix?.[key] ?? normal}
                            min={isCustom && signed.includes(key) ? -1 : 0}
                            max={isCustom ? 1 : 2}
                            normal={normal}
                            format={asPercent}
                            onChange={(value) => set(key, value)}
                        />
                    ))}
                </section>
            ))}
        </>
    );
};

export default KnobSliders;
