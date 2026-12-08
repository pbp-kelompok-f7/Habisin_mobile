<div align="center">
<h1>🥄 Habisin 🥄</h1>

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)

</div>

Habisin adalah platform yang dirancang untuk membantu masyarakat mengurangi limbah makanan rumah tangga.
Pengguna cukup memasukkan data sisa bahan makanan di kulkas mereka, lalu sistem akan merekomendasikan resep masakan
yang relevan. Website ini memberikan manfaat bagi pengguna untuk menghemat pengeluaran sekaligus mengurangi limbah
makanan yang mereka hasilkan.

Platform ini mengintegrasikan TheMealDB API untuk pencarian bahan dan resep. Pengguna tidak hanya bisa menemukan ide
masakan, tetapi juga dapat mengelola _fridge inventory_ mereka, menyimpan resep, melacak porsi makanan yang
terselamatkan, hingga saling berbagi _review_ antarpengguna.

## Anggota Kelompok

1. Aditya Hamka Pratama (2506552752)
2. Ahsan Rifqi Prasetyo (2506624266)
3. Amelinda Fedora Faragusti (2506540475)
4. Risyad Athaya Muhammad (2506595890)
5. Umar Faiz Rahman (2506616711)

## Daftar Modul

- Authentication, Profile, & Fridge Inventory (Aditya Hamka Pratama)

Bertanggung jawab atas keamanan akses pengguna (registrasi dan login) serta pengelolaan identitas (profile) dan
preferensi personal mereka. Selain itu, juga mengelola ketersediaan bahan makanan sisa yang dimiliki pengguna di rumah
untuk nantinya digunakan sebagai input pencarian.

- Community / Personal Reviews (Amelinda Fedora Faragusti)

Section yang memfasilitasi pengguna untuk menilai resep masakan yang sudah mereka coba buat.

- Recipe Discovery & Bookmarks (Risyad Athaya Muhammad)

Melakukan pencarian berdasarkan bahan yang diinput oleh pengguna (atau ada di fridge inventory). Selain itu, juga
dapat menambahkan resep ke beberapa list kategori (_bookmarks_), seperti _favourites_ dan _want to cook_.

- Saved Meals Tracker & History (Ahsan Rifqi Prasetyo)

Melihat porsi makanan yang terselamatkan serta masakan yang sudah berhasil dieksekusi sebelumnya. Daftar riwayat bisa
diubah dan dihapus oleh pengguna.

- Landing Page & Meals Planner (Umar Faiz Rahman)

Menyajikan halaman beranda untuk menyambut pengguna baru dan halaman lain yang membantu pengguna merencanakan makanan
sehari-hari berdasarkan resep yang sudah disimpan.

## Jenis Pengguna

Tamu bisa mencoba Meals Planner selama aplikasi terbuka. Setelah masuk, pengguna dapat menyimpan rencana mingguan di akun Django dan membukanya kembali dari perangkat lain.

## Link Figma

[Rencana Makan di Figma Athaya](https://www.figma.com/design/Xmbc4JFA0lFuRnI7Hdh2Wj/UI-UX-Habisin--Copy-?node-id=2013-1724)

## Daftar Endpoint Django REST Framework — Saved Meals & History (Ahsan Rifqi Prasetyo)

| Method | Endpoint | Deskripsi |
|---|---|---|
| `GET` | `/saved-meals/api/overview/` | Mengambil daftar `saved_meals`, `history_meals`, dan `metrics` (mendukung filter `?q=`, `?time_filter=`, `?calorie_filter=`). |
| `GET` | `/saved-meals/api/metrics/` | Mengambil 5 metrik dampak pengurangan limbah makanan & nutrisi dari seluruh `HISTORY` milik pengguna. |
| `GET`, `POST` | `/saved-meals/api/meals/` | `GET`: daftar meal (`?status=SAVED\|HISTORY`, filter). `POST`: menambah `SAVED` meal manual dengan estimasi nutrisi otomatis via OpenFoodFacts. |
| `GET`, `PATCH`, `DELETE` | `/saved-meals/api/meals/<meal_id>/` | Mengambil detail, memperbarui sebagian (auto-scale nutrisi saat porsi berubah), atau menghapus item meal milik pengguna. |
| `POST` | `/saved-meals/api/meals/from-recipe/<recipe_id>/` | Menambahkan resep dari TheMealDB ke `SAVED` secara idempotent. |
| `POST` | `/saved-meals/api/meals/<meal_id>/complete/` | Memindahkan item `SAVED` ke `HISTORY` (atau mengakumulasi porsi & nutrisi jika resep identik sudah ada di `HISTORY`). |
| `GET` | `/saved-meals/api/history/` | Mengambil daftar masakan berstatus `HISTORY` (mendukung filter) beserta `metrics`. |
| `PATCH`, `DELETE` | `/saved-meals/api/history/<meal_id>/` | Mengedit porsi (auto-scale nutrisi) dan catatan pribadi, atau menghapus entri dari `HISTORY`. |

## ⚙️ How to Run

Kalau Django berjalan di port 8010 di komputer, jalankan perintah berikut dari folder Flutter. Isi `BASE_API_URL` dengan alamat server saja. Setiap modul menambahkan path endpoint sendiri.

```powershell
flutter pub get
dart run build_runner build
flutter run -d chrome --dart-define=BASE_API_URL=http://127.0.0.1:8010
```

Jalankan `build_runner` saat pertama kali mengambil repo dan setelah model JSON Discovery berubah. Untuk pemakaian berikutnya, cukup jalankan perintah `flutter run` di atas.

Di emulator Android, gunakan `http://10.0.2.2:8010` untuk mengakses Django di komputer. Untuk Flutter Web di localhost, jalankan Django lokal dengan konfigurasi development agar browser bisa mengirim token. Aplikasi Android dapat menggunakan alamat PWS melalui variabel yang sama.

Tanpa `BASE_API_URL`, tamu melihat contoh di Meals Planner dan Komentar. Autentikasi dan planner pengguna yang sudah masuk memakai PWS.

Untuk verifikasi analisis statis dan pengujian unit/widget:

```powershell
flutter analyze
flutter test
```

## Menggunakan Meals Planner

Buka **Rencana**, masuk dengan akun Django, lalu pilih tanggal dan slot makan. Cari resep di tab **Cocok dengan kulkas**, pilih satu hasil, lalu tekan **Tambahkan ke** slot tersebut. Pencarian akun mengambil resep dari Django, termasuk yang belum ada di katalog awal. Kalau koneksi terputus, hasil yang cocok dari katalog perangkat tetap ditampilkan.

Untuk memakai bookmark, simpan resep dari tab **Resep** ke salah satu kategori. Buka slot makan di **Rencana**, pilih tab **Bookmark**, lalu pilih dan tambahkan resep tadi. Daftar ini mengambil bookmark dan resep TheMealDB dari Saved Meals milik akun yang sedang masuk.

Setelah Django mengonfirmasi pilihan, kartu menu, progres dari 21 waktu makan, dan daftar bahan ikut diperbarui. Tombol **Perbarui jadwal** mengambil perubahan dari web untuk minggu yang sedang dibuka dan mempertahankan hari yang dipilih. Menu percobaan tamu hanya bertahan selama sesi aplikasi.

<img src="docs/meals-planner-mobile.png" alt="Jadwal Selasa dengan sarapan, makan siang, dan slot makan malam kosong" width="260"> <img src="docs/meals-planner-picker.png" alt="Pemilihan resep untuk makan malam sebelum dikonfirmasi" width="260">

### Endpoint Meals Planner

| Metode | Path Django | Akses | Respons |
| --- | --- | --- | --- |
| GET | `/api/meals-planner/recipes/` | Publik | Objek `recipes` berisi daftar resep dengan `id`, `name`, `ingredients`, dan `image_url`. |
| GET | `/api/meals-planner/saved-recipes/` | Login | Resep TheMealDB dari Saved Meals dan Bookmarks milik akun. Resep yang sama muncul satu kali. |
| GET | `/api/meals-planner/week/?week=YYYY-MM-DD` | Login | Rencana makan mingguan pengguna. Gunakan tanggal Senin atau hilangkan parameter `week` untuk minggu berjalan di zona waktu Jakarta. |
| PUT | `/api/meals-planner/menu/YYYY-MM-DD/{slot}/` | Login | Isi atau ganti resep pada slot tersebut dengan body JSON, misalnya `{"recipe":"mealdb:52772"}`. |
| DELETE | `/api/meals-planner/menu/YYYY-MM-DD/{slot}/` | Login | Hapus menu pada slot tersebut. Kirim permintaan tanpa body. |

Flutter mengambil token dari `POST /api/auth/login/` dan mengirimkannya sebagai `Authorization: Token <token>` ke endpoint pribadi. Nilai `slot` dapat berupa `breakfast`, `lunch`, atau `dinner`. Permintaan PUT dan DELETE yang berhasil mengembalikan rencana mingguan terbaru.

Untuk demo Flutter Web, gunakan [branch utama Django Habisin](https://github.com/pbp-kelompok-f7/Habisin/tree/main). Pasang requirements dan atur `.env` lokal sesuai README Django, lalu jalankan perintah berikut di terminal terpisah.

```sh
python manage.py migrate
python manage.py runserver 127.0.0.1:8010
```

Buka [katalog JSON lokal](http://127.0.0.1:8010/api/meals-planner/recipes/) untuk memeriksa respons. Setelah katalog publik berhasil dimuat, salinannya dapat dibaca saat koneksi putus. Layar memberi tahu saat menampilkan salinan dan menyediakan tombol untuk memuat data terbaru. Jika belum ada salinan, tamu bisa memakai tiga resep contoh. Perubahan menu akun dikonfirmasi oleh Django sebelum tampil sebagai tersimpan.

Untuk menguji sinkronisasi, gunakan satu server Django dan masuk dengan akun yang sama di aplikasi dan web. Tambah satu menu di aplikasi, lalu muat ulang minggu yang sama di web. Ganti atau hapus menu di web dan tekan **Perbarui jadwal** di aplikasi. Untuk demo kelompok, pilih server [PWS Habisin](https://risyad-athaya-habisin.pws.cs.ui.ac.id/meals-planner/) setelah versi backend yang akan didemokan terpasang.

### Sumber dan penggunaan AI untuk Meals Planner

Tampilan planner mengacu pada frame [Rencana Makan](https://www.figma.com/design/Xmbc4JFA0lFuRnI7Hdh2Wj/UI-UX-Habisin--Copy-?node-id=2013-1728), [pemilihan resep](https://www.figma.com/design/Xmbc4JFA0lFuRnI7Hdh2Wj/UI-UX-Habisin--Copy-?node-id=2013-1935), dan [konfirmasi penambahan menu](https://www.figma.com/design/Xmbc4JFA0lFuRnI7Hdh2Wj/UI-UX-Habisin--Copy-?node-id=2013-2087). Data resep dan foto katalog berasal dari [TheMealDB](https://www.themealdb.com/). Logo aplikasi menggunakan aset dari [repositori web Habisin](https://github.com/pbp-kelompok-f7/Habisin/blob/main/static/svg/favicon.svg).

OpenAI Codex digunakan untuk membantu mengimplementasikan tampilan Flutter, konfigurasi alamat API, dan sinkronisasi menu dengan Django, serta menulis dan menjalankan tes. Pengujian mencakup simpan, ganti, hapus, dan pembacaan ulang menu dari akun yang sama.

Salah satu masalah baru terlihat saat pengujian langsung. Tes Flutter dengan respons simulasi bisa lulus meskipun Django menolak token login. Pada pengujian dengan server lokal, permintaan menu mingguan mengembalikan HTTP 403. Perbaikannya ada pada [autentikasi endpoint planner Django](https://github.com/pbp-kelompok-f7/Habisin/pull/72). Alur tambah dari aplikasi, baca di web, ganti dari web, dan baca kembali dari aplikasi kemudian diuji dengan akun yang sama.
