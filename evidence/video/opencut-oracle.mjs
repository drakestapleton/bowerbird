// SPDX-License-Identifier: MIT
// Runs the unmodified OpenCut classic sources and prints vectors for tests/test_video.om. Not part of the app.
// Usage: node --experimental-transform-types opencut-oracle.mjs /path/to/opencut-classic > tests/opencut_vectors.txt
// Only the editor shell, ids, animation data, audio stretching and the Rust frame rounding are stubbed here.
import { registerHooks } from "node:module";
import { existsSync, statSync } from "node:fs";
import { pathToFileURL } from "node:url";

const root = `${process.argv[2]}/apps/web/src/`;
const stubs = {
  "@/core": `export const EditorCore = { getInstance: () => globalThis.editor };`,
  "@/utils/id": `export const generateUUID = () => "n" + globalThis.nextId++;`,
  "@/animation": `export const splitAnimationsAtTime = () => ({}); export const clampAnimationsToDuration = () => undefined;`,
  "@/timeline": `export const isRetimableElement = () => true;`,
  "soundtouchjs": `export const PitchShifter = null;`,
  "opencut-wasm": `export const TICKS_PER_SECOND = () => 120000;
    export const roundToFrame = ({ time, rate }) => {
      const step = 120000 * rate.denominator / rate.numerator, floor = Math.floor(time / step);
      return (floor + ((time - floor * step) * 2 >= step ? 1 : 0)) * step; };
    const no = () => { throw new Error("not used"); };
    export { no as lastFrameTime, no as parseTimecode, no as snappedSeekTime, no as mediaTimeFromSeconds, no as mediaTimeToSeconds };`,
};
registerHooks({
  resolve(name, context, next) {
    if (stubs[name]) return { url: "data:text/javascript," + encodeURIComponent(stubs[name]), shortCircuit: true };
    let base = name.startsWith("@/") ? root + name.slice(2) : null;
    if (!base && name.startsWith(".") && context.parentURL?.startsWith("file:")) base = decodeURIComponent(new URL(name, context.parentURL).pathname);
    if (base) for (const path of [base, base + ".ts", base + "/index.ts"])
      if (existsSync(path) && statSync(path).isFile()) return { url: pathToFileURL(path).href, shortCircuit: true };
    return next(name, context);
  },
});

const load = (path) => import(pathToFileURL(root + path).href);
const { SplitElementsCommand } = await load("commands/timeline/element/split-elements.ts");
const { DeleteElementsCommand } = await load("commands/timeline/element/delete-elements.ts");
const { CommandManager } = await load("core/managers/commands.ts");
const { computeGroupResize } = await load("timeline/group-resize/compute-resize.ts");
const { resolveTimelineSnap } = await load("timeline/snapping/resolve.ts");

let seed = 20261230;
const random = (n) => {
  seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
  return Math.floor((seed / 4294967296) * n);
};
const NONE = "-9223372036854775807";
const lines = [];
const steps = [[60, 1], [30, 1], [24000, 1001], [25, 1], [30000, 1001]];

for (let run = 0; run < 40; run++) {
  const [numerator, denominator] = steps[run % steps.length];
  const step = (120000 * denominator) / numerator;
  const span = step * (40 + random(4000));
  globalThis.nextId = 1;
  let tracks = { overlay: [], audio: [], main: { id: "main", elements: [
    { id: "n0", name: "clip", startTime: 0, duration: span, trimStart: 0, trimEnd: 0, sourceDuration: span },
  ] } };
  globalThis.editor = {
    scenes: { getActiveScene: () => ({ tracks }), getActiveSceneOrNull: () => ({ tracks }) },
    timeline: { updateTracks: (next) => { tracks = next; } },
    selection: { getSnapshot: () => ({}), applySelectionPatch: () => ({}), restoreSnapshot: () => {} },
  };
  const commands = new CommandManager(globalThis.editor);
  commands.isRippleEnabled = true;
  const state = () => {
    const list = tracks.main.elements;
    return [list.length, ...list.flatMap((e) => [e.startTime, e.duration, e.trimStart, e.trimEnd])].join(" ");
  };
  lines.push(`1 ${span}`);
  for (let k = 0; k < 40; k++) {
    const list = tracks.main.elements;
    const total = list.reduce((end, e) => Math.max(end, e.startTime + e.duration), 0);
    const op = random(12);
    const i = list.length ? random(list.length) : 0;
    const target = list.length ? [{ trackId: "main", elementId: list[i].id }] : null;
    if (op < 5 && target) {
      const time = step * random(total / step + 2), side = random(5);
      const inside = time > list[i].startTime && time < list[i].startTime + list[i].duration;
      const keep = side === 3 ? "left" : side === 4 ? "right" : "both";
      if (inside) commands.execute({ command: new SplitElementsCommand({ elements: target, splitTime: time, retainSide: keep }) });
      lines.push(`2 ${i} ${time} ${side === 3 ? 1 : side === 4 ? 2 : 0} ${inside ? 1 : 0} ${state()}`);
    } else if (op === 5 && target) {
      commands.execute({ command: new DeleteElementsCommand({ elements: target }) });
      lines.push(`3 ${i} ${state()}`);
    } else if (op === 6 || op === 7) {
      commands.undo();
      lines.push(`4 ${state()}`);
    } else if (op === 8) {
      commands.redo();
      lines.push(`5 ${state()}`);
    } else if (op < 11 && target) {
      const e = list[i], side = random(2) ? "left" : "right";
      const bound = (near) => (random(3) ? near : null);
      const left = bound(i ? list[i - 1].startTime + list[i - 1].duration : 0);
      const right = bound(e.startTime + e.duration + step * random(50));
      const wanted = random(2 * span) - span;
      const result = computeGroupResize({ side, deltaTime: wanted, fps: { numerator, denominator },
        members: [{ ...e, trackId: "main", elementId: e.id, leftNeighborBound: left, rightNeighborBound: right }] });
      lines.push(`6 ${i} ${side === "left" ? 1 : 0} ${left ?? NONE} ${right ?? NONE} ${wanted} ${step} ${result.deltaTime}`);
    } else if (target) {
      const time = random(total + step), reach = random(step * 60);
      const points = list.flatMap((e) => [{ time: e.startTime }, { time: e.startTime + e.duration }]);
      lines.push(`7 ${time} ${reach} ${resolveTimelineSnap({ targetTime: time, snapPoints: points, maxSnapDistance: reach }).snappedTime}`);
    }
  }
}
lines.push("0");
console.log(lines.join("\n"));
