/// Alamat server Supabase untuk fitur grup sel.
///
/// Kunci "publishable" memang dibuat untuk dipasang di aplikasi
/// (bukan rahasia). Data grup tetap terlindungi oleh aturan di database:
/// hanya anggota grup yang bisa membaca isinya.
const supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://faycejpdfmuptwomnybg.supabase.co',
);
const supabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: 'sb_publishable_nkx_Qx7TvPkv4v6vHvEBMQ_vVlbKYMP',
);

bool get serverConfigured =>
    supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
