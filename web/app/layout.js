import localFont from 'next/font/local';
import { THEME_SCRIPT } from '@/components/Theme';
import { AGAIN_SCRIPT } from '@/lib/again';
import Providers from '@/components/Providers';
import Splash from '@/components/Splash';
import './globals.css';

// One typeface across the whole site and the phone app: Open Sans.
const open = localFont({ src: './fonts/OpenSans.woff2', variable: '--font-open', weight: '300 800', display: 'swap' });
// Page headings at a true 900: Open Sans stops at 800. Noto Sans is drawn by
// the same hand. The phone app does the same.
const head = localFont({ src: './fonts/NotoSans-900.woff2', variable: '--font-head', weight: '900', display: 'swap' });
const SHOP = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:4000';

/**
 * Open Sans everywhere (body, forms, tables and headings), to match the
 * app. One variable file carries every weight from 300 to 800 and is
 * served from this site (app/fonts): no request to Google, not even while
 * building. It sets --font-open, which tailwind reads.
 */
export const metadata = {
  title: 'Al Hadeed Hardware - Staff Panel',
  description: 'Accounts and Manager web panel for the Al Hadeed Hardware ordering and cash booking system',
};

export default function RootLayout({ children }) {
  return (
    <html lang="en" className={`${open.variable} ${head.variable}`} suppressHydrationWarning>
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
