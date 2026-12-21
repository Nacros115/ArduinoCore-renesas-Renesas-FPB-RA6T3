import 'package:flutter/material.dart';

import '../ble/protocol.dart';

/// Quality level used for colours and advice.
enum Level {
  good('Bon', Color(0xFF34C77B)),
  fair('Correct', Color(0xFFB8D44A)),
  moderate('Moyen', Color(0xFFF2B33D)),
  poor('Mauvais', Color(0xFFF2724B)),
  bad('Très mauvais', Color(0xFFD9475B)),
  unknown('—', Color(0xFF7A8290));

  const Level(this.label, this.color);
  final String label;
  final Color color;
}

/// A measured quantity the app can display, chart and map.
enum Metric {
  temperature('Température', '°C', 1, Icons.thermostat),
  humidity('Humidité', '%', 0, Icons.water_drop_outlined),
  iaq('Indice IAQ', '', 1, Icons.home_outlined),
  eco2('eCO₂', 'ppm', 0, Icons.co2),
  tvoc('COV totaux', 'mg/m³', 2, Icons.blur_on),
  etoh('Éthanol', 'ppm', 2, Icons.local_bar_outlined),
  oaq('Indice air ext.', 'AQI', 0, Icons.park_outlined),
  o3('Ozone', 'ppb', 0, Icons.wb_sunny_outlined),
  lux('Luminosité', 'lx', 0, Icons.light_mode_outlined),
  battery('Batterie', '%', 0, Icons.battery_std);

  const Metric(this.label, this.unit, this.decimals, this.icon);
  final String label;
  final String unit;
  final int decimals;
  final IconData icon;

  double? valueOf(Measurement m) {
    switch (this) {
      case Metric.temperature:
        return m.rhtValid ? m.temperature : null;
      case Metric.humidity:
        return m.rhtValid ? m.humidity : null;
      case Metric.iaq:
        return m.iaq;
      case Metric.eco2:
        return m.eco2?.toDouble();
      case Metric.tvoc:
        return m.tvoc;
      case Metric.etoh:
        return m.etoh;
      case Metric.oaq:
        return m.oaq;
      case Metric.o3:
        return m.o3;
      case Metric.lux:
        return m.luxValid ? m.lux.toDouble() : null;
      case Metric.battery:
        return m.battery.toDouble();
    }
  }

  String format(double? v) => v == null ? '—' : v.toStringAsFixed(decimals);

  /// Metrics shown for a puck type, most important first.
  static List<Metric> forType(PuckType t) {
    switch (t) {
      case PuckType.indoor:
        return [Metric.iaq, Metric.eco2, Metric.tvoc, Metric.temperature, Metric.humidity, Metric.etoh, Metric.lux];
      case PuckType.outdoor:
        return [Metric.oaq, Metric.o3, Metric.temperature, Metric.humidity, Metric.lux];
      default:
        return [Metric.temperature, Metric.humidity, Metric.lux];
    }
  }

  /// Air-quality / comfort level of a value.
  Level level(double? v) {
    if (v == null) return Level.unknown;
    switch (this) {
      case Metric.iaq: // German UBA scale used by the ZMOD4410 IAQ 2nd gen algorithm
        return v < 2 ? Level.good : v < 3 ? Level.fair : v < 4 ? Level.moderate : v < 5 ? Level.poor : Level.bad;
      case Metric.eco2:
        return v < 800 ? Level.good : v < 1000 ? Level.fair : v < 1400 ? Level.moderate : v < 2000 ? Level.poor : Level.bad;
      case Metric.tvoc: // UBA TVOC guide levels
        return v < 0.3 ? Level.good : v < 1 ? Level.fair : v < 3 ? Level.moderate : v < 10 ? Level.poor : Level.bad;
      case Metric.oaq: // US EPA AQI bands
        return v <= 50 ? Level.good : v <= 100 ? Level.fair : v <= 150 ? Level.moderate : v <= 200 ? Level.poor : Level.bad;
      case Metric.o3: // ppb, 8 h US EPA standard is 70 ppb
        return v < 50 ? Level.good : v < 70 ? Level.fair : v < 85 ? Level.moderate : v < 105 ? Level.poor : Level.bad;
      case Metric.humidity:
        if (v < 25 || v > 75) return Level.poor;
        if (v < 30 || v > 65) return Level.moderate;
        if (v < 40 || v > 60) return Level.fair;
        return Level.good;
      case Metric.temperature:
        if (v < 15 || v > 30) return Level.poor;
        if (v < 17 || v > 27) return Level.moderate;
        if (v < 19 || v > 24) return Level.fair;
        return Level.good;
      case Metric.battery:
        return v < 10 ? Level.bad : v < 20 ? Level.poor : v < 40 ? Level.fair : Level.good;
      default:
        return Level.unknown;
    }
  }

  /// Fixed colour scale for the heatmap (min / max of the gradient).
  (double, double) get heatRange {
    switch (this) {
      case Metric.temperature:
        return (15, 30);
      case Metric.humidity:
        return (20, 80);
      case Metric.iaq:
        return (1, 5);
      case Metric.eco2:
        return (400, 2000);
      case Metric.tvoc:
        return (0, 3);
      case Metric.etoh:
        return (0, 5);
      case Metric.oaq:
        return (0, 200);
      case Metric.o3:
        return (20, 120);
      case Metric.lux:
        return (0, 1000);
      case Metric.battery:
        return (0, 100);
    }
  }
}

/// green -> yellow -> red gradient for t in 0..1
Color heatColor(double t, {double opacity = 0.55}) {
  t = t.clamp(0.0, 1.0);
  const stops = [Color(0xFF2E9BD6), Color(0xFF34C77B), Color(0xFFF2D43D), Color(0xFFF2724B), Color(0xFFD9475B)];
  final x = t * (stops.length - 1);
  final i = x.floor().clamp(0, stops.length - 2);
  final c = Color.lerp(stops[i], stops[i + 1], x - i)!;
  return c.withAlpha((opacity * 255).round());
}
