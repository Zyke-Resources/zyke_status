import AddIcon from "@mui/icons-material/Add";
import FileDownloadIcon from "@mui/icons-material/FileDownload";
import { useState } from "react";
import FxButton from "../controls/FxButton";
import LookTile from "../controls/LookTile";
import { useCreator } from "../CreatorContext";
import { newDrug, statusDoc } from "../effects/docs";
import { statusLabel } from "../effects/names";
import type { StatusEntry } from "../effects/types";
import { useTranslation } from "../Translation";
import ImportSection from "./ImportSection";
import { showOnHover } from "./show";

const isDrug = ({ name }: StatusEntry) => name.startsWith("high.");
const isAddiction = ({ name }: StatusEntry) => name.startsWith("addiction.");

// The drugs, or everything else a player can have, each opening as it runs on the server now
const StatusesPage = ({ isDrugs }: { isDrugs: boolean }) => {
    const T = useTranslation();
    const { effects, open } = useCreator();
    const [isImporting, setIsImporting] = useState(false);
    const lists = isDrugs ? [effects.statuses.filter(isDrug)] : [effects.statuses.filter((entry) => !isDrug(entry) && !isAddiction(entry)), effects.statuses.filter(isAddiction)];

    const tiles = (list: StatusEntry[]) =>
        list
            .map((entry) => ({ entry, label: statusLabel(entry.name, effects, T) }))
            .sort((a, b) => a.label.localeCompare(b.label))
            .map(({ entry, label }) => (
                <LookTile
                    key={entry.name}
                    title={label}
                    sub={entry.isOwn ? <small className="fx-tile-mark">{T("fx:mark:own")}</small> : entry.isChanged && <small className="fx-tile-mark">{T("fx:mark:changed")}</small>}
                    layers={entry.effect.layers}
                    onHover={showOnHover(entry.effect.layers)}
                    onClick={() => open(statusDoc(entry), statusDoc(entry))}
                />
            ));

    return (
        <>
            {isDrugs && (
                <div className="fx-row">
                    <FxButton icon={<AddIcon />} tone="blue" onClick={() => open(newDrug())}>
                        {T("fx:new:drug")}
                    </FxButton>
                    <FxButton icon={<FileDownloadIcon />} onClick={() => setIsImporting(!isImporting)}>
                        {T("fx:import")}
                    </FxButton>
                </div>
            )}
            {isImporting && <ImportSection />}
            <p className="fx-hint">{T("fx:library:hint")}</p>
            <div className="fx-tiles">{tiles(lists[0])}</div>
            {lists[1] && (
                <section className="fx-section">
                    <h3>{T("fx:section:addictions")}</h3>
                    <div className="fx-tiles">{tiles(lists[1])}</div>
                </section>
            )}
        </>
    );
};

export default StatusesPage;
