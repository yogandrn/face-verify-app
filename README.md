# Presensi Face Recognition (Offline Sync)

Aplikasi presensi Android dengan verifikasi wajah 1:1. Presensi dicatat secara offline di perangkat, lalu diupload ke Supabase saat ada internet.

Package: `id.my.andrianation.korindo`

## Teknologi

| Bagian               | Teknologi                                              |
| -------------------- | ------------------------------------------------------ |
| Framework            | Flutter 3.41 (Android)                                 |
| Arsitektur           | MVVM, feature-first                                    |
| State management     | `provider`                                             |
| Dependency injection | `get_it`                                               |
| Database lokal       | `sqflite`                                              |
| Backend              | Supabase (`supabase_flutter`): Auth, Postgres, Storage |
| Deteksi wajah        | `google_mlkit_face_detection`                          |
| Pengenalan wajah     | MobileFaceNet (TFLite) lewat `flutter_litert`          |
| Kamera dan gambar    | `camera`, `image`                                      |
| Lainnya              | `geolocator`, `intl`, `path_provider`                  |

## Setup

### 1. Prasyarat

- Flutter 3.41
- Android Studio 2025.3.1 (Panda) dan JDK 17
- Perangkat Android asli dengan kamera depan dan GPS
- Proyek Supabase

### 2. Aset

Pastikan file berikut ada:

- `assets/models/mobile_facenet.tflite`
- `assets/font/Figtree-Regular.ttf`, `Figtree-Medium.ttf`, `Figtree-SemiBold.ttf`, `Figtree-Bold.ttf`

### 3. Supabase

Lewati langkah SQL jika proyek Supabase sudah dikonfigurasi. Jalankan di SQL Editor:

```sql
create table employees (
  id int generated always as identity primary key,
  employee_id text not null unique,
  name text not null,
  face_url text,
  face_data real[]
);

create table attendances (
  id int generated always as identity primary key,
  employee_id int not null references employees(id),
  unique_key text not null unique,
  attendance_date date not null,
  check_in timestamptz,
  check_out timestamptz,
  check_in_image_path text,
  check_out_image_path text,
  status_check_in smallint check (status_check_in in (0,1)),
  status_check_out smallint check (status_check_out in (0,1)),
  check_in_latitude double precision,
  check_in_longitude double precision,
  check_out_latitude double precision,
  check_out_longitude double precision,
  check_in_radius double precision,
  check_out_radius double precision,
  unique (employee_id, attendance_date)
);
```

Contoh konfigurasi akses (RLS dan bucket):

```sql
alter table employees enable row level security;
alter table attendances enable row level security;
grant select, insert, update on employees, attendances to authenticated;

create policy app_employees on employees
  for all to authenticated using (true) with check (true);
create policy app_attendances on attendances
  for all to authenticated using (true) with check (true);

insert into storage.buckets (id, name, public)
values ('faces', 'faces', false), ('attendance', 'attendance', false);

create policy app_storage on storage.objects
  for all to authenticated
  using (bucket_id in ('faces', 'attendance'))
  with check (bucket_id in ('faces', 'attendance'));
```

Lalu di dashboard:

1. Buat satu user (email dan password) untuk dipakai aplikasi.
2. Matikan pendaftaran (sign up) baru.

### 4. env.json

Salin `env.example.json` menjadi `env.json` di root proyek, lalu isi:

```json
{
  "SUPABASE_URL": "https://xxxx.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_xxx",
  "SUPABASE_EMAIL": "app@contoh.com",
  "SUPABASE_PASSWORD": "password-user-aplikasi",
  "OFFICE_LATITUDE": "-6.223974",
  "OFFICE_LONGITUDE": "106.842879",
  "OFFICE_RADIUS_METERS": "100"
}
```

| Key                                   | Keterangan                                       |
| ------------------------------------- | ------------------------------------------------ |
| `SUPABASE_URL`                        | URL proyek Supabase                              |
| `SUPABASE_PUBLISHABLE_KEY`            | Publishable key. **Jangan pakai `service_role`** |
| `SUPABASE_EMAIL`, `SUPABASE_PASSWORD` | Akun yang dipakai aplikasi untuk login           |
| `OFFICE_LATITUDE`, `OFFICE_LONGITUDE` | Koordinat kantor                                 |
| `OFFICE_RADIUS_METERS`                | Radius presensi dalam meter                      |

Semua nilai ditulis sebagai teks. `env.json` berisi kredensial, jadi pastikan sudah masuk `.gitignore`.

**Mengganti koordinat kantor:** ubah `OFFICE_LATITUDE`, `OFFICE_LONGITUDE`, atau `OFFICE_RADIUS_METERS`, lalu jalankan atau build ulang aplikasi.

## Menjalankan dan Build

```bash
flutter pub get

# debug
flutter run --dart-define-from-file=env.json

# unit test (layer data)
flutter test
```

## Fitur

### Employee

Melihat daftar karyawan, menambah karyawan, dan melihat detailnya. Wajah karyawan didaftarkan atau diperbarui lewat kamera depan. Sinkronisasi mengambil data karyawan dari server ke perangkat, otomatis saat aplikasi dibuka atau lewat tombol Sync. Menambah karyawan dan mendaftarkan wajah membutuhkan internet.

### Attendance

Check-in dan check-out dengan verifikasi wajah. Tombol presensi aktif hanya jika wajah cocok. Lokasi diperiksa agar presensi dilakukan di area kantor, dan lokasi palsu ditolak. Data disimpan di perangkat sehingga bisa dipakai tanpa internet.

Aturan jam kerja 08:00 sampai 17:00. Aplikasi mencatat keterlambatan, pulang awal, dan total jam kerja.

### History

Melihat riwayat presensi dengan filter tanggal dan karyawan, lengkap dengan detail jam kerja dan status upload.

### Upload

Mengirim data presensi yang sudah lengkap ke server. Data yang gagal tetap tersimpan dan bisa diupload ulang.

## Keterbatasan

### Face recognition

- Model memakai model open source dan **belum teruji stabilitasnya pada data skala production**.
- **Tidak ada validasi liveness** (anti-spoofing), sehingga foto wajah bisa lolos verifikasi.
- Threshold kecocokan 0.75 belum dikalibrasi. Perlu diuji dengan lebih banyak orang di perangkat asli.

### Keamanan

- Kredensial tertanam di APK dan bisa diekstrak meskipun di-obfuscate. Akun tersebut punya akses ke seluruh data, termasuk data wajah.
- Jam presensi mengikuti jam perangkat, sehingga bisa dimanipulasi.

### Data dan operasional

- Koordinat kantor tertanam saat build. Mengubahnya perlu build ulang.
- Sinkronisasi presensi hanya satu arah (perangkat ke server). Riwayat di perangkat hilang jika aplikasi dihapus.
- Presensi yang lupa check-out sampai ganti hari tetap tidak lengkap dan tidak diupload.
- Satu karyawan hanya bisa punya satu presensi per tanggal. Data yang bentrok dengan server ditandai gagal.

### Di luar lingkup

- iOS.
- Edit dan hapus karyawan, termasuk sinkronisasi penghapusan.
- Unit test di luar layer data.
