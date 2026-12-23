'use client';

import { useCallback, useEffect, useState } from 'react';
import { createClient } from '@/lib/supabase/client';
import { uploadStoreImage } from '@/lib/supabase/storage';

type BannerRow = {
  id: string;
  title: string;
  subtitle: string | null;
  image_url: string | null;
  link_target: string | null;
  is_active: boolean;
  sort_order: number;
};

export default function BannersPage() {
  const [banners, setBanners] = useState<BannerRow[]>([]);
  const [title, setTitle] = useState('');
  const [subtitle, setSubtitle] = useState('');
  const [linkTarget, setLinkTarget] = useState('');
  const [imageUrl, setImageUrl] = useState('');
  const [uploading, setUploading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    const supabase = createClient();
    const { data, error: fetchError } = await supabase
      .from('banners')
      .select('id, title, subtitle, image_url, link_target, is_active, sort_order')
      .order('sort_order', { ascending: true })
      .order('created_at', { ascending: false });
    if (fetchError) setError(fetchError.message);
    if (data) setBanners(data as BannerRow[]);
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  async function handleFile(e: React.ChangeEvent<HTMLInputElement>) {
    const file = e.target.files?.[0];
    if (!file) return;
    setUploading(true);
    setError(null);
    try {
      const url = await uploadStoreImage(file, 'banners');
      setImageUrl(url);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Upload failed');
    } finally {
      setUploading(false);
      e.target.value = '';
    }
  }

  async function createBanner(e: React.FormEvent) {
    e.preventDefault();
    setError(null);
    const supabase = createClient();
    const { error: insertError } = await supabase.from('banners').insert({
      title: title.trim(),
      subtitle: subtitle.trim() || null,
      image_url: imageUrl || null,
      link_target: linkTarget.trim() || null,
      is_active: true,
    });
    if (insertError) {
      setError(insertError.message);
      return;
    }
    setTitle('');
    setSubtitle('');
    setLinkTarget('');
    setImageUrl('');
    await load();
  }

  async function toggleActive(banner: BannerRow) {
    const supabase = createClient();
    const { error: updateError } = await supabase
      .from('banners')
      .update({ is_active: !banner.is_active })
      .eq('id', banner.id);
    if (updateError) {
      setError(updateError.message);
      return;
    }
    await load();
  }

  async function deleteBanner(id: string) {
    if (!confirm('Delete this banner?')) return;
    const supabase = createClient();
    const { error: deleteError } = await supabase
      .from('banners')
      .delete()
      .eq('id', id);
    if (deleteError) {
      setError(deleteError.message);
      return;
    }
    await load();
  }

  return (
    <div className="space-y-6">
      <h1 className="text-3xl font-bold">Banners</h1>
      {error && <p className="text-sm text-red-600">{error}</p>}

      <form
        onSubmit={createBanner}
        className="bg-white p-6 rounded shadow grid grid-cols-1 md:grid-cols-2 gap-4"
      >
        <input
          type="text"
          required
          placeholder="Title"
          className="border rounded p-2"
          value={title}
          onChange={(e) => setTitle(e.target.value)}
        />
        <input
          type="text"
          placeholder="Subtitle"
          className="border rounded p-2"
          value={subtitle}
          onChange={(e) => setSubtitle(e.target.value)}
        />
        <input
          type="text"
          placeholder="Link target"
          className="border rounded p-2"
          value={linkTarget}
          onChange={(e) => setLinkTarget(e.target.value)}
        />
        <div className="flex items-center gap-3">
          <input
            type="file"
            accept="image/*"
            disabled={uploading}
            onChange={handleFile}
          />
          {imageUrl && (
            // eslint-disable-next-line @next/next/no-img-element
            <img
              src={imageUrl}
              alt=""
              className="w-12 h-8 rounded object-cover"
            />
          )}
        </div>
        <button
          type="submit"
          disabled={uploading}
          className="md:col-span-2 bg-blue-600 text-white px-4 py-2 rounded hover:bg-blue-700 disabled:opacity-50"
        >
          Add Banner
        </button>
      </form>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
        {banners.map((b) => (
          <div key={b.id} className="bg-white rounded shadow overflow-hidden">
            {b.image_url ? (
              // eslint-disable-next-line @next/next/no-img-element
              <img
                src={b.image_url}
                alt={b.title}
                className="w-full h-36 object-cover"
              />
            ) : (
              <div className="w-full h-36 bg-gray-100" />
            )}
            <div className="p-4 flex justify-between items-start gap-4">
              <div>
                <div className="font-bold">{b.title}</div>
                {b.subtitle && (
                  <div className="text-sm text-gray-600">{b.subtitle}</div>
                )}
                {b.link_target && (
                  <div className="text-xs text-gray-500 mt-1">
                    {b.link_target}
                  </div>
                )}
              </div>
              <div className="flex items-center gap-2 shrink-0">
                <button
                  onClick={() => toggleActive(b)}
                  className={`px-2 py-1 text-xs rounded ${
                    b.is_active
                      ? 'bg-green-100 text-green-800'
                      : 'bg-gray-200 text-gray-700'
                  }`}
                >
                  {b.is_active ? 'Active' : 'Inactive'}
                </button>
                <button
                  onClick={() => deleteBanner(b.id)}
                  className="text-xs text-red-600 hover:underline"
                >
                  Delete
                </button>
              </div>
            </div>
          </div>
        ))}
        {banners.length === 0 && (
          <div className="text-sm text-gray-500">No banners</div>
        )}
      </div>
    </div>
  );
}
