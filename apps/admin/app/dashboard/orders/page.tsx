'use client';

import { useEffect, useState } from 'react';
import Link from 'next/link';
import { createClient } from '@/lib/supabase/client';

type OrderRow = {
  id: string;
  total_amount: number;
  status: string;
  payment_status: string | null;
  created_at: string;
  recipients: { name: string }[] | null;
};

const STATUSES = [
  'all',
  'placed',
  'confirmed',
  'processing',
  'shipped',
  'delivered',
  'quoted',
  'cancelled',
];

export default function OrdersPage() {
  const [orders, setOrders] = useState<OrderRow[]>([]);
  const [filter, setFilter] = useState('all');
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    const supabase = createClient();
    supabase
      .from('orders')
      .select(
        'id, total_amount, status, payment_status, created_at, recipients(name)'
      )
      .order('created_at', { ascending: false })
      .then(({ data, error: fetchError }) => {
        if (fetchError) setError(fetchError.message);
        if (data) setOrders(data as OrderRow[]);
      });
  }, []);

  const visible =
    filter === 'all' ? orders : orders.filter((o) => o.status === filter);

  return (
    <div>
      <div className="flex flex-wrap justify-between items-center gap-4 mb-6">
        <h1 className="text-3xl font-bold">Orders</h1>
        <div className="flex flex-wrap gap-2">
          {STATUSES.map((s) => (
            <button
              key={s}
              onClick={() => setFilter(s)}
              className={`px-3 py-1 rounded text-sm uppercase ${
                filter === s
                  ? 'bg-blue-600 text-white'
                  : 'bg-white border text-gray-700 hover:bg-gray-50'
              }`}
            >
              {s}
            </button>
          ))}
        </div>
      </div>
      {error && <p className="mb-4 text-sm text-red-600">{error}</p>}

      <div className="bg-white shadow rounded overflow-hidden">
        <table className="min-w-full divide-y divide-gray-200">
          <thead className="bg-gray-50">
            <tr>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">
                ID
              </th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">
                Recipient
              </th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">
                Status
              </th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">
                Payment
              </th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">
                Total
              </th>
              <th className="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase">
                Actions
              </th>
            </tr>
          </thead>
          <tbody className="divide-y divide-gray-200">
            {visible.map((order) => (
              <tr key={order.id}>
                <td className="px-6 py-4 font-mono text-sm">
                  #{order.id.slice(0, 8)}
                </td>
                <td className="px-6 py-4">
                  {order.recipients?.[0]?.name ?? '-'}
                </td>
                <td className="px-6 py-4 text-sm uppercase">{order.status}</td>
                <td className="px-6 py-4 text-sm uppercase">
                  {order.payment_status ?? 'unpaid'}
                </td>
                <td className="px-6 py-4">
                  ₦{Number(order.total_amount).toLocaleString()}
                </td>
                <td className="px-6 py-4 text-right text-sm">
                  <Link
                    href={`/dashboard/orders/${order.id}`}
                    className="text-blue-600 hover:text-blue-900"
                  >
                    Manage
                  </Link>
                </td>
              </tr>
            ))}
            {visible.length === 0 && (
              <tr>
                <td
                  colSpan={6}
                  className="px-6 py-6 text-center text-sm text-gray-500"
                >
                  No orders
                </td>
              </tr>
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
}
