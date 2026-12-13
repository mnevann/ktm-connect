/// Alamat server Supabase untuk fitur grup sel.
///
/// Kunci "anon / publishable" memang dibuat untuk dipasang di aplikasi
/// (bukan rahasia). Data grup tetap terlindungi oleh aturan di database:
/// hanya anggota grup yang bisa membaca isinya.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

bool get serverConfigured =>
    supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
