'use client';

/**
 * The sales line. In its own file so the drawing code (the biggest part
 * of the dashboard) arrives after the page is already on the screen.
 */
import { Area, AreaChart, CartesianGrid, ResponsiveContainer, Tooltip as ChartTip, XAxis, YAxis } from 'recharts';
import { money, shortMoney } from '@/lib/format';

const niceMax = (v) => {
  const p = 10 ** Math.floor(Math.log10(v));
  const m = v / p;
  return (m <= 1 ? 1 : m <= 2 ? 2 : m <= 5 ? 5 : 10) * p;
};

export default function SalesChart({ points, range }) {
  const fmtDay = (d) => new Date(d + 'T00:00:00').toLocaleDateString('en-GB', range <= 7 ? { weekday: 'short' } : { day: 'numeric', month: 'short' });
  return (
    <ResponsiveContainer width="100%" height="100%">
      <AreaChart data={points} margin={{ top: 10, right: 12, bottom: 0, left: 0 }}>
        <defs>
          <linearGradient id="ah-sales" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stopColor="#92d050" stopOpacity={0.45} />
            <stop offset="100%" stopColor="#92d050" stopOpacity={0} />
          </linearGradient>
        </defs>
        <CartesianGrid vertical={false} stroke="rgb(var(--border))" />
        <XAxis dataKey="day" tickFormatter={fmtDay} tickLine={false} axisLine={false} minTickGap={24} tick={{ fontSize: 12, fill: 'rgb(var(--faint))' }} />
        <YAxis width={48} domain={[0, (max) => niceMax(Math.max(100000, max))]} allowDecimals={false} tickFormatter={(v) => shortMoney(v).replace('UGX ', '')} tickLine={false} axisLine={false} tick={{ fontSize: 12, fill: 'rgb(var(--faint))' }} />
        <ChartTip
          cursor={{ stroke: 'rgb(var(--faint))', strokeOpacity: 0.14, strokeWidth: 34 }}
          content={({ active, payload }) =>
            active && payload?.length ? (
              <div className="rounded-lg bg-navy-deep px-2.5 py-1.5 text-[13px] text-white">
                <span className="block text-white/60">
                  {new Date(payload[0].payload.day + 'T00:00:00').toLocaleDateString('en-GB', { weekday: 'short', day: 'numeric', month: 'short' })}
                </span>
                <b className="tnum">{money(payload[0].value)}</b>
              </div>
            ) : null
          }
        />
        <Area type="monotone" dataKey="total" stroke="rgb(var(--brand))" strokeWidth={2.5} fill="url(#ah-sales)" activeDot={{ r: 5, stroke: '#fff', strokeWidth: 2, fill: 'rgb(var(--brand))' }} animationDuration={500} />
      </AreaChart>
    </ResponsiveContainer>
  );
}
