import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../ble/puck_manager.dart';
import '../theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final mgr = context.watch<PuckManager>();
    final t = Theme.of(context);
    final samples = mgr.pucks.fold<int>(0, (n, p) => n + p.history.length);

    return Scaffold(
      appBar: AppBar(title: const Text('Réglages', style: TextStyle(fontWeight: FontWeight.w700))),
      body: ListView(children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Thème', style: t.textTheme.titleSmall),
              const SizedBox(height: 8),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_outlined), label: Text('Foncé')),
                  ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_outlined), label: Text('Clair')),
                  ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto_outlined), label: Text('Système')),
                ],
                selected: {s.themeMode},
                onSelectionChanged: (v) => s.setTheme(v.first),
              ),
            ]),
          ),
        ),
        Card(
          child: Column(children: [
            SwitchListTile(
              secondary: const Icon(Icons.radar),
              title: const Text('Recherche automatique'),
              subtitle: const Text('Écoute en permanence les pucks à portée (données sans connexion)'),
              value: s.autoScan,
              onChanged: (v) {
                s.setAutoScan(v);
                v ? mgr.startScan() : mgr.stopScan();
              },
            ),
            ListTile(
              leading: const Icon(Icons.star_outline),
              title: const Text('Connexion automatique'),
              subtitle: const Text('Touchez l\'étoile d\'un puck dans l\'onglet Capteurs : il se connecte dès qu\'il est à portée'),
            ),
          ]),
        ),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.table_chart_outlined),
              title: const Text('Exporter l\'historique (CSV)'),
              subtitle: Text('$samples mesures enregistrées'),
              onTap: samples == 0
                  ? null
                  : () async {
                      final store = mgr.store;
                      final f = await store.writeText('pulpy_aq_export.csv', mgr.exportCsv());
                      await Share.shareXFiles([XFile(f.path)], text: 'Mesures PULPY AQ');
                    },
            ),
            ListTile(
              leading: const Icon(Icons.delete_sweep_outlined),
              title: const Text('Effacer tout l\'historique'),
              onTap: samples == 0
                  ? null
                  : () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Effacer l\'historique ?'),
                          content: const Text('Toutes les mesures de tous les pucks seront supprimées du téléphone.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
                            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Effacer')),
                          ],
                        ),
                      );
                      if (ok == true) {
                        for (final p in mgr.pucks) {
                          await mgr.clearHistory(p);
                        }
                      }
                    },
            ),
          ]),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('PULPY AQ 1.0', style: t.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(
                'Application compagnon des pucks Renesas EU045 (bleu : intérieur ZMOD4410, vert : extérieur ZMOD4510) '
                'flashés avec le firmware Arduino PULPY_GEMINI_ELRS. Fonds de carte © OpenStreetMap.',
                style: t.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Text('Données : ${mgr.store.path}',
                  style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
            ]),
          ),
        ),
      ]),
    );
  }
}
