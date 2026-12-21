import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../advice/advisor.dart';
import '../ble/puck_manager.dart';
import '../models/metric.dart';

class AdviceScreen extends StatelessWidget {
  const AdviceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final mgr = context.watch<PuckManager>();
    final advice = Advisor.build(mgr.pucks);
    final t = Theme.of(context);
    final worst = advice.where((a) => a.level != Level.unknown).fold<Level?>(
        null, (w, a) => w == null || a.level.index > w.index ? a.level : w);

    return Scaffold(
      appBar: AppBar(title: const Text('Conseils', style: TextStyle(fontWeight: FontWeight.w700))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (worst != null)
            Card(
              color: worst.color.withAlpha(45),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(children: [
                  Icon(
                    worst.index <= Level.fair.index ? Icons.sentiment_satisfied_alt : Icons.sentiment_dissatisfied,
                    size: 42,
                    color: worst.color,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                        worst.index <= Level.fair.index ? 'Tout va bien' : 'Action recommandée',
                        style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: worst.color),
                      ),
                      Text('${advice.where((a) => a.level.index >= Level.moderate.index && a.level != Level.unknown).length} point(s) d\'attention',
                          style: t.textTheme.bodySmall),
                    ]),
                  ),
                ]),
              ),
            ),
          for (final a in advice)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: a.level.color.withAlpha(45), borderRadius: BorderRadius.circular(12)),
                    child: Icon(a.icon, color: a.level.color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(a.title, style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(a.body, style: t.textTheme.bodyMedium),
                    ]),
                  ),
                ]),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Text(
              'Repères : eCO₂ < 800 ppm (bon) et > 1 400 ppm (air confiné) ; COV totaux selon les niveaux de l\'Umweltbundesamt ; '
              'indice extérieur selon les tranches AQI de l\'US EPA. Les pucks sont des kits d\'évaluation : ces conseils ne remplacent pas '
              'un appareil de mesure certifié.',
              style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
