import { AnimatePresence } from "framer-motion";
import { createRoot, type Root } from "react-dom/client";
import { creatorApi } from "./api";
import Creator from "./Creator";
import { CreatorProvider } from "./CreatorContext";
import { startPreview, stopPreview, type Engine } from "./engine";
import { dropThumbs } from "./thumbs";
import { TranslationProvider } from "./Translation";
import "./creator.css";

// The effect creator, loaded the first time an admin opens it so other players never pay for it

let root: Root | undefined;
let isOpen = false;

const render = () =>
    root?.render(
        <TranslationProvider>
            {/* Kept mounted until it has faded out */}
            <AnimatePresence onExitComplete={dropThumbs}>
                {isOpen && (
                    <CreatorProvider key="creator">
                        <Creator onClose={() => (closeCreator(), void creatorApi.close())} />
                    </CreatorProvider>
                )}
            </AnimatePresence>
        </TranslationProvider>,
    );

export const openCreator = (engine: Engine) => {
    if (isOpen) return;

    if (!root) {
        const holder = document.createElement("div");

        holder.id = "creator";
        document.body.append(holder);
        root = createRoot(holder);
    }

    isOpen = true;

    startPreview(engine);
    render();
};

export const closeCreator = () => {
    if (!isOpen) return;

    isOpen = false;

    stopPreview();
    render();
};
