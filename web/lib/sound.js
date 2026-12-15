/**
 * Small sounds, made in the browser: no files to download.
 *
 *   alert   a new alert came in: two rising notes, loud, played twice
 *   warn    "Delete this?" is asked: one low note
 *   deleted it went: a short falling sweep
 *   done    something saved: one bright note
 *   error   it did not work: two low notes
 *
 * A browser only plays sound after the person has clicked or tapped the
 * page once, so the first click wakes the player. Sounds can be switched
 * off with setSound(false); the choice is kept on this computer.
 */

let ctx = null;
const KEY = 'ah.sound';

export function soundOn() {
  if (typeof window === 'undefined') return false;
  return localStorage.getItem(KEY) !== 'off';
}

export function setSound(on) {
  localStorage.setItem(KEY, on ? 'on' : 'off');
}

// An alert that came while the browser still kept the page quiet. It
// rings as soon as the page may play, not lost.
let waiting = false;
const heardBy = new Set();

/** May the page play now? False until the first click on it. */
export function soundReady() {
  return !!ctx && ctx.state === 'running';
}

/** Run `fn` each time that changes. Returns the way to stop. */
export function onSoundReady(fn) {
  heardBy.add(fn);
  audio();
  fn();
  return () => heardBy.delete(fn);
}

function moved() {
  if (soundReady() && waiting) {
    waiting = false;
    play('alert');
  }
  heardBy.forEach((fn) => fn());
}

function audio() {
  if (typeof window === 'undefined') return null;
  const AC = window.AudioContext || window.webkitAudioContext;
  if (!AC) return null;
  if (!ctx) {
    ctx = new AC();
    ctx.addEventListener('statechange', moved);
  }
  if (ctx.state === 'suspended') ctx.resume().catch(() => {});
  return ctx;
}

// Wake the player on a click or key, as browsers require. It keeps
// listening: some browsers put the player to sleep again later.
if (typeof window !== 'undefined') {
  const wake = () => { if (!soundReady()) audio(); };
  ['pointerdown', 'pointerup', 'keydown'].forEach((e) => window.addEventListener(e, wake));
}

/** One note: a soft start and a quick fade, never a click. */
function note(a, { freq, to, at = 0, len = 0.16, vol = 0.12, type = 'sine' }) {
  const t = a.currentTime + at;
  const osc = a.createOscillator();
  const gain = a.createGain();
  osc.type = type;
  osc.frequency.setValueAtTime(freq, t);
  if (to) osc.frequency.exponentialRampToValueAtTime(to, t + len);
  gain.gain.setValueAtTime(0.0001, t);
  gain.gain.exponentialRampToValueAtTime(vol, t + 0.012);
  gain.gain.exponentialRampToValueAtTime(0.0001, t + len);
  osc.connect(gain).connect(a.destination);
  osc.start(t);
  osc.stop(t + len + 0.02);
}

const SOUNDS = {
  // Loud, and twice: it must be heard across a busy shop.
  alert: (a) => {
    [0, 0.75].forEach((s) => {
      note(a, { freq: 880, at: s, len: 0.28, vol: 0.45 });
      note(a, { freq: 1318.5, at: s + 0.16, len: 0.5, vol: 0.45 });
    });
  },
  warn: (a) => note(a, { freq: 330, len: 0.22, vol: 0.1, type: 'triangle' }),
  deleted: (a) => {
    note(a, { freq: 620, to: 180, len: 0.24, vol: 0.11, type: 'triangle' });
    note(a, { freq: 1200, to: 400, at: 0.02, len: 0.12, vol: 0.03 });
  },
  done: (a) => note(a, { freq: 1046.5, len: 0.2, vol: 0.09 }),
  error: (a) => {
    note(a, { freq: 220, len: 0.14, vol: 0.1, type: 'triangle' });
    note(a, { freq: 196, at: 0.15, len: 0.2, vol: 0.1, type: 'triangle' });
  },
};

export function play(name) {
  if (!soundOn()) return;
  const a = audio();
  if (!a || !SOUNDS[name]) return;
  if (a.state !== 'running') {
    if (name === 'alert') waiting = true;
    return;
  }
  try { SOUNDS[name](a); } catch { /* sound is never worth an error */ }
}
