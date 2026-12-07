# Catatan: Kecepatan Pengiriman Penugasan

Untuk: PM dan tim backend
Topik: berapa lama penugasan sampai ke Watch/HP teknisi, dan cara mengurangi detik yang hilang

## Ringkasan

* Saat koneksi Watch/HP normal, penugasan **sampai dalam kurang dari 1 detik**. Tidak ada antrean atau jeda dari aplikasi.
* Detik hanya bisa hilang saat koneksi Wi-Fi **putus diam-diam** (misalnya teknisi masuk ke area tanpa sinyal) atau perangkat mati. Teknologi apa pun (FCM, ntfy, dan lainnya) tidak bisa mengirim ke perangkat yang tidak punya jaringan.
* Yang bisa kita perbaiki: **seberapa cepat koneksi mati terdeteksi**, dan **seberapa cepat penugasan dialihkan** ke teknisi lain.
* Perbaikan terbesar ada di **backend**: alihkan penugasan dalam 3-5 detik jika perangkat tidak mengirim tanda terima. Aplikasi sudah mengirim tanda terima tersebut.

## Kapan detik bisa hilang

| Situasi | Waktu yang hilang saat ini | Cara mengurangi | Pihak |
| --- | --- | --- | --- |
| Koneksi normal | kurang dari 1 detik | tidak perlu | - |
| Wi-Fi putus dan Android mengetahuinya (sinyal hilang, Wi-Fi dimatikan) | aplikasi langsung menyambung ulang saat jaringan kembali (percobaan pertama setelah 1 detik) | sudah berjalan | aplikasi |
| Wi-Fi putus diam-diam | baru terdeteksi setelah hingga **±45 detik** (ping 25 detik + batas tunggu 20 detik) | ping lebih sering, misalnya tiap 10 detik dengan batas tunggu 5 detik, sehingga terdeteksi dalam **±15 detik** | backend (pengaturan) |
| Penugasan terkirim ke perangkat yang mati atau di luar jangkauan | penugasan menunggu tolak otomatis di **65 detik** sebelum ke teknisi berikutnya | alihkan cepat jika tidak ada tanda terima dalam **3-5 detik** | backend (logika) |

Penugasan yang terlewat karena koneksi putus tidak hilang begitu saja. Saat aplikasi tersambung kembali, aplikasi mengambil status terbaru dari server: jika waktu 60 detik masih berjalan, popup muncul dengan sisa waktunya; jika sudah lewat, aplikasi menampilkan penjelasan "Perangkat tidak terhubung saat penugasan masuk".

## Usulan

### 1. Pengalihan cepat berdasarkan tanda terima (prioritas utama, backend)

Saat penugasan diterima, aplikasi Watch dan HP langsung mengirim `work-order:ack` lewat socket. Saat ini backend hanya memakainya untuk mengubah status menjadi `READ`.

Usulan: jika dalam **3-5 detik** tidak ada `work-order:ack` dari perangkat mana pun milik teknisi tersebut, backend menganggap penugasan tidak sampai dan langsung mengalihkannya ke teknisi berikutnya, tanpa menunggu 65 detik.

* Dampak: perangkat yang mati atau di luar jangkauan hanya membuang **±5 detik**, bukan 65 detik.
* Tidak bergantung pada pengaturan ping.
* Aplikasi tidak perlu diubah. Jika tanda terima datang terlambat setelah penugasan dialihkan, backend mengirim `work-order:updated` dan aplikasi menutup popup. Jawaban `409 "already answered"` sudah ditangani dengan tenang oleh aplikasi.
* Hal yang perlu diputuskan backend: apakah teknisi pertama dianggap Unavailable (seperti tolak otomatis) atau tetap Available, dan berapa batas waktu tepatnya.

### 2. Ping socket lebih sering (backend, pengaturan)

Pengaturan Socket.IO saat ini di server dev: `pingInterval` 25000 ms, `pingTimeout` 20000 ms (nilai bawaan).

Usulan awal: `pingInterval` **10000 ms**, `pingTimeout` **5000 ms**. Koneksi mati terdeteksi dalam ±15 detik, bukan ±45 detik.

* Ini hanya pengaturan server; aplikasi tidak perlu rilis baru.
* Konsekuensi: baterai Watch sedikit lebih boros karena radio Wi-Fi lebih sering aktif. Perlu diukur (poin 4).
* Catatan: ping **tidak** memperlambat pengiriman penugasan. Ping hanya untuk memeriksa apakah koneksi masih hidup.

### 3. Cakupan Wi-Fi di area kerja (tim infrastruktur)

Area tanpa sinyal adalah penyebab utama penugasan tidak sampai tepat waktu. Hanya cakupan Wi-Fi yang lebih baik yang bisa menghilangkannya. Usulan: petakan area yang sering putus (log aplikasi mencatat setiap koneksi putus dan tersambung kembali).

### 4. Ukur di perangkat asli sebelum menetapkan angka

Uji satu shift penuh di Newland WD1 II dengan pengaturan baru, lalu catat: pemakaian baterai, jumlah penugasan terlewat, berapa kali koneksi putus per jam, dan waktu dari backend mengirim sampai popup muncul. Tabel dan perintah `adb` ada di `docs/DELIVERY.md`.

## Perubahan di aplikasi

Tidak ada perubahan yang diperlukan untuk usulan 1 dan 2:

* Aplikasi sudah mengirim `work-order:ack` begitu penugasan diterima.
* Aplikasi mengikuti pengaturan ping dari server.
* Aplikasi tidak mencoba menyambung saat tidak ada jaringan (hemat baterai) dan langsung menyambung saat jaringan kembali.

## Pertanyaan untuk backend

1. Apakah pengalihan berdasarkan tanda terima (3-5 detik) bisa dibuat? Berapa batas waktu yang disepakati?
2. Setelah pengalihan cepat, status teknisi pertama menjadi Unavailable atau tetap Available?
3. Apakah `pingInterval` dan `pingTimeout` bisa diubah di server dev untuk pengujian, lalu di production setelah diukur?
