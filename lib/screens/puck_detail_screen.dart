import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../ble/protocol.dart';
import '../ble/puck_manager.dart';
import '../models/metric.dart';
import '../models/puck.dart';
import '../widgets/common.dart';
import '../widgets/history_chart.dart';
import 'puck_settings_sheet.dart';

class PuckDetailScreen extends StatefulWidget {
  const PuckDetailScreen({super.key, required this.puckId});
  final String puckId;

  @override
  State<PuckDetailScreen> createState() => _PuckDetailScreenState();
}

class _PuckDetailScreenState extends State<PuckDetailScreen> {
  Metric? _metric;
  Duration _window = const Duration(hours: 1);

  static const _windows = {
    '15 min': Duration(minutes: 15),
    '1 h': Duration(hours: 1),
    '6 h': Duration(hours: 6),
    '24 h': Duration(hours: 24),
    '7 j': Duration(days: 7),
  };

  @override
  Widget build(BuildContext context) {
    final mgr = context.watch<PuckManager>();
    final p = mgr.byId(widget.puckId);
    if (p == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Puck supprimé')));
    }
    final t = Theme.of(context);
    final metrics = Metric.forType(p.type);
    final metric = _metric != null && metrics.contains(_metric) ? _metric! : metrics.first;
    final m = p.last;
    final connected = p.link == LinkState.connected;

    return Scaffold(
      appBar: AppBar(
        title: Row(children: [PuckDot(p), const SizedBox(width: 10), Flexible(child: Text(p.displayName))]),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) => _menu(context, mgr, p, v),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'rename', child: Text('Renommer dans l\'app')),
              if (connected) const PopupMenuItem(value: 'name', child: Text('Changer le nom Bluetooth')),
              if (connected) const PopupMenuItem(value: 'reboot', child: Text('Redémarrer le puck')),
              const PopupMenuItem(value: 'clear', child: Text('Effacer l\'historique')),
              const PopupMenuItem(value: 'forget', child: Text('Oublier ce puck')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  LinkChip(p),
                  const SizedBox(width: 8),
                  BatteryBadge(m),
                  if (m?.charging == true) const Text(' en charge', style: TextStyle(fontSize: 12)),
                  const Spacer(),
                  Text(ago(m?.time), style: t.textTheme.labelSmall),
                ]),
                const SizedBox(height: 12),
                if (m == null)
                  const Text('Pas encore de mesure.')
                else
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.9,
                    children: [
                      for (final mt in metrics)
                        MetricTile(metric: mt, value: mt.valueOf(m), big: true, onTap: () => setState(() => _metric = mt)),
                    ],
                  ),
              ]),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text('Historique · ${metric.label}', style: t.textTheme.titleSmall),
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(children: [
                    for (final e in _windows.entries)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(e.key),
                          selected: _window == e.value,
                          onSelected: (_) => setState(() => _window = e.value),
                        ),
                      ),
                  ]),
                ),
                HistoryChart(history: p.history, metric: metric, window: _window, color: p.color),
              ]),
            ),
          ),
          Card(
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.tune),
                title: const Text('Échantillonnage et réglages'),
                subtitle: Text(p.config == null
                    ? (connected ? 'Lecture…' : 'Connectez-vous pour modifier')
                    : 'Mesure toutes les ${periodLabel(p.config!.reportPeriodS)} · gaz ${p.config!.gasMode.label.toLowerCase()}'),
                trailing: const Icon(Icons.chevron_right),
                enabled: connected && p.config != null,
                onTap: () => showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) => PuckSettingsSheet(puck: p),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.flare),
                title: const Text('Identifier (faire clignoter)'),
                enabled: connected,
                onTap: () => mgr.command(p, PuckCommand.identify(5)),
              ),
              ListTile(
                leading: const Icon(Icons.refresh),
                title: const Text('Mesurer maintenant'),
                enabled: connected,
                onTap: () => mgr.command(p, PuckCommand.sampleNow()),
              ),
              if (!connected)
                ListTile(
                  leading: const Icon(Icons.link),
                  title: const Text('Connecter'),
                  enabled: p.isOnline && p.link != LinkState.connecting,
                  onTap: () => mgr.connect(p),
                ),
            ]),
          ),
          if (p.info != null) _InfoCard(p),
        ],
      ),
    );
  }

  Future<void> _menu(BuildContext context, PuckManager mgr, Puck p, String v) async {
    switch (v) {
      case 'rename':
        {
          final s = await _ask(context, 'Nom dans l\'app', p.alias ?? p.name, 30);
          if (s != null) mgr.rename(p, s);
        }
      case 'name':
        {
          final s = await _ask(context, 'Nom Bluetooth (12 caractères max.)', p.name, 12);
          if (s != null) await mgr.command(p, PuckCommand.setName(s));
        }
      case 'reboot':
        await mgr.command(p, PuckCommand.reboot());
      case 'clear':
        await mgr.clearHistory(p);
      case 'forget':
        await mgr.forget(p);
        if (context.mounted) Navigator.of(context).pop();
    }
  }

  Future<String?> _ask(BuildContext context, String title, String initial, int max) {
    final c = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: c, maxLength: max, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('OK')),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard(this.p);
  final Puck p;

  @override
  Widget build(BuildContext context) {
    final i = p.info!;
    String hex(int v, [int w = 4]) => '0x${v.toRadixString(16).padLeft(w, '0').toUpperCase()}';
    final rows = {
      'Firmware RA4W1': i.firmware,
      'Firmware RL78': hex(i.rl78Fw),
      'Capteur de gaz': '${i.type.label} (PID ${hex(i.zmodPid)})',
      'Adresse I²C RL78': hex(i.rl78Addr, 2),
      'Adresse Bluetooth': i.address,
      'Identifiant': p.id,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Informations', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          for (final e in rows.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                Expanded(child: Text(e.key, style: Theme.of(context).textTheme.bodySmall)),
                Text(e.value, style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
              ]),
            ),
        ]),
      ),
    );
  }
}
