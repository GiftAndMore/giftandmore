import Link from 'next/link';
import { createClient } from '@/lib/supabase/server';

export default async function DashboardPage() {
  const supabase = await createClient();

  const [ordersRes, productsRes, bannersRes, reqsRes, convsRes, profilesRes] =
    await Promise.all([
      supabase
        .from('orders')
        .select('id, total_amount, status, created_at')
        .order('created_at', { ascending: false }),
      supabase.from('products').select('id', { count: 'exact', head: true }),
      supabase.from('banners').select('id', { count: 'exact', head: true }),
      supabase
        .from('custom_requests')
        .select('order_id', { count: 'exact', head: true }),
      supabase.from('conversations').select('id, status'),
      supabase.from('profiles').select('id, role'),
    ]);

  const orders = ordersRes.data ?? [];
  const revenue = orders
    .filter((o) => o.status !== 'cancelled')
    .reduce((sum, o) => sum + Number(o.total_amount || 0), 0);
  const pendingSupport = (convsRes.data ?? []).filter(
    (c) => c.status !== 'resolved'
  ).length;
  const profiles = profilesRes.data ?? [];
  const assistantsCount = profiles.filter((p) => p.role === 'assistant').length;

  const cards = [
    { label: 'Orders', value: orders.length, href: '/dashboard/orders' },
    {
      label: 'Revenue',
      value: `₦${revenue.toLocaleString()}`,
      href: '/dashboard/orders',
    },
    {
      label: 'Products',
      value: productsRes.count ?? 0,
      href: '/dashboard/products',
    },
    {
      label: 'Pending Support',
      value: pendingSupport,
      href: '/dashboard/support',
    },
    {
      label: 'Custom Requests',
      value: reqsRes.count ?? 0,
      href: '/dashboard/requests',
    },
    {
      label: 'Banners',
      value: bannersRes.count ?? 0,
      href: '/dashboard/banners',
    },
    { label: 'Users', value: profiles.length, href: '/dashboard/users' },
    { label: 'Assistants', value: assistantsCount, href: '/dashboard/users' },
  ];

  return (
    <div className="space-y-8">
      <h1 className="text-3xl font-bold">Dashboard</h1>

      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        {cards.map((card) => (
          <Link
            key={card.label}
            href={card.href}
            className="bg-white p-5 rounded shadow hover:bg-gray-50 transition"
          >
            <div className="text-sm text-gray-500">{card.label}</div>
            <div className="text-2xl font-bold mt-1">{card.value}</div>
          </Link>
        ))}
      </div>

      <div className="bg-white shadow rounded overflow-hidden">
        <div className="flex justify-between items-center px-6 py-4 border-b">
          <h2 className="text-lg font-semibold">Recent Orders</h2>
          <Link
            href="/dashboard/orders"
            className="text-sm text-blue-600 hover:underline"
          >
            View all
          </Link>
        </div>
        <table className="min-w-full divide-y divide-gray-200">
          <thead className="bg-gray-50">
            <tr>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">
                Order
              </th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">
                Status
              </th>
              <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase">
                Total
              </th>
              <th className="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase">
                Date
              </th>
            </tr>
          </thead>
          <tbody className="divide-y divide-gray-200">
            {orders.slice(0, 8).map((order) => (
              <tr key={order.id}>
                <td className="px-6 py-3">
                  <Link
                    href={`/dashboard/orders/${order.id}`}
                    className="text-blue-600 hover:underline font-mono text-sm"
                  >
                    #{order.id.slice(0, 8)}
                  </Link>
                </td>
                <td className="px-6 py-3 text-sm uppercase">{order.status}</td>
                <td className="px-6 py-3 text-sm">
                  ₦{Number(order.total_amount).toLocaleString()}
                </td>
                <td className="px-6 py-3 text-sm text-right text-gray-500">
                  {order.created_at
                    ? new Date(order.created_at).toLocaleDateString()
                    : '-'}
                </td>
              </tr>
            ))}
            {orders.length === 0 && (
              <tr>
                <td
                  colSpan={4}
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
