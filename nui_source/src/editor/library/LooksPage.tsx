import AddIcon from "@mui/icons-material/Add";
import CasinoIcon from "@mui/icons-material/Casino";
import FileDownloadIcon from "@mui/icons-material/FileDownload";
import { useState } from "react";
import type { LookLayer } from "../../looks/types";
import FxButton from "../controls/FxButton";
import LookTile from "../controls/LookTile";
import { useCreator } from "../CreatorContext";
import { lookDoc } from "../effects/docs";
import { presetLabel, shuffledLayers } from "../lookTools";
import { useTranslation } from "../Translation";
import ImportSection from "./ImportSection";
import { showOnHover } from "./show";

// Looks alone, for scripts to show and for the short moments of ours they replace
const LooksPage = () => {
    const T = useTranslation();
    const { looks, open } = useCreator();
    const [isImporting, setIsImporting] = useState(false);
    const sorted = [...looks].sort((a, b) => a.label.localeCompare(b.label));
    const start = (layers: LookLayer[]) => open(lookDoc({ name: "", label: "", layers, replaces: [] }));

    return (
        <>
            <div className="fx-row">
                <FxButton icon={<AddIcon />} tone="blue" onClick={() => start([])}>
                    {T("fx:new")}
                </FxButton>
                <FxButton icon={<CasinoIcon />} onClick={() => start(shuffledLayers())}>
                    {T("fx:shuffle")}
                </FxButton>
                <FxButton icon={<FileDownloadIcon />} onClick={() => setIsImporting(!isImporting)}>
                    {T("fx:import")}
                </FxButton>
            </div>
            {isImporting && <ImportSection />}
            <p className="fx-hint">{T("fx:looks:hint")}</p>
            {sorted.length === 0 && <p className="fx-empty">{T("fx:saved:none")}</p>}
            <div className="fx-tiles">
                {sorted.map((look) => (
                    <LookTile
                        key={look.name}
                        title={look.label}
                        sub={look.replaces?.length ? <small className="fx-tile-mark">{T("fx:replaces:list", [look.replaces.map(presetLabel).join(", ")])}</small> : <small>{look.name}</small>}
                        layers={look.layers}
                        onHover={showOnHover(look.layers)}
                        onClick={() => open(lookDoc(look), lookDoc(look))}
                    />
                ))}
            </div>
        </>
    );
};

export default LooksPage;
