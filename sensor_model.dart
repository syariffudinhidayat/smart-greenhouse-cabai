class SensorModel {
  final double suhu;
  final double kelembabanTanah;
  final double kelembabanUdara;
  final int tinggiAir;
  final int tinggiTanaman;
  final String esp32Status;
  final String lastUpdate;

  SensorModel({
    required this.suhu,
    required this.kelembabanTanah,
    required this.kelembabanUdara,
    required this.tinggiAir,
    required this.tinggiTanaman,
    required this.esp32Status,
    required this.lastUpdate,
  });

  factory SensorModel.fromMap(Map data) {
    return SensorModel(
      suhu: (data['suhu'] as num?)?.toDouble() ?? 0,
      kelembabanTanah: (data['kelembaban_tanah'] as num?)?.toDouble() ?? 0,
      kelembabanUdara: (data['kelembaban_udara'] as num?)?.toDouble() ?? 0,
      tinggiAir: (data['tinggi_air'] as num?)?.toInt() ?? 0,
      tinggiTanaman: (data['tinggi_tanaman'] as num?)?.toInt() ?? 0,
      esp32Status: data['esp32_status']?.toString() ?? 'Offline',
      lastUpdate: data['last_update']?.toString() ?? '-',
    );
  }
}