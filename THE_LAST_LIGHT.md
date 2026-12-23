# The Last Light — Labirin Hutan

Dokumen desain game dan panduan implementasi untuk Codex · v0.4 · Judul sementara

## Prioritas aktif — Web Multiplayer Prototype

Keputusan v0.4 ini mendahului urutan tahap dan tabel target lama selama pengujian Web. Bagian 2–9 tetap mencatat tujuan jangka panjang. Arena lokal tahap 1.1 tetap tersedia melalui `arena.tscn`. Main scene baru `main.tscn` memakai lingkungan, tangan FPS, HUD, audio dan model Si Akar tahap 1.1.

| Manusia | Si Akar | Bot | The Mimic |
|---|---:|---:|---:|
| 1 | 2 | 0 | 0 |
| 2 | 4 | 0 | 0 |
| 3 | 6 | 0 | 0 |
| 4 | 8 | 0 | 0 |

**Alur bermain.** Browser desktop Chrome atau Edge menjalankan Godot 4 WebGL 2.0 Compatibility tanpa thread. Satu server Node.js melayani ekspor Web, `/health` dan WebSocket JSON di `/ws`. Sesi disimpan dalam RAM pada satu instance. Kode undangan terdiri dari enam karakter A–Z atau 0–9. Nickname harus unik di room. Host otomatis siap. Semua anggota lain harus siap sebelum host dapat memulai hitung mundur 5 detik. Keluar saat hitung mundur mengembalikan peserta ke lobi. Ketika host keluar, anggota tertua berikutnya menjadi host. Pemain yang putus saat bermain dikeluarkan dari tim aktif. Room kosong dihapus.

**Simulasi.** Server menerima arah gerak, bidikan dan tombol. Server memutuskan posisi, tumbukan, tembakan pertama yang mengenai target, HP, bantuan, AI, tipuan, kemenangan, kekalahan serta statistik. Default 20 tick/detik. Klien menginterpolasi tampilan dan memutar suara spasial. Labirin tetap memakai dua sisi yang terhubung dari arena Jeruk dengan empat titik awal terpisah. Geometri bersama ada di `TheLastLight/world/online.json`. Parameter simulasi online ada di `server/config.ts`, serta `TICK_RATE` dan `MONSTERS` di environment. Parameter arena lokal tetap di `rules.gd`.

**Aturan pertandingan Web.** Pertahankan 3 HP, magasin 5, cadangan tanpa batas, friendly fire, perpindahan nonfatal, kenaikan kecepatan 25% dan peluang tipuan 30% selama 3–7 detik. Tahan X 5 detik untuk membantu satu teman dalam 2 m tanpa pagar. Revive memberi 1 HP dan heal menambah 1 HP. Semua tumbang berarti kalah. Menang setelah semua Si Akar mati dan semua anggota aktif berdiri, saling terlihat serta berjarak paling jauh 5 m per pasangan. Akurasi tim menghitung hit monster dibagi semua tembakan. Layar hasil memuat waktu tim, jumlah kill per pemain, kill total, tembakan, akurasi dan revive. Play Again membawa kelompok kembali ke persiapan pertandingan. Solo langsung menghitung mundur.

**Kontrol Web.** Klik untuk mengunci mouse dan Esc untuk melepasnya. Permainan online terus berlangsung. F5 milik browser. Gunakan Settings untuk fullscreen dan pengaturan audio serta sensitivitas. X memberi bantuan dan H menampilkan panel. Tidak ada minimap atau label pemain di balik pagar.

**Pengembangan mendatang.** Tunda bot, The Mimic, generator labirin, voice chat, kontrol mobile, database, login, registrasi dan autentikasi. Checklist khusus fitur tersebut tetap menjadi target mendatang.

> Kamu mendengar ranting patah di balik belokan P1-Jeruk-07. Matikan senter, masuk ke celah pagar tanaman, lalu tunggu sampai suara langkah menjauh. Di ujung lorong muncul senter putih. Temanmu bilang dia masih di P2-Mangga-03. Siapa yang sedang mendekat?

## 1. Arahan untuk Codex

Buat game FPS semi-horor kooperatif untuk 1–4 pemain manusia. Pemain memulai permainan secara terpisah, memburu monster, lalu berkumpul. Pertahankan ketegangan antara kebutuhan menyalakan senter untuk melihat dan risiko terlihat oleh monster.

Baca seluruh dokumen dan periksa proyek sebelum mengubah kode. Ikuti engine dan struktur proyek yang sudah ada. Jika repositori kosong, usulan awalnya Godot 4, GDScript, PC Windows, keyboard dan mouse. Gunakan aset orisinal atau berlisensi sesuai penggunaan. Pakai bentuk 3D sederhana untuk prototipe jika aset final belum tersedia.

**Aturan inti** di bagian 2 wajib dipertahankan. Bagian 3–7 menjabarkan penerapannya. Angka tambahan, pilihan teknologi, kontrol, dan perilaku yang belum ditetapkan merupakan **usulan awal** untuk diuji. Simpan parameter balancing dalam konfigurasi terpusat. Jika ada konflik, dahulukan bagian 2. Kerjakan tahap yang diminta, jalankan pengujian yang tersedia, dan laporkan cara menjalankan, hasil uji serta keterbatasan aktual.

## 2. Aturan inti

| Sistem | Perilaku wajib |
|---|---|
| Pemain | 1–4 manusia. Satu manusia bisa langsung bermain dengan rekan komputer yang mencarinya. |
| Sudut pandang | FPS dengan tangan kiri memegang senter dan tangan kanan memegang pistol. |
| Cahaya | Senter dapat dimatikan. Semua pemain memakai warna cahaya yang sama. Jangkauan terbatas sehingga ujung lorong panjang tetap gelap. |
| Labirin | Pagar tanaman tinggi, rumput dan suasana hutan malam. Bentuk acak. Setiap wilayah punya lorong panjang, persimpangan, jalur sempit dan jalan buntu. |
| Navigasi | Kode wilayah, nama buah dan angka di tepi jalur. Pemain bisa menyemprot panah putih ke kiri atau kanan pada tanaman. |
| Tempat persembunyian | Rongga pada sisi pagar cukup dalam untuk menghindari patroli saat senter mati dan pemain diam. |
| Senjata | Magasin 5 peluru, persediaan cadangan tak terbatas. Setelah 5 tembakan harus reload. Friendly fire aktif. |
| Pemain terluka | Tiga pukulan monster membuat pemain tergeletak. Teman bisa mengobati atau menghidupkannya kembali dengan menahan interaksi selama 5 detik. |
| Monster utama | Bertema alam, muncul acak, berpatroli di ruas tempat spawn dan terdengar dari jauh. Tiga tembakan tepat sasaran membunuhnya. Setiap hit nonfatal membuatnya berpindah posisi. |
| The Mimic | Tepat satu monster penyamar per pertandingan, termasuk saat bermain dengan bot. |
| Tujuan | Habisi seluruh monster termasuk The Mimic, lalu pastikan seluruh anggota tim berkumpul. |

## 3. Sesi dan rekan komputer

Pemain bisa memilih Main Sendiri, Buat Room, atau Gabung Room. Saat hanya ada satu manusia dan permainan dimulai, tambahkan satu bot tanpa menunggu antrean. Untuk 2–4 manusia, mulai tanpa bot. Usulan awal memakai kode room dan mengunci anggota saat pertandingan dimulai.

| Manusia | Bot | Monster patroli | The Mimic | Total musuh |
|---:|---:|---:|---:|---:|
| 1 | 1 | 3 | 1 | 4 |
| 2 | 0 | 5 | 1 | 6 |
| 3 | 0 | 8 | 1 | 9 |
| 4 | 0 | 11 | 1 | 12 |

### Perilaku bot

- Bot muncul di wilayah berbeda. Ia mencari pemain lewat jalur yang bisa dilewati, tanpa teleportasi atau menembus tanaman. Gunakan pencarian jalur pada graf labirin.
- Setelah bertemu, bot mengikuti dari jarak sekitar 3 meter, memberi ruang di lorong sempit dan ikut berkumpul di akhir.
- Ketika pemain bersembunyi, bot mematikan senter, berhenti menembak jika aman, dan mencari perlindungan terdekat tanpa menutup pintu rongga.
- Prioritaskan menyelamatkan pemain yang tumbang. Jika jalur sedang dijaga, hadapi ancaman terdekat dahulu. Bot bisa melakukan revive selama 5 detik sekalipun belum pernah bertemu pemain sebelumnya.
- Bot tunduk pada aturan HP, peluru, reload, friendly fire dan revive yang sama. Hindari menembak jika teman ada di garis tembak. Bot hanya menyerang penyamar setelah melihat petunjuk yang juga tersedia bagi manusia.
- Saat pemain tumbang, izinkan kamera mengikuti bot sambil menunggu bantuan. Jika bot tumbang, pemain bisa menolongnya.

## 4. Labirin dan navigasi

### Generasi peta

1. Gunakan satu seed per pertandingan agar peta bisa dibuat ulang saat debugging. Buat empat wilayah yang terhubung. Acak lokasi fisik wilayah dan titik spawn di dalamnya. Tempatkan anggota tim di wilayah berbeda tanpa garis pandang langsung satu sama lain.
2. Campurkan seluruh jenis jalur di **setiap** wilayah. Tambahkan beberapa rute melingkar agar pemain bisa memutar saat patroli menghalangi jalur. Pastikan ada lorong yang lebih panjang dari jangkauan cahaya.
3. Tempatkan papan kayu kecil di sisi jalur, setinggi mata dan terbaca saat disenter. Gunakan kode tetap sepanjang pertandingan. Awalan P1–P4 menandai wilayah awal, bukan posisi pemain saat ini. Wilayah kosong tetap bisa dikunjungi.
4. Pasang rongga di sisi jalur patroli, cukup dalam untuk menutupi tubuh dan memiliki bibir tanaman yang memutus garis pandang. Sisakan ruang untuk keluar. Jangan jadikan rongga sebagai titik spawn musuh.
5. Acak spawn monster di belokan atau tengah lorong. Hindari area awal pemain, posisi bertumpuk, dan serangan langsung saat spawn.
6. Validasi seluruh titik spawn, rongga, papan dan rute patroli dapat dijangkau. Jika gagal, perbaiki atau buat ulang peta sebelum mulai.

### Contoh penanda

| Papan | Makna |
|---|---|
| P1-Jeruk-01 | Wilayah P1, jalur Jeruk, titik 01 |
| P1-Jeruk-02 | Titik berikutnya pada jalur yang sama |
| P1-Mangga-01 | Cabang Mangga di wilayah P1 |
| P2-Jeruk-01 | Jalur Jeruk di wilayah lain |

Nomor berurutan sepanjang jalur. Setiap kode lengkap unik. Di perbatasan, tampilkan kode kedua sisi agar pemain tahu kapan berpindah wilayah. Hindari minimap dan penanda teman yang terlihat menembus tanaman.

### Pilok putih

Bidik tanaman dalam jarak 2 meter. Tekan Q untuk panah kiri atau E untuk panah kanan. Tampilkan pratinjau sebelum menyemprot. Simpan arah panah sesuai permukaan saat dibuat agar tidak berbalik ketika pemain lain melihatnya. Semua pemain melihat tanda yang sama hingga pertandingan selesai. Suara semprotan bisa menarik perhatian patroli terdekat.

## 5. Monster dan stealth

### Si Akar — monster patroli

Tubuhnya tersusun dari akar basah, ranting dan lumut. Wajahnya berupa kulit kayu pucat yang retak setiap terkena tembakan. Saat diam, siluetnya menyatu dengan pagar. Gerakannya ditandai bunyi ranting patah dan dedaunan bergesekan dari arah yang tepat.

| Keadaan | Perilaku |
|---|---|
| Patroli | Berjalan bolak-balik di satu ruas antara dua titik di baris spawn. Berhenti sejenak untuk mendengar sebelum berbalik. |
| Curiga | Mendengar suara atau melihat sorot senter. Periksa sumber terakhir tanpa mengetahui posisi baru pemain secara otomatis. |
| Mengejar | Setelah melihat pemain, keluar sementara dari ruas asal dan dekati lewat jalur terbuka. Beri tanda suara sebelum memukul. |
| Kehilangan target | Periksa posisi terakhir. Jika tidak menemukan pemain, kembali ke ruas asal. |
| Terkena hit | Batalkan serangan. Tubuh tersentak sambil berpindah. Segera lanjutkan perburuan setelah mendarat. |
| Pura-pura mati | Setelah perpindahan kedua, ada peluang 30% untuk jatuh dan berbaring tanpa suara langkah. Hanya sekali per Si Akar. |
| Mati | Pada hit ketiga tubuh runtuh menjadi daun dan akar kering. Hapus dari hitungan musuh satu kali. |

**Hit pertama** membuat Si Akar merayap ke sisi kiri atau kanan, atau menempel pada pagar. **Hit kedua** membuatnya meloncat lebih dekat, menggantung di akar yang melintang di atas jalur, atau berpindah ke sisi lain. Acak di antara kandidat yang valid. Jangan gunakan lokasi yang sama dua kali berturut-turut.

Gunakan titik tempel yang memiliki permukaan pendukung. Jangan berpindah ke dalam pagar, rongga aman, tubuh pemain, atau tepat di belakang pemain tanpa petunjuk suara. Jika tidak ada titik tempel, gunakan langkah menyamping atau mundur di jalur terbuka. Sediakan ruang gerak di ruas patroli saat generasi peta. Beri jeda minimal 1 detik setelah mendarat sebelum monster bisa memukul.

### Reaksi dan tipuan Si Akar dalam arena tahap 1

- Reaksi singkat selama 0,19 detik berlangsung bersamaan dengan perpindahan. Selama 1,15 detik setelah mendarat, Si Akar dapat mengejar atau mengitari pemain tetapi belum boleh mulai memukul.
- Setelah hit kedua, kecepatan gerak naik 25% hingga mati. Kecepatan mengejar meningkat dari 3,95 menjadi 4,9375 m/detik. Jarak deteksi dan waktu peringatan pukulan tetap sama.
- Lakukan satu undian setelah perpindahan kedua. Jika berhasil, hentikan langkah dan rebahkan tubuh. Waktu diam di tanah diacak antara 3 dan 7 detik. Cahaya dan suara tidak memutus tipuan. Jangan tampilkan pesan atau indikator khusus.
- Jika pemain sudah berada atau masuk dalam radius 3 m saat Si Akar terbaring, mulai animasi bangkit seketika. Tubuh melengkung sebelum menyentak tegak. Kejar pemain yang terlihat. Pagar tetap menghalangi pandangan. Setelah waktu habis, lanjutkan pencarian dari posisi terakhir yang diketahui jika pemain tidak terlihat.
- Area tembak mengikuti orientasi tubuh saat jatuh, rebah dan bangkit. Tembakan tepat ketiga selalu mengakhiri semua perilaku secara permanen. Hanya kematian permanen mengurangi jumlah musuh.

Parameter berada di `TheLastLight/rules.gd`. Gunakan `HUNT`, `DODGE_SPEED`, `WOUNDED_SPEED`, `FLINCH_TIME` dan `LAND_DELAY` untuk gerakan dan serangan. Gunakan `FEIGN_CHANCE`, `FEIGN_MIN`, `FEIGN_MAX`, `WAKE_RADIUS`, `FALL_TIME` dan `RISE_TIME` untuk tipuan.

### Kapan pemain aman?

- **Senter mati, diam, tubuh tertutup di rongga** — patroli yang belum melihat pemain akan lewat. Buat suara langkah mendekat, melintas, lalu mengecil.
- **Senter mati di tengah jalur** — pemain tetap bisa terlihat dari dekat.
- **Tubuh terlihat di mulut rongga** — deteksi jarak dekat tetap berlaku walau senter mati. Rongga melindungi karena pagar memutus pandangan.
- **Senter menyala di rongga** — sorot yang keluar ke jalur dapat mengundang pemeriksaan.
- **Terlihat saat masuk rongga** — monster memeriksa lokasi terakhir. Mematikan senter tidak langsung menghapus ingatannya.
- **Berlari, menembak atau menyemprot** — monster menyelidiki sumber suara sesuai jarak. Tembakan terdengar paling jauh. Pagar menghalangi pandangan dan meredam suara.

Usulan jarak awal untuk playtest: senter efektif 10 m, patroli terdengar dari 18 m, deteksi dekat dalam gelap 2 m jika pandangan bebas. Berikan waktu untuk mencari rongga sebelum monster terlihat jelas.

### The Mimic — satu penyamar

The Mimic menyusun ranting dan daun menyerupai anggota tim lain, termasuk bot. Ia membawa cahaya putih yang sama dan menirukan langkah manusia. Ia dapat muncul dari belokan dan memberi isyarat agar diikuti. Ia tidak menyalin suara asli pemain.

- Beri petunjuk yang konsisten. Ketika disorot, bayangannya berbentuk cabang dan terdengar gesekan daun setiap beberapa langkah.
- Saat mendekat dalam radius 3 meter atau terkena tembakan pertama, penyamaran pecah. Beri waktu reaksi sebelum serangan. Hit pembuka tetap mengurangi HP.
- Gunakan aturan 3 hit dan perpindahan yang sama. Setelah mati, jangan spawn pengganti. Penyamar tidak bisa melakukan revive atau dihitung sebagai anggota tim di titik kumpul.
- Hindari label nama yang langsung membocorkan identitas. Friendly fire membuat keputusan menembak punya konsekuensi.

## 6. Pertempuran, bantuan dan akhir pertandingan

| Aksi | Usulan kontrol PC | Hasil |
|---|---|---|
| Bergerak dan menoleh | WASD dan mouse | Gerak FPS, kamera setinggi mata |
| Sprint atau merunduk | Shift atau Ctrl | Sprint lebih bising, merunduk lebih senyap |
| Senter | F | Nyala atau mati tanpa menghabiskan baterai |
| Tembak | Klik kiri | Satu peluru per klik, satu target pertama yang terkena |
| Reload | R | Isi hingga 5 dalam 2,5 detik. Senter sedikit menunduk selama animasi |
| Pilok | Q atau E | Panah putih kiri atau kanan |
| Panduan kontrol | H | Tampilkan atau sembunyikan panel tanpa menjeda permainan |
| Jeda dan restart arena tahap 1 | Esc atau F5 | Esc menjeda atau melanjutkan permainan. F5 mengulang arena |
| Heal atau revive | Tahan X | Bantu satu teman dalam jangkauan selama 5 detik |

- HP awal 3. Satu pukulan monster atau satu peluru teman mengurangi 1 HP. Pagar menghentikan peluru. Magasin kosong menolak tembakan hingga reload selesai.
- HP 0 membuat pemain tergeletak dan tidak bisa berjalan atau menembak. Tidak ada batas waktu kematian pada versi awal agar bot atau teman yang jauh sempat menolong.
- Target harus berada dalam jarak 2 meter dan bisa dijangkau tanpa terhalang pagar. Tampilkan progres bagi kedua pihak. Lepas tombol, keluar jangkauan, penolong terkena damage atau tumbang akan membatalkan proses. Dua penolong tidak mempercepat waktu.
- Heal memulihkan 1 HP hingga maksimum 3. Revive mengembalikan pemain ke posisi berdiri dengan 1 HP. Keduanya memerlukan 5 detik penuh dan tidak bisa dilakukan pada diri sendiri.
- **Kalah** jika semua anggota tim termasuk bot tumbang. Periksa kondisi ini terlebih dahulu.
- **Menang** jika tidak ada monster tersisa, semua anggota tim berdiri, dan semua pasangan anggota berjarak maksimal 5 meter dengan jalur pandang bebas. Pemain di sisi berlawanan pagar tidak dianggap berkumpul. Tim boleh bertemu lebih awal.
- Setelah monster terakhir mati, tampilkan “Semua monster tumbang. Temukan temanmu.” Jika ada yang tergeletak, arahkan tim untuk menolongnya. Tampilkan kode papan terdekat dari rekan yang tumbang.

## 7. Arah visual dan audio

Gunakan hutan malam dengan pagar hidup yang rapat, rumput tinggi di pinggir jalur, tanah lembap, akar, kabut tipis dan langit samar di antara dahan. Hindari lorong beton dan lampu permanen yang menerangi jalur. Cahaya bulan hanya memperjelas siluet atas pagar. Pastikan pemain tanpa senter masih bisa membaca batas rongga di dekatnya.

HUD minimal memakai tiga segmen HP, titik bidik, indikator 5 / ∞, jumlah musuh tersisa dan progres bantuan saat diperlukan. Bedakan bunyi sepatu manusia, akar yang menyeret tanah, dan tiruan langkah The Mimic. Prioritaskan audio arah. Voice chat berdasarkan jarak dapat ditambahkan setelah permainan inti stabil.

Panel **CONTROLS** terbuka di sisi kiri saat arena dimulai. Gunakan latar hitam transparan, teks putih dan aksen hijau redup. Tekan H untuk beralih dengan transisi halus antara panel dan teks kecil **[H] Show Controls**. Panel tidak menangkap input atau menghalangi bidikan. Daftarkan WASD, mouse, klik kiri, R, F, Shift, Ctrl, tahan Q/E, Esc, F5 dan H.

## 8. Urutan pengerjaan jangka panjang

Setelah tahap 1.1, dahulukan prototipe Web di awal dokumen. Bagian multiplayer dari tahap 3 dikerjakan lebih awal dengan pengecualian fitur yang ditunda.

1. **Prototipe suasana dan stealth.** Buat satu jalur 3D yang bisa dimainkan dengan belokan, lorong panjang, papan P1-Jeruk-01, rongga, tangan FPS, senter, pistol, reload, pilok dan satu Si Akar. Uji apakah pemain bisa mendengar, menghindari, lalu melawan monster. Sediakan restart cepat. Ini arena uji lokal.
2. **Pertandingan solo lengkap.** Tambahkan generator labirin, bot pencari, The Mimic, friendly fire, heal, revive dan kondisi akhir. Pastikan satu manusia dapat menyelesaikan pertandingan dari awal sampai akhir tanpa layanan online.
3. **Multiplayer 2–4 manusia.** Sinkronkan peta, peserta, posisi, senter, tanda pilok, serangan, HP, revive dan hasil akhir. Host atau server memvalidasi hit, waktu interaksi dan spawn tunggal The Mimic. Jika pemain terputus, usulan awalnya bot mengambil alih karakter dengan HP dan posisi terakhir.
4. **Penyempurnaan.** Uji balancing, animasi tangan, suara spasial, pencahayaan, performa dan komunikasi tim. Pertahankan mode solo.

## 9. Checklist pengujian

### Web v0.4

- [ ] Hubungkan dua browser desktop melalui halaman yang sama. Uji kode, tautan undangan, Ready, migrasi host dan countdown.
- [ ] Periksa batas empat pemain, isolasi room, penghapusan room kosong dan penolakan join setelah mulai.
- [ ] Cocokkan gerakan, bidikan, senter, pilok, suara, isi ulang, HP, Si Akar serta tipuan di kedua layar.
- [ ] Periksa friendly fire, X, pembatalan bantuan dan hasil menang atau kalah yang sama. Ulangi pertandingan.
- [ ] Periksa ekspor single-threaded, MIME WASM, audio, pointer lock, fullscreen, WSS serta koneksi dari dua jaringan.

### Target permainan lengkap

- [ ] Satu manusia dapat langsung mulai. Bot muncul terpisah dan berhasil menemukannya tanpa teleportasi.
- [ ] Pada 100 seed uji, setiap wilayah memuat seluruh variasi jalur. Semua spawn terhubung dan kode papan unik.
- [ ] Ujung lorong panjang gelap walau senter menyala. Monster terdengar sebelum masuk jangkauan cahaya.
- [ ] Patroli melewati pemain yang diam dan tersembunyi. Ulangi dari posisi yang sama dengan senter diarahkan keluar dan verifikasi monster menyelidiki.
- [ ] Setelah 5 tembakan, klik keenam tidak menghasilkan peluru. Setelah reload, tersedia 5 tembakan lagi. Ulangi beberapa magasin.
- [ ] Hit pertama dan kedua memindahkan monster ke posisi valid. Hit ketiga membunuhnya sekali.
- [ ] Setelah mendarat Si Akar bergerak selama jeda pukulan. Uji peningkatan kecepatan 25% setelah hit kedua tanpa tipuan.
- [ ] Uji tipuan secara terpisah dengan memaksa peluang 100% selama pengujian. Periksa waktu 3–7 detik, langkah senyap, bangkit pada 3 m, dan tembakan fatal saat jatuh, berbaring serta bangkit.
- [ ] Dengan senter mati, bandingkan tubuh yang terlihat di mulut rongga dengan tubuh tersembunyi di balik bibir tanaman.
- [ ] Saat berjalan, tekan H dua kali. Periksa transisi panel dan pastikan permainan terus berjalan.
- [ ] Tepat satu The Mimic di setiap pertandingan. Saat solo ia bisa menyamar sebagai bot. Ia tidak memicu kemenangan saat mendekat.
- [ ] Tiga pukulan atau tiga tembakan teman membuat pemain tergeletak. Interaksi 4,9 detik belum berhasil. Pada 5 detik bantuan berlaku sekali.
- [ ] Bot mampu menyelamatkan manusia dan sebaliknya. Jika semua tumbang, pertandingan berakhir kalah.
- [ ] Pada 2, 3 dan 4 manusia, semua klien melihat panah, arah senter, HP, jumlah musuh dan hasil pertandingan yang sama.
- [ ] Tidak menang saat terpisah pagar, masih ada musuh, atau ada rekan tumbang. Menang saat semua syarat terpenuhi.
