#  Daily Habit Tracker

Aplikasi mobile Android untuk membantu pengguna membangun dan memantau kebiasaan positif harian. Dibangun menggunakan Flutter dengan penyimpanan lokal SQLite dan integrasi dua API publik.

##  Fitur Utama

| Fitur | Deskripsi |
|---|---|
| 📊 Dashboard | Statistik harian real-time: habit aktif, jumlah selesai, persentase progres |
| 💬 Kutipan Motivasi | Kutipan inspiratif otomatis dari ZenQuotes API setiap kali halaman dibuka |
| 🌤️ Info Cuaca | Deteksi kota otomatis via ip-api + data cuaca dari Open-Meteo API |
| ✅ Kelola Habit | Tambah, ubah, hapus habit dengan ikon pilihan dan deskripsi singkat |
| 🎯 Target Fleksibel | Atur target per minggu (1–7 hari), tidak harus setiap hari |
| 🔥 Streak & Heatmap | Visualisasi konsistensi: streak hari beruntun dan heatmap 35 hari terakhir |
| 🔔 Reminder Harian | Notifikasi lokal terjadwal per habit sesuai jam yang dipilih pengguna |
| 🌙 Dark Mode | Tema gelap/terang yang tersimpan otomatis |

---

##   Teknologi yang Digunakan

- **Flutter** — Framework UI cross-platform
- **SQLite** (`sqflite`) — Penyimpanan data lokal (tabel `habits` dan `habit_logs`)
- **SharedPreferences** — Penyimpanan preferensi tema (dark/light mode)
- **ZenQuotes API** — Kutipan motivasi harian (`https://zenquotes.io/api/random`)
- **ip-api.com** — Deteksi kota berdasarkan IP (`http://ip-api.com/json/`)
- **Open-Meteo API** — Data cuaca real-time (`https://api.open-meteo.com/v1/forecast`)
- **flutter_local_notifications** — Notifikasi lokal terjadwal
- **timezone** — Penanganan zona waktu (WIB/Asia/Jakarta)

---

## Struktur Project

```
lib/
├── main.dart                        # Entry point + AppColors + HomePage
├── models/
│   ├── habit_model.dart             # Model data habit
│   └── habit_log_model.dart         # Model riwayat penyelesaian habit
├── database/
│   └── db_helper.dart               # SQLite helper (CRUD + streak + weekly)
├── services/
│   ├── quote_service.dart           # Konsumsi ZenQuotes API
│   ├── weather_service.dart         # Konsumsi ip-api + Open-Meteo API
│   ├── notification_service.dart    # Penjadwalan notifikasi lokal
│   └── theme_service.dart           # Manajemen dark/light mode
├── screens/
│   ├── dashboard_screen.dart        # Halaman Dashboard
│   ├── habit_list_screen.dart       # Halaman daftar habit
│   ├── add_edit_habit_screen.dart   # Form tambah/ubah habit
│   └── habit_detail_screen.dart     # Detail habit (streak + heatmap)
└── utils/
    ├── habit_icons.dart             # Daftar ikon pilihan habit
    └── habit_palette.dart           # Palet warna card habit
```

---

##  Cara Menjalankan

### Prasyarat
- Flutter SDK (versi 3.x ke atas)
- Android Studio / VS Code
- Device Android atau emulator (Android API 21+)

### Langkah Instalasi

**1. Clone repository**
```bash
git clone https://github.com/muhammadfadhilrozin-dot/daily-tracker-habit.git
cd daily-tracker-habit
```

**2. Install dependencies**
```bash
flutter pub get
```

**3. Jalankan aplikasi**
```bash
flutter run
```

**4. Build APK (untuk install ke HP)**
```bash
flutter build apk --release --no-tree-shake-icons
```
File APK tersedia di:
```
build/app/outputs/flutter-apk/app-release.apk
```

---

##  Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  sqflite: ^2.4.2
  path: ^1.9.1
  http: ^1.5.0
  intl: ^0.20.2
  shared_preferences: ^2.x.x
  flutter_local_notifications: ^x.x.x
  timezone: ^0.x.x
```

---

##  Konfigurasi Tambahan (Android)

Tambahkan izin berikut di `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
<uses-permission android:name="android.permission.USE_EXACT_ALARM"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
<uses-permission android:name="android.permission.VIBRATE"/>
```

Tambahkan di `android/app/build.gradle.kts` untuk dukungan notifikasi terjadwal:

```kotlin
android {
    compileOptions {
        isCoreLibraryDesugaringEnabled = true
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

---

##  Catatan untuk Pengguna HP Xiaomi / MIUI

Agar notifikasi terjadwal berjalan dengan baik:
1. **Settings → Apps → Daily Habit Tracker → Autostart** → Aktifkan
2. **Settings → Apps → Daily Habit Tracker → Battery Saver** → Pilih *No restrictions*
3. **Settings → Privacy Protection → Special Permissions → Alarms & Reminders** → Aktifkan untuk app ini

---

##  Skema Database

### Tabel `habits`
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | INTEGER PK | Auto increment |
| name | TEXT | Nama habit |
| description | TEXT | Deskripsi singkat |
| icon_code | INTEGER | Code point ikon Material |
| created_at | TEXT | Tanggal dibuat (ISO 8601) |
| target_per_week | INTEGER | Target hari per minggu (1–7) |
| reminder_hour | INTEGER | Jam pengingat (nullable) |
| reminder_minute | INTEGER | Menit pengingat (nullable) |

### Tabel `habit_logs`
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | INTEGER PK | Auto increment |
| habit_id | INTEGER FK | Referensi ke tabel habits |
| date | TEXT | Tanggal (yyyy-MM-dd) |
| is_completed | INTEGER | 1 = selesai, 0 = belum |


##  Lisensi

Project ini dibuat untuk keperluan tugas kuliah. Bebas digunakan sebagai referensi pembelajaran.
