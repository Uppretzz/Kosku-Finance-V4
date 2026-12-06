# KosKu Finance

Aplikasi keuangan pribadi offline-first untuk Android, dibuat dengan Flutter dan SQLite.

## Fitur yang disertakan

- Onboarding pertama kali: nama, umur, saldo tunai awal, dan dompet digital awal.
- Splash screen putih dengan logo dompet-rumah dari gambar yang kamu berikan, animasi bounce-in dan fade-out. Logo yang sama digunakan sebagai ikon launcher Android.
- Navigasi lima halaman: Home, Transaksi, Kalender, Laporan, Profil. Settings dibuka dari tombol roda gigi di pojok kanan atas halaman Profil.
- Horizontal page swipe yang mengikuti jari, lalu snap ke halaman tujuan saat jari dilepas.
- Floating Liquid Glass capsule indicator. Kecepatan perpindahan halaman dan kecepatan indikator saat tap dapat diatur terpisah.
- Dashboard total saldo, pemasukan/pengeluaran bulan ini, dompet, transaksi terbaru, anggaran, dan target tabungan.
- Dompet tunai/digital, transaksi pemasukan/pengeluaran/transfer, kategori, kalender, laporan harian/mingguan/bulanan dengan perbandingan bulan sebelumnya, anggaran, dan target tabungan.
- Tema terang/gelap/sistem, pengaturan Button Glass dan Surface Glass terpisah (blur, transparansi, refleksi, border, serta distorsi/refraksi), dan pengaturan animasi. Semua toggle Settings menggunakan kontrol Liquid Glass custom.
- Notifikasi lokal yang dapat diaktifkan satu per satu melalui Profil > Settings > Pengingat otomatis: sapaan harian pukul 06.00, pengingat catat pengeluaran pukul 16.00, dan pengingat target tabungan setiap dua hari pada satu waktu acak 06.00–18.00. Jadwal menggunakan zona waktu perangkat, disimpan lokal, dan dipulihkan setelah restart. Izin notifikasi dan alarm tepat waktu dapat diatur dari halaman yang sama.
- Backup otomatis setelah perubahan data dan saat aplikasi dibuka jika backup lokal sudah lebih dari 24 jam; pengguna dapat memilih folder eksternal melalui Android Storage Access Framework. Tersedia backup manual dan pemulihan JSON.
- Kunci aplikasi menggunakan keypad angka Liquid Glass custom berbentuk lingkaran (tanpa keyboard Android), PIN tersimpan di secure storage, dan opsi autentikasi biometrik perangkat.
- Ekspor transaksi CSV melalui lembar berbagi Android.

## Build lewat GitHub Actions

1. Buat repository GitHub baru.
2. Ekstrak folder proyek ini, lalu upload **isi folder** ke root repository (file `pubspec.yaml` harus berada di root).
3. Commit dan push ke branch `master` (branch default repository ini).
4. Buka tab **Actions** pada repository. Workflow **Build KosKu Finance APK** akan berjalan otomatis. Bisa juga jalankan lewat **Run workflow**.
5. Setelah job selesai, buka run tersebut dan unduh artifact **KosKu-Finance-APK**.

APK yang dihasilkan: `build/app/outputs/flutter-apk/app-release.apk`.

## Catatan backup

Backup otomatis selalu disimpan di direktori privat aplikasi dan dapat disalin ke folder eksternal pilihan pengguna melalui Android Storage Access Framework. Izin folder disimpan oleh Android. Berkas di folder eksternal tidak ikut terhapus saat aplikasi di-uninstall, kecuali pengguna menghapus folder/berkas tersebut. Backup manual juga dapat dibagikan ke Files/Drive. Pemulihan memvalidasi ID aplikasi, versi skema, dan checksum sebelum mengganti data; aplikasi membuat safety backup sebelum restore.

## Data dan privasi

- Data transaksi dan profil disimpan di SQLite lokal pada perangkat.
- Aplikasi tidak memerlukan akun, server, analytics, atau API AI.
- PIN aplikasi disimpan menggunakan `flutter_secure_storage`; data keuangan tidak dienkripsi oleh database SQLite.
- Autentikasi biometrik hanya menggunakan fasilitas lokal perangkat.

## Batasan implementasi saat ini

- Backup otomatis lokal menyimpan hingga 10 salinan dan membuat backup ketika aplikasi dibuka jika backup terakhir sudah lebih dari 24 jam. Tidak ada job background saat aplikasi benar-benar tertutup; backup harian berikutnya dibuat saat aplikasi dibuka kembali.
- Notifikasi pengingat menggunakan jadwal lokal Android. Ketepatan waktu bergantung pada izin notifikasi, izin alarm tepat waktu (opsional), mode hemat daya, dan kebijakan baterai perangkat. Pengingat target tabungan dijadwalkan 30 kejadian ke depan (sekitar 60 hari) dan diperbarui saat aplikasi dibuka atau target berubah.
- Proyek ini disiapkan untuk build Android. iOS belum dikonfigurasi.

## Toolchain

- Flutter 3.50.1 stable / Dart 3.14.
- Java 17.
- Android Gradle Plugin 8.12.1, Gradle 8.13, Kotlin 2.2.0.


## Target tabungan barang (versi skema database 2)

Fitur Target Tabungan mendukung target pembelian barang, bukan sekadar target nominal:

- Nama barang dan harga target.
- Foto barang dari galeri atau kamera; foto dikompresi dan disimpan lokal sebagai data target.
- Saldo awal yang sudah terkumpul saat target dibuat.
- Rencana kontribusi harian, mingguan, atau bulanan.
- Perkiraan tanggal tercapai berdasarkan nominal rencana kontribusi dan sisa target.
- Progress, jumlah kekurangan, total saldo dompet, total alokasi ke target, dan total harga semua target.
- Catatan kontribusi beserta tanggal dan riwayatnya.
- Edit dan hapus target.

Kontribusi target adalah **catatan alokasi**, bukan transaksi dompet. Saat kontribusi dicatat, saldo dompet tidak berubah dan tidak dihitung sebagai pemasukan/pengeluaran. Saldo total tetap dihitung dari dompet tunai dan digital agar tidak terjadi penghitungan ganda. Estimasi adalah perkiraan matematis berdasarkan rencana yang dimasukkan pengguna, bukan prediksi dari transaksi masa lalu.

Database versi 2 menambahkan metadata foto/rencana target dan tabel riwayat kontribusi. Migrasi dari database versi 1 menambahkan kolom dan tabel baru tanpa menghapus target lama. Backup baru menggunakan schemaVersion 2; restore masih menerima backup schemaVersion 1.


## Paket source gabungan Liquid Glass

ZIP source gabungan berisi seluruh project pada root arsip, bukan patcher terpisah. Ekstrak isi ZIP ke root repository (folder `lib`, `android`, `.github`, `assets`, serta `pubspec.yaml` berada sejajar). Perubahan Liquid Glass sudah diterapkan langsung pada file source. Setelah ekstrak, jalankan validasi Flutter sebelum membuat commit dan push secara manual. Workflow build hanya mengunggah artifact; workflow tidak melakukan commit atau push otomatis.

Validasi lokal yang disarankan:

```bash
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter build apk --release
```
