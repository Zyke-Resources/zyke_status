import { useCreator } from "../CreatorContext";
import { isFallback, isUnnamed } from "../effects/docs";
import { plainName } from "../effects/names";
import { useDocLabel } from "../effects/useDocLabel";
import { useTranslation } from "../Translation";
import ReplaceSection from "./ReplaceSection";
import ShareSection from "./ShareSection";
import StatusSections from "./StatusSections";
import TestSection from "./TestSection";

// The effect as a whole: its name, how it wears off, trying it on a player and sharing it
const EffectPanel = () => {
    const T = useTranslation();
    const { look, edit } = useCreator();
    const label = useDocLabel(look);
    if (!look) return null;

    const isStatus = look.kind === "status";

    return (
        <div className="fx-page">
            <section className="fx-section">
                {look.isOwn ? (
                    <label className="fx-field">
                        <span>{T("fx:name")}</span>
                        <input className="fx-input" value={look.label} maxLength={40} placeholder={T("fx:untitled")} onChange={(event) => edit({ ...look, label: event.target.value }, "label")} />
                    </label>
                ) : (
                    <h2 className="fx-title">{label}</h2>
                )}
                <p className="fx-hint">{T(isUnnamed(look) ? "fx:name:unsaved" : isFallback(look) ? "fx:name:base" : isStatus ? "fx:name:status" : "fx:name:use")}</p>
                {!isUnnamed(look) && !isFallback(look) && <code className="fx-code">{isStatus ? plainName(look.name) : look.name}</code>}
            </section>
            {isStatus ? <StatusSections /> : <ReplaceSection />}
            <TestSection />
            <ShareSection />
        </div>
    );
};

export default EffectPanel;
