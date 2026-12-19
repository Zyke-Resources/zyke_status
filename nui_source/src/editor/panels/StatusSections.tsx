import FxSlider from "../controls/FxSlider";
import Segmented from "../controls/Segmented";
import { useCreator } from "../CreatorContext";
import { isFallback } from "../effects/docs";
import type { StatusSettings } from "../effects/types";
import FxSwitch from "../fields/FxSwitch";
import NumberField from "../fields/NumberField";
import { useTranslation } from "../Translation";
import ArcSection from "./ArcSection";
import NotificationFields from "./NotificationFields";

const percent = (value: number) => `${Math.round(value)}%`;

// Minutes a full status takes to be gone, from what it loses an hour
const toMinutes = (drain: number) => (drain > 0 ? 6000 / drain : 0);
const toDrain = (minutes: number) => (minutes > 0 ? 6000 / minutes : 0);

// How a status wears off and what too much of it does, everything that has no place on the timeline
const StatusSections = () => {
    const T = useTranslation();
    const { look, edit } = useCreator();
    const settings = look?.settings;
    if (!look || !settings) return null;

    const set = (change: Partial<StatusSettings>) => edit({ ...look, settings: { ...settings, ...change } }, `settings:${Object.keys(change).join()}`);
    const { drain, arc, overdose, decrease, addiction } = settings;
    const canOverdose = look.isTimed && !isFallback(look);

    return (
        <>
            <section className="fx-section">
                <h3>{T("fx:section:time")}</h3>
                <NumberField label={T(look.isReversed ? "fx:time:empty" : "fx:time:off")} value={toMinutes(drain ?? 0)} min={0} max={60000} unit="min" onChange={(minutes) => set({ drain: toDrain(minutes) })} />
                <p className="fx-hint">{T("fx:time:hint")}</p>
            </section>
            {addiction && (
                <section className="fx-section">
                    <h3>{T("fx:section:addiction")}</h3>
                    <FxSlider label={T("fx:addiction:threshold")} value={addiction.threshold} min={0} max={100} step={1} format={percent} onChange={(threshold) => set({ addiction: { ...addiction, threshold } })} />
                    <NumberField label={T("fx:addiction:fade")} value={toMinutes(addiction.drain)} min={0} max={60000} unit="min" onChange={(minutes) => set({ addiction: { ...addiction, drain: toDrain(minutes) } })} />
                    <NumberField label={T("fx:addiction:restore")} value={addiction.restore} min={0} max={100} unit="%" onChange={(restore) => set({ addiction: { ...addiction, restore } })} />
                    <FxSwitch label={T("fx:addiction:heal")} checked={addiction.clearOnHeal} onChange={(clearOnHeal) => set({ addiction: { ...addiction, clearOnHeal } })} />
                </section>
            )}
            {look.isTimed && <ArcSection arc={arc} onChange={(next) => set({ arc: next })} />}
            {canOverdose && (
                <section className="fx-section">
                    <h3>{T("fx:section:overdose")}</h3>
                    <FxSwitch label={T("fx:overdose")} hint={T("fx:overdose:hint")} checked={!!overdose} onChange={(on) => set({ overdose: on && { at: 100, kind: "depressant" } })} />
                    {overdose && (
                        <>
                            <FxSlider label={T("fx:overdose:at")} value={overdose.at} min={1} max={100} step={1} format={percent} onChange={(at) => set({ overdose: { ...overdose, at } })} />
                            <Segmented
                                value={overdose.kind}
                                items={(["depressant", "stimulant"] as const).map((kind) => ({ value: kind, label: T(`fx:overdose:${kind}`) }))}
                                onChange={(kind) => set({ overdose: { ...overdose, kind } })}
                            />
                        </>
                    )}
                </section>
            )}
            {/* A status that counts down gets worse when something lowers it */}
            {(!look.isReversed || decrease) && (
                <section className="fx-section">
                    <h3>{T("fx:section:relief")}</h3>
                    <FxSwitch label={T("fx:relief")} hint={T("fx:relief:hint")} checked={!!decrease} onChange={(on) => set({ decrease: on && { notification: { value: "", type: "success" }, minAmount: 1, cooldown: 15 } })} />
                    {decrease && (
                        <>
                            <NotificationFields value={decrease.notification} onChange={(notification) => set({ decrease: { ...decrease, notification } })} />
                            <div className="fx-columns">
                                <NumberField label={T("fx:relief:min")} value={decrease.minAmount ?? 0} min={0} max={100} unit="%" onChange={(minAmount) => set({ decrease: { ...decrease, minAmount } })} />
                                <NumberField label={T("fx:relief:cooldown")} value={decrease.cooldown ?? 0} min={0} max={86400} unit="s" onChange={(cooldown) => set({ decrease: { ...decrease, cooldown } })} />
                            </div>
                        </>
                    )}
                </section>
            )}
        </>
    );
};

export default StatusSections;
