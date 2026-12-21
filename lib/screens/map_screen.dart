import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../ble/puck_manager.dart';
import '../map/map_model.dart';
import '../models/metric.dart';
import '../models/puck.dart';
import '../widgets/common.dart';

/// Map of the pucks: OpenStreetMap or the user's floor plan, sensors placed by hand, heatmap ("mapping") of the
/// measurements, and a recorder that pins every new sample to the position of its puck.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _mapCtrl = MapController();
  String? _placing; // puck id waiting for a tap on the map

  @override
  Widget build(BuildContext context) {
    final map = context.watch<MapModel>();
    final mgr = context.watch<PuckManager>();
    final t = Theme.of(context);
    final placing = _placing != null ? mgr.byId(_placing!) : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Carte', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (map.mode == MapMode.plan)
            IconButton(tooltip: 'Choisir un plan', icon: const Icon(Icons.add_photo_alternate_outlined), onPressed: _pickPlan),
          if (map.mode == MapMode.geo)
            IconButton(tooltip: 'Ma position', icon: const Icon(Icons.my_location), onPressed: _locateMe),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'clear') {
                final ok = await _confirm('Effacer la cartographie ?', 'Les ${map.surveyCount} points enregistrés sur cette vue seront supprimés.');
                if (ok) await map.clearSurvey();
              }
            },
            itemBuilder: (_) => [const PopupMenuItem(value: 'clear', child: Text('Effacer la cartographie'))],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: SegmentedButton<MapMode>(
              segments: const [
                ButtonSegment(value: MapMode.geo, icon: Icon(Icons.public), label: Text('Carte')),
                ButtonSegment(value: MapMode.plan, icon: Icon(Icons.dashboard_outlined), label: Text('Plan')),
              ],
              selected: {map.mode},
              onSelectionChanged: (s) => setState(() {
                _placing = null;
                map.setMode(s.first);
              }),
            ),
          ),
        ),
      ),
      body: Stack(children: [
        Positioned.fill(child: map.mode == MapMode.geo ? _geo(map, mgr) : _plan(map, mgr)),
        if (placing != null)
          Positioned(
            top: 8,
            left: 12,
            right: 12,
            child: Material(
              color: t.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
              child: ListTile(
                leading: PuckDot(placing),
                title: Text('Touchez la carte pour placer « ${placing.displayName} »'),
                trailing: IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => _placing = null)),
              ),
            ),
          ),
        Positioned(left: 0, right: 0, bottom: 0, child: _controls(map, mgr)),
      ]),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 150),
        child: FloatingActionButton.extended(
          onPressed: () => _choosePuck(mgr, map),
          icon: const Icon(Icons.add_location_alt_outlined),
          label: const Text('Placer'),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------------------------------------ geo map
  Widget _geo(MapModel map, PuckManager mgr) {
    final samples = map.showHeat ? map.heatSamples() : <HeatSample>[];
    return FlutterMap(
      mapController: _mapCtrl,
      options: MapOptions(
        initialCenter: map.geoCenter,
        initialZoom: map.geoZoom,
        maxZoom: 20,
        onTap: (_, ll) {
          if (_placing != null) {
            map.placeGeo(_placing!, ll);
            setState(() => _placing = null);
          }
        },
        onPositionChanged: (camera, hasGesture) {
          if (hasGesture) map.rememberView(camera.center, camera.zoom);
        },
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'fr.pulpygemini.pulpy_aq',
          maxZoom: 20,
        ),
        if (samples.isNotEmpty) CircleLayer(circles: _geoHeat(samples, map)),
        MarkerLayer(markers: [
          if (map.lastGps != null)
            Marker(
              point: map.lastGps!,
              width: 18,
              height: 18,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF3D8BFD),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                ),
              ),
            ),
          for (final e in map.geoPlacements.entries)
            if (mgr.byId(e.key) != null)
              Marker(
                point: e.value,
                width: 96,
                height: 56,
                alignment: Alignment.topCenter,
                child: _PuckMarker(puck: mgr.byId(e.key)!, metric: map.heatMetric, onTap: () => _markerMenu(mgr.byId(e.key)!, map)),
              ),
        ]),
        RichAttributionWidget(attributions: [TextSourceAttribution('OpenStreetMap contributors')]),
      ],
    );
  }

  List<CircleMarker> _geoHeat(List<HeatSample> s, MapModel map) {
    var minX = s.map((e) => e.x).reduce(math.min), maxX = s.map((e) => e.x).reduce(math.max);
    var minY = s.map((e) => e.y).reduce(math.min), maxY = s.map((e) => e.y).reduce(math.max);
    final lat0 = (minY + maxY) / 2;
    final xScale = math.cos(lat0 * math.pi / 180);
    final span = math.max(math.max((maxX - minX) * xScale, maxY - minY), 0.0004);
    final margin = span * 0.35;
    minX -= margin / xScale;
    maxX += margin / xScale;
    minY -= margin;
    maxY += margin;
    const n = 30;
    final dy = (maxY - minY) / n;
    final dx = (maxX - minX) / n;
    final (lo, hi) = map.heatMetric.heatRange;
    final out = <CircleMarker>[];
    final radiusM = dy * 111320 * 0.85;
    for (var i = 0; i <= n; i++) {
      for (var j = 0; j <= n; j++) {
        final x = minX + j * dx, y = minY + i * dy;
        final v = idw(s, x, y, power: map.heatPower, maxDist: span * 0.7, xScale: xScale);
        if (v == null) continue;
        out.add(CircleMarker(
          point: LatLng(y, x),
          radius: radiusM,
          useRadiusInMeter: true,
          color: heatColor((v - lo) / (hi - lo), opacity: 0.28),
        ));
      }
    }
    return out;
  }

  Future<void> _locateMe() async {
    final map = context.read<MapModel>();
    final err = await map.ensureLocation();
    if (err != null) {
      _snack(err);
      return;
    }
    final p = await map.currentPosition();
    if (p != null) {
      _mapCtrl.move(p, math.max(_mapCtrl.camera.zoom, 17));
      map.rememberView(p, math.max(_mapCtrl.camera.zoom, 17));
    }
  }

  // ------------------------------------------------------------------------------------------------ floor plan
  Widget _plan(MapModel map, PuckManager mgr) {
    final t = Theme.of(context);
    if (map.planImage == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.dashboard_outlined, size: 64, color: t.colorScheme.primary.withAlpha(150)),
            const SizedBox(height: 12),
            Text('Importez le plan de votre logement', style: t.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text('Une photo ou une capture du plan suffit. Vous placerez ensuite les pucks pièce par pièce.',
                textAlign: TextAlign.center, style: t.textTheme.bodySmall),
            const SizedBox(height: 16),
            FilledButton.icon(onPressed: _pickPlan, icon: const Icon(Icons.image_outlined), label: const Text('Choisir une image')),
          ]),
        ),
      );
    }
    return _PlanView(
      path: map.planImage!,
      samples: map.showHeat ? map.heatSamples() : const [],
      metric: map.heatMetric,
      power: map.heatPower,
      markers: [
        for (final e in map.planPlacements.entries)
          if (mgr.byId(e.key) != null) (e.value, mgr.byId(e.key)!),
      ],
      onTap: (rel) {
        if (_placing != null) {
          map.placePlan(_placing!, rel);
          setState(() => _placing = null);
        }
      },
      onMarkerTap: (p) => _markerMenu(p, map),
    );
  }

  Future<void> _pickPlan() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2400);
    if (x == null || !mounted) return;
    await context.read<MapModel>().setPlanImage(x.path);
  }

  // ------------------------------------------------------------------------------------------------ controls
  Widget _controls(MapModel map, PuckManager mgr) {
    final t = Theme.of(context);
    final placedIds = map.mode == MapMode.geo ? map.geoPlacements.keys : map.planPlacements.keys;
    final types = placedIds.map((id) => mgr.byId(id)?.type).whereType<Object>().toSet();
    final metrics = <Metric>{
      for (final p in mgr.pucks)
        if (types.isEmpty || types.contains(p.type)) ...Metric.forType(p.type),
    }.where((m) => m != Metric.battery).toList();
    if (metrics.isEmpty) metrics.addAll([Metric.temperature, Metric.humidity]);
    final (lo, hi) = map.heatMetric.heatRange;

    return Card(
      margin: const EdgeInsets.all(10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            height: 36,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final m in metrics)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(m.label),
                    selected: map.heatMetric == m,
                    onSelected: (_) => map.setHeatMetric(m),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Text(map.heatMetric.format(lo), style: t.textTheme.labelSmall),
            const SizedBox(width: 6),
            Expanded(
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: LinearGradient(colors: [for (var i = 0; i <= 4; i++) heatColor(i / 4, opacity: 1)]),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text('${map.heatMetric.format(hi)} ${map.heatMetric.unit}', style: t.textTheme.labelSmall),
          ]),
          const SizedBox(height: 4),
          Row(children: [
            IconButton(
              tooltip: map.showHeat ? 'Masquer la cartographie' : 'Afficher la cartographie',
              icon: Icon(map.showHeat ? Icons.layers : Icons.layers_clear),
              onPressed: map.toggleHeat,
            ),
            Expanded(
              child: Text(
                map.recording
                    ? 'Enregistrement : ${map.surveyCount} points'
                    : '${map.surveyCount} points · déplacez un puck et enregistrez pour cartographier',
                style: t.textTheme.bodySmall,
                maxLines: 2,
              ),
            ),
            FilledButton.tonalIcon(
              style: map.recording ? FilledButton.styleFrom(backgroundColor: const Color(0xFFD9475B).withAlpha(60)) : null,
              onPressed: () => map.setRecording(!map.recording),
              icon: Icon(map.recording ? Icons.stop : Icons.fiber_manual_record, color: const Color(0xFFD9475B), size: 18),
              label: Text(map.recording ? 'Stop' : 'Enregistrer'),
            ),
          ]),
        ]),
      ),
    );
  }

  Future<void> _choosePuck(PuckManager mgr, MapModel map) async {
    final pucks = mgr.pucks;
    if (pucks.isEmpty) {
      _snack('Aucun puck connu : ouvrez l\'onglet Capteurs à proximité des pucks.');
      return;
    }
    final id = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('Quel puck placer ?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          ),
          for (final p in pucks)
            ListTile(
              leading: PuckDot(p),
              title: Text(p.displayName),
              subtitle: Text(p.type.label),
              trailing: (map.mode == MapMode.geo ? map.geoPlacements : map.planPlacements).containsKey(p.id)
                  ? const Icon(Icons.place, size: 18)
                  : null,
              onTap: () => Navigator.pop(ctx, p.id),
            ),
        ]),
      ),
    );
    if (id == null || !mounted) return;
    if (map.mode == MapMode.geo) {
      final choice = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const Icon(Icons.touch_app_outlined),
              title: const Text('Toucher la carte'),
              onTap: () => Navigator.pop(ctx, 'tap'),
            ),
            ListTile(
              leading: const Icon(Icons.my_location),
              title: const Text('À ma position actuelle'),
              onTap: () => Navigator.pop(ctx, 'here'),
            ),
            ListTile(
              leading: const Icon(Icons.directions_walk),
              title: const Text('Le puck me suit (je le porte)'),
              subtitle: const Text('Sa position suit le GPS : idéal pour cartographier un quartier en marchant'),
              onTap: () => Navigator.pop(ctx, 'follow'),
            ),
          ]),
        ),
      );
      if (!mounted || choice == null) return;
      if (choice == 'here') {
        final pos = await map.currentPosition();
        if (pos == null) {
          _snack('Position indisponible');
        } else {
          map.placeGeo(id, pos);
          _mapCtrl.move(pos, math.max(_mapCtrl.camera.zoom, 17));
        }
        return;
      }
      if (choice == 'follow') {
        final err = await map.setGpsFollower(id);
        if (err != null) _snack(err);
        if (err == null && !map.recording) {
          map.setRecording(true);
          _snack('Enregistrement lancé : promenez-vous avec le puck');
        }
        return;
      }
    }
    setState(() => _placing = id);
  }

  Future<void> _markerMenu(Puck p, MapModel map) async {
    final v = p.last == null ? null : map.heatMetric.valueOf(p.last!);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: PuckDot(p, size: 16),
            title: Text(p.displayName),
            subtitle: Text('${map.heatMetric.label} : ${map.heatMetric.format(v)} ${map.heatMetric.unit} · ${ago(p.last?.time)}'),
          ),
          ListTile(
            leading: const Icon(Icons.open_with),
            title: const Text('Déplacer'),
            onTap: () {
              Navigator.pop(ctx);
              if (map.gpsFollower == p.id) map.setGpsFollower(null);
              setState(() => _placing = p.id);
            },
          ),
          if (map.mode == MapMode.geo && map.gpsFollower == p.id)
            ListTile(
              leading: const Icon(Icons.gps_off),
              title: const Text('Ne plus suivre ma position'),
              onTap: () {
                Navigator.pop(ctx);
                map.setGpsFollower(null);
              },
            ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Retirer de la carte'),
            onTap: () {
              Navigator.pop(ctx);
              map.unplace(p.id);
            },
          ),
        ]),
      ),
    );
  }

  Future<bool> _confirm(String title, String body) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Effacer')),
        ],
      ),
    );
    return r ?? false;
  }

  void _snack(String s) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }
}

/// Marker: puck colour + value of the selected metric.
class _PuckMarker extends StatelessWidget {
  const _PuckMarker({required this.puck, required this.metric, required this.onTap});
  final Puck puck;
  final Metric metric;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final v = puck.last == null ? null : metric.valueOf(puck.last!);
    final lvl = metric.level(v);
    return GestureDetector(
      onTap: onTap,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xEE161B22),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: lvl == Level.unknown ? puck.color : lvl.color, width: 1.5),
          ),
          child: Text(
            v == null ? puck.displayName : '${metric.format(v)} ${metric.unit}',
            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: 3),
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: puck.color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 4)],
          ),
        ),
      ]),
    );
  }
}

/// Zoomable floor plan with the heatmap and the pucks on top.
class _PlanView extends StatefulWidget {
  const _PlanView({
    required this.path,
    required this.samples,
    required this.metric,
    required this.power,
    required this.markers,
    required this.onTap,
    required this.onMarkerTap,
  });

  final String path;
  final List<HeatSample> samples;
  final Metric metric;
  final double power;
  final List<(Offset, Puck)> markers;
  final void Function(Offset rel) onTap;
  final void Function(Puck) onMarkerTap;

  @override
  State<_PlanView> createState() => _PlanViewState();
}

class _PlanViewState extends State<_PlanView> {
  double? _aspect;
  String? _loaded;

  Future<void> _load() async {
    if (_loaded == widget.path) return;
    _loaded = widget.path;
    final bytes = await File(widget.path).readAsBytes();
    final img = await decodeImageFromList(bytes);
    if (mounted) setState(() => _aspect = img.width / img.height);
    img.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _load();
    final aspect = _aspect;
    if (aspect == null) return const Center(child: CircularProgressIndicator());
    return LayoutBuilder(builder: (context, box) {
      // fit the plan in the free space above the control card
      final availH = math.max(100.0, box.maxHeight - 170);
      var w = box.maxWidth;
      var h = w / aspect;
      if (h > availH) {
        h = availH;
        w = h * aspect;
      }
      return InteractiveViewer(
        maxScale: 6,
        boundaryMargin: const EdgeInsets.all(80),
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: w,
            height: h,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => widget.onTap(Offset(d.localPosition.dx / w, d.localPosition.dy / h)),
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(
                  child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(widget.path), fit: BoxFit.fill)),
                ),
                if (widget.samples.isNotEmpty)
                  Positioned.fill(
                    child: CustomPaint(painter: _PlanHeatPainter(widget.samples, widget.metric, widget.power, aspect)),
                  ),
                for (final mk in widget.markers)
                  Positioned(
                    left: mk.$1.dx * w - 48,
                    top: mk.$1.dy * h - 47,
                    width: 96,
                    height: 56,
                    child: _PuckMarker(puck: mk.$2, metric: widget.metric, onTap: () => widget.onMarkerTap(mk.$2)),
                  ),
              ]),
            ),
          ),
        ),
      );
    });
  }
}

class _PlanHeatPainter extends CustomPainter {
  _PlanHeatPainter(this.samples, this.metric, this.power, this.aspect);
  final List<HeatSample> samples;
  final Metric metric;
  final double power;
  final double aspect;

  @override
  void paint(Canvas canvas, Size size) {
    const nx = 48;
    final ny = math.max(8, (nx / aspect).round());
    final cw = size.width / nx, ch = size.height / ny;
    final (lo, hi) = metric.heatRange;
    final paint = Paint()..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, math.max(cw, ch) * 0.8);
    for (var i = 0; i < ny; i++) {
      for (var j = 0; j < nx; j++) {
        final x = (j + 0.5) / nx, y = (i + 0.5) / ny;
        // x is scaled by the aspect ratio so that distances are in "plan height" units and the blobs stay round
        final v = idw(samples, x, y, power: power, maxDist: 0.35, xScale: aspect);
        if (v == null) continue;
        paint.color = heatColor((v - lo) / (hi - lo), opacity: 0.45);
        canvas.drawRect(Rect.fromLTWH(j * cw - 1, i * ch - 1, cw + 2, ch + 2), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PlanHeatPainter old) =>
      old.samples != samples || old.metric != metric || old.power != power || old.aspect != aspect;
}
