/* ============================================================
 * SISTEM GREENHOUSE CABAI RAWIT MERAH - ESP32 (v7 - Minimal, sesuai app)
 * ESP32 hanya menulis 7 field ke Firebase, PERSIS yang dibaca
 * sensor_model.dart di app Flutter - tidak lebih, tidak kurang:
 *   /sensor/suhu
 *   /sensor/kelembaban_tanah
 *   /sensor/kelembaban_udara
 *   /sensor/tinggi_air
 *   /sensor/tinggi_tanaman
 *   /sensor/esp32_status
 *   /sensor/last_update
 *
 * Fuzzy Logic (kelembaban tanah -> durasi pompa) dan klasifikasi
 * suhu/kelembaban udara/tandon tetap dihitung dan dipakai untuk logika
 * pompa serta tampilan LCD - hanya TIDAK dikirim ke Firebase karena
 * app tidak membacanya (app menghitung kategori tampilannya sendiri
 * dari nilai mentah).
 *
 * Fuzzy Logic pada versi ini SEDERHANA (1 variabel per keputusan), sesuai
 * Tabel 3.1, 3.2 & 3.3 di skripsi:
 *   - Pompa air   : berdasarkan kelembaban tanah saja (bukan gabungan 3
 *                   variabel). <40%=Sangat Kering (siram 5 detik),
 *                   40-60%=Kering (siram 3 detik), >60%=Optimal (mati).
 *   - Tandon air  : berdasarkan tinggi air aktual (cm) dari dasar tandon.
 *                   1-10cm=Hampir Habis (safety interlock, pompa dikunci
 *                   mati), 11-21cm=Air Cukup, 22-30cm=Air Penuh.
 *   - Suhu udara  : diklasifikasikan (monitoring, TIDAK dipakai untuk
 *                   keputusan pompa). <24C=Dingin, 24-28C=Optimal,
 *                   >28C=Panas (mengacu syarat tumbuh cabai rawit merah).
 *   - Kelembaban udara: diklasifikasikan juga (monitoring, TIDAK dipakai
 *                   untuk keputusan pompa). <40%=Rendah, 40-75%=Sedang,
 *                   >75%=Tinggi (mengacu kisaran ideal cabai rawit 60-80%,
 *                   kelembaban berlebih meningkatkan risiko penyakit jamur).
 *
 * Sensor  : DHT22 (suhu & kelembaban udara - monitoring saja)
 *           Soil moisture (resistive)      -> pin SOIL_PIN
 *           HC-SR04 #1 -> tinggi tanaman   -> TRIG_PLANT/ECHO_PLANT
 *           HC-SR04 #2 -> ketinggian air tandon -> TRIG_TANK/ECHO_TANK
 * Aktuator: Relay #1 -> pompa galon dispenser 12V -> RELAY_PUMP
 * Display : LCD 16x2 I2C -> menampilkan status sensor & pompa bergantian
 *
 * CATATAN: Lampu TIDAK terhubung ke ESP32/relay sama sekali - lampu
 * dioperasikan manual dengan colok langsung ke sumber listrik, di luar
 * cakupan kendali sistem IoT ini. Kendali pompa juga full otomatis
 * berdasarkan Fuzzy Logic kelembaban tanah, TIDAK ada mode manual dari app.
 *
 * Library yang perlu diinstall (Arduino IDE Library Manager):
 *  - Firebase ESP32 Client (by Mobizt)
 *  - DHT sensor library (by Adafruit) + Adafruit Unified Sensor
 *  - LiquidCrystal I2C (by Frank de Brabander / Marco Schwartz)
 *
 * PENTING SOAL PIN I2C:
 *  ESP32 secara default memakai SDA=GPIO21, SCL=GPIO22 untuk I2C. Karena
 *  GPIO22 di sketch ini SUDAH dipakai untuk TRIG_TANK, LCD di sini memakai
 *  pin I2C KUSTOM (SDA=21, SCL=27) lewat Wire.begin(LCD_SDA, LCD_SCL) di
 *  setup(), supaya TIDAK perlu mengubah wiring sensor ultrasonik tandon
 *  yang sudah ada. Sambungkan LCD I2C: SDA->GPIO21, SCL->GPIO27, VCC->5V,
 *  GND->GND.
 *
 *  Alamat I2C LCD umumnya 0x27 atau 0x3F tergantung modul PCF8574 yang
 *  dipakai. Kalau layar blank/kotak-kotak setelah upload, coba ganti
 *  LCD_ADDR di bawah ke 0x3F, atau jalankan sketch "I2C Scanner" (contoh
 *  ada di banyak tutorial ESP32) untuk mengetahui alamat yang benar.
 * ============================================================ */

#include <WiFi.h>
#include <Firebase_ESP_Client.h>
#include <addons/TokenHelper.h>
#include <DHT.h>
#include <time.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>

// ---------------- WIFI & FIREBASE ----------------
#define WIFI_SSID       "syarif.id"
#define WIFI_PASSWORD   "BCA PRIORITAS "

#define API_KEY         "AIzaSyDASvpbEtZKIDzPzqtc63H1D7KXp408-Ac"       // dari firebase_options.dart (android/ios)
#define DATABASE_URL    "https://penyiraman-tanaman-otoma-a0dd4-default-rtdb.asia-southeast1.firebasedatabase.app/"

// CATATAN: Path Firebase FLAT (/sensor saja) TANPA prefix /kebun/{uid}/ -
// sesuai realtime_db.dart & sensor_model.dart di app Flutter.
// PENTING: WAJIB diisi email+password akun Firebase yang punya izin tulis
// sesuai Security Rules Firebase Realtime Database kamu - kalau salah,
// ESP32 akan DITOLAK nulis data (permission-denied).
#define USER_EMAIL      "syarifyatt@gmail.com"
#define USER_PASSWORD   "21122414"

FirebaseData fbdo;
FirebaseAuth auth;
FirebaseConfig config;

// ---------------- PIN ----------------
#define DHTPIN          4
#define DHTTYPE         DHT22
#define SOIL_PIN        32
#define TRIG_PLANT      19
#define ECHO_PLANT      18
#define TRIG_TANK       22
#define ECHO_TANK       23
#define RELAY_PUMP      13
// Tidak ada relay untuk lampu - lampu dicolok manual, di luar kendali ESP32

// ---------------- PIN & KONFIGURASI LCD I2C ----------------
#define LCD_SDA         21   // GPIO21 (default SDA ESP32)
#define LCD_SCL         27   // GPIO27 (BUKAN 22, karena 22 sudah dipakai TRIG_TANK)
#define LCD_ADDR        0x27 // ganti ke 0x3F kalau layar blank
#define LCD_COLS        16
#define LCD_ROWS        2
#define LCD_PAGE_MS     3000UL // ganti halaman info tiap 3 detik

LiquidCrystal_I2C lcd(LCD_ADDR, LCD_COLS, LCD_ROWS);
unsigned long lastLcdPage = 0;
int lcdPage = 0;

DHT dht(DHTPIN, DHTTYPE);

// ---------------- KALIBRASI (WAJIB disesuaikan di lapangan) ----------------
#define SOIL_ADC_KERING   4095   // hasil analogRead() saat sensor benar-benar kering
#define SOIL_ADC_BASAH    1200   // hasil analogRead() saat sensor dicelup air
#define TANK_HEIGHT_CM    30.0   // tinggi tandon dari sensor ke dasar (cm)
#define PLANT_SENSOR_HEIGHT_CM 40.0 // tinggi pemasangan sensor HC-SR04 di atas tanaman

// ---------------- INTERVAL & INTERLOCK ----------------
unsigned long lastSend = 0;
const unsigned long SEND_INTERVAL = 5000; // baca & kirim tiap 5 detik

// ---------------- NILAI SENSOR TERAKHIR (dipakai LCD di luar siklus kirim) ----------------
float lastSuhu = 0, lastKelembabanUdara = 0, lastKelembabanTanah = 0;
float lastTinggiAirCM = 0;
int lastTinggiAir = 0, lastTinggiTanaman = 0;
String lastStatusTanah = "-";
String lastStatusTanahSingkat = "-"; // versi ringkas, dijamin muat 16 kolom LCD
String lastStatusTandon = "-";
String lastStatusSuhu = "-";       // hasil klasifikasi suhu (Dingin/Optimal/Panas)
String lastStatusKelembabanUdara = "-"; // hasil klasifikasi RH udara (Rendah/Sedang/Tinggi)
String lastStatusPompa = "Mati";
bool wifiSiapDipakai = false;

// ============================================================
// FUNGSI BACA ULTRASONIK (dipakai untuk 2x HC-SR04)
// ============================================================
float readUltrasonicCM(int trigPin, int echoPin) {
  digitalWrite(trigPin, LOW);
  delayMicroseconds(2);
  digitalWrite(trigPin, HIGH);
  delayMicroseconds(10);
  digitalWrite(trigPin, LOW);
  long duration = pulseIn(echoPin, HIGH, 30000);
  if (duration == 0) return -1;
  return duration * 0.0343 / 2.0;
}

// ============================================================
// KLASIFIKASI KELEMBABAN TANAH (Fuzzy sederhana, 1 variabel)
// Sesuai Tabel 3.1 skripsi:
//   <40%    = Sangat Kering -> pompa menyala 5 detik
//   40-60%  = Kering        -> pompa menyala 3 detik
//   >60%    = Optimal       -> pompa mati
// ============================================================
#define TANAH_SANGAT_KERING 0
#define TANAH_KERING        1
#define TANAH_OPTIMAL       2

int klasifikasiTanah(float persenTanah) {
  if (persenTanah < 40.0) return TANAH_SANGAT_KERING;
  if (persenTanah <= 60.0) return TANAH_KERING;
  return TANAH_OPTIMAL;
}

// Durasi pompa (ms) untuk tiap kelas kelembaban tanah
unsigned long durasiPompaMs(int kelasTanah) {
  switch (kelasTanah) {
    case TANAH_SANGAT_KERING: return 5000UL;
    case TANAH_KERING:        return 3000UL;
    default:                  return 0UL; // Optimal -> tidak siram
  }
}

// Teks keterangan & representasi persen "kebutuhan siram" untuk ditampilkan
// di app (dipetakan dari kelas, BUKAN hasil defuzzifikasi kontinu, karena
// versi ini pakai threshold sederhana, bukan Mamdani penuh).
String keteranganTanah(int kelasTanah) {
  switch (kelasTanah) {
    case TANAH_SANGAT_KERING: return "Sangat Kering - Pompa 5 Detik";
    case TANAH_KERING:        return "Kering - Pompa 3 Detik";
    default:                  return "Optimal - Tidak Perlu Siram";
  }
}

// Versi singkat khusus LCD 16 kolom - tetap menyertakan info durasi pompa,
// karena versi panjang (keteranganTanah) sering kepotong di LCD.
String keteranganTanahSingkat(int kelasTanah) {
  switch (kelasTanah) {
    case TANAH_SANGAT_KERING: return "S.Kering Sram5dt";
    case TANAH_KERING:        return "Kering Siram3dt";
    default:                  return "Optimal";
  }
}

int persenTanah(int kelasTanah) {
  switch (kelasTanah) {
    case TANAH_SANGAT_KERING: return 100;
    case TANAH_KERING:        return 60;
    default:                  return 0;
  }
}

// ============================================================
// KLASIFIKASI KETINGGIAN AIR TANDON (Fuzzy sederhana, 3 kelas)
// Sesuai Tabel 3.2 skripsi, berdasarkan tinggi air AKTUAL (cm) dari
// dasar tandon (BUKAN persentase):
//   1-10 cm  = Hampir Habis -> safety interlock, pompa dikunci MATI
//   11-21 cm = Air Cukup    -> pompa boleh bekerja normal
//   22-30 cm = Air Penuh    -> pompa boleh bekerja normal
// ============================================================
#define TANDON_HAMPIR_HABIS 0
#define TANDON_CUKUP        1
#define TANDON_PENUH        2

int klasifikasiTandon(float airCM) {
  if (airCM < 11.0) return TANDON_HAMPIR_HABIS; // termasuk <1cm (tandon kosong/sensor gagal)
  if (airCM <= 21.0) return TANDON_CUKUP;
  return TANDON_PENUH; // termasuk >30cm (kalibrasi lebih/meluap)
}

String keteranganTandon(int kelasTandon) {
  switch (kelasTandon) {
    case TANDON_HAMPIR_HABIS: return "Hampir Habis";
    case TANDON_CUKUP:        return "Air Cukup";
    default:                  return "Air Penuh";
  }
}

// ============================================================
// KLASIFIKASI SUHU UDARA (Fuzzy sederhana, 3 kelas) - MONITORING SAJA
// Mengacu syarat tumbuh cabai rawit merah (Capsicum frutescens):
// suhu optimal pertumbuhan sekitar 24-28C.
//   <24C    = Dingin
//   24-28C  = Optimal
//   >28C    = Panas
// CATATAN: klasifikasi ini TIDAK dipakai untuk keputusan pompa (pompa
// full otomatis hanya berdasarkan kelembaban tanah, lihat klasifikasiTanah()
// di atas). Dipakai murni untuk monitoring & ditampilkan ke app/LCD.
// ============================================================
#define SUHU_DINGIN  0
#define SUHU_OPTIMAL 1
#define SUHU_PANAS   2

int klasifikasiSuhu(float suhu) {
  if (suhu < 24.0) return SUHU_DINGIN;
  if (suhu <= 28.0) return SUHU_OPTIMAL;
  return SUHU_PANAS;
}

String keteranganSuhu(int kelasSuhu) {
  switch (kelasSuhu) {
    case SUHU_DINGIN: return "Dingin";
    case SUHU_PANAS:  return "Panas";
    default:          return "Optimal";
  }
}

// ============================================================
// KLASIFIKASI KELEMBABAN UDARA (Fuzzy sederhana, 3 kelas) - MONITORING SAJA
// Mengacu kisaran kelembaban udara ideal untuk cabai rawit merah: 60-80%.
// Kelembaban terlalu tinggi menaikkan risiko penyakit jamur pada tanaman;
// terlalu rendah menyebabkan transpirasi berlebihan.
//   <40%    = Rendah
//   40-75%  = Sedang
//   >75%    = Tinggi
// CATATAN: klasifikasi ini TIDAK dipakai untuk keputusan pompa (pompa
// full otomatis hanya berdasarkan kelembaban tanah, lihat klasifikasiTanah()
// di atas). Dipakai murni untuk monitoring & ditampilkan ke app/LCD.
// ============================================================
#define RH_RENDAH 0
#define RH_SEDANG 1
#define RH_TINGGI 2

int klasifikasiKelembabanUdara(float rh) {
  if (rh < 40.0) return RH_RENDAH;
  if (rh <= 75.0) return RH_SEDANG;
  return RH_TINGGI;
}

String keteranganKelembabanUdara(int kelasRH) {
  switch (kelasRH) {
    case RH_RENDAH: return "Rendah";
    case RH_TINGGI: return "Tinggi";
    default:        return "Sedang";
  }
}

// ============================================================
// STATE POMPA NON-BLOCKING
// Karena pompa perlu menyala PERSIS N detik (bukan cuma Hidup/Mati terus-
// terusan seperti versi Mamdani sebelumnya), dipakai timer berbasis
// millis() supaya ESP32 tetap bisa baca sensor & kirim data ke Firebase
// selagi pompa menghitung mundur - TIDAK memakai delay() blocking, karena
// itu akan membekukan seluruh sistem (WiFi, Firebase) selama durasi pompa.
// ============================================================
bool pumpActive = false;
unsigned long pumpStartMillis = 0;
unsigned long pumpTargetDurationMs = 0;

// ============================================================
// LCD: tampilkan baris teks, dipotong/di-pad supaya pas 16 kolom
// ============================================================
void lcdPrintLine(int row, const String &teks) {
  String t = teks;
  if (t.length() > LCD_COLS) t = t.substring(0, LCD_COLS);
  while (t.length() < LCD_COLS) t += " "; // pad spasi supaya sisa karakter lama kehapus
  lcd.setCursor(0, row);
  lcd.print(t);
}

// Halaman LCD bergantian tiap LCD_PAGE_MS, dipanggil tiap loop (non-blocking)
// supaya WiFi/Firebase tidak ikut delay.
void updateLCD() {
  if (millis() - lastLcdPage < LCD_PAGE_MS) return;
  lastLcdPage = millis();

  switch (lcdPage) {
    case 0: // DHT22 - Suhu udara (khusus)
      lcdPrintLine(0, "Suhu: " + String(lastSuhu, 1) + "C");
      lcdPrintLine(1, lastStatusSuhu);
      break;
    case 1: // DHT22 - Kelembaban udara (khusus)
      lcdPrintLine(0, "RH Udara: " + String(lastKelembabanUdara, 0) + "%");
      lcdPrintLine(1, lastStatusKelembabanUdara);
      break;
    case 2: // Kelembaban tanah - baris 2 pakai keterangan singkat + durasi pompa
      lcdPrintLine(0, "Tanah: " + String(lastKelembabanTanah, 0) + "%");
      lcdPrintLine(1, lastStatusTanahSingkat);
      break;
    case 3: // Tandon air
      lcdPrintLine(0, "Tandon: " + String(lastTinggiAirCM, 0) + "cm");
      lcdPrintLine(1, lastStatusTandon);
      break;
    case 4: // Tinggi tanaman (khusus)
      lcdPrintLine(0, "Tinggi Tanaman");
      lcdPrintLine(1, String(lastTinggiTanaman) + " cm");
      break;
    case 5: // Status pompa & koneksi WiFi
      lcdPrintLine(0, "Pompa: " + lastStatusPompa);
      lcdPrintLine(1, wifiSiapDipakai ? "WiFi: Terhubung" : "WiFi: Terputus");
      break;
  }
  lcdPage = (lcdPage + 1) % 6;
}

// ============================================================
// SETUP
// ============================================================
void setup() {
  Serial.begin(115200);
  dht.begin();

  pinMode(TRIG_PLANT, OUTPUT); pinMode(ECHO_PLANT, INPUT);
  pinMode(TRIG_TANK, OUTPUT);  pinMode(ECHO_TANK, INPUT);
  pinMode(RELAY_PUMP, OUTPUT);
  digitalWrite(RELAY_PUMP, LOW);

  // ---- Inisialisasi LCD I2C (pin kustom SDA=21, SCL=27) ----
  Wire.begin(LCD_SDA, LCD_SCL);
  lcd.init();
  lcd.backlight();
  lcdPrintLine(0, "Greenhouse Cabai");
  lcdPrintLine(1, "Menyambungkan...");

  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  Serial.print("Menghubungkan ke WiFi");
  while (WiFi.status() != WL_CONNECTED) {
    delay(300);
    Serial.print(".");
  }
  Serial.println("\nWiFi tersambung: " + WiFi.localIP().toString());
  wifiSiapDipakai = true;
  lcdPrintLine(1, "WiFi Tersambung");
  delay(800);

  // Sinkronisasi waktu asli lewat NTP (WIB = UTC+7 -> offset 25200 detik)
  configTime(7 * 3600, 0, "pool.ntp.org", "time.google.com");
  Serial.print("Sinkronisasi waktu NTP");
  lcdPrintLine(0, "Sinkron Waktu");
  lcdPrintLine(1, "NTP...");
  time_t now = time(nullptr);
  while (now < 1700000000) { // tunggu sampai waktu valid (bukan tahun 1970)
    delay(300);
    Serial.print(".");
    now = time(nullptr);
  }
  Serial.println("\nWaktu tersinkron: " + String(ctime(&now)));

  config.api_key = API_KEY;
  config.database_url = DATABASE_URL;
  auth.user.email = USER_EMAIL;
  auth.user.password = USER_PASSWORD;
  config.token_status_callback = tokenStatusCallback;

  Firebase.begin(&config, &auth);
  Firebase.reconnectWiFi(true);

  // Tandai status online segera setelah boot
  Firebase.RTDB.setString(&fbdo, "/sensor/esp32_status", "Online");

  lcd.clear();
}

// ============================================================
// LOOP UTAMA
// ============================================================
void loop() {
  // ---- Kendali pompa NON-BLOCKING: cek tiap iterasi loop (bukan cuma
  // tiap SEND_INTERVAL), supaya durasi pompa presisi walau loop lain lambat ----
  if (pumpActive && (millis() - pumpStartMillis >= pumpTargetDurationMs)) {
    pumpActive = false;
    digitalWrite(RELAY_PUMP, LOW);
    lastStatusPompa = "Mati";
  }

  // ---- LCD di-refresh tiap loop juga (non-blocking, ganti halaman sendiri) ----
  updateLCD();

  if (millis() - lastSend < SEND_INTERVAL) return;
  lastSend = millis();

  // ---- 1. Baca sensor ----
  float suhu = dht.readTemperature();              // monitoring saja, bukan input keputusan pompa
  float kelembabanUdara = dht.readHumidity();       // monitoring saja, bukan input keputusan pompa

  int soilRaw = analogRead(SOIL_PIN);
  float kelembabanTanah = map(soilRaw, SOIL_ADC_KERING, SOIL_ADC_BASAH, 0, 100);
  kelembabanTanah = constrain(kelembabanTanah, 0, 100);

  float plantDistCM = readUltrasonicCM(TRIG_PLANT, ECHO_PLANT);
  int tinggiTanaman = 0;
  if (plantDistCM >= 0) {
    tinggiTanaman = round(PLANT_SENSOR_HEIGHT_CM - plantDistCM);
    if (tinggiTanaman < 0) tinggiTanaman = 0;
  }

  float tankDistCM = readUltrasonicCM(TRIG_TANK, ECHO_TANK);
  int tinggiAir = 0;       // persen (0-100), dipertahankan untuk kompatibilitas app
  float tinggiAirCM = 0;   // tinggi air aktual (cm) dari dasar tandon, dipakai klasifikasi 3-kelas
  if (tankDistCM >= 0) {
    float persen = (1.0 - (tankDistCM / TANK_HEIGHT_CM)) * 100.0;
    tinggiAir = round(constrain(persen, 0, 100));
    tinggiAirCM = constrain(TANK_HEIGHT_CM - tankDistCM, 0, TANK_HEIGHT_CM);
  }

  if (isnan(suhu) || isnan(kelembabanUdara)) {
    Serial.println("Gagal baca DHT22, skip siklus ini.");
    return;
  }

  // ---- 2. Klasifikasi Fuzzy sederhana: kelembaban tanah & tandon air ----
  // CATATAN: pompa selalu FULL OTOMATIS berdasarkan kelembaban tanah -
  // tidak ada mode manual dari app sama sekali.
  int kelasTanah = klasifikasiTanah(kelembabanTanah);
  int kelasTandon = klasifikasiTandon(tinggiAirCM);
  int kelasSuhu = klasifikasiSuhu(suhu); // monitoring saja, tidak pengaruhi pompa
  int kelasRH = klasifikasiKelembabanUdara(kelembabanUdara); // monitoring saja

  String fuzzyKeterangan = keteranganTanah(kelasTanah);
  int fuzzyPersen = persenTanah(kelasTanah);
  int fuzzyLabel = (kelasTanah == TANAH_OPTIMAL) ? 0 : 1;

  String statusTandon = keteranganTandon(kelasTandon);
  bool tankLow = (kelasTandon == TANDON_HAMPIR_HABIS); // safety interlock

  String statusSuhu = keteranganSuhu(kelasSuhu);
  String statusKelembabanUdara = keteranganKelembabanUdara(kelasRH);

  // ---- 3. Tentukan status pompa akhir (full otomatis, tidak ada mode manual) ----
  // Mulai siklus pompa baru kalau perlu siram, tandon cukup, dan pompa
  // sedang tidak dalam siklus berjalan.
  if (fuzzyLabel == 1 && !tankLow && !pumpActive) {
    pumpActive = true;
    pumpStartMillis = millis();
    pumpTargetDurationMs = durasiPompaMs(kelasTanah);
    digitalWrite(RELAY_PUMP, HIGH);
  }

  // SAFETY INTERLOCK: air tandon hampir habis -> paksa mati
  if (tankLow) {
    pumpActive = false;
    digitalWrite(RELAY_PUMP, LOW);
  }

  String statusPompa = (digitalRead(RELAY_PUMP) == HIGH) ? "Hidup" : "Mati";

  // Lampu TIDAK dikendalikan ESP32 sama sekali (dicolok manual langsung ke
  // listrik) - tidak ada pembacaan/penulisan status_lampu maupun relay lampu.

  // ---- Simpan nilai terakhir untuk ditampilkan LCD (di luar siklus kirim juga) ----
  lastSuhu = suhu;
  lastKelembabanUdara = kelembabanUdara;
  lastKelembabanTanah = kelembabanTanah;
  lastTinggiAirCM = tinggiAirCM;
  lastTinggiAir = tinggiAir;
  lastTinggiTanaman = tinggiTanaman;
  lastStatusTanah = fuzzyKeterangan;
  lastStatusTanahSingkat = keteranganTanahSingkat(kelasTanah);
  lastStatusTandon = statusTandon;
  lastStatusSuhu = statusSuhu;
  lastStatusKelembabanUdara = statusKelembabanUdara;
  lastStatusPompa = statusPompa;
  wifiSiapDipakai = (WiFi.status() == WL_CONNECTED);

  // ---- 4. Cek perintah "ambil data tinggi" dari dashboard (one-shot) ----
  bool ambilTinggi = false;
  if (Firebase.RTDB.getBool(&fbdo, "/sensor/ambil_tinggi")) {
    ambilTinggi = fbdo.boolData();
  }
  if (ambilTinggi) {
    Firebase.RTDB.setBool(&fbdo, "/sensor/ambil_tinggi", false);
  }

  // ---- 6. Kirim data ke /sensor - HANYA 7 field yang dibaca sensor_model.dart ----
  // (field lain seperti status_tanah, tinggi_air_cm, fuzzy_persen/label/keterangan,
  // status_suhu, status_kelembaban_udara TIDAK dikirim ke Firebase karena app
  // tidak membacanya - app menghitung kategorinya sendiri di sisi Flutter dari
  // nilai mentah. Variabel-variabel itu tetap dipakai secara internal untuk
  // logika pompa dan tampilan LCD, cuma tidak diteruskan ke Firebase.)
  FirebaseJson json;
  time_t nowEpoch = time(nullptr);
  struct tm timeinfo;
  localtime_r(&nowEpoch, &timeinfo);
  char lastUpdateStr[32];
  strftime(lastUpdateStr, sizeof(lastUpdateStr), "%Y-%m-%d %H:%M:%S", &timeinfo);

  json.set("suhu", suhu);
  json.set("kelembaban_tanah", kelembabanTanah);
  json.set("kelembaban_udara", kelembabanUdara);
  json.set("tinggi_air", round(tinggiAirCM));  // cm asli (dibulatkan), SAMA dengan yang tertulis di Serial Monitor - bukan persen lagi
  json.set("tinggi_tanaman", tinggiTanaman);
  json.set("esp32_status", "Online");
  json.set("last_update", String(lastUpdateStr));

  Firebase.RTDB.setJSON(&fbdo, "/sensor", &json);

  Serial.printf("Tanah:%.1f%% (%s) | Tandon:%.1fcm (%s) | Suhu:%.1fC (%s) | Udara:%.1f%% (%s) | Pompa:%s\n",
                kelembabanTanah, fuzzyKeterangan.c_str(), tinggiAirCM, statusTandon.c_str(),
                suhu, statusSuhu.c_str(), kelembabanUdara, statusKelembabanUdara.c_str(), statusPompa.c_str());
}
