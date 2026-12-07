'use client';

import { create } from 'zustand';
import { persist } from 'zustand/middleware';

/**
 * Small choices a person makes on a screen, kept on this computer so
 * the screen opens the way they left it.
 */
export const usePrefs = create(
  persist(
    (set) => ({
      salesRange: 7, // the Sales chart: 7, 30, 90 or 365 days
      setSalesRange: (salesRange) => set({ salesRange }),
    }),
    { name: 'alhadeed.prefs' }
  )
);
