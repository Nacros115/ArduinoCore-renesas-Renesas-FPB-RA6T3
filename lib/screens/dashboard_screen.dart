import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:provider/provider.dart';

import '../ble/protocol.dart';
import '../ble/puck_manager.dart';
import '../models/metric.dart';
import '../models/puck.dart';
import '../widgets/common.dart';
import 'puck_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final mgr = context.watch<PuckManager>();
    final pucks = mgr.pucks;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Capteurs', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (mgr.scanning)
            const Padding(
              padding: EdgeInsets.only(right: 4),
              child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            ),
          IconButton(
            tooltip: mgr.scanning ? 'Arrêter la recherche' : 'Rechercher les pucks',
            icon: Icon(mgr.scanning ? Icons.stop_circle_outlined : Icons.radar),
            onPressed: () => mgr.scanning ? mgr.stopScan() : mgr.startScan(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await mgr.startScan();
          for (final p in mgr.connected) {
            await mgr.refresh(p);
          }
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            if (!mgr.supported) const _Banner(Icons.bluetooth_disabled, 'Bluetooth LE non disponible sur cet appareil.'),
            if (mgr.supported && mgr.adapter != BluetoothAdapterState.on && mgr.adapter != BluetoothAdapterState.unknown)
              _Banner(Icons.bluetooth_disabled, 'Le Bluetooth est désactivé.',
                  action: TextButton(onPressed: mgr.turnOnBluetooth, child: const Text('Activer'))),
            if (pucks.isEmpty) const _EmptyState(),
            if (pucks.where((p) => p.last != null).length >= 2) _CompareStrip(pucks: pucks),
            for (final p in pucks) PuckCard(puck: p),
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner(this.icon, this.text, {this.action});
  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Card(
        color: Theme.of(context).colorScheme.errorContainer,
        child: ListTile(leading: Icon(icon), title: Text(text), trailing: action),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 80, 32, 0),
      child: Column(children: [
        Icon(Icons.sensors, size: 72, color: t.colorScheme.primary.withAlpha(160)),
        const SizedBox(height: 16),
        Text('Aucun puck trouvé pour l\'instant', style: t.textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(
          'Allumez vos pucks (bleu et vert) flashés avec le firmware PULPY et approchez-les du téléphone. '
          'Ils apparaissent ici automatiquement, sans appairage.',
          textAlign: TextAlign.center,
          style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
        ),
      ]),
    );
  }
}

/// Side-by-side summary when several pucks report: inside vs outside at a glance.
class _CompareStrip extends StatelessWidget {
  const _CompareStrip({required this.pucks});
  final List<Puck> pucks;

  @override
  Widget build(BuildContext context) {
    final live = pucks.where((p) => p.last != null).take(3).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            for (final p in live)
              Expanded(
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    PuckDot(p, size: 9),
                    const SizedBox(width: 6),
                    Flexible(child: Text(p.displayName, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelMedium)),
                  ]),
                  const SizedBox(height: 6),
                  Text('${p.last!.rhtValid ? p.last!.temperature.toStringAsFixed(1) : '—'} °C',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                  Text('${p.last!.rhtValid ? p.last!.humidity.toStringAsFixed(0) : '—'} % HR', style: Theme.of(context).textTheme.labelMedium),
                  const SizedBox(height: 4),
                  _HeadlineLevel(p),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}

class _HeadlineLevel extends StatelessWidget {
  const _HeadlineLevel(this.p);
  final Puck p;

  @override
  Widget build(BuildContext context) {
    final metric = Metric.forType(p.type).first;
    final v = metric.valueOf(p.last!);
    final lvl = metric.level(v);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: lvl.color.withAlpha(45), borderRadius: BorderRadius.circular(10)),
      child: Text('${metric.label} ${metric.format(v)}', style: TextStyle(fontSize: 11, color: lvl.color, fontWeight: FontWeight.w600)),
    );
  }
}

class PuckCard extends StatelessWidget {
  const PuckCard({super.key, required this.puck});
  final Puck puck;

  @override
  Widget build(BuildContext context) {
    final mgr = context.read<PuckManager>();
    final t = Theme.of(context);
    final m = puck.last;
    final metrics = Metric.forType(puck.type).take(4).toList();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PuckDetailScreen(puckId: puck.id))),
        child: Container(
          decoration: BoxDecoration(border: Border(left: BorderSide(color: puck.color, width: 5))),
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              PuckDot(puck),
              const SizedBox(width: 8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(puck.displayName, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  Text('${puck.type.label} · ${ago(m?.time)}${puck.rssi > -127 && puck.isOnline ? ' · ${puck.rssi} dBm' : ''}',
                      style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
                ]),
              ),
              BatteryBadge(m),
              IconButton(
                tooltip: puck.favorite ? 'Ne plus connecter automatiquement' : 'Connecter automatiquement',
                icon: Icon(puck.favorite ? Icons.star : Icons.star_border, color: puck.favorite ? const Color(0xFFF2B33D) : null),
                onPressed: () => mgr.setFavorite(puck, !puck.favorite),
              ),
            ]),
            const SizedBox(height: 10),
            if (m != null)
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.4,
                padding: const EdgeInsets.only(right: 6),
                children: [for (final metric in metrics) MetricTile(metric: metric, value: metric.valueOf(m))],
              ),
            if (m != null && m.warmingUp)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Capteur de gaz en chauffe…', style: t.textTheme.labelSmall?.copyWith(color: const Color(0xFFF2B33D))),
              ),
            const SizedBox(height: 8),
            Row(children: [
              LinkChip(puck),
              const Spacer(),
              if (puck.link == LinkState.connected)
                TextButton.icon(onPressed: () => mgr.disconnect(puck), icon: const Icon(Icons.link_off, size: 18), label: const Text('Déconnecter'))
              else
                FilledButton.tonalIcon(
                  onPressed: puck.link == LinkState.connecting || !puck.isOnline ? null : () => mgr.connect(puck),
                  icon: const Icon(Icons.link, size: 18),
                  label: const Text('Connecter'),
                ),
            ]),
            if (puck.error != null && puck.link != LinkState.connected)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(puck.error!, style: t.textTheme.labelSmall?.copyWith(color: t.colorScheme.error)),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Used by other screens to show the puck type colour legend.
String typeShort(PuckType t) => t == PuckType.indoor
    ? 'Bleu'
    : t == PuckType.outdoor
        ? 'Vert'
        : t == PuckType.fridge
            ? 'Jaune'
            : '?';
