# Djemari Massage

Aplikasi Android (Flutter/Dart) untuk mencatat layanan pijat refleksi harian.
Catatan dikelompokkan per bulan, sehingga pemilik bisa memilih bulan lalu
melihat detail layanan tiap tanggal.

## Fitur

- **Splash screen baru** dengan logo Djemari, animasi halus, dan latar zamrud.
- **Login aman**: masuk dengan **akun Google** atau **email/password**.
- **Data terpisah per akun**: setiap pengguna punya ruang data sendiri di
  Firestore (`djemari_users/{uid}`) dan database lokal sendiri.
- **Sinkronisasi cloud**: data tersimpan di Firestore dan tetap bisa dibuka
  offline karena ada cache SQLite di perangkat.
- **Dashboard modern** dengan ringkasan total layanan, hari aktif, rata-rata
  per hari, grafik aktivitas harian, dan distribusi jenis layanan.
- **Catat per tanggal** dengan daftar menu Djemari Massage (Refleksi, Pijat
  Sehat, Totok Wajah, Totok Wajah Prima, Terapi V Prima, Kerik Prima, Pijat
  Panggil Rumah, Pijat Panggil Hotel), atur jumlahnya dengan tombol − / +.
- **Rekap per bulan**: pemilih bulan dengan panah dan kalender; daftar catatan
  lengkap dengan total kumulatif dalam tanda kurung (seperti catatan manual).
- **Ubah & hapus** catatan lewat ketukan atau geser ke kiri.
- **Kelola jenis layanan**: tambah kode baru, ganti nama, warna, atau hapus.
- **Ekspor data**: salin cadangan JSON ke clipboard.
- **Pembaruan otomatis**: aplikasi mengecek GitHub Releases saat dibuka dan
  menawarkan unduhan APK baru langsung dari dalam aplikasi.

## Format catatan

Satu tanggal menyimpan satu catatan. Contoh:

| Tanggal | Layanan | Total | Kumulatif |
| --- | --- | --- | --- |
| 1 | RF60 ×2, PS90 ×1 | 3 | (3) |
| 2 | PS90 ×2, RF60 ×1, TW60 ×1 | 4 | (7) |
| 4 | RF90 ×2, TW60 ×1, KR90 ×1 | 4 | (11) |

Angka dalam tanda kurung adalah total kumulatif layanan sejak awal bulan.

## Menjalankan / build

Proyek ini dibangun otomatis lewat GitHub Actions
(`.github/workflows/build-apk.yml`) karena build Android dilakukan di runner
Linux x64. Setiap push ke `main` akan:

1. Menyiapkan folder `android/` dengan `flutter create`.
2. Memasang manifest, ikon, splash native, dan konfigurasi tanda tangan.
3. Memasang `firebase/google-services.json` (kalau ada) dan plugin Google
   Services.
4. Menjalankan `flutter analyze` dan `flutter build apk --release`.
5. Menerbitkan APK ke GitHub Releases dengan tag `v<versi>`.
6. Memperbarui `version.json` untuk cadangan cek pembaruan.

Tanpa `firebase/google-services.json`, build tetap berhasil tetapi aplikasi
berjalan dalam mode lokal tanpa login cloud.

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
  services/      login, sinkronisasi Firestore, migrasi data, cek pembaruan
  theme/         warna, tipografi, komponen tema
  utils/         helper tanggal
  widgets/       kartu, pemilih bulan, kartu catatan, empty state
```

Data disimpan di SQLite lokal (satu file per akun) **dan** disinkronkan ke
Firestore. Struktur cloud:

```
djemari_users/{uid}/reports/{yyyy-MM-dd}
djemari_users/{uid}/serviceTypes/{kode}
```

Aturan keamanan Firestore membatasi setiap pengguna hanya bisa membaca dan
menulis foldernya sendiri. Panduan setup ada di
[`FIREBASE_SETUP.md`](FIREBASE_SETUP.md).

## Logo

Logo Djemari Massage berasal dari file yang diberikan pemilik proyek. Aset
aplikasi:

- `assets/branding/logo_full.png` — logo lengkap untuk splash dan login.
- `assets/branding/logo_mark.png` — emblem untuk ikon.
- `assets/icon/ic_launcher_*.png` — ikon launcher 48–512 px.

## Lisensi

Kode aplikasi ini milik pemilik proyek. Font Poppins memakai lisensi SIL Open
Font License. Ikon garis pada logo terinspirasi dari Tabler Icons (MIT).
