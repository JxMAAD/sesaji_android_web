# SESAJI

Frontend Flutter SESAJI untuk aplikasi Android pengguna operasional dan panel admin web.

## Menjalankan aplikasi

```sh
flutter pub get
flutter run --dart-define=SESAJI_API_URL=https://api.example.id/api/v1
```

URL API juga bisa diatur saat build:

```sh
flutter build apk --release --dart-define=SESAJI_API_URL=https://api.example.id/api/v1
flutter build web --release --dart-define=SESAJI_API_URL=https://api.example.id/api/v1 --dart-define=SESAJI_ANDROID_APK_URL=https://example.id/sesaji.apk
```

`SESAJI_API_URL` secara default menunjuk ke `http://localhost:8080/api/v1`. Alamat web yang di-host harus memakai URL API HTTPS yang dapat dijangkau browser dan mengizinkan CORS untuk domain web SESAJI.

## Kanal dan akses

- Android menerima peran `DONOR_INDIVIDUAL`, `DONOR_BUSINESS`, `RECEIVER`, dan `VOLUNTEER`.
- Login `ADMIN` di Android ditolak dengan pesan bahwa panel admin hanya tersedia di website.
- Website menerima `ADMIN`; peran operasional diarahkan ke halaman informasi APK.
- Donatur bisnis dan penerima terkunci ke mode lihat saja sampai `account_status` bernilai `VERIFIED`.

## Susunan kode

- `lib/core/`: konfigurasi API, klien Dio, dan kompresi foto.
- `lib/models/`: model JSON dengan nama kolom `snake_case`.
- `lib/providers/`: state untuk autentikasi, listing, permintaan, relawan, dampak/notifikasi, dan admin.
- `lib/router/`: rute dan pemisahan akses berdasarkan platform/peran.
- `lib/screens/android/`: layar operasional dan pembuatan listing tiga langkah.
- `lib/screens/admin_web/`: ringkasan admin dan antrean moderasi.

## Endpoint yang dipakai frontend

Frontend memakai rute relatif di bawah `SESAJI_API_URL`, semuanya terdaftar pada `ApiRoutes` di `lib/core/api_config.dart`: auth, kategori, tag, listing, permintaan, verifikasi, laporan, tugas relawan, dampak, notifikasi, dan rute admin. Daftar listing donor meminta `own_only=true`. Aksi memakai subrute klaim tugas dan konfirmasi serah-terima yang juga terdaftar di `ApiRoutes`. Payload memakai `snake_case`; respons boleh berupa objek langsung atau dibungkus `{"data": ...}`. Selaraskan rute dan payload dengan OpenAPI backend.

Kompresi foto listing menurunkan kualitas dan dimensi sampai ukuran di bawah 500 KB. Untuk build Android, `minSdk` disetel ke 26. Tombol unduhan web diaktifkan bila `SESAJI_ANDROID_APK_URL` disediakan saat build web.
