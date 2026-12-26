import localFont from 'next/font/local';
import { GeistSans } from 'geist/font/sans';
import { THEME_SCRIPT } from '@/components/Theme';
import { AGAIN_SCRIPT } from '@/lib/again';
import Providers from '@/components/Providers';
import Splash from '@/components/Splash';
import './globals.css';

// One typeface across the whole site and app: Open Sans. Both the body
// variable and the headings variable point at it, so nothing else needs
// to change.
const host = localFont({ src: './fonts/OpenSans.woff2', variable: '--font-host', weight: '300 800', display: 'swap' });
const inter = localFont({ src: './fonts/OpenSans.woff2', variable: '--font-inter', weight: '300 800', display: 'swap' });
const SHOP = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:4000';

/**
 * Open Sans everywhere (body, forms, tables and headings), to match the
 * app. One variable file carries every weight from 300 to 800 and is
 * served from this site (app/fonts): no request to Google, not even while
 * building. It sets --font-host and --font-inter, which tailwind reads.
 */
export const metadata = {
  title: 'Al Hadeed Hardware - Staff Panel',
  description: 'Accounts and Manager web panel for the Al Hadeed Hardware ordering and cash booking system',
};

export default function RootLayout({ children }) {
  return (
    <html lang="en" className={`${GeistSans.variable} ${host.variable} ${inter.variable}`} suppressHydrationWarning>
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
