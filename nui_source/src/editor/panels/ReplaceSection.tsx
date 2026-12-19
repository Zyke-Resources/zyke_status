import { ButtonBase } from "@mui/material";
import { useCreator } from "../CreatorContext";
import { presetLabel } from "../lookTools";
import { useTranslation } from "../Translation";

// Looks our scripts draw for a moment, outside any status
const moments = ["rush", "trip", "tunnel", "blurPulse", "heat"];

const ReplaceSection = () => {
    const T = useTranslation();
    const { look, edit } = useCreator();
    if (!look) return null;

    const replaces = look.replaces ?? [];
    const toggle = (name: string) => edit({ ...look, replaces: replaces.includes(name) ? replaces.filter((entry) => entry !== name) : [...replaces, name] }, `replace:${name}`);

    return (
        <section className="fx-section">
            <h3>{T("fx:section:replaces")}</h3>
            <p className="fx-hint">{T("fx:replaces:hint")}</p>
            <div className="fx-chips">
                {moments.map((name) => (
                    <ButtonBase key={name} aria-pressed={replaces.includes(name)} className={replaces.includes(name) ? "is-active" : ""} onClick={() => toggle(name)}>
                        {presetLabel(name)}
                    </ButtonBase>
                ))}
            </div>
        </section>
    );
};

export default ReplaceSection;
