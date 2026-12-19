import { ButtonBase } from "@mui/material";
import FxSlider, { asTimes } from "../controls/FxSlider";
import { useCreator } from "../CreatorContext";
import { plainName, statusLabel } from "../effects/names";
import { isUnnamed } from "../effects/docs";
import type { MixSettings } from "../effects/types";
import { useDocLabel } from "../effects/useDocLabel";
import FxSwitch from "../fields/FxSwitch";
import { useTranslation } from "../Translation";
import NotificationFields from "./NotificationFields";

const percent = (value: number) => `${Math.round(value)}%`;

// Which statuses make the mix, how much of each, and what it multiplies
const MixSettingsSection = () => {
    const T = useTranslation();
    const { look, effects, edit } = useCreator();
    const label = useDocLabel(look);
    const mix = look?.mix;
    if (!look || !mix) return null;

    const set = (change: Partial<MixSettings>) => edit({ ...look, mix: { ...mix, ...change } }, `mix:${Object.keys(change).join()}`);
    const choices = effects.statuses.filter(({ name, isReversed }) => !isReversed && name !== "high.base").map(({ name }) => ({ name: plainName(name), label: statusLabel(name, effects, T) })).sort((a, b) => a.label.localeCompare(b.label));

    const toggle = (name: string) => {
        const statuses = mix.statuses.includes(name) ? mix.statuses.filter((entry) => entry !== name) : [...mix.statuses, name];
        const isAll = mix.count >= mix.statuses.length;

        set({ statuses, count: Math.max(2, isAll ? statuses.length : Math.min(mix.count, statuses.length)) });
    };

    return (
        <>
            <section className="fx-section">
                {look.isOwn ? (
                    <label className="fx-field">
                        <span>{T("fx:name")}</span>
                        <input className="fx-input" value={look.label} maxLength={40} placeholder={T("fx:untitled")} onChange={(event) => edit({ ...look, label: event.target.value }, "label")} />
                    </label>
                ) : (
                    <h2 className="fx-title">{label}</h2>
                )}
                {!isUnnamed(look) && <FxSwitch label={T("fx:mix:on")} checked={!mix.off} onChange={(on) => set({ off: on ? undefined : true })} />}
            </section>
            <section className="fx-section">
                <h3>{T("fx:mix:of")}</h3>
                <div className="fx-chips">
                    {choices.map(({ name, label: text }) => (
                        <ButtonBase key={name} aria-pressed={mix.statuses.includes(name)} className={mix.statuses.includes(name) ? "is-active" : ""} onClick={() => toggle(name)}>
                            {text}
                        </ButtonBase>
                    ))}
                </div>
                {mix.statuses.length > 2 && <FxSlider label={T("fx:mix:count")} value={mix.count} min={2} max={mix.statuses.length} step={1} format={String} onChange={(count) => set({ count })} />}
                <FxSlider label={T("fx:mix:min")} value={mix.min} min={0} max={100} step={1} format={percent} onChange={(min) => set({ min })} />
            </section>
            <section className="fx-section">
                <h3>{T("fx:mix:danger")}</h3>
                <FxSlider label={T("fx:mix:damage")} value={mix.damage} min={0} max={5} step={0.05} normal={1} format={asTimes} onChange={(damage) => set({ damage })} />
                <FxSlider label={T("fx:mix:overdose")} value={mix.overdose} min={0} max={5} step={0.05} normal={1} format={asTimes} onChange={(overdose) => set({ overdose })} />
            </section>
            <section className="fx-section">
                <h3>{T("fx:action:notification")}</h3>
                <FxSwitch label={T("fx:mix:notify")} checked={!!mix.notification} onChange={(on) => set({ notification: on && { value: "", type: "info" } })} />
                {mix.notification && <NotificationFields value={mix.notification} onChange={(notification) => set({ notification })} />}
            </section>
        </>
    );
};

export default MixSettingsSection;
