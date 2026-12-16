/**
 * The Al Hadeed mark: "AH" cut from bar, on a green disc.
 *
 * Drawn, not typed, so it looks the same in the browser tab
 * (app/icon.svg is the same drawing) as it does on the page.
 */
export const MARK_PATH = 'M9.6 45 19.4 19h6.9l9.8 26h-7l-1.5-4.5h-9.6L16.5 45H9.6Zm10.1-9.7h6.2l-3.1-9.1-3.1 9.1ZM38 45V19h6.5v9.9h7.4V19h6.5v26h-6.5V34.7h-7.4V45H38Z';

export default function Mark({ className }) {
  return (
    <svg viewBox="0 0 64 64" className={className} role="img" aria-label="Al Hadeed">
      <defs>
        <linearGradient id="ah-mark" x1="0" y1="0" x2="1" y2="0.35">
          <stop offset="0" stopColor="#c4f84e" />
          <stop offset="1" stopColor="#4df5a8" />
        </linearGradient>
      </defs>
      <circle cx="32" cy="32" r="32" fill="url(#ah-mark)" />
      <path transform="translate(-2 0)" d={MARK_PATH} fill="#06120e" />
    </svg>
  );
}
