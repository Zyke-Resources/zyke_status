import { useCreator } from "../CreatorContext";
import ActionPanel from "./ActionPanel";
import LayerPanel from "./LayerPanel";

const SelectedPanel = () => {
    const { selection } = useCreator();

    return selection.kind === "action" ? <ActionPanel index={selection.index} /> : <LayerPanel />;
};

export default SelectedPanel;
