'use client';

import Trouble from '@/components/Trouble';

/**
 * A screen that broke outside the desks. Inside a desk its own error.js
 * answers first, so the menu stays.
 */
export default function PageError({ error }) {
  return <Trouble error={error} />;
}
