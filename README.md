# Efek elastis Windows 10

Skrip Windows 10 yang menyalakan animasi resmi supaya gerakan jendela, menu, tooltip, daftar, dan taskbar terasa lebih halus dan empuk — nuansa yang mendekati Windows 11.

Tidak mengunduh apa pun, tidak menyuntik proses, dan tidak mengubah file sistem. Semua nilai ditulis di pengaturan pengguna (`HKCU`) dan bisa dikembalikan.

## Cara pakai

1. Unduh repositori ini (Code → Download ZIP) lalu ekstrak.
2. Klik dua kali **`Aktifkan-Sangat-Elastis.bat`**.
3. Ketik `Y`. Tidak perlu Run as administrator.
4. Saat diminta, ketik `Y` lagi untuk mulai ulang Explorer. Jendela folder yang terbuka akan tertutup; aplikasi lain tetap berjalan.
5. Coba minimize sebuah jendela, klik kanan desktop, dan arahkan mouse ke ikon taskbar.

Profil lain ada di **`Menu-Efek-Elastis.bat`**:

| Profil | Rasanya |
| --- | --- |
| Sangat elastis | Animasi penuh, jeda menu 400 ms. Paling empuk. |
| Elastis | Animasi penuh, jeda 200 ms. Lebih gesit, tetap halus. |
| Responsif | Animasi nyala, menu hampir langsung muncul. |
| Matikan animasi | Mode performa. ClearType tetap nyala. |
| Pulihkan cadangan | Kembali ke pengaturan sebelum skrip ini pertama kali jalan. |

Pulihkan juga bisa lewat **`Pulihkan-Pengaturan.bat`**.

Cadangan asli hanya dibuat sekali, di:

`%LOCALAPPDATA%\Win10ElasticAnim\backup-original.json`

Mengganti profil tidak menimpa cadangan itu.

## Yang diubah

- Animasi minimize dan restore jendela (`MinAnimate`)
- Animasi menu, fade menu, combo box, tooltip, dan seleksi
- Animasi kontrol di dalam jendela serta smooth-scroll daftar
- Animasi taskbar, Aero Peek, dan jeda pratinjau ikon
- Transparansi, bayangan jendela, bayangan kursor, seret jendela utuh
- ClearType tetap menyala di semua profil
- Topeng visual diset ke preset **Adjust for best appearance** (`UserPreferencesMask` `9E 3E 07 80 12 00 00 00`)

Perubahan langsung diberitahukan ke Windows lewat `SystemParametersInfo`, jadi sebagian besar efek terasa tanpa logout.

## Optimasi performa

Profil seimbang di [win10-optimasi-performa](https://github.com/0den2525/win10-optimasi-performa) tidak mengubah animasi ini. Profil Performa dan Game di sana mematikan animasi; pulihkan dulu sebelum menyalakan lagi efek elastis.

## Batas yang jujur

Windows 10 tidak membuka kurva pegas (spring) compositor Windows 11 lewat registri. Minimize di Windows 11 terasa “membal” karena animasinya memang digambar dengan fisika pegas di dalam sistem. Skrip ini memaksimalkan animasi yang memang disediakan Windows 10: fade, slide, dan jeda yang lebih empuk. Itu sudah cukup terasa, tetapi bukan salinan 1:1 dari DWM Windows 11.

Kalau yang dicari adalah minimize yang benar-benar melar (efek Swell / genie), itu di luar jangkauan registri. Proyek terpisah yang open source untuk itu adalah [Windhawk](https://windhawk.net/) dengan mod **Windows Animations** atau **macOS Minimize Animation**. Mod tersebut tidak dibundel di sini.

## Berkas `.reg`

`efek-sangat-elastis.reg` menulis nilai yang sama, tetapi **tanpa cadangan** dan baru benar-benar aktif setelah logout atau Explorer dimulai ulang. Utamakan file `.bat`.

## Perintah langsung

```bat
powershell -NoProfile -ExecutionPolicy Bypass -File Enable-Win10Elastic.ps1 -Profile SangatElastis
powershell -NoProfile -ExecutionPolicy Bypass -File Enable-Win10Elastic.ps1 -Profile Elastis -RestartExplorer
powershell -NoProfile -ExecutionPolicy Bypass -File Enable-Win10Elastic.ps1 -Profile Pulihkan
```

`-NoRestart` melewati pertanyaan mulai ulang Explorer. `-ResetBackup` menimpa cadangan asli — jangan dipakai kecuali memang ingin baseline yang baru.

## Lisensi

MIT. Pakai, ubah, dan bagikan. Tidak ada jaminan; ini pengaturan tampilan, bukan alat perbaikan sistem.
