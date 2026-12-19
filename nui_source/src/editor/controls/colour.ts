export type Hsv = [number, number, number];

// Hue, saturation and value from 0 to 1
export const toHsv = (hex: string): Hsv => {
    const [r, g, b] = [1, 3, 5].map((at) => parseInt(hex.slice(at, at + 2), 16) / 255);
    const high = Math.max(r, g, b);
    const range = high - Math.min(r, g, b);
    if (range === 0) return [0, 0, high];

    const hue = high === r ? (g - b) / range : high === g ? 2 + (b - r) / range : 4 + (r - g) / range;

    return [((hue + 6) % 6) / 6, range / high, high];
};

export const toHex = ([h, s, v]: Hsv) => {
    const part = (offset: number) => {
        const x = (offset + h * 6) % 6;

        return Math.round((v - v * s * Math.max(0, Math.min(x, 4 - x, 1))) * 255).toString(16).padStart(2, "0");
    };

    return `#${part(5)}${part(3)}${part(1)}`;
};

export const isHex = (text: string) => /^#[0-9a-f]{6}$/i.test(text);

export const swatches = ["#ff4040", "#ff9a3c", "#ffe14a", "#5dff7a", "#2fe6ff", "#4f8bff", "#a45cff", "#ff4fd8", "#ffffff", "#000000"];
