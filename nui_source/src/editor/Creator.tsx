import ArrowBackIcon from "@mui/icons-material/ArrowBack";
import CloseIcon from "@mui/icons-material/Close";
import { motion } from "framer-motion";
import { useState } from "react";
import logo from "../assets/zyke-logo-nbg.svg";
import FxIconButton from "./controls/FxIconButton";
import { useCreator } from "./CreatorContext";
import LeaveDialog from "./LeaveDialog";
import LibraryPanel from "./library/LibraryPanel";
import EditPanel from "./panels/EditPanel";
import Timeline from "./timeline/Timeline";
import RoamBar from "./RoamBar";
import { useTranslation } from "./Translation";
import { useShortcuts } from "./useShortcuts";

// A panel on the right and the timeline under the view, so the game and the effect on it stay in sight
const Creator = ({ onClose }: { onClose: () => void }) => {
    const T = useTranslation();
    const { look, wouldLose, isRoaming, leave } = useCreator();
    const [asked, setAsked] = useState<"back" | "close">();

    const go = (to: "back" | "close") => (to === "back" ? leave() : onClose());
    const request = (to: "back" | "close") => (wouldLose ? setAsked(to) : go(to));

    useShortcuts(() => (asked ? setAsked(undefined) : request(look ? "back" : "close")));

    return (
        <motion.div className={`fx-root ${isRoaming ? "is-roaming" : ""}`} initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} transition={{ duration: 0.2 }}>
            {look && look.kind !== "mix" && <Timeline />}
            <aside className="fx-panel">
                <header className="fx-topbar">
                    <img src={logo} alt="" />
                    <span>{T("fx:title")}</span>
                    {look && (
                        <FxIconButton label={T("fx:back")} end onClick={() => request("back")}>
                            <ArrowBackIcon />
                        </FxIconButton>
                    )}
                    <FxIconButton label={T("fx:close")} end onClick={() => request("close")}>
                        <CloseIcon />
                    </FxIconButton>
                </header>
                {look ? <EditPanel /> : <LibraryPanel />}
                {asked && <LeaveDialog onKeep={() => setAsked(undefined)} onLeave={() => (setAsked(undefined), go(asked))} />}
            </aside>
            {isRoaming && <RoamBar />}
        </motion.div>
    );
};

export default Creator;
