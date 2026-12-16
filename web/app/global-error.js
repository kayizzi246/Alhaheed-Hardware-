'use client';

import Trouble from '@/components/Trouble';

/**
 * The last resort: what every page shares broke, so there is no page
 * left and this brings its own. Trouble carries its own styles.
 */
export default function GlobalError({ error }) {
  return (
    <html lang="en">
      <head><title>Al Hadeed Hardware</title></head>
      <body style={{ margin: 0, background: '#0a1614' }}><Trouble error={error} /></body>
    </html>
  );
}
