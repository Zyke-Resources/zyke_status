import { useState } from "react";
import Segmented from "../controls/Segmented";
import { useCreator } from "../CreatorContext";
import { useTranslation } from "../Translation";
import ActionPicker from "./ActionPicker";
import PresetPicker from "./PresetPicker";

type Kind = "player" | "screen";

const kinds: Kind[] = ["player", "screen"];

// A screen effect has layers only, a status also does things to the player
const AddPanel = () => {
    const T = useTranslation();
    const { look } = useCreator();
    const [kind, setKind] = useState<Kind>("player");
    const isLook = look?.kind === "look";

    return (
        <div className="fx-page">
            {!isLook && <Segmented value={kind} onChange={setKind} items={kinds.map((entry) => ({ value: entry, label: T(`fx:add:${entry}`) }))} />}
            {isLook || kind === "screen" ? <PresetPicker /> : <ActionPicker />}
        </div>
    );
};

export default AddPanel;
