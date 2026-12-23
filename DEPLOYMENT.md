# The Last Light · Windows PowerShell, GitHub dan Render

Satu Node Web Service menangani halaman Godot, file pendukung, HTTP health check dan upgrade WebSocket. Render membangun TypeScript. Ekspor Godot dibuat di Windows lalu dikirim ke repository bersama source. **Selesaikan langkah 3 dan pastikan pemeriksaan ekspor lolos sebelum melakukan push.** Saat pengembangan ini folder template kosong, sehingga belum ada build Web siap unggah.

## 1. Siapkan software

Pasang [Node.js](https://nodejs.org/en/download) 22.x atau 24.x, [Git for Windows](https://git-scm.com/download/win), [Godot Standard](https://godotengine.org/download/archive/) versi 4.7.2 yang dipakai proyek, serta Chrome dan Edge desktop. Pilih Godot Standard untuk GDScript. Siapkan akun GitHub dan Render. Teman yang bermain cukup memakai browser saat URL publik sudah tersedia.

Buka PowerShell di folder proyek. Contoh berikut menggunakan lokasi komputer pengembang.

```powershell
Set-Location "$HOME\game-ai"
node --version
npm.cmd --version
git --version
$env:GODOT_BIN = "$HOME\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
& $env:GODOT_BIN --version
npm.cmd ci --include=dev
```

Sesuaikan GODOT_BIN jika lokasi berbeda. Gunakan executable console agar PowerShell menunggu proses Godot selesai. Variabel ini berlaku di sesi terminal tersebut. Semua perintah selanjutnya dijalankan di direktori yang berisi package.json. Jika membuka terminal baru, ulangi Set-Location dan pengaturan GODOT_BIN.

## 2. Pasang Godot Web Export Templates

1. Di Project Manager pilih Import, buka `TheLastLight\project.godot`, lalu Edit.
2. Di editor pilih **Editor → Manage Export Templates**. Pilih Web dan instal template yang tersedia untuk versi editor yang sedang dipakai. Jika editor menawarkan satu paket lengkap, unduh dan pasang paket itu.
3. Jika unduhan dari editor gagal, unduh berkas Export Templates berformat TPZ dari halaman rilis Godot yang cocok. Gunakan opsi instal dari berkas TPZ dalam dialog yang sama. Jangan mencampur template dan editor berbeda versi.
4. Untuk Godot 4.7.2 edisi resmi di Windows, periksa folder berikut.

```powershell
Get-ChildItem "$env:APPDATA\Godot\export_templates\4.7.2.stable\web_nothreads*.zip"
```

Preset membutuhkan varian **web_nothreads_release.zip** untuk rilis dan **web_nothreads_debug.zip** untuk debug. Jangan mengekstrak ZIP Web ke dalam folder game. Lihat [panduan template Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html).

## 3. Ekspor HTML5 / Web

Preset **Web** sudah ada di `TheLastLight/export_presets.cfg`. Pertahankan Compatibility, WebGL 2.0, Thread Support mati, Extensions mati dan nama **index.html**. Preset menyertakan world/online.json. Tujuan ekspor adalah `game-ai\web\index.html`.

```powershell
.\scripts\export.ps1 -Godot $env:GODOT_BIN
npm.cmd run verify:web
Get-ChildItem .\web
```

Jika kebijakan PowerShell menolak berkas .ps1, jalankan langsung perintah berikut. Tidak perlu mengubah kebijakan Windows.

```powershell
New-Item -ItemType Directory -Force -Path .\web | Out-Null
& $env:GODOT_BIN --headless --path TheLastLight --import
if ($LASTEXITCODE -ne 0) { throw "Import gagal" }
& $env:GODOT_BIN --headless --path TheLastLight --export-release Web "$PWD\web\index.html"
if ($LASTEXITCODE -ne 0) { throw "Ekspor gagal" }
npm.cmd run verify:web
```

Alternatif GUI melalui **Project → Export → Web → Export Project**. Matikan Export With Debug lalu pilih folder web di akar repository. Jangan menimpa `index.html` game lama yang berada satu tingkat di atas web. Pastikan ada index.html, index.js, index.wasm dan index.pck. Simpan juga setiap file tambahan yang dihasilkan. Pemeriksa menguji berkas dasar dan header WASM, bukan keberhasilan render browser. [Dokumentasi Godot Web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html).

## 4. Jalankan backend lokal

```powershell
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
npm.cmd run build
npm.cmd test
npm.cmd start
```

Untuk instalasi, kompilasi dan ekspor sekaligus, tersedia `.\scripts\build.ps1 -Godot $env:GODOT_BIN`. Tambahkan `-SkipExport` jika hanya ingin menguji editor. Skrip ini menjalankan npm ci, jadi gunakan saat tersedia akses ke registry atau cache. Berhentikan server menggunakan Ctrl+C. Backend membaca .env pada startup. Jalankan ulang setelah mengubah konfigurasi.

Terminal kedua dapat memeriksa server dengan

```powershell
Invoke-RestMethod http://localhost:3000/health
```

Target hasil adalah ok bernilai true, web bernilai true, hz bernilai 20. Jika web bernilai false, server tetap bisa diuji dari Godot melalui F5. Saat itu URL utama bisa mengembalikan 503. Klien desktop secara default memakai HTTP 127.0.0.1 port 3000 sebagai asal. Untuk target lain, atur `$env:TLL_ORIGIN='http://192.168.1.20:3000'` di terminal yang menjalankan Mainkan.cmd. Browser selalu mengikuti asal halaman.

## 5. Buka game lewat localhost

Buka [http://localhost:3000](http://localhost:3000) di browser. Tunggu loading selesai, klik halaman, periksa suara dan status Online. Pilih Settings untuk volume, sensitivitas dan fullscreen. Masukkan nickname dan pilih Create Room. Host bisa langsung memulai sendirian untuk menguji dua Si Akar. Klik area game setelah hitung mundur untuk mengunci mouse. Esc melepaskan mouse dan bisa juga keluar dari fullscreen. Klik lagi untuk bermain. Pertandingan tetap berjalan.

Jangan membuka HTML melalui file explorer atau memakai port pratinjau editor Web. Halaman perlu terhubung ke server HTTP dan /ws yang sama.

## 6. Tes dua browser

1. Gunakan Chrome untuk host dan Edge untuk tamu. Letakkan kedua jendela berdampingan agar tab tidak lama ditangguhkan. Buka alamat yang sama.
2. Buat room sebagai Raka. Klik **Copy Invite Link** dan buka di Edge. Pastikan enam karakter kode terisi. Gunakan nickname Dian dan klik Join Room.
3. Pastikan daftar 2/4 dan indikator host cocok. Coba nickname sama dari jendela privat untuk memeriksa penolakan.
4. Klik Ready pada tamu, kemudian Start Game di host. Periksa hitung mundur lima detik. Dua pemain mendapat empat Si Akar. Kedua pemain mulai terpisah.
5. Ikuti lorong panjang dari kedua sisi hingga belokan yang mengarah ke lorong penghubung. Periksa gerak, senter, bidikan, suara, pilok, pengisian magasin dan monster pada kedua layar. Tiga peluru teman membuat pemain tergeletak. Dekati dalam 2 m dan tahan X 5 detik tanpa pagar. Ulangi dengan melepas X lebih awal.
6. Uji hasil kalah dan menang. Untuk menang, habisi semua Si Akar lalu kumpulkan semua pemain yang berdiri dalam radius antarpasangan 5 m tanpa pagar. Bandingkan statistik. **Back to Lobby** kembali ke lobi untuk kelompok. **Play Again** menyiapkan rematch, langsung menghitung mundur jika sendirian. Pada sesi grup, lakukan Ready kembali dan host menekan Start Game.
7. Di lobi, keluarkan host untuk memeriksa perpindahan host. Setelah peserta terakhir keluar, kode lama harus ditolak. F5 pada browser memuat ulang halaman dan mengakhiri sesi klien.

## 7. Uji melalui LAN

Komputer host menjalankan npm start. Cari alamat IPv4 adaptor Wi-Fi atau Ethernet aktif dengan `ipconfig`. Misalnya 192.168.1.20. Gunakan `http://192.168.1.20:3000` dari kedua perangkat dalam jaringan privat yang sama. Sesuaikan angka dengan alamat host. Uji /health dari perangkat kedua dahulu. Jika muncul dialog Windows Firewall, izinkan Node hanya untuk jaringan privat yang diperlukan. Jangan membuka port router untuk pengujian ini.

Alamat localhost di perangkat teman menunjuk ke perangkat teman sendiri. Buka game melalui IP LAN di host juga agar tautan undangannya tepat. Clipboard dapat dibatasi oleh browser pada HTTP LAN. Salin kode enam karakter secara manual bila diperlukan.

## 8. Buat repository GitHub

Masuk ke GitHub, pilih **New repository**, beri nama misalnya the-last-light, dan pilih visibilitas. Repository privat dapat dipakai jika Render mendapat akses. Buat repository kosong tanpa file awal untuk memudahkan push pertama. Proses ini dilakukan sendiri oleh pemilik akun. Tidak ada akun atau kredensial yang disimpan dalam game.

## 9. Kirim source dan ekspor ke GitHub

Pastikan berada di game-ai. Jalankan perintah berikut hanya ketika siap menerbitkan isi proyek. Jika sudah ada repository Git, periksa `git status` dan `git remote -v` dahulu. Lewati git init atau penambahan origin bila sudah ada.

```powershell
npm.cmd run build:render
if ($LASTEXITCODE -ne 0) { throw "Perbaiki build sebelum push" }
git init
git add .gitignore .env.example package.json package-lock.json tsconfig.json render.yaml
git add README.md DEPLOYMENT.md THE_LAST_LIGHT.md server scripts tests TheLastLight web
git add menu.png lobby.png online.png summary.png
git status --short
git ls-files web
```

Periksa bahwa seluruh berkas ekspor ada dalam daftar. Jangan kirim .env, .local, .godot, node_modules atau dist. Jika empat gambar pratinjau belum tersedia, lewati baris git add gambar atau hasilkan dahulu melalui tes replay di README. Setelah meninjau berkas, ganti `NAMA_AKUN` dan nama repository sesuai milik Anda.

```powershell
git commit -m "Web multiplayer prototype"
git branch -M main
git remote add origin https://github.com/NAMA_AKUN/the-last-light.git
git push -u origin main
```

Gunakan login resmi GitHub jika diminta. Jangan menaruh token di URL. Lihat [panduan GitHub untuk proyek lokal](https://docs.github.com/en/migrations/importing-source-code/using-the-command-line-to-import-source-code/adding-locally-hosted-code-to-github).

## 10. Buat Web Service di Render

Masuk ke dashboard Render. Untuk konfigurasi manual pilih **New → Web Service**. Pilih jenis Web Service agar proses Node menerima HTTP dan WebSocket. Alternatifnya, pilih **New → Blueprint** untuk memakai render.yaml dari repository. Gunakan satu cara saja supaya tidak membuat dua layanan.

## 11. Hubungkan GitHub

Pilih penyedia GitHub, izinkan akses Render ke repository game, lalu pilih repository dan branch main. Pada Blueprint, periksa layanan yang terdeteksi lalu konfirmasi setelah semua konfigurasi benar. Pada pembuatan manual, beri nama layanan yang tersedia, pilih region dekat pemain, runtime Node dan biarkan Root Directory kosong. Folder kerja harus memuat package.json, web dan TheLastLight.

## 12. Perintah build dan start

| Pengaturan | Nilai |
|---|---|
| Build Command | `npm ci --include=dev && npm run build:render` |
| Start Command | `npm start` |
| Health Check Path | `/health` |
| Instance | 1 |
| Plan | Free jika tersedia |

Paket TypeScript ada dalam devDependencies. Build menghasilkan dist/server.js dan memeriksa ekspor. Render tidak menjalankan editor Godot. Pilih satu instance selama room berada dalam RAM. Pindah instance, restart atau redeploy menghapus sesi. Paket gratis dapat tidur setelah 15 menit tanpa trafik masuk dan memerlukan waktu saat bangun. Perhatikan kuota bandwidth, terutama untuk WASM. Cek [batas paket gratis](https://render.com/docs/free) dan [konfigurasi Web Service](https://render.com/docs/web-services).

## 13. Environment variables

| Nama | Nilai awal | Pemakaian |
|---|---|---|
| NODE_VERSION | 22 | Render memakai Node 22.x |
| PORT | otomatis dari Render | Server membaca process.env.PORT dan bind 0.0.0.0. Nilai lokal bawaan 3000 |
| TICK_RATE | 20 | Bilangan bulat 10–40. Klien menerima tick rate pada handshake |
| MONSTERS | 2,4,6,8 | Empat nilai 1–8 untuk 1 hingga 4 manusia |

Jangan menambahkan PORT lokal jika Render sudah menyediakannya. Tidak diperlukan URL socket di build Web, rahasia autentikasi ataupun database. Browser memilih ws untuk HTTP dan wss untuk HTTPS berdasarkan lokasi halaman.

## 14. Pastikan ekspor tersedia pada server

Periksa isi folder web melalui GitHub sebelum deploy. File perlu berada langsung di web, bukan di dalam ZIP atau subfolder hasil unzip. Jangan memakai pointer Git LFS sebagai pengganti WASM. Bila berkas terlalu besar untuk Git biasa, kurangi ukuran aset dan ekspor ulang. Pastikan `npm.cmd run verify:web` berhasil dan commit terbaru memuat file aktual. Jangan memilih folder TheLastLight sebagai Root Directory. `TheLastLight/world/online.json` juga dibaca langsung oleh server saat proses dimulai.

## 15. Dapatkan URL publik

Pilih Create Web Service atau terapkan Blueprint. Periksa log build, proses Node mendengarkan port Render, dan status Live. Salin URL HTTPS yang ditampilkan pada dashboard, misalnya `https://nama-game.onrender.com`. Periksa `https://nama-game.onrender.com/health` dan halaman utama. Di DevTools → Network → WS, koneksi ke `wss://nama-game.onrender.com/ws` seharusnya menerima HTTP 101 dan paket hello. Tidak ada port socket kedua. Lihat [panduan WebSocket Render](https://render.com/docs/websocket).

## 16. Undang teman

Buat room dari URL publik, bukan localhost. Gunakan Copy Invite Link untuk mendapatkan tautan seperti `https://nama-game.onrender.com/?room=AB12CD`. Teman mengisi nama unik dan memilih Join Room sebelum countdown dimulai. Alternatifnya kirim URL utama dan kode dari Copy Room Code. Bagikan hanya kepada orang yang ingin diundang. Kode room bukan autentikasi.

## 17. Update dan redeploy

Setelah mengubah GDScript, scene, preset atau layout, ekspor ulang lalu commit seluruh folder web. Untuk perubahan backend saja, pertahankan hasil Web yang masih kompatibel. Jika protokol berubah, perbarui klien dan server bersama.

```powershell
.\scripts\export.ps1 -Godot $env:GODOT_BIN
npm.cmd test
npm.cmd run build:render
git add TheLastLight server web scripts tests README.md DEPLOYMENT.md THE_LAST_LIGHT.md
git status --short
```

Periksa hasil tes dan tambahkan juga konfigurasi atau lockfile jika berubah. Setelah siap, jalankan git commit dan git push. Render dapat melakukan auto deploy pada push, atau pilih Manual Deploy untuk commit terbaru. Beri tahu pemain sebelum redeploy. Muat ulang browser, cek health dan buat room baru.

## 18. Troubleshooting

| Gejala | Pemeriksaan dan solusi |
|---|---|
| 503 / Web export belum tersedia | Periksa web/index.html dan hasil verify:web. Jalankan dari akar repository. |
| Export template missing | Cocokkan versi dan edisi editor, lalu pasang template Web tanpa thread. Pastikan APPDATA yang dipakai terminal sama dengan editor. |
| npm.ps1 atau skrip diblokir | Gunakan npm.cmd dan perintah manual langkah 3. |
| WebSocket gagal atau langsung ditutup | Periksa /health, WS /ws, koneksi jaringan dan log. HTTPS harus memakai wss. Koneksi lama yang tidak merespons heartbeat atau pesan biner, rusak, terlalu besar atau terlalu cepat dapat ditutup. Klik Reconnect dan buat atau gabung room yang masih terbuka. |
| MIME WASM salah / CompileError | Di Network pastikan index.wasm berstatus 200 dengan Content-Type application/wasm. Bila respons berupa HTML, 404, pointer LFS atau cache lama, perbaiki web/ lalu ekspor ulang. |
| Audio diam | Klik halaman, cek tab tidak di-mute, volume Settings, perangkat output dan izin audio. Uji ulang pada tab aktif. |
| Stuck loading | Bangunkan layanan lewat /health, lalu cek status index.js, index.pck, index.wasm dan berkas tambahan. Coba hard reload Ctrl+Shift+R. Periksa Console untuk masalah WebGL atau ketidakcocokan versi JS dan WASM. |
| WebGL 2.0 tidak tersedia / layar hitam | Perbarui Chrome atau Edge, aktifkan akselerasi grafis bila didukung, restart browser dan cek chrome://gpu atau edge://gpu. Gunakan desktop dengan GPU dan driver yang mendukung WebGL 2.0. |
| Permintaan SharedArrayBuffer | Pastikan Thread Support mati dan semua hasil ekspor terbaru sudah terganti. Preset ini dirancang untuk single-thread. |
| Mouse atau fullscreen ditolak | Gunakan klik langsung di halaman utama, buka Settings untuk fullscreen dan klik arena lagi setelah Esc. Hindari iframe yang membatasi pointer lock. |
| Gerakan terlambat | Gunakan region dekat pemain dan koneksi stabil. Server memutuskan posisi, sehingga round-trip time memengaruhi respons. |
| LAN gagal / EACCES | Periksa IP dan izin jaringan privat. Pada runner Windows terbatas, tes protokol dapat memakai TEST_PIPE=1. Ini tidak membuktikan TCP atau browser berfungsi. |
| Room hilang | Instance mungkin restart atau semua peserta sudah keluar. Room tidak disimpan ke disk. |
