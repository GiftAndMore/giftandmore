'use client';

import { useCallback, useEffect, useState } from 'react';
import { createClient } from '@/lib/supabase/client';

type RequestRow = {
  order_id: string;
  budget_min: number | null;
  budget_max: number | null;
  details: string | null;
  created_at: string;
  gift_tags: { name: string } | null;
  orders: {
    status: string;
    recipients: { name: string; phone: string }[] | null;
    order_quotes: { amount: number; note: string | null; status: string }[] | null;
  } | null;
};

export default function RequestsPage() {
  const [requests, setRequests] = useState<RequestRow[]>([]);
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [amount, setAmount] = useState('');
  const [message, setMessage] = useState('');
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    const supabase = createClient();
    const { data, error: fetchError } = await supabase
      .from('custom_requests')
      .select(
        'order_id, budget_min, budget_max, details, created_at, ' +
          'gift_tags(name), ' +
          'orders(status, recipients(name, phone), order_quotes(amount, note, status))'
      )
      .order('created_at', { ascending: false });
    if (fetchError) setError(fetchError.message);
    if (data) setRequests(data as unknown as RequestRow[]);
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  async function sendQuote(e: React.FormEvent) {
    e.preventDefault();
    if (!selectedId) return;
    setError(null);
    const supabase = createClient();
    const { data: userData } = await supabase.auth.getUser();

    const { error: quoteError } = await supabase.from('order_quotes').insert({
      order_id: selectedId,
      amount: parseFloat(amount),
      currency: 'NGN',
      note: message.trim(),
      status: 'sent',
      created_by: userData.user?.id ?? null,
    });
    if (quoteError) {
      setError(quoteError.message);
      return;
    }

    await supabase
      .from('orders')
      .update({ status: 'quoted', updated_at: new Date().toISOString() })
      .eq('id', selectedId);
    await supabase.from('order_status_events').insert({
      order_id: selectedId,
      status: 'quoted',
      note: message.trim(),
      created_by: userData.user?.id ?? null,
    });

    setSelectedId(null);
    setAmount('');
    setMessage('');
    await load();
  }

  return (
    <div className="space-y-6">
      <h1 className="text-3xl font-bold">Custom Requests</h1>
      {error && <p className="text-sm text-red-600">{error}</p>}

      {selectedId && (
        <form
          onSubmit={sendQuote}
          className="bg-white p-6 rounded shadow space-y-3 max-w-xl"
        >
          <div className="font-semibold font-mono text-sm">
            Quote for #{selectedId.slice(0, 8)}
          </div>
          <input
            type="number"
            required
            step="0.01"
            placeholder="Amount (₦)"
            className="w-full border rounded p-2"
            value={amount}
            onChange={(e) => setAmount(e.target.value)}
          />
          <textarea
            required
            placeholder="Message"
            className="w-full border rounded p-2"
            value={message}
            onChange={(e) => setMessage(e.target.value)}
          />
          <div className="flex gap-2">
            <button
              type="submit"
              className="bg-blue-600 text-white px-4 py-2 rounded hover:bg-blue-700"
            >
              Send Quote
            </button>
            <button
              type="button"
              onClick={() => setSelectedId(null)}
              className="border px-4 py-2 rounded"
            >
              Cancel
            </button>
          </div>
        </form>
      )}

      <div className="bg-white shadow rounded overflow-hidden">
        <table className="min-w-full divide-y divide-gray-200">
          <thead className="bg-gray-50">
            <tr>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">
                Purpose
              </th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">
                Details
              </th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">
                Budget
              </th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">
                Status
              </th>
              <th className="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase">
                Actions
              </th>
            </tr>
          </thead>
          <tbody className="divide-y divide-gray-200">
            {requests.map((r) => {
              const status = r.orders?.status ?? 'new';
              const quote = r.orders?.order_quotes?.[0];
              return (
                <tr key={r.order_id}>
                  <td className="px-6 py-4 text-sm font-medium">
                    {r.gift_tags?.name ?? 'Custom'}
                  </td>
                  <td className="px-6 py-4 text-sm max-w-md truncate">
                    {r.details ?? '-'}
                  </td>
                  <td className="px-6 py-4 text-sm">
                    {r.budget_min != null || r.budget_max != null
                      ? `₦${Number(r.budget_min ?? 0).toLocaleString()} - ₦${Number(
                          r.budget_max ?? 0
                        ).toLocaleString()}`
                      : '-'}
                  </td>
                  <td className="px-6 py-4 text-sm uppercase">{status}</td>
                  <td className="px-6 py-4 text-right text-sm">
                    {quote ? (
                      <span>₦{Number(quote.amount).toLocaleString()}</span>
                    ) : (
                      <button
                        onClick={() => setSelectedId(r.order_id)}
                        className="text-blue-600 hover:underline"
                      >
                        Quote
                      </button>
                    )}
                  </td>
                </tr>
              );
            })}
            {requests.length === 0 && (
              <tr>
                <td
                  colSpan={5}
                  className="px-6 py-6 text-center text-sm text-gray-500"
                >
                  No custom requests
                </td>
              </tr>
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
}
