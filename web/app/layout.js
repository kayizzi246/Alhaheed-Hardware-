import { GeistSans } from 'geist/font/sans';
import { THEME_SCRIPT } from '@/components/Theme';
import Providers from '@/components/Providers';
import './globals.css';

/**
 * One typeface: Geist, for headings, body, forms and tables.
 *
 * One variable file carries every weight from 100 to 900, and it comes
 * with the geist package, so it is served from this site: no request
 * to Google, not even while building. GeistSans.variable sets
 * --font-geist-sans, which tailwind.config.js reads.
 */
export const metadata = {
  title: 'Al Hadeed Hardware - Staff Panel',
  description: 'Accounts and Manager web panel for the Al Hadeed Hardware ordering and cash booking system',
};

export default function RootLayout({ children }) {
  return (
    <html lang="en" className={GeistSans.variable} suppressHydrationWarning>
      <head>
        {/* Sets the theme before the first paint. Anything later than
            this is a white flash in a dark room. */}
        <script dangerouslySetInnerHTML={{ __html: THEME_SCRIPT }} />
      </head>
      <body>
        <Providers>{children}</Providers>
      </body>
    </html>
  );
}
