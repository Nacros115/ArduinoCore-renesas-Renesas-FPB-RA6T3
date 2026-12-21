import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../ble/protocol.dart';
import '../ble/puck_manager.dart';
import '../models/puck.dart';
import '../widgets/common.dart';

/// Sampling rate and the other settings stored on the puck.
class PuckSettingsSheet extends StatefulWidget {
  const PuckSettingsSheet({super.key, required this.puck});
  final Puck puck;

  @override
  State<PuckSettingsSheet> createState() => _PuckSettingsSheetState();
}

class _PuckSettingsSheetState extends State<PuckSettingsSheet> {
  late PuckConfig c;
  bool _saving = false;
  bool _advanced = false;

  static const _periods = [1, 3, 5, 10, 30, 60, 120, 300, 600, 900, 1800, 3600];
  static const _adv = [100, 250, 500, 1000, 2000, 5000, 10000];

  @override
  void initState() {
    super.initState();
    c = (widget.puck.config ?? PuckConfig()).copy();
  }

  int _nearest(List<int> l, int v) => l.reduce((a, b) => (a - v).abs() <= (b - v).abs() ? a : b);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final p = widget.puck;
    final idx = _periods.indexOf(_nearest(_periods, c.reportPeriodS));
    final advIdx = _adv.indexOf(_nearest(_adv, c.advIntervalMs));
    final gasHint = p.type == PuckType.outdoor
        ? 'Le ZMOD4510 calcule l\'indice ozone à son propre rythme : le mode ULP le ralentit nettement pour économiser la batterie.'
        : 'Le ZMOD4410 (IAQ 2e génération) produit un résultat toutes les ~3 s ; le mode ULP espace fortement les mesures pour économiser la batterie.';

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Réglages de ${p.displayName}', style: t.textTheme.titleLarge),
          const SizedBox(height: 18),
          Text('Fréquence d\'échantillonnage', style: t.textTheme.titleSmall),
          Text('Le puck lit ses capteurs et envoie une mesure toutes les ${periodLabel(c.reportPeriodS)}',
              style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
          Slider(
            value: idx.toDouble(),
            min: 0,
            max: (_periods.length - 1).toDouble(),
            divisions: _periods.length - 1,
            label: periodLabel(_periods[idx]),
            onChanged: (v) => setState(() => c.reportPeriodS = _periods[v.round()]),
          ),
          Wrap(spacing: 6, children: [
            for (final s in const [3, 10, 60, 300])
              ActionChip(label: Text(periodLabel(s)), onPressed: () => setState(() => c.reportPeriodS = s)),
          ]),
          const SizedBox(height: 18),
          Text('Mode du capteur de gaz', style: t.textTheme.titleSmall),
          const SizedBox(height: 6),
          SegmentedButton<GasMode>(
            segments: [for (final g in GasMode.values) ButtonSegment(value: g, label: Text(g.label))],
            selected: {c.gasMode},
            onSelectionChanged: (s) => setState(() => c.gasMode = s.first),
          ),
          const SizedBox(height: 4),
          Text(gasHint, style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 18),
          Text('LED', style: t.textTheme.titleSmall),
          const SizedBox(height: 6),
          SegmentedButton<LedMode>(
            segments: [for (final l in LedMode.values) ButtonSegment(value: l, label: Text(l.label, textAlign: TextAlign.center))],
            selected: {c.ledMode},
            onSelectionChanged: (s) => setState(() => c.ledMode = s.first),
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Réglages avancés'),
            value: _advanced,
            onChanged: (v) => setState(() => _advanced = v),
          ),
          if (_advanced) ...[
            Text('Intervalle d\'advertising : ${c.advIntervalMs} ms', style: t.textTheme.titleSmall),
            Text('Plus court = détection plus rapide et données passives plus fraîches, mais plus de consommation.',
                style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
            Slider(
              value: advIdx.toDouble(),
              min: 0,
              max: (_adv.length - 1).toDouble(),
              divisions: _adv.length - 1,
              label: '${_adv[advIdx]} ms',
              onChanged: (v) => setState(() => c.advIntervalMs = _adv[v.round()]),
            ),
            Text('Puissance d\'émission', style: t.textTheme.titleSmall),
            const SizedBox(height: 6),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Forte')),
                ButtonSegment(value: 1, label: Text('Moyenne')),
                ButtonSegment(value: 2, label: Text('Faible')),
              ],
              selected: {c.txPower},
              onSelectionChanged: (s) => setState(() => c.txPower = s.first),
            ),
            const SizedBox(height: 14),
            Text('Type de puck', style: t.textTheme.titleSmall),
            DropdownButton<int>(
              value: c.typeOverride,
              isExpanded: true,
              items: [
                const DropdownMenuItem(value: 0, child: Text('Détection automatique')),
                for (final ty in PuckType.values.where((x) => x != PuckType.unknown))
                  DropdownMenuItem(value: ty.code, child: Text(ty.label)),
              ],
              onChanged: (v) => setState(() => c.typeOverride = v ?? 0),
            ),
            const SizedBox(height: 8),
            Text('Délai de mesure HS3001 (RL78) : ${c.rhtDelayMs == 0 ? 'par défaut' : '${c.rhtDelayMs} ms'}',
                style: t.textTheme.titleSmall),
            Slider(
              value: c.rhtDelayMs.toDouble().clamp(0.0, 10000.0),
              min: 0,
              max: 10000,
              divisions: 20,
              label: c.rhtDelayMs == 0 ? 'défaut' : '${c.rhtDelayMs} ms',
              onChanged: (v) => setState(() => c.rhtDelayMs = v.round()),
            ),
            Text('Nécessite que le bit "write delay" du firmware RL78 soit renseigné dans le firmware du puck.',
                style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                await context.read<PuckManager>().command(p, PuckCommand.factoryReset());
                if (context.mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.restore),
              label: const Text('Réglages d\'usine du puck'),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving
                  ? null
                  : () async {
                      setState(() => _saving = true);
                      final ok = await context.read<PuckManager>().writeConfig(p, c);
                      if (!context.mounted) return;
                      setState(() => _saving = false);
                      ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(ok ? 'Réglages envoyés au puck' : 'Échec de l\'envoi : ${p.error ?? '?'}')));
                      if (ok) Navigator.pop(context);
                    },
              icon: _saving
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send),
              label: const Text('Appliquer'),
            ),
          ),
        ]),
      ),
    );
  }
}
