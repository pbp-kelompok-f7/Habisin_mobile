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

Pada website, tamu bisa mencoba Meals Planner selama aplikasi terbuka. Setelah masuk, pengguna dapat menyimpan rencana mingguan di akun Django dan membukanya kembali dari perangkat lain.

Namun, pada aplikasi mobile, pengguna harus log in menggunakan akunnya untuk bisa menggunakan semua fitur di Habisin.

## Link

Figma: https://www.figma.com/design/Xmbc4JFA0lFuRnI7Hdh2Wj/UI-UX-Habisin--Copy-?node-id=15-30&t=pHEBqaq0jxlRnFiP-1

Bitrise: 

Video: https://youtu.be/WExbLTMQiWU

## ⚙️ How to Run

Kalau Django berjalan di port 8010 di komputer, jalankan perintah berikut dari folder Flutter. Isi `BASE_API_URL` dengan alamat server saja. Setiap modul menambahkan path endpoint sendiri.

```powershell
flutter pub get
dart run build_runner build
flutter run -d chrome --dart-define=BASE_API_URL=https://risyad-athaya-habisin.pws.cs.ui.ac.id/
```

Jalankan `build_runner` saat pertama kali mengambil repo dan setelah model JSON Discovery berubah. Untuk pemakaian berikutnya, cukup jalankan perintah `flutter run` di atas.

Di emulator Android, gunakan `http://10.0.2.2:8010` untuk mengakses Django di komputer. Untuk Flutter Web di localhost, jalankan Django lokal dengan konfigurasi development agar browser bisa mengirim token. Aplikasi Android dapat menggunakan alamat PWS melalui variabel yang sama.

Tanpa `BASE_API_URL`, tamu melihat contoh di Meals Planner dan Komentar. Autentikasi dan planner pengguna yang sudah masuk memakai PWS.

Untuk verifikasi analisis statis dan pengujian unit/widget:

```powershell
flutter analyze
flutter test
```

## Daftar Endpoint

Seluruh endpoint Django yang dipakai aplikasi ini. Endpoint dengan akses **Login** membutuhkan header `Authorization: Token <token>` yang didapat dari `POST /api/auth/login/`.

| Method | Endpoint | Modul | Akses | Deskripsi |
|---|---|---|---|---|
| `POST` | `/api/auth/register/` | Authentication | Publik | Mendaftarkan akun baru. |
| `POST` | `/api/auth/login/` | Authentication | Publik | Masuk dan mendapatkan token. |
| `POST` | `/api/auth/logout/` | Authentication | Login | Keluar dan menghapus token. |
| `GET` | `/api/auth/profile/` | Profile | Login | Mengambil data profil pengguna. |
| `PATCH` | `/api/auth/profile/` | Profile | Login | Memperbarui profil, termasuk foto (multipart). |
| `POST` | `/api/auth/change-password/` | Profile | Login | Mengganti password. |
| `GET` | `/api/fridge/items/` | Fridge Inventory | Login | Mengambil semua bahan di fridge, freezer, dan pantry. |
| `POST` | `/api/fridge/items/` | Fridge Inventory | Login | Menambah bahan. |
| `PATCH` | `/api/fridge/items/<item_id>/` | Fridge Inventory | Login | Mengubah jumlah atau tempat penyimpanan bahan. |
| `DELETE` | `/api/fridge/items/<item_id>/` | Fridge Inventory | Login | Menghapus bahan. |
| `GET` | `/api/discovery/recipes/` | Recipe Discovery | Publik | Mencari resep (`?q=`, `?ingredient=` yang bisa diulang, `?page=`). |
| `GET` | `/api/discovery/recipes/<recipe_id>/` | Recipe Discovery | Publik | Mengambil detail resep. |
| `GET` | `/api/bookmarks/categories/` | Bookmarks | Login | Mengambil daftar kategori bookmark. |
| `POST` | `/api/bookmarks/categories/` | Bookmarks | Login | Membuat kategori baru. |
| `PUT` | `/api/bookmarks/categories/<category_id>/` | Bookmarks | Login | Mengganti nama kategori. |
| `DELETE` | `/api/bookmarks/categories/<category_id>/` | Bookmarks | Login | Menghapus kategori. |
| `GET` | `/api/bookmarks/categories/<category_id>/recipes/` | Bookmarks | Login | Mengambil resep dalam kategori (`?page=`). |
| `DELETE` | `/api/bookmarks/categories/<category_id>/recipes/<recipe_id>/` | Bookmarks | Login | Menghapus resep dari kategori. |
| `PUT` | `/api/bookmarks/recipes/<recipe_id>/categories/` | Bookmarks | Login | Mengatur kategori tempat resep disimpan (`category_ids`). |
| `GET` | `/api/comments/recipes/<recipe_id>/` | Community Reviews | Publik | Mengambil komentar sebuah resep. |
| `POST` | `/api/comments/recipes/<recipe_id>/` | Community Reviews | Login | Menambah komentar. |
| `POST` | `/api/comments/<comment_id>/like/` | Community Reviews | Login | Menyukai atau batal menyukai komentar. |
| `DELETE` | `/api/comments/<comment_id>/` | Community Reviews | Login | Menghapus komentar milik pengguna. |
| `GET` | `/saved-meals/api/overview/` | Saved Meals | Login | Mengambil `saved_meals`, `history_meals`, dan `metrics` (`?q=`, `?time_filter=`, `?calorie_filter=`). |
| `POST` | `/saved-meals/api/meals/` | Saved Meals | Login | Menambah saved meal manual. |
| `POST` | `/saved-meals/api/meals/from-recipe/<recipe_id>/` | Saved Meals | Login | Menambahkan resep TheMealDB ke saved meals. |
| `POST` | `/saved-meals/api/meals/<meal_id>/complete/` | Saved Meals | Login | Menandai saved meal sudah dimasak dan memindahkannya ke history. |
| `DELETE` | `/saved-meals/api/meals/<meal_id>/` | Saved Meals | Login | Menghapus saved meal. |
| `PATCH` | `/saved-meals/api/history/<meal_id>/` | Saved Meals | Login | Mengubah porsi atau catatan entri history. |
| `DELETE` | `/saved-meals/api/history/<meal_id>/` | Saved Meals | Login | Menghapus entri history. |
| `GET` | `/api/meals-planner/recipes/` | Meals Planner | Publik | Mengambil katalog resep planner. |
| `GET` | `/api/meals-planner/saved-recipes/` | Meals Planner | Login | Mengambil resep dari Saved Meals dan Bookmarks milik akun. |
| `GET` | `/api/meals-planner/week/` | Meals Planner | Login | Mengambil rencana mingguan (`?week=YYYY-MM-DD`, tanggal Senin). |
| `PUT` | `/api/meals-planner/menu/<YYYY-MM-DD>/<slot>/` | Meals Planner | Login | Mengisi atau mengganti menu pada slot `breakfast`, `lunch`, atau `dinner`. |
| `DELETE` | `/api/meals-planner/menu/<YYYY-MM-DD>/<slot>/` | Meals Planner | Login | Menghapus menu pada slot tersebut. |

## Sumber dan penggunaan AI

Tampilan planner mengacu pada frame [Rencana Makan](https://www.figma.com/design/Xmbc4JFA0lFuRnI7Hdh2Wj/UI-UX-Habisin--Copy-?node-id=2013-1728), [pemilihan resep](https://www.figma.com/design/Xmbc4JFA0lFuRnI7Hdh2Wj/UI-UX-Habisin--Copy-?node-id=2013-1935), dan [konfirmasi penambahan menu](https://www.figma.com/design/Xmbc4JFA0lFuRnI7Hdh2Wj/UI-UX-Habisin--Copy-?node-id=2013-2087). Data resep dan foto katalog berasal dari [TheMealDB](https://www.themealdb.com/). Logo aplikasi menggunakan aset dari [repositori web Habisin](https://github.com/pbp-kelompok-f7/Habisin/blob/main/static/svg/favicon.svg).

OpenAI Codex digunakan untuk membantu mengimplementasikan tampilan Flutter, konfigurasi alamat API, dan sinkronisasi menu dengan Django, serta menulis dan menjalankan tes. Pengujian mencakup simpan, ganti, hapus, dan pembacaan ulang menu dari akun yang sama.

Salah satu masalah baru terlihat saat pengujian langsung. Tes Flutter dengan respons simulasi bisa lulus meskipun Django menolak token login. Pada pengujian dengan server lokal, permintaan menu mingguan mengembalikan HTTP 403. Perbaikannya ada pada [autentikasi endpoint planner Django](https://github.com/pbp-kelompok-f7/Habisin/pull/72). Alur tambah dari aplikasi, baca di web, ganti dari web, dan baca kembali dari aplikasi kemudian diuji dengan akun yang sama.
