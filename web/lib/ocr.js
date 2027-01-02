'use client';

/**
 * Reading text off a payment screenshot, in the browser.
 *
 * Done here rather than on the server so the customer's message goes
 * nowhere new — not to an outside service, not through a library the
 * shop's shared hosting would not have. The reader (Tesseract) and its
 * English data are fetched the first time and cached by the browser,
 * so the first screenshot of the day is a few seconds slower than the
 * rest.
 *
 * Loaded only when a picture is attached: most payments are cash, and
 * a cashier taking cash should not download a text reader for it.
 */

let workerPromise = null;
let report = () => {};

function getWorker() {
  if (!workerPromise) {
    workerPromise = import('tesseract.js')
      .then(({ createWorker }) =>
        createWorker('eng', 1, {
          logger: (m) => {
            if (m.status === 'recognizing text') report('reading', m.progress);
            else if (/load|initializ/i.test(m.status)) report('preparing', m.progress);
          },
        })
      )
      .catch((e) => {
        // A failed load (offline, blocked CDN) must not stick: the next
        // picture gets a fresh attempt.
        workerPromise = null;
        throw e;
      });
  }
  return workerPromise;
}

/**
 * @param {Blob} image
 * @param {(stage: 'preparing'|'reading', progress: number) => void} onProgress
 * @returns {Promise<string>} The text on the picture.
 */
export async function readImageText(image, onProgress = () => {}) {
  report = onProgress;
  const worker = await getWorker();
  const { data } = await worker.recognize(image);
  report = () => {};
  return data.text || '';
}

/**
 * Make a phone photo a sensible size.
 *
 * A camera picture of a receipt can be 6 MB. Shrunk to 1600px on the
 * long side it is a few hundred KB, still sharp enough to read, quicker
 * over a mobile connection, and quicker to read text from. Screenshots
 * already under that are sent as they are — re-encoding a PNG of text
 * as JPEG only blurs it.
 *
 * What comes back is always a JPG, PNG, WEBP or GIF with the right name
 * on it, or an error in plain words. The name and type on the file are
 * not trusted: Windows saves ordinary photos as ".jfif", and a picture
 * from a website is often AVIF with ".jpg" on the end. The shop refuses
 * both, so they are put right (or turned into a JPG) here.
 */
export async function shrinkImage(file, max = 1600) {
  const kind = await pictureKind(file);
  const base = (file.name || 'photo').replace(/\.\w+$/, '') || 'photo';

  const url = URL.createObjectURL(file);
  try {
    const img = await new Promise((resolve, reject) => {
      const i = new Image();
      i.onload = () => resolve(i);
      i.onerror = () => reject(new Error(kind === 'heic'
        ? 'This is an iPhone picture (HEIC). Take a screenshot of it and use that.'
        : 'This picture does not open. Try another one.'));
      i.src = url;
    });

    const long = Math.max(img.naturalWidth, img.naturalHeight);
    if (long <= max && file.size <= 1.5 * 1024 * 1024 && SENT_AS_IS[kind]) {
      return new File([file], `${base}.${kind}`, { type: SENT_AS_IS[kind] });
    }

    const scale = Math.min(1, max / long);
    const canvas = document.createElement('canvas');
    canvas.width = Math.round(img.naturalWidth * scale);
    canvas.height = Math.round(img.naturalHeight * scale);
    const ctx = canvas.getContext('2d');
    ctx.fillStyle = '#fff'; // a transparent PNG would otherwise go black
    ctx.fillRect(0, 0, canvas.width, canvas.height);
    ctx.drawImage(img, 0, 0, canvas.width, canvas.height);

    const blob = await new Promise((r) => canvas.toBlob(r, 'image/jpeg', 0.88));
    if (!blob) throw new Error('This picture does not open. Try another one.');
    return new File([blob], `${base}.jpg`, { type: 'image/jpeg' });
  } finally {
    URL.revokeObjectURL(url);
  }
}

const SENT_AS_IS = { jpg: 'image/jpeg', png: 'image/png', webp: 'image/webp', gif: 'image/gif' };

/** What the file really is, from its first bytes. '' when not known. */
async function pictureKind(file) {
  const b = new Uint8Array(await file.slice(0, 12).arrayBuffer());
  const text = String.fromCharCode(...b);
  if (b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff) return 'jpg';
  if (text.startsWith('\x89PNG')) return 'png';
  if (text.startsWith('GIF8')) return 'gif';
  if (text.startsWith('RIFF') && text.slice(8, 12) === 'WEBP') return 'webp';
  if (/^ftyp(hei|hev|mif1|msf1)/.test(text.slice(4, 12))) return 'heic';
  return '';
}
