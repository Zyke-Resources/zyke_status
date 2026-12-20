// Sounds only this player hears, placed around the head. The angle is from straight ahead, clockwise, in degrees

export interface Heard {
    sound: string;
    kind: "steps" | "whispers";
    volume: number;
    angle: number;
}

// Metres from the head at the start and the end, the distance it is at full volume, and that volume. Steps come closer
// and stop short, a whisper is at the ear
const kinds = {
    steps: { way: [7, 2.5], full: 2.5, level: 1 },
    whispers: { way: [1, 0.8], full: 1, level: 0.6 },
};

const buffers = new Map<string, AudioBuffer>();
let context: AudioContext | undefined;
let playing: { source: AudioBufferSourceNode; panner: PannerNode; gain: GainNode; startedAt: number; way: number[]; length: number } | undefined;
// Counts sounds and stops, so one still loading when it is stopped never plays
let turn = 0;

const load = async (audio: AudioContext, sound: string) => {
    const known = buffers.get(sound);
    if (known) return known;

    const response = await fetch(`./sounds/${sound}.ogg`);
    const buffer = await audio.decodeAudioData(await response.arrayBuffer());
    buffers.set(sound, buffer);

    return buffer;
};

export const turnHeard = (angle: number) => {
    if (!playing || !context) return;

    const { panner, startedAt, way, length } = playing;
    const progress = Math.min(1, (context.currentTime - startedAt) / length);
    const distance = way[0] + (way[1] - way[0]) * progress;
    const radians = (angle * Math.PI) / 180;
    const at = context.currentTime + 0.05;

    panner.positionX.linearRampToValueAtTime(Math.sin(radians) * distance, at);
    panner.positionZ.linearRampToValueAtTime(-Math.cos(radians) * distance, at);
};

export const stopHeard = () => {
    turn += 1;

    if (!playing || !context) return;

    playing.gain.gain.setTargetAtTime(0, context.currentTime, 0.08);
    playing.source.stop(context.currentTime + 0.4);
    playing = undefined;
};

export const hear = async ({ sound, kind, volume, angle }: Heard) => {
    stopHeard();

    const own = turn;
    context ??= new AudioContext();

    const audio = context;
    const buffer = await load(audio, sound);

    if (audio.state === "suspended") await audio.resume();
    if (own !== turn) return;

    const source = new AudioBufferSourceNode(audio, { buffer });
    const { way, full, level } = kinds[kind];
    const panner = new PannerNode(audio, { panningModel: "HRTF", distanceModel: "inverse", refDistance: full, rolloffFactor: 0.9, positionX: 0, positionZ: way[0] });
    const gain = new GainNode(audio, { gain: volume * level });

    source.connect(panner).connect(gain).connect(audio.destination);
    source.onended = () => {
        if (playing?.source === source) playing = undefined;
    };
    playing = { source, panner, gain, startedAt: audio.currentTime, way, length: buffer.duration };
    turnHeard(angle);
    source.start();
};
