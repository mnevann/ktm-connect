# KTM Connect (prototipe)

Aplikasi Flutter untuk Komunitas Tritunggal Mahakudus. Katalog lagu dan doa bisa dipakai offline. Fitur grup sel memakai server Supabase (login anonim dengan kode undangan, tanpa email/password).

## Fitur
- Splash screen coklat dengan logo KTM dan tulisan "Komunitas Tritunggal Mahakudus"
- Katalog 548 lagu dari Buku Camping Jilid I + II, dengan pencarian judul/lirik dan filter kategori
- Halaman lagu: chord tepat di atas suku kata, transpose naik/turun, ukuran tulisan, sembunyikan chord, pilihan versi kalau lagu ada di dua jilid
- Favorit disimpan lokal di perangkat
- Lagu Sel: pilih dan urutkan lagu untuk kegiatan sel, buka liriknya tanpa chord, atau download PDF dengan format yang sama dengan contoh "LAGU TL" (Letter, 2 kolom, Arial 9pt; dipakai font Arimo yang ukurannya identik dengan Arial)

- Grup Sel (contoh pertama: Sel Theresia Lisieux): gabung dengan kode undangan, role Worship Leader / Pemusik / Doa Syafaat bisa diganti siapa saja di tab Anggota. WL memilih lagu, semua anggota langsung melihat daftar lirik dan PDF-nya. Pemusik punya halaman "Chord Pemusik" berisi semua lagu dengan chord, transpose per lagu
- Doa Sel: Doa Syafaat, Doa Penyerahan, Rosario (Gembira, Sedih, Mulia, Terang), Novena 24 Kemuliaan St. Theresia. Teks dibuat oleh `tools/make_doa.py` ke `assets/data/doa.json`, sumber tiap doa dicatat di aplikasi

Server grup: project Supabase `ktm-connect` (Singapura). Skema database, aturan akses, dan data awal ada di `supabase/schema.sql`. Alamat server dan kunci publik ada di `lib/config/server_config.dart`.

Versi web online: https://mnevann.github.io/ktm-connect/

## Menjalankan
```powershell
flutter pub get
flutter run                      # Android emulator / HP
.\serve_web.ps1                  # versi web untuk dibuka di iPhone lewat WiFi (port 8080)
.\deploy_web.ps1                 # update versi online di GitHub Pages
```

## Struktur folder
```
lib/
  main.dart                 titik masuk aplikasi
  theme/                    warna KTM (60% putih, 30% coklat, 10% emas) dan tema
  models/song.dart          model data lagu
  data/song_repository.dart baca katalog JSON + pencarian
  services/app_state.dart   state sederhana (ChangeNotifier): favorit, ukuran font
  utils/chord_utils.dart    deteksi baris chord dan transpose
  screens/                  splash, katalog/favorit, halaman lagu
  widgets/                  logo KTM, tampilan lirik + chord (chord_sheet.dart)
assets/
  data/katalog-lagu-camping.json   katalog + field `chordpro` (chord inline)
  images/logo_ktm.png              logo KTM (lingkaran transparan)
  fonts/                           Playfair Display (judul), Plus Jakarta Sans (teks)
tools/
  align_chords.py           sejajarkan ulang chord dari PDF Buku Camping
  make_logo.py              bersihkan logo + buat ikon Android/web
```

## Posisi chord
Teks di katalog hasil ekstrak PDF kehilangan spasi, jadi posisi chord bergeser.
`tools/align_chords.py` membaca koordinat x tiap chord dan huruf di PDF asli, lalu menulis
field `chordpro` seperti `[G]Ada satu so[Am]batku`. Jalankan ulang kalau katalog berubah:

```powershell
python tools/align_chords.py assets/data/katalog-lagu-camping.json assets/data/katalog-lagu-camping.json "Buku Camping 1.pdf" "Buku Camping 2.pdf"
```
(butuh `pip install pymupdf`)
