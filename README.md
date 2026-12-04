# Djemari Massage

Aplikasi Android (Flutter/Dart) untuk mencatat layanan pijat refleksi harian.
Catatan dikelompokkan per bulan, sehingga pemilik bisa memilih bulan lalu
melihat detail layanan tiap tanggal.

## Fitur

- **Dashboard modern** dengan ringkasan total layanan, hari aktif, rata-rata
  per hari, grafik aktivitas harian, dan distribusi jenis layanan.
- **Catat per tanggal**: pilih jenis refleksi (Ps, Pso, Re, Twp, Twp+, Tw, Reo,
  PPR, Kp, S, L), atur jumlahnya dengan tombol − / +, lalu simpan.
- **Rekap per bulan**: pemilih bulan dengan panah dan kalender; daftar catatan
  lengkap dengan total kumulatif dalam tanda kurung (seperti catatan manual).
- **Ubah & hapus** catatan lewat ketukan atau geser ke kiri.
- **Kelola jenis refleksi**: tambah kode baru, ganti nama, warna, atau hapus.
- **Ekspor data**: salin cadangan JSON ke clipboard.
- **Pembaruan otomatis**: aplikasi mengecek GitHub Releases saat dibuka dan
  menawarkan unduhan APK baru langsung dari dalam aplikasi.

## Format catatan

Satu tanggal menyimpan satu catatan. Contoh:

| Tanggal | Layanan | Total | Kumulatif |
| --- | --- | --- | --- |
| 1 | Ps ×2, Pso ×1 | 3 | (3) |
| 2 | Pso ×2, Ps ×1, Re ×1 | 4 | (7) |
| 4 | Ps ×2, Re ×1, Twp ×1 | 4 | (11) |

Angka dalam tanda kurung adalah total kumulatif layanan sejak awal bulan.

## Menjalankan / build

Proyek ini dibangun otomatis lewat GitHub Actions
(`.github/workflows/build-apk.yml`) karena build Android dilakukan di runner
Linux x64. Setiap push ke `main` akan:

1. Menyiapkan folder `android/` dengan `flutter create`.
2. Memasang manifest, ikon, dan konfigurasi tanda tangan release.
3. Menjalankan `flutter analyze` dan `flutter build apk --release`.
4. Menerbitkan APK ke GitHub Releases dengan tag `v<versi>`.
5. Memperbarui `version.json` untuk cadangan cek pembaruan.

Untuk merilis versi baru, naikkan `version` di `pubspec.yaml`, misalnya dari
`1.0.0+1` menjadi `1.0.1+2`, lalu push ke `main`. Build number (`+2`) harus
selalu naik agar Android mau memasang APK baru di atas versi lama.

## Tanda tangan APK

Auto-update hanya bisa memasang APK baru jika semua rilis ditandatangani dengan
keystore yang sama. Workflow mengambil keystore dari secret berikut:

- `ANDROID_KEYSTORE_BASE64` — isi file `.jks` yang di-encode base64.
- `ANDROID_STORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

Jangan mengganti keystore setelah rilis pertama, kecuali kamu siap meminta
pengguna menghapus aplikasi lalu memasang ulang.

## Struktur singkat

```
lib/
  data/          database SQLite & repository
  models/        ServiceType, DailyReport, TypeUsage
  providers/     AppState (state tunggal aplikasi)
  screens/       dashboard, riwayat, form catatan, pengaturan, jenis layanan
  services/      pemeriksa pembaruan GitHub Releases
  theme/         warna, tipografi, komponen tema
  utils/         helper tanggal
  widgets/       kartu, pemilih bulan, kartu catatan, empty state
```

Data disimpan lokal di SQLite (`djemari_massage.db`) dan tidak dikirim ke
server mana pun.

## Logo

Logo dibuat khusus untuk aplikasi ini (bukan aset berlisensi pihak ketiga),
dengan ikon garis bertema pijat/relaksasi. File sumber ada di
`assets/icon/logo_master.png`; ukuran launcher 48–192 px ada di folder yang
sama.

## Lisensi

Kode aplikasi ini milik pemilik proyek. Font Poppins memakai lisensi SIL Open
Font License. Ikon garis pada logo terinspirasi dari Tabler Icons (MIT).
