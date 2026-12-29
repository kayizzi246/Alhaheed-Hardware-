import localFont from 'next/font/local';
import { THEME_SCRIPT } from '@/components/Theme';
import { AGAIN_SCRIPT } from '@/lib/again';
import Providers from '@/components/Providers';
import Splash from '@/components/Splash';
import './globals.css';

// One typeface for every word, the same as the phone app: Inter. This file
// also carries its drawing for big sizes (the "opsz" axis): headings and
// big figures get the finer, tighter letters, small words the open ones.
const inter = localFont({
  src: './fonts/Inter.woff2',
  variable: '--font-main',
  weight: '100 900',
  display: 'swap',
  adjustFontFallback: false,
});
const SHOP = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:4000';

/**
 * One variable file carries every weight, served from this site
 * (app/fonts): no request to Google, not even while building. It sets
 * --font-main, which tailwind reads.
 */
export const metadata = {
  title: 'Al Hadeed Hardware - Staff Panel',
  description: 'Accounts and Manager web panel for the Al Hadeed Hardware ordering and cash booking system',
};

export default function RootLayout({ children }) {
  return (
    <html lang="en" className={inter.variable} suppressHydrationWarning>
      <head>
        {/* Sets the theme before the first paint. Anything later than
            this is a white flash in a dark room. */}
        <script dangerouslySetInnerHTML={{ __html: THEME_SCRIPT }} />
        {/* Opens the page again by itself if the panel's files do not come. */}
        <script dangerouslySetInnerHTML={{ __html: AGAIN_SCRIPT }} />
        {/* Say hello to the shop's server early: the first list waits less. */}
        <link rel="preconnect" href={SHOP} crossOrigin="anonymous" />
      </head>
      <body>
        <Splash />
        <Providers>{children}</Providers>
      </body>
    </html>
  );
}
