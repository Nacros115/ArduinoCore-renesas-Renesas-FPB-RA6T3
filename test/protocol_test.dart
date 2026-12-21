// Byte vectors produced by the firmware structs (eu045_protocol.h compiled with g++), so that `flutter test`
// proves the app and the puck agree on the format.
import 'package:flutter_test/flutter_test.dart';
import 'package:pulpy_aq/advice/advisor.dart';
import 'package:pulpy_aq/ble/protocol.dart';
import 'package:pulpy_aq/map/map_model.dart';
import 'package:pulpy_aq/models/metric.dart';
import 'package:pulpy_aq/models/puck.dart';

void main() {
  test('measurement characteristic', () {
    const v = [0x11, 0x07, 0x34, 0x12, 0x2E, 0xFB, 0xD7, 0x11, 0x57, 0x02, 0x19, 0x00, 0x7B, 0x00, 0xAA, 0x05, 0x36, 0x01, 0x41, 0x01];
    final m = Measurement.fromCharacteristic(v)!;
    expect(m.type, PuckType.indoor);
    expect(m.seq, 0x1234);
    expect(m.temperature, closeTo(-12.34, 1e-9));
    expect(m.humidity, closeTo(45.67, 1e-9));
    expect(m.battery, 87);
    expect(m.periodS, 16);
    expect(m.charging, isTrue);
    expect(m.iaq, closeTo(2.5, 1e-9));
    expect(m.tvoc, closeTo(1.23, 1e-9));
    expect(m.eco2, 1450);
    expect(m.etoh, closeTo(3.10, 1e-9));
    expect(m.lux, 321);
    expect(m.oaq, isNull);
  });

  test('advertising payload', () {
    const v = [0x50, 0x47, 0x12, 0x06, 0x37, 0x34, 0x66, 0x08, 0x70, 0x17, 0x2D, 0x05, 0x2C, 0x03, 0xB0, 0x04, 0x00, 0x00, 0xE8, 0x03];
    final m = Measurement.fromAdvertising(v)!;
    expect(m.type, PuckType.outdoor);
    expect(m.battery, 55);
    expect(m.seq, 0x34);
    expect(m.temperature, closeTo(21.5, 1e-9));
    expect(m.humidity, closeTo(60.0, 1e-9));
    expect(m.oaq, closeTo(132.5, 1e-9));
    expect(m.o3, closeTo(81.2, 1e-9));
    expect(m.eco2, isNull);
    expect(Measurement.fromAdvertising([0x00, ...v.skip(1)]), isNull);
  });

  test('config round trip', () {
    const fw = [0x01, 0x02, 0x2C, 0x01, 0xE8, 0x03, 0xD0, 0x07, 0x01, 0x02, 0x00, 0x00];
    final c = PuckConfig.fromBytes(fw)!;
    expect(c.gasMode, GasMode.ulp);
    expect(c.reportPeriodS, 300);
    expect(c.rhtDelayMs, 1000);
    expect(c.advIntervalMs, 2000);
    expect(c.txPower, 1);
    expect(c.ledMode, LedMode.airQuality);
    expect(c.toBytes(), fw);
  });

  test('commands are 20 bytes', () {
    expect(PuckCommand.identify().length, 20);
    expect(PuckCommand.setName('Salon-Bleu-123456').sublist(0, 13), [0x04, ...'Salon-Bleu-1'.codeUnits]);
  });

  test('json round trip', () {
    const v = [0x11, 0x07, 0x34, 0x12, 0x2E, 0xFB, 0xD7, 0x11, 0x57, 0x02, 0x19, 0x00, 0x7B, 0x00, 0xAA, 0x05, 0x36, 0x01, 0x41, 0x01];
    final m = Measurement.fromCharacteristic(v)!;
    final back = Measurement.fromJson(m.toJson());
    expect(back.eco2, m.eco2);
    expect(back.temperature, m.temperature);
  });

  test('idw interpolation', () {
    final s = [HeatSample(0, 0, 10), HeatSample(1, 0, 20)];
    expect(idw(s, 0, 0), 10);
    expect(idw(s, 0.5, 0), closeTo(15, 1e-9));
    expect(idw(s, 5, 5, maxDist: 1), isNull);
  });

  test('advisor uses indoor + outdoor together', () {
    final inside = Puck('a', type: PuckType.indoor)
      ..last = Measurement.fromCharacteristic(
          [0x11, 0x06, 0x01, 0x00, 0x98, 0x08, 0x88, 0x13, 0x50, 0x00, 0x23, 0x00, 0x32, 0x00, 0x08, 0x07, 0x00, 0x00, 0x00, 0x00]);
    final outside = Puck('b', type: PuckType.outdoor)
      ..last = Measurement.fromCharacteristic(
          [0x12, 0x06, 0x01, 0x00, 0xD0, 0x07, 0x88, 0x13, 0x50, 0x00, 0xC8, 0x00, 0x00, 0x01, 0xC8, 0x00, 0x00, 0x00, 0x00, 0x00]);
    expect(inside.last!.eco2, 1800);
    expect(outside.last!.oaq, closeTo(20, 1e-9));
    final advice = Advisor.build([inside, outside]);
    expect(advice.first.level.index, greaterThanOrEqualTo(Level.moderate.index));
    expect(advice.any((a) => a.body.contains('L\'air extérieur est bon')), isTrue);
  });
}
