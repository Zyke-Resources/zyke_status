import RestartAltIcon from "@mui/icons-material/RestartAlt";
import { ButtonBase } from "@mui/material";
import { AnimatePresence, motion } from "framer-motion";
import { useTranslation } from "../Translation";

const hidden = { opacity: 0, x: 6, scale: 0.8 };

// Beside a value that is no longer the normal one
const ResetButton = ({ visible, onClick }: { visible: boolean; onClick: () => void }) => {
    const T = useTranslation();

    return (
        <AnimatePresence initial={false}>
            {visible && (
                <motion.span className="fx-tip is-end" data-tip={T("fx:reset")} initial={hidden} animate={{ opacity: 1, x: 0, scale: 1 }} exit={hidden} transition={{ duration: 0.15 }}>
                    <ButtonBase className="fx-reset" aria-label={T("fx:reset")} onClick={(event) => (event.preventDefault(), onClick())}>
                        <RestartAltIcon />
                    </ButtonBase>
                </motion.span>
            )}
        </AnimatePresence>
    );
};

export default ResetButton;
