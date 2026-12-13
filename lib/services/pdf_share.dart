/// Hasil mencoba membagikan PDF lewat share sheet bawaan browser.
enum WebShareResult {
  /// Share sheet muncul dan selesai (disimpan/dikirim).
  shared,

  /// Pengguna menutup share sheet.
  cancelled,

  /// Browser butuh ketukan baru dari pengguna (mis. Safari setelah PDF
  /// selesai dibuat).
  needsTap,

  /// Browser tidak bisa membagikan file; pakai unduhan biasa.
  unsupported,
}
