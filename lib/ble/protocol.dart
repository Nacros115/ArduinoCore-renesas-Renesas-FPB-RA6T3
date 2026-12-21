// Over-the-air format of the EU045 puck firmware (PULPY_GEMINI_ELRS).
// Mirror of libraries/EU045_Puck/src/eu045_protocol.h - keep both in sync. Everything is little endian.
import 'dart:convert';
import 'dart:typed_data';

class Eu045Uuids {
  static const service = 'a1b20001-5055-4c50-5947-454d494e4931';
  static const meas = 'a1b20002-5055-4c50-5947-454d494e4931';
  static const config = 'a1b20003-5055-4c50-5947-454d494e4931';
  static const info = 'a1b20004-5055-4c50-5947-454d494e4931';
  static const cmd = 'a1b20005-5055-4c50-5947-454d494e4931';
}

const int kCompanyId = 0xFFFF;
const int kProtocolVersion = 1;

/// Housing colour / gas sensor of the puck.
enum PuckType {
  unknown(0, 'Inconnu'),
  indoor(1, 'Intérieur (bleu)'),
  outdoor(2, 'Extérieur (vert)'),
  fridge(3, 'Réfrigérateur (jaune)');

  const PuckType(this.code, this.label);
  final int code;
  final String label;

  static PuckType fromCode(int c) =>
      PuckType.values.firstWhere((t) => t.code == c, orElse: () => PuckType.unknown);
}

class MeasFlags {
  static const charging = 1 << 0;
  static const gasValid = 1 << 1;
  static const rhtValid = 1 << 2;
  static const warmup = 1 << 3;
  static const alsValid = 1 << 4;
  static const linkError = 1 << 7;
}

/// One sample sent by a puck (notification or advertising).
class Measurement {
  Measurement({
    required this.time,
    required this.type,
    required this.flags,
    required this.seq,
    required this.temperature,
    required this.humidity,
    required this.battery,
    required this.g0,
    required this.g1,
    required this.g2,
    required this.g3,
    required this.lux,
    this.periodS = 0,
  });

  final DateTime time;
  final PuckType type;
  final int flags;
  final int seq;
  final double temperature; // degC
  final double humidity; // %
  final int battery; // %
  final int g0, g1, g2, g3; // raw gas fields, see getters
  final int lux;
  final int periodS;

  bool get charging => flags & MeasFlags.charging != 0;
  bool get gasValid => flags & MeasFlags.gasValid != 0;
  bool get rhtValid => flags & MeasFlags.rhtValid != 0;
  bool get warmingUp => flags & MeasFlags.warmup != 0;
  bool get luxValid => flags & MeasFlags.alsValid != 0;
  bool get linkError => flags & MeasFlags.linkError != 0;

  // indoor (ZMOD4410)
  double? get iaq => type == PuckType.indoor && gasValid ? g0 / 10.0 : null;
  double? get tvoc => type == PuckType.indoor && gasValid ? g1 / 100.0 : null; // mg/m3
  int? get eco2 => type == PuckType.indoor && gasValid ? g2 : null; // ppm
  double? get etoh => type == PuckType.indoor && gasValid ? g3 / 100.0 : null; // ppm
  // outdoor (ZMOD4510)
  double? get oaq => type == PuckType.outdoor && gasValid ? g0 / 10.0 : null; // EPA AQI
  double? get o3 => type == PuckType.outdoor && gasValid ? g1 / 10.0 : null; // ppb
  double? get oaqFast => type == PuckType.outdoor && gasValid ? g2 / 10.0 : null;
  // fridge (ZMOD4450)
  int? get raqControl => type == PuckType.fridge && gasValid ? g0 : null;
  double? get raqRatio => type == PuckType.fridge && gasValid ? g1 / 100.0 : null;

  static Measurement? _parse(ByteData b, int o, {required bool fromAdv}) {
    final verType = b.getUint8(o + (fromAdv ? 2 : 0));
    if ((verType >> 4) != kProtocolVersion) return null;
    final type = PuckType.fromCode(verType & 0x0F);
    if (fromAdv) {
      // magic[2] ver_type flags battery seq temp rh g0 g1 g2 g3 lux
      return Measurement(
        time: DateTime.now(),
        type: type,
        flags: b.getUint8(o + 3),
        battery: b.getUint8(o + 4),
        seq: b.getUint8(o + 5),
        temperature: b.getInt16(o + 6, Endian.little) / 100.0,
        humidity: b.getUint16(o + 8, Endian.little) / 100.0,
        g0: b.getUint16(o + 10, Endian.little),
        g1: b.getUint16(o + 12, Endian.little),
        g2: b.getUint16(o + 14, Endian.little),
        g3: b.getUint16(o + 16, Endian.little),
        lux: b.getUint16(o + 18, Endian.little),
      );
    }
    // ver_type flags seq temp rh battery period_s8 g0 g1 g2 g3 lux
    return Measurement(
      time: DateTime.now(),
      type: type,
      flags: b.getUint8(o + 1),
      seq: b.getUint16(o + 2, Endian.little),
      temperature: b.getInt16(o + 4, Endian.little) / 100.0,
      humidity: b.getUint16(o + 6, Endian.little) / 100.0,
      battery: b.getUint8(o + 8),
      periodS: b.getUint8(o + 9) * 8,
      g0: b.getUint16(o + 10, Endian.little),
      g1: b.getUint16(o + 12, Endian.little),
      g2: b.getUint16(o + 14, Endian.little),
      g3: b.getUint16(o + 16, Endian.little),
      lux: b.getUint16(o + 18, Endian.little),
    );
  }

  /// 20-byte MEAS characteristic value.
  static Measurement? fromCharacteristic(List<int> v) {
    if (v.length < 20) return null;
    return _parse(ByteData.sublistView(Uint8List.fromList(v)), 0, fromAdv: false);
  }

  /// Manufacturer data payload (after the company ID): starts with 'P','G'.
  static Measurement? fromAdvertising(List<int> v) {
    if (v.length < 20 || v[0] != 0x50 || v[1] != 0x47) return null;
    return _parse(ByteData.sublistView(Uint8List.fromList(v)), 0, fromAdv: true);
  }

  Map<String, dynamic> toJson() => {
        't': time.millisecondsSinceEpoch,
        'ty': type.code,
        'f': flags,
        's': seq,
        'T': temperature,
        'H': humidity,
        'b': battery,
        'g': [g0, g1, g2, g3],
        'l': lux,
      };

  static Measurement fromJson(Map<String, dynamic> j) {
    final g = (j['g'] as List).cast<num>();
    return Measurement(
      time: DateTime.fromMillisecondsSinceEpoch(j['t'] as int),
      type: PuckType.fromCode(j['ty'] as int),
      flags: j['f'] as int,
      seq: j['s'] as int,
      temperature: (j['T'] as num).toDouble(),
      humidity: (j['H'] as num).toDouble(),
      battery: j['b'] as int,
      g0: g[0].toInt(),
      g1: g[1].toInt(),
      g2: g[2].toInt(),
      g3: g[3].toInt(),
      lux: j['l'] as int,
    );
  }
}

/// Gas sensor operating mode on the RL78.
enum GasMode {
  standard(1, 'Standard'),
  ulp(2, 'Ultra basse conso');

  const GasMode(this.code, this.label);
  final int code;
  final String label;
  static GasMode fromCode(int c) => c == 2 ? GasMode.ulp : GasMode.standard;
}

enum LedMode {
  off(0, 'Éteintes'),
  heartbeat(1, 'Battement'),
  airQuality(2, 'Couleur qualité d\'air');

  const LedMode(this.code, this.label);
  final int code;
  final String label;
  static LedMode fromCode(int c) => LedMode.values.firstWhere((m) => m.code == c, orElse: () => LedMode.heartbeat);
}

/// 12-byte CONFIG characteristic.
class PuckConfig {
  PuckConfig({
    this.gasMode = GasMode.standard,
    this.reportPeriodS = 3,
    this.rhtDelayMs = 0,
    this.advIntervalMs = 1000,
    this.txPower = 0,
    this.ledMode = LedMode.heartbeat,
    this.typeOverride = 0,
  });

  GasMode gasMode;
  int reportPeriodS; // 1..3600
  int rhtDelayMs; // 0 = RL78 default
  int advIntervalMs; // 100..10240
  int txPower; // 0 high, 1 mid, 2 low
  LedMode ledMode;
  int typeOverride; // 0 auto

  PuckConfig copy() => PuckConfig(
        gasMode: gasMode,
        reportPeriodS: reportPeriodS,
        rhtDelayMs: rhtDelayMs,
        advIntervalMs: advIntervalMs,
        txPower: txPower,
        ledMode: ledMode,
        typeOverride: typeOverride,
      );

  static PuckConfig? fromBytes(List<int> v) {
    if (v.length < 12) return null;
    final b = ByteData.sublistView(Uint8List.fromList(v));
    return PuckConfig(
      gasMode: GasMode.fromCode(b.getUint8(1)),
      reportPeriodS: b.getUint16(2, Endian.little),
      rhtDelayMs: b.getUint16(4, Endian.little),
      advIntervalMs: b.getUint16(6, Endian.little),
      txPower: b.getUint8(8),
      ledMode: LedMode.fromCode(b.getUint8(9)),
      typeOverride: b.getUint8(10),
    );
  }

  List<int> toBytes() {
    final b = ByteData(12);
    b.setUint8(0, kProtocolVersion);
    b.setUint8(1, gasMode.code);
    b.setUint16(2, reportPeriodS.clamp(1, 3600), Endian.little);
    b.setUint16(4, rhtDelayMs.clamp(0, 60000), Endian.little);
    b.setUint16(6, advIntervalMs.clamp(100, 10240), Endian.little);
    b.setUint8(8, txPower.clamp(0, 2));
    b.setUint8(9, ledMode.code);
    b.setUint8(10, typeOverride.clamp(0, 3));
    b.setUint8(11, 0);
    return b.buffer.asUint8List();
  }
}

/// 20-byte INFO characteristic.
class PuckInfo {
  PuckInfo(this.fwMajor, this.fwMinor, this.type, this.rl78Addr, this.rl78Fw, this.zmodPid, this.tracking, this.bdAddr);
  final int fwMajor, fwMinor;
  final PuckType type;
  final int rl78Addr, rl78Fw, zmodPid;
  final List<int> tracking, bdAddr;

  String get firmware => '$fwMajor.$fwMinor';
  String get address =>
      bdAddr.reversed.map((e) => e.toRadixString(16).padLeft(2, '0')).join(':').toUpperCase();

  static PuckInfo? fromBytes(List<int> v) {
    if (v.length < 20) return null;
    final b = ByteData.sublistView(Uint8List.fromList(v));
    return PuckInfo(v[0], v[1], PuckType.fromCode(v[2]), v[3], b.getUint16(4, Endian.little),
        b.getUint16(6, Endian.little), v.sublist(8, 14), v.sublist(14, 20));
  }
}

/// CMD characteristic payloads (always 20 bytes, zero padded).
class PuckCommand {
  static List<int> _pad(List<int> v) => [...v, ...List.filled(20 - v.length, 0)];
  static List<int> identify([int seconds = 5]) => _pad([0x01, seconds.clamp(1, 60)]);
  static List<int> reboot() => _pad([0x02]);
  static List<int> factoryReset() => _pad([0x03]);
  static List<int> setName(String name) {
    final bytes = ascii.encode(name.replaceAll(RegExp(r'[^\x20-\x7E]'), '?'));
    return _pad([0x04, ...bytes.take(12)]);
  }

  static List<int> rl78Reset() => _pad([0x05]);
  static List<int> sampleNow() => _pad([0x06]);
}
