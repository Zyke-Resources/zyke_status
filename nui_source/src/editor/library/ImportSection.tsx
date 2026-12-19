import { useState } from "react";
import { useCreator } from "../CreatorContext";
import FxButton from "../controls/FxButton";
import { parseEffect } from "../effects/parse";
import { useTranslation } from "../Translation";

const ImportSection = () => {
    const T = useTranslation();
    const { open } = useCreator();
    const [text, setText] = useState("");
    const look = parseEffect(text);

    return (
        <section className="fx-section">
            <textarea className="fx-input" rows={4} value={text} spellCheck={false} placeholder={T("fx:import:hint")} onChange={(event) => setText(event.target.value)} />
            <div className="fx-row">
                <p className="fx-notice is-error">{text && !look ? T("fx:import:bad") : ""}</p>
                <FxButton tone="blue" disabled={!look} onClick={() => look && open(look)}>
                    {T("fx:import:open")}
                </FxButton>
            </div>
        </section>
    );
};

export default ImportSection;
