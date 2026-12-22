'use client';

import { onChanged } from '@/lib/alerts';
import { useCallback, useEffect, useState } from 'react';
import { useParams } from 'next/navigation';
import Link from 'next/link';
import DocButtons from '@/components/DocButtons';
import ReleasePhoto from '@/components/ReleasePhoto';
import { api, peek } from '@/lib/api';
import { money, dateTime, statusLabel, methodLabel, list } from '@/lib/format';
import { ordered } from '@/components/OrderLine';
import {
  Alert, Button, Card, CardHead, CardTitle, Field, Input, Loading, Modal,
  StatusChip, Table, TableWrap, Td, Th, Tr,
} from '@/components/ui';

/** One order in full: the items, the receipt, and who touched it. */
export default function ManagerOrderDetail() {
  const { id } = useParams();
  const [order, setOrder] = useState(() => peek(`/api/orders/${id}`)?.order ?? null);
  const [cancelling, setCancelling] = useState(false);
  const [reason, setReason] = useState('');
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');
  const [giving, setGiving] = useState(false);
  const [off, setOff] = useState('');
  const [offNote, setOffNote] = useState('');
  const [offBusy, setOffBusy] = useState(false);

  const load = useCallback(async () => {
    try {
      setOrder((await api(`/api/orders/${id}`)).order);
      setError('');
    } catch (e) {
      setError(e.message);
    }
  }, [id]);

  useEffect(() => { load(); return onChanged(load); }, [load]);

  async function cancel() {
    try {
      await api(`/api/orders/${id}/cancel`, { method: 'POST', body: { reason } });
      setCancelling(false);
      setNotice('Order cancelled. The customer sees it in the app.');
      load();
    } catch (e) {
      setError(e.message);
      setCancelling(false);
    }
  }

  if (error && !order) return <Alert>{error}</Alert>;
  if (!order) return <Loading>Loading the order…</Loading>;

  const canCancel = !['released', 'cancelled', 'refunded'].includes(order.status);
  // The manager gives a discount on any order from today.
  const today = new Date().toLocaleDateString('en-CA');
  const canDiscount = String(order.created_at || '').slice(0, 10) === today
    && order.discount?.status !== 'approved'
    && !['cancelled', 'refunded'].includes(order.status);

  async function giveDiscount() {
    setOffBusy(true);
    try {
      const r = await api(`/api/manager/orders/${id}/discount`, { method: 'POST', body: { amount: Number(off), note: offNote.trim() } });
      setGiving(false);
      setOff('');
      setOffNote('');
      setNotice(r.offLoan ? `${money(r.given)} off. It is taken off the customer's loan.` : `${money(r.given)} off. The order is now ${money(r.order.total)}.`);
      load();
    } catch (e) {
      setError(e.message);
    } finally {
      setOffBusy(false);
    }
  }

  return (
    <>
      <header className="mb-4 flex flex-wrap items-end justify-between gap-3">
        <div className="min-w-0">
          <h1 className="tnum text-[19px] leading-tight text-ink">Order {order.order_no}</h1>
          <p className="mt-1 text-[13.5px] text-ink-muted">{dateTime(order.created_at)}</p>
        </div>
        <div className="flex flex-wrap items-center gap-2">
          <Button asChild variant="ghost" size="sm"><Link href="/manager/orders">← All orders</Link></Button>
          {canDiscount && (
            <Button variant="good" size="sm" onClick={() => setGiving(true)}>Give a discount</Button>
          )}
          {canCancel && (
            <Button variant="danger" size="sm" onClick={() => setCancelling(true)}>Cancel order</Button>
          )}
          <Button size="sm" className="print:hidden" onClick={() => window.print()}>Print</Button>
        </div>
      </header>

      <Alert>{error}</Alert>
      <Alert kind="ok" onDone={() => setNotice('')}>{notice}</Alert>

      <DocButtons orderId={order.id} />

      {giving && (
        <Modal
          title={`Discount on ${order.order_no}`}
          description={`Order total ${money(order.total)}. Today only.`}
          onClose={() => setGiving(false)}
          footer={<>
            <Button variant="outline" onClick={() => setGiving(false)}>Cancel</Button>
            <Button disabled={offBusy || !(Number(off) > 0) || Number(off) >= Number(order.total)} onClick={giveDiscount}>
              {offBusy ? 'Saving…' : `Give ${money(Number(off) || 0)} off`}
            </Button>
          </>}
        >
          <div className="space-y-3">
            <Field label="How much off? (UGX)">
              <Input inputMode="numeric" value={off} onChange={(e) => setOff(e.target.value.replace(/[^0-9]/g, ''))} placeholder="50000" autoFocus />
            </Field>
            <Field label="Note for the customer (if any)">
              <Input value={offNote} onChange={(e) => setOffNote(e.target.value)} placeholder="Thank you for buying with us" />
            </Field>
            <p className="text-[13.5px] text-ink-muted">
              {order.status === 'pending_payment'
                ? 'Not paid yet: the order total comes down.'
                : 'Already paid or on the loan: it is taken off the customer’s loan.'}
            </p>
          </div>
        </Modal>
      )}

      <div className="grid gap-3 xl:grid-cols-2">
        <Card>
          <CardHead><CardTitle>The order</CardTitle></CardHead>
          <TableWrap>
            <Table>
              <tbody>
                <Row k="Status"><StatusChip status={order.status}>{statusLabel(order.status)}</StatusChip></Row>
                <Row k="Customer">{order.company_name || order.ordered_by_name}</Row>
                {order.company_name && <Row k="Ordered by">{order.ordered_by_name}</Row>}
                <Row k="Phone"><span className="tnum">{order.ordered_by_phone || ''}</span></Row>
                <Row k="Fulfilment">{order.fulfilment === 'delivery' ? 'Delivery' : 'Pick-up'}</Row>
                {order.delivery_address && <Row k="Address">{order.delivery_address}</Row>}
                {order.collector && <Row k="Delivery man">{order.collector.name} · {order.collector.phone} · {order.collector.vehicle} {order.collector.plate}</Row>}
                <Row k="Placed"><span className="tnum">{dateTime(order.created_at)}</span></Row>
                {order.notes && <Row k="Notes">{order.notes}</Row>}
                {order.cancel_reason && <Row k="Cancelled because">{order.cancel_reason}</Row>}
                {order.theirRef && <Row k="Customer's no.">{order.theirRef}</Row>}
                {order.short_reason && <Row k="Store gave less because"><b className="text-bad">{order.short_reason}</b></Row>}
                {order.moneyBack > 0 && <Row k="Store did not have it"><b className="text-bad">Give back {money(order.moneyBack)}</b></Row>}
              </tbody>
            </Table>
          </TableWrap>
        </Card>

        {(order.store_received || list(order.releases).length > 0) && (
          <Card>
            <CardHead><CardTitle>Store</CardTitle></CardHead>
            <div className="space-y-4 p-4">
              {order.store_received && (
                <p className="text-[14px] text-ink-2">Received at the store by <b className="text-ink">{order.store_received.by}</b> · {dateTime(order.store_received.at)}</p>
              )}
              {list(order.releases).map((r, n) => (
                <div key={n} className="space-y-2 rounded-xl border border-line p-3">
                  <p className="text-[14px] font-semibold text-ink">Released: {r.what}</p>
                  <p className="text-[13.5px] text-ink-muted">{r.by} · {dateTime(r.at)}</p>
                  {r.comment && <p className="rounded-lg bg-warn-bg px-3 py-2 text-[14px] font-semibold text-warn">“{r.comment}”</p>}
                  {r.hasPhoto && <ReleasePhoto orderId={order.id} n={n} />}
                </div>
              ))}
            </div>
          </Card>
        )}

        {order.payment && (
          <Card>
            <CardHead><CardTitle>Payment</CardTitle></CardHead>
            <TableWrap>
              <Table>
                <tbody>
                  <Row k="Receipt"><span className="tnum font-bold text-ink">{order.payment.receipt_no}</span></Row>
                  <Row k="Method">{methodLabel(order.payment.method)}</Row>
                  {order.payment.transaction_ref && (
                    <Row k="Code in the SMS"><span className="tnum">{order.payment.transaction_ref}</span></Row>
                  )}
                  {order.ecn && <Row k="Invoice number"><span className="tnum font-bold text-ink">{order.ecn}</span></Row>}
                  <Row k="Paid"><span className="tnum font-semibold text-ink">{money(order.payment.amount_paid)}</span></Row>
                  <Row k="Taken by">{order.payment.cashier_name}</Row>
                  <Row k="Checked">
                    {order.payment.verified === 1 && <span className="text-ok">Yes, by {order.payment.verifier_name}</span>}
                    {order.payment.verified === 0 && <span className="text-ink-muted">Not yet</span>}
                    {order.payment.verified === -1 && <span className="font-semibold text-bad">Sent back</span>}
                  </Row>
                  {order.payment.verify_remarks && <Row k="Remarks">{order.payment.verify_remarks}</Row>}
                </tbody>
              </Table>
            </TableWrap>
          </Card>
        )}
      </div>

      <Card className="mt-4">
        <CardHead><CardTitle>Items</CardTitle></CardHead>
        <TableWrap>
          <Table>
            <thead>
              <tr>
                <Th>Product</Th><Th num>Ordered</Th><Th num>Unit price</Th><Th num>To pay</Th>
              </tr>
            </thead>
            <tbody>
              {list(order.items).map((i) => (
                <Tr key={i.id}>
                  <Td>
                    <span className="font-medium text-ink">{i.product_name}</span>
                    {i.code && <span className="tnum ml-2 text-ink-muted">{i.code}</span>}
                  </Td>
                  <Td num>
                    {Number(ordered(i))} {i.unit}
                    {Number(i.qty_not_given) > 0 && <span className="block text-[12px] font-semibold text-warn">Not given {Number(i.qty_not_given)}</span>}
                  </Td>
                  <Td num>{money(i.unit_price)}</Td>
                  <Td num className="font-semibold text-ink">{money(i.line_total)}</Td>
                </Tr>
              ))}
            </tbody>
            <tfoot>
              {Number(order.not_given_total) > 0 && (
                <>
                  <tr><Td colSpan={3} className="text-ink-2">Ordered</Td><Td num className="font-semibold text-ink">{money(order.ordered_total)}</Td></tr>
                  <tr><Td colSpan={3} className="text-warn">Not given</Td><Td num className="font-semibold text-warn">− {money(order.not_given_total)}</Td></tr>
                </>
              )}
              <tr className="bg-surface-2">
                <Td colSpan={3} className="font-bold text-ink">{Number(order.not_given_total) > 0 ? 'To pay' : 'Total'}</Td>
                <Td num className="font-display text-[13.5px] font-extrabold text-ink">{money(order.total)}</Td>
              </tr>
            </tfoot>
          </Table>
        </TableWrap>
      </Card>

      <Card className="mt-4">
        <CardHead><CardTitle>Audit trail</CardTitle></CardHead>
        <TableWrap>
          <Table>
            <thead>
              <tr><Th>When</Th><Th>Desk</Th><Th>What</Th><Th>Who</Th><Th>Notes</Th></tr>
            </thead>
            <tbody>
              {list(order.events).map((e) => (
                <Tr key={e.id}>
                  <Td className="tnum whitespace-nowrap text-ink-muted">{dateTime(e.created_at)}</Td>
                  <Td className="capitalize text-ink-muted">{e.stage}</Td>
                  <Td className="font-medium capitalize text-ink">{String(e.action).replace(/_/g, ' ')}</Td>
                  <Td>{e.handler_name || ''}</Td>
                  <Td className="text-ink-muted">{e.notes || ''}</Td>
                </Tr>
              ))}
            </tbody>
          </Table>
        </TableWrap>
      </Card>

      {cancelling && (
        <Modal
          title={`Cancel ${order.order_no}?`}
          description="The customer sees it in the app. If money was taken, Accounts must give it back by hand. The panel cannot send money back."
          onClose={() => setCancelling(false)}
          footer={
            <>
              <Button variant="outline" onClick={() => setCancelling(false)}>Keep it</Button>
              <Button variant="danger" onClick={cancel}>Cancel order</Button>
            </>
          }
        >
          <Field label="Why">
            <Input
              value={reason}
              onChange={(e) => setReason(e.target.value)}
              placeholder="Goods out of stock, customer changed their mind…"
              autoFocus
            />
          </Field>
        </Modal>
      )}
    </>
  );
}

const Row = ({ k, children }) => (
  <Tr>
    <Th className="w-[150px] border-b border-line bg-transparent normal-case tracking-normal">{k}</Th>
    <Td>{children}</Td>
  </Tr>
);
