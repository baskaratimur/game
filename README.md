# The Last Light · Web Multiplayer Prototype

FPS hutan malam untuk 1–4 manusia. Mainkan arena yang sama lewat browser desktop atau Godot 4.7.2. Satu proses Node.js melayani HTTP dan WebSocket JSON. Server menentukan pergerakan, tembakan, monster, bantuan dan hasil. Tidak perlu akun.

**Status build.** Kode dan preset tersedia. Hasil Web belum disertakan karena mesin pengembangan belum memiliki template ekspor. Ikuti [langkah Windows, GitHub dan Render](DEPLOYMENT.md) sebelum membagikan URL. Halaman `index.html` di akar direktori adalah game sepeda lama dan tidak dilayani server ini.

## Menjalankan

Dari direktori yang memuat package.json di PowerShell, dengan Node.js 22 atau 24 dan Godot Standard beserta template Web yang cocok

```powershell
npm.cmd ci --include=dev
npm.cmd run build
.\scripts\export.ps1
npm.cmd start
```

Buka [localhost port 3000](http://localhost:3000). Tanpa ekspor, server tetap dapat dipakai oleh editor atau **TheLastLight/Mainkan.cmd**. Pilih **Arena lokal / Tahap 1** untuk sesi offline lama. [Panduan lokal](TheLastLight/README.md).

Buat room, bagikan kode, tunggu peserta siap, kemudian tekan Start Game. Solo online tetap membutuhkan backend. Setiap pemain mendapat dua Si Akar dalam jumlah total tim secara default. Tembak tiga kali tepat sasaran. Setelah semua musuh mati, berdiri bersama tanpa terhalang pagar dalam jarak 5 m. Jangan menembak teman.

| Tombol | Fungsi online |
|---|---|
| Klik pertama / Esc | Kunci atau lepas mouse. Simulasi terus berjalan |
| WASD / mouse | Gerak dan bidik |
| Shift / Ctrl | Lari dan merunduk |
| Klik kiri / R | Tembak dan isi ulang |
| F | Senter |
| Tahan Q atau E, lalu lepas | Pratinjau dan semprot panah dalam 2 m |
| Tahan X | Bantu teman selama 5 detik dalam 2 m |
| H | Panel kontrol |

## Struktur

- `TheLastLight/main.tscn` dan `online/` mengatur menu, peer WebSocket, ronde dan visual karakter jarak jauh. AI lokal hanya hidup dalam `arena.tscn`.
- `TheLastLight/world/online.json` menyimpan geometri, spawn dan rute. Server dan Godot membaca berkas yang sama.
- `server/server.ts` menangani HTTP, /health, upgrade /ws dan heartbeat. `rooms.ts` mengatur sesi. `game.ts`, `player.ts`, `maze.ts`, `monster.ts` dan `config.ts` menangani simulasi.
- `tests/` berisi pengujian Node dan generator rekaman. `TheLastLight/tests/` berisi tes Godot.
- `web/` berisi hasil ekspor yang harus di-commit. `dist/` dibangun ulang di server. `scripts/` berisi alat PowerShell dan pemeriksa hasil ekspor.
- [GDD v0.4](THE_LAST_LIGHT.md) membedakan lingkup saat ini dan fitur masa depan.

## Pengujian

```powershell
npm.cmd test
node tests/replay.cjs
& "$HOME\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --path TheLastLight --script res://tests/replay.gd
```

Tes Node mengharapkan nilai bawaan di .env. Secara default tes memakai TCP lokal dan port sementara. Untuk runner Windows yang menolak TCP loopback, set `$env:TEST_PIPE='1'` sebelum tes. Mode ini memakai HTTP Upgrade dan klien ws melalui named pipe. Server produksi selalu memakai TCP. Pengujian integrasi menggunakan penempatan deterministik di proses server untuk skenario pertempuran. Tidak ada perintah debug di jaringan. Tes MIME memakai berkas uji sementara. Replay merender paket dari logika server, tanpa koneksi langsung, serta menulis menu.png, lobby.png, online.png, dan summary.png di akar. Pengujian ini tidak memverifikasi browser. Lihat langkah uji dua browser di panduan deployment.

## Batas versi ini

- Satu instance, semua sesi di RAM. Pemain yang terputus dikeluarkan. Tidak ada pemulihan pertandingan setelah restart.
- Gerakan menunggu state server dengan interpolasi. Latensi tinggi dapat terasa saat berjalan dan membidik. Belum ada kompensasi lag.
- Peta tetap dengan dua sisi terhubung. Model dan audio prosedural. Belum ada bot, The Mimic, generator labirin, suara pemain, kontrol ponsel, penyimpanan persisten atau autentikasi.
- [Tampilan menu](menu.png) · [Lobi](lobby.png) · [Replay arena](online.png) · [Hasil](summary.png)
