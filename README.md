# MyPortfolio Mobile

![CI](https://github.com/nairalhmyda/myportofolio_mobile/actions/workflows/main.yaml/badge.svg?branch=dev)

Aplikasi portofolio pribadi berbasis Flutter yang terhubung dengan backend Django REST Framework (DRF). Aplikasi menampilkan proyek dan pengalaman, menyediakan navigasi antarlayar, serta menggunakan autentikasi token untuk operasi penambahan data.

## Repository dan Backend

- **Flutter:** https://github.com/nairalhmyda/myportofolio_mobile
- **Django (backend):** https://github.com/nairalhmyda/myportofolio
- **API lokal:** `http://localhost:8000`

## Fitur

- Beranda portofolio dengan profil dan navigasi melalui kartu serta drawer.
- Daftar dan detail proyek dari Django REST API.
- Daftar dan detail pengalaman (*Experience*) melalui API, dengan kondisi loading, error, data kosong, dan refresh.
- Login dan logout menggunakan token authentication.
- Form penambahan data yang divalidasi dan memerlukan autentikasi.
- Penanganan kegagalan API, termasuk sesi yang tidak valid (HTTP 401).
- GitHub Actions untuk pemeriksaan kode, pengujian, dan pembuatan APK.

## Cara Menjalankan

### 1. Jalankan backend Django

Buka terminal di folder repository Django yang berisi `manage.py`, kemudian jalankan:

```bash
pip install -r requirements.txt
python manage.py migrate
python manage.py runserver
```

Pastikan endpoint DRF dapat diakses di `http://localhost:8000`. Gunakan konfigurasi environment backend yang sesuai dengan repository Django.

### 2. Jalankan Flutter di Chrome

```bash
git clone -b dev https://github.com/nairalhmyda/myportofolio_mobile.git
cd myportofolio_mobile
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000
```

Untuk emulator Android, URL backend lokal umumnya menggunakan `http://10.0.2.2:8000`; sesuaikan `API_BASE_URL` jika memakai backend publik. Server Django harus tetap berjalan selama pengujian lokal.

### 3. Analisis dan pengujian

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Pengujian manual dilakukan dengan membuka daftar Experience tanpa login, mencoba menambahkan data saat belum login, menguji input tidak valid, melakukan login dan POST data valid, me-refresh daftar, serta mengecek respons ketika token tidak valid.

## Struktur Proyek

| Direktori | Fungsi |
| --- | --- |
| `lib/models/` | Model Dart dan anotasi JSON (`Project`, `Experience`) |
| `lib/services/` | `ApiClient` untuk HTTP serta `AuthState` untuk status login |
| `lib/screens/` | Halaman beranda, daftar, detail, login, dan formulir |
| `lib/widgets/` | Widget kartu, drawer, dan pemeriksaan autentikasi |
| `lib/config.dart` | Konfigurasi URL backend melalui `API_BASE_URL` |
| `test/` | Pengujian unit/widget |
| `.github/workflows/main.yaml` | Workflow CI dan build APK |

File `*.g.dart` dibuat otomatis oleh `build_runner`, sehingga diabaikan oleh Git dan dibuat ulang ketika diperlukan, termasuk pada proses CI.

## Progres Pengembangan

| Tahap | Ringkasan |
| --- | --- |
| Tutorial 8 / Tugas 7 | Membuat aplikasi Flutter dasar, identitas, kartu menu, dan navigasi awal. |
| Tutorial 9 / Tugas 8 | Menambahkan drawer dan formulir pengalaman dengan validasi serta ringkasan input. |
| Tutorial 10 | Menghubungkan Project ke DRF, menerapkan autentikasi token, serta menyiapkan CI/CD. |
| Assignment 9 | Mengintegrasikan Experience ke API melalui model JSON, GET publik, detail, POST terautentikasi, penanganan error, dan pengujian. |

## Refleksi

### Tugas 7

1. **Widget tree:** Flutter menyusun UI dalam hubungan parent-child. `MyApp` menyediakan `MaterialApp`, sedangkan halaman membangun `Scaffold`, layout, dan kartu.
2. **Widget yang dipakai:** `Scaffold` menyusun halaman, `AppBar` menampilkan judul, `Row`/`Column`/`GridView` mengatur layout, `Text` dan `Icon` menampilkan isi, sedangkan `InkWell`, `SnackBar`, dan widget kartu menangani interaksi.
3. **MaterialApp:** Menjadi konfigurasi aplikasi Material, termasuk tema, halaman awal, dan fasilitas navigasi.
4. **StatelessWidget vs StatefulWidget:** StatelessWidget cocok untuk komponen tanpa state lokal yang berubah; StatefulWidget digunakan ketika UI perlu dibangun ulang sesuai perubahan state, misalnya form.
5. **BuildContext:** Menunjukkan posisi widget dalam tree dan digunakan, misalnya, untuk mengakses `Navigator` atau `Theme`.
6. **Hot reload vs hot restart:** Hot reload memperbarui kode UI sambil mempertahankan state; hot restart mengulang aplikasi Flutter dan mereset state.

### Tugas 8

1. **Navigator:** `push()` membuka route baru, `pushReplacement()` mengganti route aktif, dan `pop()` menutup route paling atas. Kartu aksi menggunakan `push()`, sedangkan pilihan Home pada drawer mengarahkan pengguna kembali ke beranda.
2. **Konsistensi halaman:** `Scaffold`, `AppBar`, dan `Drawer` membentuk struktur yang seragam. Tema warna digunakan bersama agar navigasi antarlayar terasa konsisten.
3. **Layout form:** `Column` menyusun input, `SizedBox` memberi jarak, dan `SingleChildScrollView` menjaga kolom serta tombol tetap terjangkau di layar kecil.
4. **Validasi:** `GlobalKey<FormState>` memungkinkan pemanggilan `validate()`, sedangkan `validator` memeriksa tiap input. Nilai kosong atau hanya spasi ditolak; jenis keyboard saja tidak menjamin data valid.

### tugas 9

1. **Model JSON:** `@JsonSerializable(fieldRename: FieldRename.snake)` memetakan properti Dart seperti `techStack` ke `tech_stack` milik API secara konsisten. `@JsonKey(includeToJson: false)` mengecualikan `id` pada payload POST karena ID dibuat Django. Model bertipe mengurangi risiko bug akibat salah menulis nama field, misalnya mengirim `techStack` ketika backend mengharapkan `tech_stack`.

2. **FutureBuilder dan error API:** Future pengambilan data dibuat dalam `initState()` agar tidak mengirim request baru setiap kali `build()` dipanggil. `ApiClient` melempar `ApiException` untuk respons non-2xx sehingga layar dapat membedakan kegagalan request dari daftar data kosong dan menampilkan tombol Retry.

3. **Session vs token:** `SessionAuthentication` menggunakan sesi dan cookie, cocok untuk web Django yang berjalan di browser. `TokenAuthentication` mengirim kredensial akses melalui header `Authorization: Token <key>`, sehingga praktis untuk klien Flutter. Backend tetap mendukung session agar halaman web Django yang sudah ada tetap bekerja.

4. **CI/CD dan kode generasi:** Job `build` dari `very_good_workflows` menjalankan persiapan code generation, pemeriksaan format, static analysis, serta pengujian dan cakupan tes sesuai konfigurasinya. Job `build_apk` berjalan setelah build berhasil, membuat APK release, lalu mengunggahnya sebagai artefak `app-release-apk`. File `*.g.dart` tidak disimpan di Git karena merupakan hasil generator; workflow menjalankan `build_runner` untuk membuat ulang file tersebut sebelum analisis dan build.

## Penggunaan AI

Saya menggunakan ChatGPT untuk memahami instruksi tugas dan konsep integrasi Flutter–Django. Saran AI tidak selalu cocok dengan struktur file dan nama model pada proyek; karena itu perubahan perlu dicocokkan dengan kode, dianalisis menggunakan `flutter analyze`, dan diperiksa melalui pengujian serta GitHub Actions. Contoh topik prompt: implementasi `ApiClient`, error code generation `.g.dart`, dan sinkronisasi branch GitHub.

## CI/CD

Status workflow dapat dilihat pada [GitHub Actions](https://github.com/nairalhmyda/myportofolio_mobile/actions). Workflow memuat job pemeriksaan Flutter dan `build_apk`, dengan output berupa artefak APK jika proses berhasil. Badge di bagian atas menunjukkan status terkini untuk branch `dev`.
