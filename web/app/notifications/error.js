'use client';

import Trouble from '@/components/Trouble';

/** A screen of this desk that broke. The menu and the bar stay around it. */
export default function DeskError({ error }) {
  return <Trouble error={error} inside />;
}
