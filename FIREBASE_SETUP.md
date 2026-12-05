# Setup Firebase Djemari Massage

Aplikasi memakai project Firebase **`djemari-63891`**.

Data Djemari disimpan di:

```
djemari_users/{uid}/reports/{yyyy-MM-dd}
djemari_users/{uid}/serviceTypes/{kode}
```

Setiap pengguna hanya bisa membaca dan menulis data miliknya sendiri.

## Status konfigurasi

- ✅ Aplikasi Android `com.arwis.djemari_massage` sudah terdaftar.
- ✅ `firebase/google-services.json` sudah ada di repo.
- ✅ OAuth Android sudah memakai SHA-1 keystore release:
  `2B:2F:1E:BB:E5:C8:9F:53:F3:0C:3B:57:73:29:77:26:2C:88:AB:61`.
- ⏳ Aktifkan **Google** dan **Email/Password** di Authentication.
- ⏳ Aktifkan **Firestore** dan pasang aturan keamanan.

## 1. Aktifkan metode login

Buka:

<https://console.firebase.google.com/project/djemari-63891/authentication/providers>

- **Google** → Enable → pilih email support → Save.
- **Email/Password** → Enable → Save.

## 2. Aktifkan Firestore

Buka:

<https://console.firebase.google.com/project/djemari-63891/firestore>

- Klik **Create database** kalau belum ada.
- Pilih lokasi terdekat, misalnya `asia-southeast1 (Singapore)`.
- Mode produksi boleh dipilih karena aturan diatur di langkah 3.

## 3. Aturan keamanan Firestore

Buka tab **Rules**, lalu isi dengan aturan lengkap ini (project ini khusus
Djemari, jadi aman mengganti seluruh aturan):

Salin seluruh isi file
[`firestore.rules.djemari`](firestore.rules.djemari) ke editor Rules, lalu
klik **Publish**. Isinya:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    function isOwner(uid) {
      return request.auth != null && request.auth.uid == uid;
    }

    match /djemari_users/{uid} {
      allow read, write: if isOwner(uid);
      match /{document=**} {
        allow read, write: if isOwner(uid);
      }
    }

    match /{document=**} {
      allow read, write: if false;
    }
  }
}
```

## 4. Build ulang

Workflow GitHub Actions otomatis memakai `firebase/google-services.json`:

1. Menyalin file ke `android/app/google-services.json`.
2. Memvalidasi project dan package.
3. Mengaktifkan plugin Google Services.
4. Membangun APK release.

## Catatan

- `google-services.json` bukan rahasia. Isinya memang dipakai di aplikasi.
  Keamanan data dijaga oleh aturan Firestore di atas.
- SHA-1 di atas adalah SHA-1 keystore release Djemari. Kalau keystore diganti,
  SHA-1 baru harus didaftarkan ulang di Firebase Console.
- Kalau ingin memakai project Firebase lain, ganti `EXPECTED_PROJECT` di
  `tool/ci/check_google_services.py`, `webClientId` di
  `lib/services/auth_service.dart`, dan file `firebase/google-services.json`.
