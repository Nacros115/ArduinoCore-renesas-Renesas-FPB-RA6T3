import 'package:flutter/material.dart';

import '../ble/protocol.dart';
import '../models/metric.dart';
import '../models/puck.dart';

/// Coloured value tile: label, value, unit, level.
class MetricTile extends StatelessWidget {
  const MetricTile({super.key, required this.metric, required this.value, this.big = false, this.onTap});

  final Metric metric;
  final double? value;
  final bool big;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final lvl = metric.level(value);
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(big ? 14 : 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: lvl == Level.unknown ? theme.colorScheme.surfaceContainerHighest.withAlpha(90) : lvl.color.withAlpha(38),
          border: Border.all(color: lvl == Level.unknown ? Colors.transparent : lvl.color.withAlpha(110)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Icon(metric.icon, size: big ? 18 : 14, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 4),
              Flexible(
                child: Text(metric.label,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ),
            ]),
            const SizedBox(height: 4),
            Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
              Text(metric.format(value),
                  style: (big ? theme.textTheme.headlineMedium : theme.textTheme.titleLarge)
                      ?.copyWith(fontWeight: FontWeight.w700, color: lvl == Level.unknown ? null : lvl.color)),
              const SizedBox(width: 3),
              Text(metric.unit, style: theme.textTheme.labelMedium),
            ]),
            if (big && lvl != Level.unknown)
              Text(lvl.label, style: theme.textTheme.labelSmall?.copyWith(color: lvl.color)),
          ],
        ),
      ),
    );
  }
}

class LinkChip extends StatelessWidget {
  const LinkChip(this.puck, {super.key});
  final Puck puck;

  @override
  Widget build(BuildContext context) {
    late final String label;
    late final Color color;
    late final IconData icon;
    switch (puck.link) {
      case LinkState.connected:
        label = 'Connecté';
        color = const Color(0xFF34C77B);
        icon = Icons.bluetooth_connected;
      case LinkState.connecting:
        label = 'Connexion…';
        color = const Color(0xFFF2B33D);
        icon = Icons.bluetooth_searching;
      case LinkState.seen:
        label = puck.isOnline ? 'À portée' : 'Hors de portée';
        color = puck.isOnline ? const Color(0xFF3D8BFD) : const Color(0xFF7A8290);
        icon = puck.isOnline ? Icons.bluetooth : Icons.bluetooth_disabled;
      case LinkState.away:
        label = 'Hors de portée';
        color = const Color(0xFF7A8290);
        icon = Icons.bluetooth_disabled;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withAlpha(40), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class BatteryBadge extends StatelessWidget {
  const BatteryBadge(this.m, {super.key});
  final Measurement? m;

  @override
  Widget build(BuildContext context) {
    if (m == null) return const SizedBox.shrink();
    final b = m!.battery;
    final icon = m!.charging
        ? Icons.battery_charging_full
        : b > 80
            ? Icons.battery_full
            : b > 50
                ? Icons.battery_5_bar
                : b > 20
                    ? Icons.battery_3_bar
                    : Icons.battery_alert;
    final c = b <= 15 && !m!.charging ? const Color(0xFFD9475B) : Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 15, color: c),
      Text('$b %', style: TextStyle(fontSize: 12, color: c)),
    ]);
  }
}

/// Small coloured disc with the puck colour (blue / green / yellow).
class PuckDot extends StatelessWidget {
  const PuckDot(this.puck, {super.key, this.size = 12});
  final Puck puck;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: puck.color,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: puck.color.withAlpha(120), blurRadius: 6)],
        ),
      );
}

String ago(DateTime? t) {
  if (t == null) return 'jamais';
  final d = DateTime.now().difference(t);
  if (d.inSeconds < 10) return 'à l\'instant';
  if (d.inMinutes < 1) return 'il y a ${d.inSeconds} s';
  if (d.inHours < 1) return 'il y a ${d.inMinutes} min';
  if (d.inDays < 1) return 'il y a ${d.inHours} h';
  return 'il y a ${d.inDays} j';
}

String periodLabel(int s) {
  if (s < 60) return '$s s';
  if (s < 3600) return s % 60 == 0 ? '${s ~/ 60} min' : '${s ~/ 60} min ${s % 60} s';
  return '${s ~/ 3600} h';
}
