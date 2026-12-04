# Setup Firebase Djemari Massage

Aplikasi memakai project Firebase **`tutonapp`** (project yang sama dengan
apptuton). Data Djemari disimpan terpisah di:

```
djemari_users/{uid}/reports/{yyyy-MM-dd}
djemari_users/{uid}/serviceTypes/{kode}
```

Setiap pengguna hanya bisa membaca dan menulis data miliknya sendiri.

## 1. Daftarkan aplikasi Android Djemari

1. Buka <https://console.firebase.google.com> → pilih project **tutonapp**.
2. Klik ikon **Android** / **Add app**.
3. Isi:
   - **Android package name**: `com.arwis.djemari_massage`
   - **App nickname**: `Djemari Massage`
   - **Debug signing certificate SHA-1**:
     `2B:2F:1E:BB:E5:C8:9F:53:F3:0C:3B:57:73:29:77:26:2C:88:AB:61`
4. Klik **Register app**, lalu **Download google-services.json**.
5. Simpan file itu di repo ini:
   ```
   firebase/google-services.json
   ```
   (bukan di folder `android/`, karena folder `android/` dibuat ulang oleh CI).

## 2. Aktifkan metode login

Buka **Build → Authentication → Sign-in method**:

- **Google** → Enable → pilih email support project → Save.
- **Email/Password** → Enable → Save.

## 3. Aktifkan Firestore

Buka **Build → Firestore Database**:

- Kalau belum ada, klik **Create database**.
- Pilih lokasi terdekat, misalnya `asia-southeast1 (Singapore)`.
- Mode produksi boleh dipilih karena aturan keamanan diatur di langkah 4.

## 4. Aturan keamanan Firestore

Buka tab **Rules**. **Jangan menimpa aturan apptuton.** Tambahkan blok ini di
dalam `match /databases/{database}/documents { ... }` yang sudah ada:

```
match /djemari_users/{uid}/{document=**} {
  allow read, write: if request.auth != null && request.auth.uid == uid;
}
```

Lalu klik **Publish**.

## 5. Build ulang

Setelah `firebase/google-services.json` ada:

```bash
git add firebase/google-services.json
git commit -m "chore: konfigurasi Firebase Djemari"
git push
```

Workflow GitHub Actions akan menyalin file itu ke `android/app/`, mengaktifkan
plugin Google Services, lalu membangun APK dengan login aktif.

## Catatan

- Kalau `firebase/google-services.json` belum ada, build tetap berhasil tetapi
  aplikasi berjalan dalam **mode lokal** (tanpa login cloud).
- `google-services.json` bukan rahasia. Isinya memang dipakai di aplikasi.
  Keamanan data dijaga oleh aturan Firestore di atas.
- SHA-1 di atas adalah SHA-1 keystore release Djemari. Kalau keystore diganti,
  SHA-1 baru harus didaftarkan ulang di Firebase Console.
