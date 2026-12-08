/**
 * Small sounds, made in the browser: no files to download.
 *
 *   alert   a new alert came in: two soft rising notes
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

function audio() {
  if (typeof window === 'undefined') return null;
  const AC = window.AudioContext || window.webkitAudioContext;
  if (!AC) return null;
  if (!ctx) ctx = new AC();
  if (ctx.state === 'suspended') ctx.resume().catch(() => {});
  return ctx;
}

// Wake the player on the first click or key, as browsers require.
if (typeof window !== 'undefined') {
  const wake = () => {
    audio();
    window.removeEventListener('pointerdown', wake);
    window.removeEventListener('keydown', wake);
  };
  window.addEventListener('pointerdown', wake);
  window.addEventListener('keydown', wake);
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
  alert: (a) => {
    note(a, { freq: 880, at: 0, len: 0.18, vol: 0.1 });
    note(a, { freq: 1318.5, at: 0.11, len: 0.3, vol: 0.09 });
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
  if (!a || a.state !== 'running' || !SOUNDS[name]) return;
  try { SOUNDS[name](a); } catch { /* sound is never worth an error */ }
}
