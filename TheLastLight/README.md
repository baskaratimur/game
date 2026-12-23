# The Last Light · Arena lokal tahap 1.1

Main scene kini membuka menu multipemain. Untuk mengikuti panduan lokal ini, klik **Arena lokal / Tahap 1** di menu desktop atau buka `arena.tscn` dan tekan F6. Panduan Web dan server ada di [README utama](../README.md) dan [DEPLOYMENT.md](../DEPLOYMENT.md).

Arena FPS lokal untuk Windows, diuji dengan Godot 4.7.2 Standard (GDScript). Semua model, bahan, dan suara dibuat secara prosedural. Tidak perlu mengunduh aset.

## Main

Klik dua kali **Mainkan.cmd**. Peluncur mencari Godot 4.7.2 di folder Downloads komputer ini, lalu godot.exe di PATH. Alternatifnya, impor **project.godot** di Godot dan tekan **F5**. Klik jendela game agar keyboard dan mouse masuk ke game.

| Input | Aksi |
|---|---|
| WASD dan mouse | Bergerak dan membidik |
| Shift / Ctrl | Berlari / merunduk dan melangkah senyap |
| F | Senter putih, jangkauan 10 m |
| Klik kiri | Satu tembakan per klik |
| R | Isi ulang 5 peluru dalam 2,5 detik, cadangan tanpa batas |
| Tahan Q / E | Pratinjau panah kiri / kanan pada pagar dalam 2 m. Lepas untuk menyemprot. Arahkan ke luar jangkauan untuk membatalkan. |
| Esc | Jeda dan lepas mouse, tekan lagi untuk lanjut |
| H | Sembunyikan atau tampilkan panel kontrol tanpa menjeda permainan |
| F5 | Mulai ulang arena dari awal, termasuk saat jeda atau tumbang |

## Coba dua pendekatan

1. **Bersembunyi.** Segera matikan senter. Jalan lurus melewati papan P1-Jeruk-01, lalu geser kanan ke celah pertama. Setelah masuk, merunduk dan maju sedikit ke balik sudut pagar. Diam dan dengarkan langkah yang melintas. Coba lagi dengan senter mengarah keluar dari mulut celah. Jika terlihat saat masuk, Si Akar masih memeriksa posisi terakhir.
2. **Melawan.** Nyalakan senter, tunggu sampai wajah pucat terlihat lalu bidik tengah tubuh. Tanda × berarti kena. Ikuti gerak menghindarnya dan tembak lagi. Tiga hit merobohkannya. Jika terdengar geraman, segera mundur atau tembak untuk memutus serangan. Tiga pukulan membuat pemain tergeletak.

Gunakan headphone untuk menilai arah suara. Arena berakhir setelah pemain atau Si Akar tumbang. Peta uji tetap dengan satu monster di salah satu dari tiga posisi awal. Bot, pertandingan solo lengkap dan jaringan berada di luar tahap ini.

## Struktur

- `arena.tscn` dan `match.gd` merangkai arena dan menangani sinyal tembakan, suara, tanda, serta hasil sesi lokal.
- `rules.gd` menyimpan parameter permainan. `actors/` memisahkan simulasi pemain dan AI dari model FPS dan tubuh monster.
- `world/` membangun pagar, lintasan, pencahayaan, titik navigasi, dan collider. `audio/` membuat efek suara. `ui/` menyediakan HUD.

## Uji ulang

Dari PowerShell di folder TheLastLight, dengan Godot versi console di lokasi instalasi saat ini, jalankan

```powershell
$godot = "$HOME\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
& $godot --headless --path . --fixed-fps 60 --script res://tests/arena_test.gd
& $godot --headless --path . --fixed-fps 60 --script res://tests/play_test.gd
& $godot --headless --path . --fixed-fps 60 --script res://tests/feign_test.gd
```

Ketiga skrip mengembalikan kode keluar 1 bila ada pemeriksaan gagal. Untuk menangkap lima tampilan dengan renderer asli, jalankan `& $godot --path . --audio-driver Dummy --script res://tests/capture.gd`. Skrip ini menempatkan kamera pada posisi uji dan menulis ulang spawn.png, root.png, dark.png, prone.png serta spray.png di folder induk proyek.
