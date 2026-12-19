import SearchIcon from "@mui/icons-material/Search";
import TuneIcon from "@mui/icons-material/Tune";
import { ButtonBase } from "@mui/material";
import { useEffect, useMemo, useState } from "react";
import { customPreset } from "../../looks/types";
import { presetGroups, type PresetGroup } from "../../presets";
import LookTile from "../controls/LookTile";
import Segmented from "../controls/Segmented";
import { useCreator } from "../CreatorContext";
import { maxLayers, newLayer, presetLabel } from "../lookTools";
import { useTranslation } from "../Translation";

const groups = Object.keys(presetGroups) as PresetGroup[];

// Our presets as live pictures. The mouse over one tries it on the whole screen, a click adds it as a layer
const PresetPicker = () => {
    const T = useTranslation();
    const { addPreset, setTrial, isFull } = useCreator();
    const [group, setGroup] = useState<PresetGroup>("blocks");
    const [search, setSearch] = useState("");
    const query = search.trim().toLowerCase();

    const tiles = useMemo(() => {
        const names = query ? groups.flatMap((entry) => presetGroups[entry]) : presetGroups[group];

        return names.filter((name) => !query || `${name} ${presetLabel(name)}`.toLowerCase().includes(query)).map((name) => ({ name, layer: newLayer(name) }));
    }, [group, query]);

    useEffect(() => () => setTrial(undefined), []);

    return (
        <>
            <label className="fx-search">
                <SearchIcon />
                <input className="fx-input" value={search} placeholder={T("fx:search")} onChange={(event) => setSearch(event.target.value)} />
            </label>
            {!query && <Segmented value={group} onChange={setGroup} items={groups.map((entry) => ({ value: entry, label: T(`fx:group:${entry}`) }))} />}
            <p className="fx-hint">{isFull ? T("fx:add:full", [maxLayers]) : T("fx:add:hint")}</p>
            {!query && (
                <ButtonBase className="fx-custom" disabled={isFull} onClick={() => addPreset(customPreset)}>
                    <TuneIcon />
                    <span>
                        <b>{T("fx:custom")}</b>
                        <small>{T("fx:custom:hint")}</small>
                    </span>
                </ButtonBase>
            )}
            <div className="fx-tiles">
                {tiles.map(({ name, layer }) => (
                    <LookTile key={name} title={presetLabel(name)} layers={[layer]} disabled={isFull} onHover={(on) => setTrial(on && !isFull ? { ...layer, dose: [0, 0, 1, 1] } : undefined)} onClick={() => addPreset(name)} />
                ))}
            </div>
            {tiles.length === 0 && <p className="fx-empty">{T("fx:search:none")}</p>}
        </>
    );
};

export default PresetPicker;
