import FxSlider, { asPercent } from "../controls/FxSlider";
import type { Arc } from "../effects/types";
import FxSwitch from "../fields/FxSwitch";
import NumberField from "../fields/NumberField";
import { useTranslation } from "../Translation";

const start: Arc = { onset: 15, onsetStart: 0.3, peak: 240, comedown: 240, comedownLevel: 0.5 };

// The onset is short enough for seconds, the others are set in minutes
const times = [
    { key: "onset", unit: "s", seconds: 1 },
    { key: "peak", unit: "min", seconds: 60 },
    { key: "comedown", unit: "min", seconds: 60 },
] as const;

// How a dose comes on, peaks and comes down. The curve is the share of it that is felt over time
const ArcSection = ({ arc, onChange }: { arc: Arc | false; onChange: (arc: Arc | false) => void }) => {
    const T = useTranslation();
    const { onset = 0, onsetStart = 0.25, peak = 0, comedown = 0, comedownLevel = 0.6 } = arc || {};
    // A last stretch at the level the comedown ends on
    const total = (onset + peak + comedown) * 1.12 || 1;
    const x = (seconds: number) => (seconds / total) * 100;
    const y = (level: number) => 38 - level * 34;
    const curve = `0,${y(onset ? onsetStart : 1)} ${x(onset)},${y(1)} ${x(onset + peak)},${y(1)} ${x(onset + peak + comedown)},${y(comedownLevel)} 100,${y(comedownLevel)}`;

    return (
        <section className="fx-section">
            <h3>{T("fx:section:arc")}</h3>
            <FxSwitch label={T("fx:arc")} hint={T("fx:arc:hint")} checked={!!arc} onChange={(on) => onChange(on && { ...start })} />
            {arc && (
                <>
                    <svg className="fx-arc" viewBox="0 0 100 40" preserveAspectRatio="none" aria-hidden="true">
                        <polygon points={`0,40 ${curve} 100,40`} />
                        <polyline points={curve} />
                    </svg>
                    <div className="fx-columns">
                        {times.map(({ key, unit, seconds }) => (
                            <NumberField key={key} label={T(`fx:arc:${key}`)} value={(arc[key] ?? 0) / seconds} min={0} max={86400 / seconds} unit={unit} onChange={(time) => onChange({ ...arc, [key]: Math.round(time * seconds) })} />
                        ))}
                    </div>
                    <FxSlider label={T("fx:arc:onsetStart")} value={onsetStart} min={0} max={1} format={asPercent} onChange={(next) => onChange({ ...arc, onsetStart: next })} />
                    <FxSlider label={T("fx:arc:comedownLevel")} value={comedownLevel} min={0} max={1} format={asPercent} onChange={(next) => onChange({ ...arc, comedownLevel: next })} />
                </>
            )}
        </section>
    );
};

export default ArcSection;
