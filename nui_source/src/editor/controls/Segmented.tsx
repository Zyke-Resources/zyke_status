import { motion } from "framer-motion";
import { useId } from "react";

interface SegmentedProps<T extends string> {
    value: T;
    items: { value: T; label: string }[];
    onChange: (value: T) => void;
}

// One choice out of a few, with a block that slides to the chosen one. The look of zyke_imagestudio's control
const Segmented = <T extends string>({ value, items, onChange }: SegmentedProps<T>) => {
    const id = useId();

    return (
        <div className="fx-segmented" role="tablist">
            {items.map((item) => (
                <button key={item.value} type="button" role="tab" aria-selected={item.value === value} className={item.value === value ? "is-active" : ""} onClick={() => onChange(item.value)}>
                    {item.value === value && <motion.i layoutId={id} layoutDependency={value} initial={false} transition={{ duration: 0.2, ease: "easeOut" }} style={{ borderRadius: 5 }} />}
                    <span>{item.label}</span>
                </button>
            ))}
        </div>
    );
};

export default Segmented;
