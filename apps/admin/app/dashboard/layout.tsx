import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';

export default async function DashboardLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  const supabase = await createClient();
  const { data: claimsData } = await supabase.auth.getClaims();
  const userId = claimsData?.claims?.sub;

  if (!userId) {
    redirect('/');
  }

  const { data: profile } = await supabase
    .from('profiles')
    .select('role')
    .eq('id', userId)
    .maybeSingle();

  if (profile?.role !== 'admin') {
    redirect('/?error=unauthorized');
  }

  return (
    <div className="flex min-h-screen">
      <aside className="w-64 bg-gray-800 text-white p-4">
        <h2 className="text-xl font-bold mb-6">Gift App Admin</h2>
        <nav className="space-y-2">
          <Link href="/dashboard" className="block p-2 hover:bg-gray-700 rounded">
            Dashboard
          </Link>
          <Link
            href="/dashboard/products"
            className="block p-2 hover:bg-gray-700 rounded"
          >
            Products
          </Link>
          <Link
            href="/dashboard/orders"
            className="block p-2 hover:bg-gray-700 rounded"
          >
            Orders
          </Link>
          <Link
            href="/dashboard/banners"
            className="block p-2 hover:bg-gray-700 rounded"
          >
            Banners
          </Link>
          <Link
            href="/dashboard/requests"
            className="block p-2 hover:bg-gray-700 rounded"
          >
            Requests
          </Link>
          <Link
            href="/dashboard/support"
            className="block p-2 hover:bg-gray-700 rounded"
          >
            Support
          </Link>
          <Link
            href="/dashboard/users"
            className="block p-2 hover:bg-gray-700 rounded"
          >
            Users
          </Link>
          <form action="/auth/signout" method="post" className="mt-10">
            <button
              type="submit"
              className="w-full text-left p-2 hover:bg-gray-700 rounded text-red-300"
            >
              Logout
            </button>
          </form>
        </nav>
      </aside>
      <main className="flex-1 p-8 bg-gray-50">{children}</main>
    </div>
  );
}
