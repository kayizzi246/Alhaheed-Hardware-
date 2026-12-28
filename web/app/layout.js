import localFont from 'next/font/local';
import { THEME_SCRIPT } from '@/components/Theme';
import { AGAIN_SCRIPT } from '@/lib/again';
import Providers from '@/components/Providers';
import Splash from '@/components/Splash';
import './globals.css';

// One typeface across the whole site and the phone app: Figtree. Round, open
// letters that are easy on the eyes, with a real 900 for page headings.
// Drawn a little small, so it is shown 6% bigger (the app does the same).
const figtree = localFont({
  src: './fonts/Figtree.woff2',
  variable: '--font-main',
  weight: '300 900',
  display: 'swap',
  declarations: [{ prop: 'size-adjust', value: '106%' }],
  adjustFontFallback: false,
});
const SHOP = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:4000';

/**
 * Figtree everywhere (body, forms, tables and headings), to match the app.
 * One variable file carries every weight and is served from this site
 * (app/fonts): no request to Google, not even while building. It sets
 * --font-main, which tailwind reads.
 */
export const metadata = {
  title: 'Al Hadeed Hardware - Staff Panel',
  description: 'Accounts and Manager web panel for the Al Hadeed Hardware ordering and cash booking system',
};

export default function RootLayout({ children }) {
  return (
    <html lang="en" className={figtree.variable} suppressHydrationWarning>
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
