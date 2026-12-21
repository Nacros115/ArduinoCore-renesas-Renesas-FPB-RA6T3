import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../ble/protocol.dart';
import '../ble/puck_manager.dart';
import '../data/store.dart';
import '../models/metric.dart';
import '../models/puck.dart';

/// Geographic map (OpenStreetMap) or the user's own floor plan picture.
enum MapMode { geo, plan }

/// A measurement pinned to a position: the material of the "mapping" (heatmap).
class SurveyPoint {
  SurveyPoint({required this.mode, required this.x, required this.y, required this.puckId, required this.time, required this.values});

  final MapMode mode;
  final double x, y; // geo: x = longitude, y = latitude. plan: 0..1 of the picture
  final String puckId;
  final DateTime time;
  final Map<Metric, double> values;

  Map<String, dynamic> toJson() => {
        'm': mode.index,
        'x': x,
        'y': y,
        'p': puckId,
        't': time.millisecondsSinceEpoch,
        'v': {for (final e in values.entries) e.key.name: e.value},
      };

  static SurveyPoint fromJson(Map<String, dynamic> j) => SurveyPoint(
        mode: MapMode.values[j['m'] as int],
        x: (j['x'] as num).toDouble(),
        y: (j['y'] as num).toDouble(),
        puckId: j['p'] as String,
        time: DateTime.fromMillisecondsSinceEpoch(j['t'] as int),
        values: {
          for (final e in (j['v'] as Map).entries)
            Metric.values.firstWhere((m) => m.name == e.key, orElse: () => Metric.temperature): (e.value as num).toDouble()
        },
      );
}

class MapModel extends ChangeNotifier {
  MapModel(this.store, this.pucks) {
    pucks.sampleListeners.add(_onSample);
  }

  final JsonStore store;
  final PuckManager pucks;

  MapMode mode = MapMode.geo;
  String? planImage;
  final Map<String, LatLng> geoPlacements = {};
  final Map<String, Offset> planPlacements = {};
  final List<SurveyPoint> survey = [];

  Metric heatMetric = Metric.eco2;
  bool showHeat = true;
  bool recording = false; // pin every new sample of the placed pucks to their position
  String? gpsFollower; // puck carried by the user: its geo position follows the phone GPS
  LatLng? lastGps;
  double heatPower = 2.0;
  LatLng geoCenter = const LatLng(46.6, 2.4); // France
  double geoZoom = 5;

  StreamSubscription<Position>? _gpsSub;
  DateTime _lastSave = DateTime.fromMillisecondsSinceEpoch(0);

  static const int surveyLimit = 20000;

  Future<void> init() async {
    final j = await store.read('map');
    if (j is Map) {
      mode = MapMode.values[(j['mode'] as int?) ?? 0];
      planImage = j['plan'] as String?;
      if (planImage != null && !File(planImage!).existsSync()) planImage = null;
      heatMetric = Metric.values.firstWhere((m) => m.name == j['metric'], orElse: () => Metric.eco2);
      showHeat = (j['heat'] as bool?) ?? true;
      heatPower = ((j['power'] as num?) ?? 2).toDouble();
      final c = j['center'];
      if (c is List && c.length == 3) {
        geoCenter = LatLng((c[0] as num).toDouble(), (c[1] as num).toDouble());
        geoZoom = (c[2] as num).toDouble();
      }
      for (final e in ((j['geo'] as Map?) ?? {}).entries) {
        final v = e.value as List;
        geoPlacements[e.key as String] = LatLng((v[0] as num).toDouble(), (v[1] as num).toDouble());
      }
      for (final e in ((j['planPos'] as Map?) ?? {}).entries) {
        final v = e.value as List;
        planPlacements[e.key as String] = Offset((v[0] as num).toDouble(), (v[1] as num).toDouble());
      }
    }
    final s = await store.read('survey');
    if (s is List) {
      survey.addAll(s.map((e) => SurveyPoint.fromJson((e as Map).cast<String, dynamic>())));
    }
    notifyListeners();
  }

  @override
  void dispose() {
    pucks.sampleListeners.remove(_onSample);
    _gpsSub?.cancel();
    super.dispose();
  }

  Future<void> save() async {
    await store.write('map', {
      'mode': mode.index,
      'plan': planImage,
      'metric': heatMetric.name,
      'heat': showHeat,
      'power': heatPower,
      'center': [geoCenter.latitude, geoCenter.longitude, geoZoom],
      'geo': {for (final e in geoPlacements.entries) e.key: [e.value.latitude, e.value.longitude]},
      'planPos': {for (final e in planPlacements.entries) e.key: [e.value.dx, e.value.dy]},
    });
  }

  Future<void> _saveSurvey() => store.write('survey', survey.map((p) => p.toJson()).toList());

  // ------------------------------------------------------------------------------------------------ editing
  void setMode(MapMode m) {
    mode = m;
    save();
    notifyListeners();
  }

  Future<void> setPlanImage(String sourcePath) async {
    final ext = sourcePath.contains('.') ? sourcePath.substring(sourcePath.lastIndexOf('.')) : '.jpg';
    final dest = '${store.path}/plan_${DateTime.now().millisecondsSinceEpoch}$ext';
    await File(sourcePath).copy(dest);
    if (planImage != null) {
      try {
        await File(planImage!).delete();
      } catch (_) {}
    }
    planImage = dest;
    // a new plan makes the old plan positions meaningless
    planPlacements.clear();
    survey.removeWhere((p) => p.mode == MapMode.plan);
    await save();
    await _saveSurvey();
    notifyListeners();
  }

  void placeGeo(String puckId, LatLng p) {
    geoPlacements[puckId] = p;
    save();
    notifyListeners();
  }

  void placePlan(String puckId, Offset rel) {
    planPlacements[puckId] = Offset(rel.dx.clamp(0.0, 1.0), rel.dy.clamp(0.0, 1.0));
    save();
    notifyListeners();
  }

  void unplace(String puckId) {
    if (mode == MapMode.geo) {
      geoPlacements.remove(puckId);
    } else {
      planPlacements.remove(puckId);
    }
    if (gpsFollower == puckId) setGpsFollower(null);
    save();
    notifyListeners();
  }

  void setHeatMetric(Metric m) {
    heatMetric = m;
    save();
    notifyListeners();
  }

  void toggleHeat() {
    showHeat = !showHeat;
    save();
    notifyListeners();
  }

  void setRecording(bool on) {
    recording = on;
    notifyListeners();
  }

  void rememberView(LatLng c, double z) {
    geoCenter = c;
    geoZoom = z;
    if (DateTime.now().difference(_lastSave).inSeconds > 5) {
      _lastSave = DateTime.now();
      save();
    }
  }

  Future<void> clearSurvey() async {
    survey.removeWhere((p) => p.mode == mode);
    await _saveSurvey();
    notifyListeners();
  }

  // ------------------------------------------------------------------------------------------------ GPS
  Future<String?> ensureLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) return 'Localisation désactivée sur le téléphone';
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      return 'Permission de localisation refusée';
    }
    return null;
  }

  Future<LatLng?> currentPosition() async {
    if (await ensureLocation() != null) return null;
    final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high));
    lastGps = LatLng(p.latitude, p.longitude);
    return lastGps;
  }

  Future<String?> setGpsFollower(String? puckId) async {
    _gpsSub?.cancel();
    _gpsSub = null;
    gpsFollower = puckId;
    if (puckId != null) {
      final err = await ensureLocation();
      if (err != null) {
        gpsFollower = null;
        notifyListeners();
        return err;
      }
      _gpsSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 3),
      ).listen((p) {
        lastGps = LatLng(p.latitude, p.longitude);
        if (gpsFollower != null) geoPlacements[gpsFollower!] = lastGps!;
        notifyListeners();
      });
    }
    notifyListeners();
    return null;
  }

  // ------------------------------------------------------------------------------------------------ survey
  void _onSample(Puck p, Measurement m) {
    if (!recording) return;
    final values = <Metric, double>{};
    for (final metric in Metric.values) {
      final v = metric.valueOf(m);
      if (v != null && metric != Metric.battery) values[metric] = v;
    }
    if (values.isEmpty) return;
    final g = geoPlacements[p.id];
    if (g != null) {
      survey.add(SurveyPoint(mode: MapMode.geo, x: g.longitude, y: g.latitude, puckId: p.id, time: m.time, values: values));
    }
    final pl = planPlacements[p.id];
    if (pl != null) {
      survey.add(SurveyPoint(mode: MapMode.plan, x: pl.dx, y: pl.dy, puckId: p.id, time: m.time, values: values));
    }
    if (survey.length > surveyLimit) survey.removeRange(0, survey.length - surveyLimit);
    if (DateTime.now().difference(_lastSave).inSeconds > 20) {
      _lastSave = DateTime.now();
      _saveSurvey();
      save();
    }
    notifyListeners();
  }

  /// Points feeding the heatmap for the current mode and metric: survey points (averaged per ~cell) + the live
  /// value of every placed puck.
  List<HeatSample> heatSamples() {
    final out = <HeatSample>[];
    // average survey points that fall on the same spot (~1 m / 1 % of the plan)
    final grid = <String, List<double>>{};
    final pos = <String, (double, double)>{};
    final q = mode == MapMode.geo ? 1e-5 : 0.01;
    for (final s in survey) {
      if (s.mode != mode) continue;
      final v = s.values[heatMetric];
      if (v == null) continue;
      final key = '${(s.x / q).round()}_${(s.y / q).round()}';
      grid.putIfAbsent(key, () => []).add(v);
      pos[key] = (s.x, s.y);
    }
    for (final e in grid.entries) {
      final l = e.value;
      final p = pos[e.key]!;
      out.add(HeatSample(p.$1, p.$2, l.reduce((a, b) => a + b) / l.length));
    }
    for (final p in pucks.pucks) {
      final m = p.last;
      if (m == null || DateTime.now().difference(m.time).inMinutes > 30) continue;
      final v = heatMetric.valueOf(m);
      if (v == null) continue;
      if (mode == MapMode.geo && geoPlacements[p.id] != null) {
        final g = geoPlacements[p.id]!;
        out.add(HeatSample(g.longitude, g.latitude, v));
      } else if (mode == MapMode.plan && planPlacements[p.id] != null) {
        final o = planPlacements[p.id]!;
        out.add(HeatSample(o.dx, o.dy, v));
      }
    }
    return out;
  }

  int get surveyCount => survey.where((s) => s.mode == mode).length;
}

class HeatSample {
  HeatSample(this.x, this.y, this.v);
  final double x, y, v;
}

/// Inverse distance weighting. Returns null when no sample is closer than [maxDist].
double? idw(List<HeatSample> s, double x, double y, {double power = 2, double maxDist = double.infinity, double xScale = 1}) {
  double num = 0, den = 0;
  double nearest = double.infinity;
  for (final p in s) {
    final dx = (p.x - x) * xScale, dy = p.y - y;
    final d2 = dx * dx + dy * dy;
    if (d2 < 1e-18) return p.v;
    final d = math.sqrt(d2);
    if (d < nearest) nearest = d;
    final w = 1 / math.pow(d, power);
    num += w * p.v;
    den += w;
  }
  if (den == 0 || nearest > maxDist) return null;
  return num / den;
}
