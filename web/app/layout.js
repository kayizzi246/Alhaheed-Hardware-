import localFont from 'next/font/local';
import { GeistSans } from 'geist/font/sans';
import { THEME_SCRIPT } from '@/components/Theme';
import { AGAIN_SCRIPT } from '@/lib/again';
import Providers from '@/components/Providers';
import Splash from '@/components/Splash';
import './globals.css';

const host = localFont({ src: './fonts/HostGrotesk.woff2', variable: '--font-host', weight: '300 800', display: 'swap' });
// Headings and the line under them: Inter.
const inter = localFont({ src: './fonts/Inter.woff2', variable: '--font-inter', weight: '400 900', display: 'swap' });
const SHOP = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:4000';

/**
 * Two typefaces: Inter for headings and the line under them; Host
 * Grotesk for everything else (body, forms, tables).
 *
 * One variable file carries every weight from 300 to 800 and is served
 * from this site (app/fonts): no request to Google, not even while
 * building. It sets --font-host, which tailwind.config.js reads.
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
