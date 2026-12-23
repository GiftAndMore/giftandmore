'use client';

import { useCallback, useEffect, useState } from 'react';
import Link from 'next/link';
import { useParams } from 'next/navigation';
import { createClient } from '@/lib/supabase/client';

const STATUS_OPTIONS = [
  'placed',
  'confirmed',
  'processing',
  'shipped',
  'delivered',
  'quoted',
  'cancelled',
];

type OrderDetail = {
  id: string;
  total_amount: number;
  status: string;
  payment_status: string | null;
  special_note: string | null;
  created_at: string;
  recipients: { name: string; phone: string; email: string | null }[] | null;
  order_addresses: {
    address_text: string | null;
    address_line1: string | null;
    city: string | null;
    lga: string | null;
    state: string | null;
    notes: string | null;
  }[] | null;
  order_items: {
    id: string;
    product_name_snapshot: string | null;
    quantity: number;
    unit_price: number | null;
    price_at_order: number | null;
  }[];
  order_status_events: {
    id: string;
    status: string;
    note: string | null;
    created_at: string;
  }[];
};

export default function OrderDetailPage() {
  const params = useParams();
  const id = params?.id as string;
  const [order, setOrder] = useState<OrderDetail | null>(null);
  const [status, setStatus] = useState('');
  const [note, setNote] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);

  const load = useCallback(async () => {
    if (!id) return;
    const supabase = createClient();
    const { data, error: fetchError } = await supabase
      .from('orders')
      .select(
        'id, total_amount, status, payment_status, special_note, created_at, ' +
          'recipients(name, phone, email), ' +
          'order_addresses(address_text, address_line1, city, lga, state, notes), ' +
          'order_items(id, product_name_snapshot, quantity, unit_price, price_at_order), ' +
          'order_status_events(id, status, note, created_at)'
      )
      .eq('id', id)
      .maybeSingle();

    if (fetchError) {
      setError(fetchError.message);
      return;
    }
    if (data) {
      const detail = data as unknown as OrderDetail;
      setOrder(detail);
      setStatus(detail.status);
    }
  }, [id]);

  useEffect(() => {
    load();
  }, [load]);

  async function updateStatus(e: React.FormEvent) {
    e.preventDefault();
    if (!order) return;
    setSaving(true);
    setError(null);
    const supabase = createClient();
    const { data: userData } = await supabase.auth.getUser();
    const { error: updateError } = await supabase
      .from('orders')
      .update({ status, updated_at: new Date().toISOString() })
      .eq('id', order.id);
    if (updateError) {
      setError(updateError.message);
      setSaving(false);
      return;
    }
    await supabase.from('order_status_events').insert({
      order_id: order.id,
      status,
      note: note.trim() || null,
      created_by: userData.user?.id ?? null,
    });
    setNote('');
    setSaving(false);
    await load();
  }

  if (!order && !error) return <div>Loading...</div>;
  if (!order) return <div className="text-red-600">{error ?? 'Not found'}</div>;

  const recipient = order.recipients?.[0];
  const addr = order.order_addresses?.[0];
  const addressDisplay =
    addr?.address_text ||
    [addr?.address_line1, addr?.city, addr?.lga, addr?.state]
      .filter(Boolean)
      .join(', ');

  return (
    <div className="space-y-6 max-w-4xl">
      <div className="flex items-center justify-between">
        <h1 className="text-2xl font-bold font-mono">
          Order #{order.id.slice(0, 8)}
        </h1>
        <Link href="/dashboard/orders" className="text-blue-600 hover:underline">
          Back
        </Link>
      </div>
      {error && <p className="text-sm text-red-600">{error}</p>}

      <form
        onSubmit={updateStatus}
        className="bg-white p-6 rounded shadow flex flex-wrap gap-3 items-end"
      >
        <div>
          <label className="block text-xs font-medium text-gray-500 uppercase mb-1">
            Status
          </label>
          <select
            className="border rounded p-2"
            value={status}
            onChange={(e) => setStatus(e.target.value)}
          >
            {STATUS_OPTIONS.map((s) => (
              <option key={s} value={s}>
                {s.toUpperCase()}
              </option>
            ))}
          </select>
        </div>
        <div className="flex-1 min-w-[200px]">
          <label className="block text-xs font-medium text-gray-500 uppercase mb-1">
            Note
          </label>
          <input
            type="text"
            className="w-full border rounded p-2"
            value={note}
            onChange={(e) => setNote(e.target.value)}
          />
        </div>
        <button
          type="submit"
          disabled={saving}
          className="bg-blue-600 text-white px-4 py-2 rounded hover:bg-blue-700 disabled:opacity-50"
        >
          Update
        </button>
      </form>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
        <div className="bg-white p-6 rounded shadow space-y-2 text-sm">
          <h2 className="font-semibold text-base mb-2">Recipient</h2>
          <div>Name: {recipient?.name ?? '-'}</div>
          <div>Phone: {recipient?.phone ?? '-'}</div>
          <div>Email: {recipient?.email ?? '-'}</div>
          <div>Address: {addressDisplay || '-'}</div>
          {(addr?.notes || order.special_note) && (
            <div>Note: {addr?.notes ?? order.special_note}</div>
          )}
        </div>
        <div className="bg-white p-6 rounded shadow space-y-2 text-sm">
          <h2 className="font-semibold text-base mb-2">Summary</h2>
          <div>Total: ₦{Number(order.total_amount).toLocaleString()}</div>
          <div>Payment: {(order.payment_status ?? 'unpaid').toUpperCase()}</div>
          <div>Created: {new Date(order.created_at).toLocaleString()}</div>
        </div>
      </div>

      <div className="bg-white p-6 rounded shadow">
        <h2 className="font-semibold mb-3">Items</h2>
        <ul className="divide-y">
          {order.order_items.map((item) => (
            <li key={item.id} className="py-2 flex justify-between text-sm">
              <span>
                {item.product_name_snapshot ?? 'Item'} × {item.quantity}
              </span>
              <span>
                ₦{Number(item.unit_price ?? item.price_at_order ?? 0).toLocaleString()}
              </span>
            </li>
          ))}
        </ul>
      </div>

      <div className="bg-white p-6 rounded shadow">
        <h2 className="font-semibold mb-3">Timeline</h2>
        <ul className="space-y-2 text-sm">
          {order.order_status_events
            .slice()
            .sort((a, b) => b.created_at.localeCompare(a.created_at))
            .map((evt) => (
              <li key={evt.id} className="flex justify-between gap-4">
                <span>
                  <strong className="uppercase">{evt.status}</strong>
                  {evt.note ? ` — ${evt.note}` : ''}
                </span>
                <span className="text-gray-500">
                  {new Date(evt.created_at).toLocaleString()}
                </span>
              </li>
            ))}
        </ul>
      </div>
    </div>
  );
}
