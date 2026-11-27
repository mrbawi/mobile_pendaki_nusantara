# Catatan Kerja

Tanggal: 27 November 2026

## Sudah dikerjakan

- Halaman login memakai foto `assets/images/bg_semeru.jpg`, overlay gradasi, dan tinggi header yang menyesuaikan layar.
- Halaman edit profil, ganti kata sandi, dan permintaan lupa kata sandi ditambahkan di `lib/screens/account_form_screens.dart`.
- Route edit profil dan ganti kata sandi ditambahkan di bawah `/settings`; route lupa kata sandi memakai `/forgot-password`.
- Menu profil diarahkan ke halaman edit profil dan ganti kata sandi yang benar.
- CRUD koleksi sudah tersedia sebelumnya; tombol kembali ditambahkan pada daftar dan form koleksi.
- Tombol edit wishlist sebelumnya belum berfungsi. Sekarang form edit dapat mengubah status dan catatan, lalu menyimpan lewat `PUT /wishlists/{id}`.
- Tombol kembali ditambahkan pada profil, koleksi, wishlist, pengaturan, form koleksi, dan halaman daftar akun.
- Link “Lupa kata sandi?” ditambahkan pada halaman login.
- Error `POST /island-collections` 404 ditelusuri ke validasi kepemilikan pulau di backend. Controller sekarang menerima pulau publik atau pulau milik pengguna untuk create/update koleksi.
- Error layout lebar tak terbatas pada tombol Edit/Hapus koleksi dan wishlist diperbaiki dengan batas lebar dari `Expanded`.
- Error DNS di browser untuk Open-Meteo diatasi dengan proxy cuaca `GET /api/v1/weather/current` pada backend; aplikasi Flutter sekarang memanggil endpoint backend.
- Detail gunung sekarang memanggil `GET /mountains/{id}/content` dan memasangkan foto, thumbnail, sejarah, kredit, lisensi, serta sumbernya ke UI.

## Riset API foto dan sejarah gunung

- Wikimedia Action/REST API dapat menyediakan ringkasan atau teks Wikipedia dan gambar halaman.
- Openverse API dapat mencari foto berlisensi terbuka serta metadata atribusi dan lisensinya.
- Smithsonian Global Volcanism Program menyediakan data gunung api dan letusan, bukan semua jenis gunung.
- Rekomendasi: backend mengambil dan meninjau sumber, lalu menyimpan URL foto, kredit, lisensi, tautan sumber, teks sejarah, dan tautan sejarah. Model Flutter sudah memiliki field untuk data-data ini.

## Yang masih perlu dilanjutkan

- Source backend tidak ada di workspace Flutter; source ditemukan di `C:\laravel-project\be_project_api`. Kontrak update profil/kata sandi cocok dengan dokumentasi API di sana.
- Route lupa kata sandi `POST /api/v1/forgot-password` mengikuti pola Laravel umum dan perlu dibuat/dikonfirmasi di backend. Halaman saat ini meminta email untuk mengirim instruksi; alur menerima token dan mengatur ulang kata sandi belum dibuat.
- Backend mengambil teks/gambar dari Wikimedia melalui endpoint konten dan menyimpan hasilnya di cache 12 jam; Flutter kini membaca endpoint tersebut di halaman detail.
- Endpoint daftar `GET /mountains` saat ini tidak menyertakan foto/sejarah di `MountainResource`; thumbnail daftar tetap fallback kecuali backend ikut menyertakan `image_thumb_url` (dan detail content tetap diambil per gunung).
- Tes otomatis belum dijalankan. `dart analyze` tidak menemukan masalah pada file Flutter yang diubah; `php -l`, Pint, dan daftar route backend sudah diperiksa. GET endpoint cuaca lokal merespons HTTP 200.

## Catatan workspace

Ada perubahan lain pada file cuaca, data gunung, dan beberapa layar yang berada di workspace saat pekerjaan ini berlangsung. Perubahan tersebut tidak termasuk dalam rangkaian fitur di atas dan tidak saya ubah sebagai bagian dari pekerjaan ini.
