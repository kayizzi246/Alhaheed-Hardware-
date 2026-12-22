import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));

/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
  // A small self-contained server for Docker (Coolify). Packages live in
  // the repository root, so tracing starts there.
  output: 'standalone',
  outputFileTracingRoot: path.join(here, '..'),
  // Smaller, quicker responses: no "powered by" header, gzip on.
  poweredByHeader: false,
  compress: true,
  env: {
    NEXT_PUBLIC_API_URL: process.env.NEXT_PUBLIC_API_URL || 'http://localhost:4000',
  },
  experimental: {
    // Only the parts of these packages a page uses go into it.
    optimizePackageImports: ['@radix-ui/react-dialog', '@radix-ui/react-select', '@radix-ui/react-tabs', '@radix-ui/react-slot'],
  },
  // The desk is called Accounts now: old /cashier links and bookmarks
  // (and alerts already on phones) still land on the right page.
  async redirects() {
    return [
      { source: '/cashier', destination: '/accounts/orders', permanent: false },
      { source: '/cashier/suppliers', destination: '/accounts/orders', permanent: false },
      { source: '/cashier/:path*', destination: '/accounts/:path*', permanent: false },
    ];
  },
  async headers() {
    // Pictures, fonts and built code never change under the same name:
    // the browser keeps them a year instead of asking again.
    return [
      { source: '/:all*(svg|png|jpg|jpeg|webp|ico|woff2)', headers: [{ key: 'Cache-Control', value: 'public, max-age=31536000, immutable' }] },
    ];
  },
};
export default nextConfig;
