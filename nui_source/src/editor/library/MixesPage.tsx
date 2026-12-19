import AddIcon from "@mui/icons-material/Add";
import { ButtonBase } from "@mui/material";
import FxButton from "../controls/FxButton";
import { useCreator } from "../CreatorContext";
import { mixDoc, newMix } from "../effects/docs";
import { mixLabel, statusLabel } from "../effects/names";
import { useTranslation } from "../Translation";

// What happens when statuses are taken together
const MixesPage = () => {
    const T = useTranslation();
    const { effects, open } = useCreator();
    const list = effects.mixes.map((entry) => ({ entry, label: mixLabel(entry.name, effects) })).sort((a, b) => a.label.localeCompare(b.label));

    return (
        <>
            <div className="fx-row">
                <FxButton icon={<AddIcon />} tone="blue" onClick={() => open(newMix())}>
                    {T("fx:new:mix")}
                </FxButton>
            </div>
            <p className="fx-hint">{T("fx:mix:hint")}</p>
            <div className="fx-list">
                {list.map(({ entry, label }) => (
                    <ButtonBase key={entry.name} className={entry.mix.off ? "is-off" : ""} onClick={() => open(mixDoc(entry), mixDoc(entry))}>
                        <span>
                            <b>{label}</b>
                            <small>{entry.mix.statuses.map((name) => statusLabel(name, effects, T)).join(", ")}</small>
                        </span>
                        {(entry.mix.off || entry.isChanged) && <em>{T(entry.mix.off ? "fx:mark:off" : entry.isOwn ? "fx:mark:own" : "fx:mark:changed")}</em>}
                    </ButtonBase>
                ))}
            </div>
        </>
    );
};

export default MixesPage;
