'use client';

/**
 * What every screen shares: data fetching (React Query) and the small
 * pop-up messages at the corner (Sonner).
 *
 * The light/dark switch stays in components/Theme.js. It already runs
 * before the page paints, so there is no flash; next-themes is
 * installed if it is ever wanted instead.
 */
import { useEffect, useState } from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { Toaster } from 'sonner';
import { onChanged } from '@/lib/alerts';

export default function Providers({ children }) {
  // One client per browser tab, made once.
  const [client] = useState(
    () =>
      new QueryClient({
        defaultOptions: {
          queries: { staleTime: 20_000, retry: 1, refetchOnWindowFocus: true },
        },
      })
  );
  // Something changed in the shop: every list on the screen loads again.
  useEffect(() => onChanged(() => client.invalidateQueries()), [client]);
  return (
    <QueryClientProvider client={client}>
      {children}
      <Toaster position="top-center" richColors closeButton />
    </QueryClientProvider>
  );
}
