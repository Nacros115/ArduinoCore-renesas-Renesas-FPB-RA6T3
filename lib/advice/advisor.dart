import 'package:flutter/material.dart';

import '../ble/protocol.dart';
import '../models/metric.dart';
import '../models/puck.dart';

class Advice {
  Advice(this.level, this.icon, this.title, this.body, {this.puck});
  final Level level;
  final IconData icon;
  final String title;
  final String body;
  final String? puck;
}

/// Turns the latest measurements into practical advice. Uses both pucks together: an indoor reading is compared
/// with the outdoor one before telling the user to open the windows.
class Advisor {
  static const _fresh = Duration(minutes: 15);

  static List<Advice> build(List<Puck> pucks) {
    final now = DateTime.now();
    final live = pucks.where((p) => p.last != null && now.difference(p.last!.time) < _fresh).toList();
    final indoor = live.where((p) => p.type == PuckType.indoor).toList();
    final outdoor = live.where((p) => p.type == PuckType.outdoor).toList();
    final out = <Advice>[];

    // outdoor context, used by the indoor advice
    Level? outsideLevel;
    double? outsideAqi, outsideO3;
    for (final p in outdoor) {
      final m = p.last!;
      if (m.oaq != null) {
        outsideAqi = m.oaq;
        outsideLevel = Metric.oaq.level(m.oaq);
      }
      outsideO3 = m.o3 ?? outsideO3;
    }
    final outsideOk = outsideLevel == null || outsideLevel.index <= Level.fair.index;

    for (final p in indoor) {
      final m = p.last!;
      final n = p.displayName;
      if (m.warmingUp) {
        out.add(Advice(Level.unknown, Icons.hourglass_top, 'Capteur en chauffe',
            'Le capteur de gaz de "$n" se stabilise : les valeurs de COV et d\'eCO₂ ne sont pas encore fiables. '
            'Comptez quelques minutes après chaque démarrage, et jusqu\'à 48 h lors de la toute première mise en service.',
            puck: n));
        continue;
      }
      final co2 = m.eco2;
      if (co2 != null && co2 >= 1000) {
        final strong = co2 >= 1400;
        out.add(Advice(
            strong ? Level.poor : Level.moderate,
            Icons.air,
            strong ? 'Air confiné : aérez maintenant' : 'Pensez à aérer',
            outsideOk
                ? 'eCO₂ à $co2 ppm dans "$n". Ouvrez grand les fenêtres 5 à 10 minutes (courant d\'air) plutôt qu\'une fenêtre entrouverte longtemps.'
                    '${outsideAqi != null ? ' L\'air extérieur est bon (AQI ${outsideAqi.toStringAsFixed(0)}).' : ''}'
                : 'eCO₂ à $co2 ppm dans "$n", mais l\'air extérieur est dégradé (AQI ${outsideAqi?.toStringAsFixed(0)}). '
                    'Aérez brièvement (3 à 5 min) et privilégiez la VMC ou un purificateur.',
            puck: n));
      }
      final tvoc = m.tvoc;
      if (tvoc != null && tvoc >= 1) {
        out.add(Advice(tvoc >= 3 ? Level.poor : Level.moderate, Icons.cleaning_services_outlined, 'Composés organiques volatils élevés',
            '${tvoc.toStringAsFixed(2)} mg/m³ dans "$n". Sources fréquentes : produits ménagers, désodorisants, bougies, peinture, '
            'meubles neufs, cuisson. Aérez et éloignez la source ; évitez de mélanger les produits d\'entretien.',
            puck: n));
      }
      final etoh = m.etoh;
      if (etoh != null && etoh >= 5) {
        out.add(Advice(Level.moderate, Icons.local_bar_outlined, 'Alcool / solvants détectés',
            '${etoh.toStringAsFixed(1)} ppm d\'éthanol près de "$n" : gel hydroalcoolique, nettoyant vitres, boissons, solvants.',
            puck: n));
      }
      final iaq = m.iaq;
      if (iaq != null && iaq < 2 && (co2 == null || co2 < 800)) {
        out.add(Advice(Level.good, Icons.check_circle_outline, 'Bon air intérieur',
            'Indice IAQ ${iaq.toStringAsFixed(1)} dans "$n" : rien à faire.', puck: n));
      }
    }

    // comfort, every puck that has a humidity/temperature sensor
    for (final p in live) {
      final m = p.last!;
      if (!m.rhtValid) continue;
      final n = p.displayName;
      final indoorPuck = p.type != PuckType.outdoor;
      if (indoorPuck) {
        if (m.humidity > 65) {
          out.add(Advice(m.humidity > 75 ? Level.poor : Level.moderate, Icons.water_damage_outlined, 'Humidité élevée',
              '${m.humidity.toStringAsFixed(0)} % dans "$n" : risque de moisissures et d\'acariens. Aérez après douche et cuisine, '
              'séchez le linge dehors, vérifiez la VMC. Visez 40 à 60 %.',
              puck: n));
        } else if (m.humidity < 30) {
          out.add(Advice(Level.moderate, Icons.water_drop_outlined, 'Air trop sec',
              '${m.humidity.toStringAsFixed(0)} % dans "$n" : yeux et gorge irrités. Baissez un peu le chauffage, '
              'aérez moins longtemps par temps froid, un humidificateur ou des plantes peuvent aider.',
              puck: n));
        }
        if (m.temperature > 27) {
          out.add(Advice(Level.moderate, Icons.thermostat, 'Il fait chaud',
              '${m.temperature.toStringAsFixed(1)} °C dans "$n". Fermez volets et fenêtres en journée, aérez la nuit quand il fait plus frais dehors.',
              puck: n));
        } else if (m.temperature < 17) {
          out.add(Advice(Level.fair, Icons.ac_unit, 'Il fait frais',
              '${m.temperature.toStringAsFixed(1)} °C dans "$n". 19 °C suffisent dans les pièces à vivre, 17 °C dans les chambres.',
              puck: n));
        }
      }
      if (m.battery <= 15 && !m.charging) {
        out.add(Advice(Level.poor, Icons.battery_alert, 'Batterie faible',
            '"$n" est à ${m.battery} %. Posez-le sur un chargeur Qi ou branchez-le en micro-USB.', puck: n));
      }
    }

    // outdoor
    for (final p in outdoor) {
      final m = p.last!;
      final n = p.displayName;
      if (m.warmingUp) {
        out.add(Advice(Level.unknown, Icons.hourglass_top, 'Capteur extérieur en chauffe',
            'Le capteur d\'ozone de "$n" se stabilise, les valeurs arrivent dans quelques minutes.', puck: n));
        continue;
      }
      final aqi = m.oaq;
      final lvl = Metric.oaq.level(aqi);
      if (aqi != null && lvl.index >= Level.moderate.index) {
        out.add(Advice(lvl, Icons.masks_outlined, 'Qualité de l\'air extérieur dégradée',
            'AQI ${aqi.toStringAsFixed(0)} près de "$n". Gardez les fenêtres fermées, reportez le sport en extérieur, '
            'surtout pour les enfants, les personnes âgées et les asthmatiques.',
            puck: n));
      } else if (aqi != null && lvl == Level.fair) {
        out.add(Advice(Level.fair, Icons.info_outline, 'Air extérieur correct',
            'AQI ${aqi.toStringAsFixed(0)} : les personnes sensibles peuvent limiter les efforts prolongés dehors.', puck: n));
      } else if (aqi != null) {
        out.add(Advice(Level.good, Icons.park_outlined, 'Bon air extérieur', 'AQI ${aqi.toStringAsFixed(0)} près de "$n".', puck: n));
      }
      final o3 = m.o3 ?? outsideO3;
      if (o3 != null && o3 >= 70) {
        out.add(Advice(Level.poor, Icons.wb_sunny_outlined, 'Pic d\'ozone',
            '${o3.toStringAsFixed(0)} ppb d\'ozone. L\'ozone culmine l\'après-midi par temps chaud et ensoleillé : '
            'aérez tôt le matin, évitez l\'effort physique dehors entre 12 h et 18 h.',
            puck: n));
      }
    }

    if (indoor.isNotEmpty && outdoor.isNotEmpty) {
      final inMax = indoor.map((p) => p.last!.eco2 ?? 0).fold<int>(0, (a, b) => a > b ? a : b);
      if (inMax < 1000 && outsideOk) {
        out.add(Advice(Level.good, Icons.compare_arrows, 'Intérieur et extérieur au vert',
            'Les deux capteurs indiquent un air de bonne qualité.'));
      }
    }

    if (live.isEmpty) {
      out.add(Advice(Level.unknown, Icons.bluetooth_searching, 'Aucune mesure récente',
          'Approchez-vous des pucks ou connectez-les depuis l\'onglet Capteurs pour obtenir des conseils.'));
    }

    out.sort((a, b) => _rank(b.level).compareTo(_rank(a.level))); // worst first
    return out;
  }

  static int _rank(Level l) => l == Level.unknown ? 2 : l.index;
}
