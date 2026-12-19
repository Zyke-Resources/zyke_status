import SaveIcon from "@mui/icons-material/Save";
import FxButton from "../controls/FxButton";
import Segmented from "../controls/Segmented";
import { useCreator, type Tab } from "../CreatorContext";
import type { Doc } from "../effects/types";
import { useTranslation } from "../Translation";
import AddPanel from "./AddPanel";
import EffectPanel from "./EffectPanel";
import MixPanel from "./MixPanel";
import SelectedPanel from "./SelectedPanel";

const pages = { add: AddPanel, selected: SelectedPanel, effect: EffectPanel };
const tabs: Tab[] = ["add", "selected", "effect"];

const canSave = (doc: Doc) => (doc.kind === "look" ? doc.layers.length > 0 : doc.kind !== "mix" || doc.mix!.statuses.length >= 2);

const EditPanel = () => {
    const T = useTranslation();
    const { look, tab, setTab, save, isDirty, isBusy, notice } = useCreator();
    const isMix = look?.kind === "mix";
    const Page = isMix ? MixPanel : pages[tab];
    const status = notice?.text ?? T(isDirty ? "fx:unsaved" : "fx:allSaved");

    return (
        <>
            {!isMix && (
                <div className="fx-tabs">
                    <Segmented value={tab} onChange={setTab} items={tabs.map((entry) => ({ value: entry, label: T(`fx:tab:${entry}`) }))} />
                </div>
            )}
            <div className="fx-content" key={tab}>
                <Page />
            </div>
            <footer className="fx-footer">
                <p className={`fx-notice ${notice ? `is-${notice.tone}` : ""}`}>{status}</p>
                <FxButton icon={<SaveIcon />} tone="green" disabled={!isDirty || isBusy || !look || !canSave(look)} onClick={() => void save()}>
                    {T("fx:save")}
                </FxButton>
            </footer>
        </>
    );
};

export default EditPanel;
