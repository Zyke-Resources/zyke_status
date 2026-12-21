// Keeps a look within a share of this player's graphics card. The page measures what its own draws cost, and where that
// is more than the share, it draws the look smaller and then less often. A fast card always gets the full picture

interface Level {
    // Share of the screen's size the look is drawn at
    scale: number;
    // Least milliseconds between two draws
    gap: number;
}

const levels: Level[] = [
    { scale: 1, gap: 0 },
    { scale: 0.8, gap: 0 },
    { scale: 0.65, gap: 0 },
    { scale: 0.65, gap: 12 },
    { scale: 0.5, gap: 12 },
];
// Milliseconds of drawing every decision looks back on, and the fewest measured draws it needs
const windowMs = 700;
const windowSamples = 6;
// A step back up has to stay under this share of the limit, this many decisions in a row, so the size doesn't pump
const roomForMore = 0.75;
const calmWindows = 4;

let limit = 0;
let level = 0;
let calm = 0;
let costs: number[] = [];
let draws = 0;
let windowAt = 0;
// Draws per second without a gap, what the screen and the game leave of it
let freeRate = 0;

export const setGpuLimit = (share: number) => {
    limit = share;
    if (share <= 0) level = 0;
};

export const budgetLevel = () => levels[level];

// A break in the drawing would count as a low rate
export const pauseBudget = () => {
    windowAt = 0;
};

// What a draw costs at a scale compared with the full size, as measured in game: a quarter of it stays at any size
const costAt = (scale: number) => 0.25 + 0.75 * scale ** 2;

// The share of the card's time another level would take, from what a draw costs at the level now
const shareAt = (index: number, cost: number) => {
    const { scale, gap } = levels[index];
    const rate = gap > 0 ? Math.min(freeRate, 1000 / gap) : freeRate;

    return (cost * (costAt(scale) / costAt(levels[level].scale)) * rate) / 1000;
};

// Called with every draw and the milliseconds the graphics card took for one of the draws before it, null while that is
// not known yet
export const countDraw = (now: number, cost: number | null) => {
    if (limit <= 0) return;

    if (windowAt === 0) {
        windowAt = now;
        costs = [];
        draws = 0;

        return;
    }

    draws += 1;
    if (cost !== null) costs.push(cost);

    const elapsed = now - windowAt;
    if (elapsed < windowMs || costs.length < windowSamples) return;

    // The game's own work can fall into a measurement and only ever makes it longer
    const typical = costs.sort((a, b) => a - b)[Math.floor(costs.length / 4)];
    const rate = (draws * 1000) / elapsed;

    windowAt = 0;
    if (levels[level].gap === 0) freeRate = rate;

    if ((typical * rate) / 1000 > limit) {
        const fitting = levels.findIndex((_, index) => index > level && shareAt(index, typical) <= limit);

        level = fitting < 0 ? levels.length - 1 : fitting;
        calm = 0;

        return;
    }

    if (level === 0) return;

    calm = shareAt(level - 1, typical) <= limit * roomForMore ? calm + 1 : 0;
    if (calm < calmWindows) return;

    level -= 1;
    calm = 0;
};
