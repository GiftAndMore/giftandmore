'use client';

import { useCallback, useEffect, useState } from 'react';
import { createClient } from '@/lib/supabase/client';

type ProfileRow = {
  id: string;
  email: string | null;
  full_name: string | null;
  role: 'user' | 'assistant' | 'admin';
  assistant_enabled: boolean;
  assistant_tasks: string[];
  is_banned: boolean;
  created_at: string;
};

const TASKS = [
  'live_agent_support',
  'manage_products',
  'add_products',
  'update_orders',
  'manage_banners',
  'manage_custom_requests',
];

export default function UsersPage() {
  const [users, setUsers] = useState<ProfileRow[]>([]);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    const supabase = createClient();
    const { data, error: fetchError } = await supabase
      .from('profiles')
      .select(
        'id, email, full_name, role, assistant_enabled, assistant_tasks, is_banned, created_at'
      )
      .order('created_at', { ascending: false });
    if (fetchError) setError(fetchError.message);
    if (data) setUsers(data as ProfileRow[]);
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  async function patchUser(id: string, patch: Partial<ProfileRow>) {
    setError(null);
    const supabase = createClient();
    const { error: updateError } = await supabase
      .from('profiles')
      .update({ ...patch, updated_at: new Date().toISOString() })
      .eq('id', id);
    if (updateError) {
      setError(updateError.message);
      return;
    }
    await load();
  }

  function toggleTask(u: ProfileRow, task: string) {
    const set = new Set(u.assistant_tasks ?? []);
    if (set.has(task)) set.delete(task);
    else set.add(task);
    patchUser(u.id, { assistant_tasks: Array.from(set) });
  }

  return (
    <div className="space-y-6">
      <h1 className="text-3xl font-bold">Users & Staff</h1>
      {error && <p className="text-sm text-red-600">{error}</p>}

      <div className="bg-white shadow rounded overflow-x-auto">
        <table className="min-w-full divide-y divide-gray-200">
          <thead className="bg-gray-50">
            <tr>
              <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">
                Name
              </th>
              <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">
                Email
              </th>
              <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">
                Role
              </th>
              <th className="px-4 py-3 text-left text-xs font-medium text-gray-500 uppercase">
                Permissions
              </th>
              <th className="px-4 py-3 text-right text-xs font-medium text-gray-500 uppercase">
                Status
              </th>
            </tr>
          </thead>
          <tbody className="divide-y divide-gray-200">
            {users.map((u) => (
              <tr key={u.id}>
                <td className="px-4 py-3 text-sm font-medium">
                  {u.full_name || '-'}
                </td>
                <td className="px-4 py-3 text-sm">{u.email || '-'}</td>
                <td className="px-4 py-3 text-sm">
                  <select
                    className="border rounded p-1 text-sm"
                    value={u.role}
                    onChange={(e) =>
                      patchUser(u.id, {
                        role: e.target.value as ProfileRow['role'],
                        assistant_enabled:
                          e.target.value === 'assistant'
                            ? true
                            : u.assistant_enabled,
                      })
                    }
                  >
                    <option value="user">user</option>
                    <option value="assistant">assistant</option>
                    <option value="admin">admin</option>
                  </select>
                </td>
                <td className="px-4 py-3 text-xs">
                  {u.role === 'assistant' ? (
                    <div className="flex flex-wrap gap-1 max-w-sm">
                      {TASKS.map((t) => {
                        const active = (u.assistant_tasks ?? []).includes(t);
                        return (
                          <button
                            key={t}
                            onClick={() => toggleTask(u, t)}
                            className={`px-2 py-0.5 rounded border ${
                              active
                                ? 'bg-blue-600 text-white border-blue-600'
                                : 'bg-white text-gray-600'
                            }`}
                          >
                            {t.replaceAll('_', ' ')}
                          </button>
                        );
                      })}
                    </div>
                  ) : (
                    '-'
                  )}
                </td>
                <td className="px-4 py-3 text-right text-sm space-x-2">
                  {u.role === 'assistant' && (
                    <button
                      onClick={() =>
                        patchUser(u.id, {
                          assistant_enabled: !u.assistant_enabled,
                        })
                      }
                      className="text-xs px-2 py-1 rounded border"
                    >
                      {u.assistant_enabled ? 'Disable' : 'Enable'}
                    </button>
                  )}
                  <button
                    onClick={() => patchUser(u.id, { is_banned: !u.is_banned })}
                    className={`text-xs px-2 py-1 rounded ${
                      u.is_banned
                        ? 'bg-red-100 text-red-700'
                        : 'bg-green-100 text-green-700'
                    }`}
                  >
                    {u.is_banned ? 'Banned' : 'Active'}
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
