import SendIcon from "@mui/icons-material/Send";
import { useState } from "react";
import { creatorApi } from "../api";
import FxButton from "../controls/FxButton";
import FxSlider from "../controls/FxSlider";
import { useCreator } from "../CreatorContext";
import { useTranslation } from "../Translation";

// Shows the effect as it stands, saved or not, on another player's screen for a while at the timeline's dose
const TestSection = () => {
    const T = useTranslation();
    const { look, dose, setNotice, fail } = useCreator();
    const [target, setTarget] = useState("");
    const [seconds, setSeconds] = useState(15);

    const send = async () => {
        if (!look) return;

        // The server takes no look without a name
        const reply = await creatorApi.test(Number(target), { name: "test", label: "test", layers: look.layers }, dose, seconds, look.actions);

        if (reply.ok) setNotice({ tone: "success", text: T("fx:test:sent") });
        else fail(reply.error);
    };

    return (
        <section className="fx-section">
            <h3>{T("fx:section:test")}</h3>
            <p className="fx-hint">{T("fx:test:hint")}</p>
            <FxSlider label={T("fx:test:time")} value={seconds} min={5} max={60} step={5} format={(value) => T("fx:seconds", [value])} onChange={setSeconds} />
            <div className="fx-row">
                <input className="fx-input" value={target} inputMode="numeric" placeholder={T("fx:test:player")} onChange={(event) => setTarget(event.target.value.replace(/\D/g, "").slice(0, 5))} />
                <FxButton icon={<SendIcon />} tone="blue" disabled={!target || (!look?.layers.length && !look?.actions.length)} onClick={() => void send()}>
                    {T("fx:test:send")}
                </FxButton>
            </div>
        </section>
    );
};

export default TestSection;
