'use client';

import { useCallback, useEffect, useState } from 'react';
import { createClient } from '@/lib/supabase/client';

type MessageRow = {
  id: string;
  sender_id: string | null;
  sender_type: string;
  content: string | null;
  created_at: string;
};

type ConversationRow = {
  id: string;
  user_id: string;
  assigned_assistant_id: string | null;
  title: string | null;
  status: string;
  updated_at: string;
  messages: MessageRow[];
};

type AssistantRow = {
  id: string;
  full_name: string | null;
  email: string | null;
};

export default function SupportPage() {
  const [conversations, setConversations] = useState<ConversationRow[]>([]);
  const [assistants, setAssistants] = useState<AssistantRow[]>([]);
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [reply, setReply] = useState('');
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    const supabase = createClient();
    const [convRes, asstRes] = await Promise.all([
      supabase
        .from('conversations')
        .select(
          'id, user_id, assigned_assistant_id, title, status, updated_at, ' +
            'messages(id, sender_id, sender_type, content, created_at)'
        )
        .order('updated_at', { ascending: false }),
      supabase
        .from('profiles')
        .select('id, full_name, email')
        .eq('role', 'assistant')
        .eq('assistant_enabled', true),
    ]);
    if (convRes.error) setError(convRes.error.message);
    if (convRes.data)
      setConversations(convRes.data as unknown as ConversationRow[]);
    if (asstRes.data) setAssistants(asstRes.data as AssistantRow[]);
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  const active = conversations.find((c) => c.id === selectedId) ?? null;

  async function sendReply(e: React.FormEvent) {
    e.preventDefault();
    if (!active || !reply.trim()) return;
    setError(null);
    const supabase = createClient();
    const { data: userData } = await supabase.auth.getUser();
    const { error: msgError } = await supabase.from('messages').insert({
      conversation_id: active.id,
      sender_id: userData.user?.id ?? null,
      sender_type: 'admin',
      content: reply.trim(),
    });
    if (msgError) {
      setError(msgError.message);
      return;
    }
    await supabase
      .from('conversations')
      .update({ updated_at: new Date().toISOString() })
      .eq('id', active.id);
    setReply('');
    await load();
  }

  async function assign(assistantId: string) {
    if (!active || !assistantId) return;
    const supabase = createClient();
    const { data: userData } = await supabase.auth.getUser();
    await supabase
      .from('conversations')
      .update({
        assigned_assistant_id: assistantId,
        status: 'assigned',
        updated_at: new Date().toISOString(),
      })
      .eq('id', active.id);
    await supabase.from('assistant_assignments').insert({
      conversation_id: active.id,
      assistant_id: assistantId,
      assigned_by: userData.user?.id ?? null,
    });
    await load();
  }

  async function resolve() {
    if (!active) return;
    const supabase = createClient();
    await supabase
      .from('conversations')
      .update({
        status: 'resolved',
        is_closed: true,
        closed_at: new Date().toISOString(),
        updated_at: new Date().toISOString(),
      })
      .eq('id', active.id);
    await load();
  }

  return (
    <div className="space-y-4">
      <h1 className="text-3xl font-bold">Support</h1>
      {error && <p className="text-sm text-red-600">{error}</p>}

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-4 min-h-[480px]">
        <div className="bg-white shadow rounded divide-y overflow-auto">
          {conversations.map((c) => (
            <button
              key={c.id}
              onClick={() => setSelectedId(c.id)}
              className={`w-full text-left p-4 hover:bg-gray-50 ${
                selectedId === c.id ? 'bg-blue-50' : ''
              }`}
            >
              <div className="flex justify-between items-center gap-2">
                <span className="font-semibold text-sm truncate">
                  {c.title || `#${c.id.slice(0, 8)}`}
                </span>
                <span className="text-xs uppercase text-gray-500">
                  {c.status}
                </span>
              </div>
              <div className="text-xs text-gray-500 truncate mt-1">
                {c.messages.slice(-1)[0]?.content ?? ''}
              </div>
            </button>
          ))}
          {conversations.length === 0 && (
            <div className="p-6 text-sm text-gray-500 text-center">
              No conversations
            </div>
          )}
        </div>

        <div className="lg:col-span-2 bg-white shadow rounded flex flex-col">
          {active ? (
            <>
              <div className="p-4 border-b flex flex-wrap items-center justify-between gap-2">
                <div className="font-semibold">
                  {active.title || `#${active.id.slice(0, 8)}`}
                </div>
                <div className="flex items-center gap-2">
                  <select
                    className="border rounded p-1 text-sm"
                    value={active.assigned_assistant_id ?? ''}
                    onChange={(e) => assign(e.target.value)}
                  >
                    <option value="">Assign...</option>
                    {assistants.map((a) => (
                      <option key={a.id} value={a.id}>
                        {a.full_name || a.email}
                      </option>
                    ))}
                  </select>
                  {active.status !== 'resolved' && (
                    <button
                      onClick={resolve}
                      className="bg-green-600 text-white px-3 py-1 rounded text-sm"
                    >
                      Resolve
                    </button>
                  )}
                </div>
              </div>

              <div className="flex-1 p-4 space-y-2 overflow-auto">
                {active.messages
                  .slice()
                  .sort((a, b) => a.created_at.localeCompare(b.created_at))
                  .map((m) => (
                    <div
                      key={m.id}
                      className={`p-3 rounded max-w-[80%] text-sm ${
                        m.sender_type === 'admin' ||
                        m.sender_type === 'assistant'
                          ? 'ml-auto bg-blue-100'
                          : 'bg-gray-100'
                      }`}
                    >
                      <div>{m.content}</div>
                      <div className="text-[10px] text-gray-500 mt-1">
                        {m.sender_type} ·{' '}
                        {new Date(m.created_at).toLocaleTimeString()}
                      </div>
                    </div>
                  ))}
              </div>

              <form onSubmit={sendReply} className="p-4 border-t flex gap-2">
                <input
                  type="text"
                  disabled={active.status === 'resolved'}
                  placeholder="Reply..."
                  className="flex-1 border rounded p-2"
                  value={reply}
                  onChange={(e) => setReply(e.target.value)}
                />
                <button
                  type="submit"
                  disabled={active.status === 'resolved' || !reply.trim()}
                  className="bg-blue-600 text-white px-4 py-2 rounded disabled:opacity-50"
                >
                  Send
                </button>
              </form>
            </>
          ) : (
            <div className="flex-1 flex items-center justify-center text-sm text-gray-500">
              Select a conversation
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
