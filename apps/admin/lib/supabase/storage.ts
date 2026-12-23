import { createClient } from '@/lib/supabase/client';

export async function uploadStoreImage(
  file: File,
  folder: 'products' | 'banners'
): Promise<string> {
  const supabase = createClient();
  const ext = file.name.split('.').pop()?.toLowerCase() || 'jpg';
  const path = `${folder}/${Date.now()}_${crypto.randomUUID()}.${ext}`;
  const { error } = await supabase.storage
    .from('store-media')
    .upload(path, file, { contentType: file.type || 'image/jpeg', upsert: false });
  if (error) throw error;
  const { data } = supabase.storage.from('store-media').getPublicUrl(path);
  return data.publicUrl;
}
