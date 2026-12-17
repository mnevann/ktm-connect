# KTM Connect (prototipe)

Aplikasi Flutter untuk Komunitas Tritunggal Mahakudus. Katalog lagu dan doa bisa dipakai offline. Fitur grup sel memakai server Supabase (login anonim dengan kode undangan, tanpa email/password).

## Fitur
- Splash screen coklat dengan logo KTM dan tulisan "Komunitas Tritunggal Mahakudus"
- Katalog 548 lagu dari Buku Camping Jilid I + II, dengan pencarian judul/lirik dan filter kategori
- Halaman lagu: chord tepat di atas suku kata, transpose naik/turun, ukuran tulisan, sembunyikan chord, pilihan versi kalau lagu ada di dua jilid
- Favorit disimpan lokal di perangkat
- Lagu Sel: hanya ada di dalam grup sel. WL atau Pelayan Sel memilih dan mengurutkan lagu, semua anggota bisa membuka lirik tanpa chord atau download PDF dengan format yang sama dengan contoh "LAGU TL" (Letter, 2 kolom, Arial 9pt; dipakai font Arimo yang ukurannya identik dengan Arial)

- Grup Sel (contoh pertama: Sel Theresia Lisieux): tab Sel menampilkan halaman gabung grup dengan kode undangan. Role tugas: Worship Leader, Pemusik, Pengajar, Doa Syafaat. Anggota hanya bisa memilih tugas untuk dirinya sendiri; Pelayan Sel (ketua) bisa mengatur tugas semua anggota dan mengeluarkan anggota. Jadi Pelayan Sel lewat "Masukkan kode role" dengan kode Pelayan Sel per grup; Admin memakai kode admin, bisa melihat/mengganti kode Pelayan Sel dan menjadikan anggota Pelayan Sel. Kode disimpan di tabel rahasia server dan tidak pernah dikirim ke anggota biasa. Pemusik punya halaman "Chord Pemusik" berisi semua lagu dengan chord, transpose per lagu
- Edit lirik Sel: di "Lihat lirik", WL dan Pelayan Sel bisa mengedit lirik (tebal, garis bawah, warna) dan menulis lagu baru di luar buku. Hasilnya tersimpan per Sel di tabel `group_lyrics`, hanya terlihat anggota Sel itu, dan dipakai juga di PDF. Katalog buku tidak berubah. Lagu tambahan berlabel "Tambahan" dan bisa dipilih lagi minggu berikutnya; chord ditulis seperti `[G]` dan hanya muncul di Chord Pemusik
- Evaluasi: semua anggota bisa melihat, hanya Pelayan Sel/Admin yang bisa menulis, mengedit, dan menghapus. Setiap anggota yang gabung otomatis masuk daftar evaluasi dengan bagian WL, Pemusik, Pengajar, dan Doa Syafaat. Tiap catatan punya tanggal tugas dan tampil sebagai kartu terpisah. Nama di evaluasi bisa dihapus (misalnya kalau ada yang gabung ulang dari HP baru)
- Doa Sel: Doa Syafaat, Doa Penyerahan, Rosario (Gembira, Sedih, Mulia, Terang), Novena 3x Salam Maria, Novena 24 Kemuliaan St. Theresia. Teks dibuat oleh `tools/make_doa.py` ke `assets/data/doa.json`, sumber tiap doa dicatat di aplikasi

Server grup: project Supabase `ktm-connect` (Singapura). Skema database, aturan akses, dan data awal ada di `supabase/schema.sql`, lalu `supabase/migration_02_pelayan_evaluasi.sql` (Pelayan Sel, Admin, Pengajar, Evaluasi) dan `supabase/migration_03_lirik_sel.sql` (lirik Sel). Kode role dibuat acak di server dan tidak disimpan di repo. Alamat server dan kunci publik ada di `lib/config/server_config.dart`.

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
