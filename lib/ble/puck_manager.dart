import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../data/store.dart';
import '../models/puck.dart';
import 'protocol.dart';

/// Finds the pucks, keeps several of them connected at the same time and records their measurements.
///
/// Two ways to get data, used together:
///  * passive: every puck puts its latest sample in its advertising packets, so a running scan already shows
///    all the pucks in range without connecting;
///  * connected: notifications at the puck's report period, plus reading/writing the configuration.
class PuckManager extends ChangeNotifier {
  PuckManager(this.store);

  final JsonStore store;
  final Map<String, Puck> _pucks = {};
  final Map<String, _Link> _links = {};
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<BluetoothAdapterState>? _adapterSub;
  StreamSubscription<bool>? _isScanningSub;
  Timer? _saveTimer;
  final Set<String> _dirty = {};

  BluetoothAdapterState adapter = BluetoothAdapterState.unknown;
  bool scanning = false;
  bool keepScanning = true;
  bool supported = true;

  /// Maximum number of samples kept per puck (memory and disk).
  static const int historyLimit = 20000;

  /// Called for every new sample (used by the map survey recorder).
  final List<void Function(Puck, Measurement)> sampleListeners = [];

  List<Puck> get pucks {
    final l = _pucks.values.toList();
    l.sort((a, b) {
      if (a.favorite != b.favorite) return a.favorite ? -1 : 1;
      if (a.isOnline != b.isOnline) return a.isOnline ? -1 : 1;
      return a.displayName.compareTo(b.displayName);
    });
    return l;
  }

  Puck? byId(String id) => _pucks[id];

  Iterable<Puck> get connected => _pucks.values.where((p) => p.link == LinkState.connected);

  // ------------------------------------------------------------------------------------------------ lifecycle
  Future<void> init() async {
    final known = await store.read('pucks');
    if (known is List) {
      for (final j in known) {
        final p = Puck.fromJson((j as Map).cast<String, dynamic>());
        _pucks[p.id] = p;
        final h = await store.read(_histName(p.id));
        if (h is List) {
          p.history.addAll(h.map((e) => Measurement.fromJson((e as Map).cast<String, dynamic>())));
          if (p.history.isNotEmpty) p.last = p.history.last;
        }
      }
    }
    supported = await FlutterBluePlus.isSupported;
    if (!supported) {
      notifyListeners();
      return;
    }
    _adapterSub = FlutterBluePlus.adapterState.listen((s) {
      adapter = s;
      if (s == BluetoothAdapterState.on && keepScanning) startScan();
      if (s != BluetoothAdapterState.on) {
        for (final p in _pucks.values) {
          p.link = LinkState.away;
        }
      }
      notifyListeners();
    });
    _isScanningSub = FlutterBluePlus.isScanning.listen((s) {
      scanning = s;
      notifyListeners();
      // Android stops long scans on its own: restart while the user wants live data
      if (!s && keepScanning && adapter == BluetoothAdapterState.on) {
        Future.delayed(const Duration(seconds: 2), () {
          if (keepScanning && !FlutterBluePlus.isScanningNow && adapter == BluetoothAdapterState.on) startScan();
        });
      }
    });
    _saveTimer = Timer.periodic(const Duration(seconds: 30), (_) => _flush());
    notifyListeners();
  }

  @override
  void dispose() {
    _flush();
    _scanSub?.cancel();
    _adapterSub?.cancel();
    _isScanningSub?.cancel();
    _saveTimer?.cancel();
    for (final l in _links.values) {
      l.dispose();
    }
    super.dispose();
  }

  Future<void> turnOnBluetooth() async {
    if (Platform.isAndroid) {
      try {
        await FlutterBluePlus.turnOn();
      } catch (_) {}
    }
  }

  // ------------------------------------------------------------------------------------------------ scanning
  Future<void> startScan() async {
    keepScanning = true;
    if (FlutterBluePlus.isScanningNow) return;
    _scanSub ??= FlutterBluePlus.onScanResults.listen(_onScan, onError: (_) {});
    try {
      await FlutterBluePlus.startScan(
        continuousUpdates: true,
        removeIfGone: const Duration(seconds: 60),
        androidScanMode: AndroidScanMode.lowLatency,
      );
    } catch (e) {
      debugPrint('scan error: $e');
    }
  }

  Future<void> stopScan() async {
    keepScanning = false;
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
  }

  void _onScan(List<ScanResult> results) {
    var changed = false;
    for (final r in results) {
      final payload = r.advertisementData.manufacturerData[kCompanyId];
      if (payload == null) continue;
      final m = Measurement.fromAdvertising(payload);
      if (m == null) continue;
      final id = r.device.remoteId.str;
      var p = _pucks[id];
      final isNew = p == null;
      p ??= _pucks[id] = Puck(id);
      final advName = r.advertisementData.advName;
      if (advName.isNotEmpty) p.name = advName;
      p.rssi = r.rssi;
      p.lastSeen = DateTime.now();
      if (m.type != PuckType.unknown) p.type = m.type;
      if (p.link == LinkState.away) p.link = LinkState.seen;
      // while connected the notifications are the reference, adverts would only duplicate them
      if (p.link != LinkState.connected && (p.last == null || (p.last!.seq & 0xFF) != m.seq || _stale(p.last!))) {
        _addSample(p, m);
      }
      if (isNew) _saveKnown();
      if (p.favorite && p.link == LinkState.seen && !_links.containsKey(id)) connect(p);
      changed = true;
    }
    if (changed) notifyListeners();
  }

  bool _stale(Measurement m) => DateTime.now().difference(m.time).inSeconds > 60;

  // ------------------------------------------------------------------------------------------------ connection
  Future<void> connect(Puck p) async {
    if (_links.containsKey(p.id)) return;
    final link = _Link(this, p, BluetoothDevice.fromId(p.id));
    _links[p.id] = link;
    p.link = LinkState.connecting;
    p.error = null;
    notifyListeners();
    final ok = await link.open();
    if (!ok) {
      _links.remove(p.id)?.dispose();
      p.link = p.lastSeen != null ? LinkState.seen : LinkState.away;
    }
    notifyListeners();
  }

  Future<void> disconnect(Puck p) async {
    final l = _links.remove(p.id);
    if (l != null) await l.close();
    p.link = LinkState.seen;
    notifyListeners();
  }

  void _onLinkLost(Puck p) {
    _links.remove(p.id)?.dispose();
    p.link = LinkState.seen;
    notifyListeners();
    // favourites come back by themselves on the next advertising packet
  }

  Future<bool> writeConfig(Puck p, PuckConfig c) async {
    final l = _links[p.id];
    if (l == null) return false;
    final ok = await l.writeConfig(c);
    if (ok) p.config = c.copy();
    notifyListeners();
    return ok;
  }

  Future<bool> command(Puck p, List<int> cmd) async => await _links[p.id]?.command(cmd) ?? false;

  Future<void> refresh(Puck p) async {
    await _links[p.id]?.readAll();
    notifyListeners();
  }

  void _changed() => notifyListeners();

  // ------------------------------------------------------------------------------------------------ data
  void _addSample(Puck p, Measurement m) {
    p.last = m;
    p.history.add(m);
    if (p.history.length > historyLimit) p.history.removeRange(0, p.history.length - historyLimit);
    _dirty.add(p.id);
    for (final f in sampleListeners) {
      f(p, m);
    }
  }

  void setFavorite(Puck p, bool fav) {
    p.favorite = fav;
    _saveKnown();
    if (fav && p.link == LinkState.seen) connect(p);
    notifyListeners();
  }

  void rename(Puck p, String alias) {
    p.alias = alias.trim().isEmpty ? null : alias.trim();
    _saveKnown();
    notifyListeners();
  }

  Future<void> forget(Puck p) async {
    await disconnect(p);
    _pucks.remove(p.id);
    await store.delete(_histName(p.id));
    _saveKnown();
    notifyListeners();
  }

  Future<void> clearHistory(Puck p) async {
    p.history.clear();
    await store.delete(_histName(p.id));
    notifyListeners();
  }

  String _histName(String id) => 'hist_${id.replaceAll(RegExp(r'[^A-Za-z0-9]'), '')}';

  void _saveKnown() => store.write('pucks', _pucks.values.map((p) => p.toJson()).toList());

  Future<void> _flush() async {
    final ids = _dirty.toList();
    _dirty.clear();
    for (final id in ids) {
      final p = _pucks[id];
      if (p == null) continue;
      await store.write(_histName(id), p.history.map((m) => m.toJson()).toList());
    }
  }

  /// CSV of the whole history of every puck.
  String exportCsv() {
    final sb = StringBuffer('puck;type;time;temperature_c;humidity_pct;battery_pct;iaq;eco2_ppm;tvoc_mg_m3;etoh_ppm;oaq_aqi;o3_ppb;lux\n');
    String f(num? v) => v == null ? '' : v.toString();
    for (final p in _pucks.values) {
      for (final m in p.history) {
        sb.writeln([
          p.displayName,
          p.type.name,
          m.time.toIso8601String(),
          f(m.rhtValid ? m.temperature : null),
          f(m.rhtValid ? m.humidity : null),
          f(m.battery),
          f(m.iaq),
          f(m.eco2),
          f(m.tvoc),
          f(m.etoh),
          f(m.oaq),
          f(m.o3),
          f(m.luxValid ? m.lux : null),
        ].join(';'));
      }
    }
    return sb.toString();
  }
}

/// GATT connection to one puck.
class _Link {
  _Link(this.mgr, this.puck, this.device);

  final PuckManager mgr;
  final Puck puck;
  final BluetoothDevice device;
  BluetoothCharacteristic? _meas, _config, _info, _cmd;
  StreamSubscription<BluetoothConnectionState>? _stateSub;
  StreamSubscription<List<int>>? _measSub;
  bool _closing = false;

  Future<bool> open() async {
    try {
      await device.connect(timeout: const Duration(seconds: 15), autoConnect: false);
      _stateSub = device.connectionState.listen((s) {
        if (s == BluetoothConnectionState.disconnected && !_closing) mgr._onLinkLost(puck);
      });
      final services = await device.discoverServices();
      final svc = _firstWhere(services, (BluetoothService s) => s.uuid == Guid(Eu045Uuids.service));
      if (svc == null) throw 'service PULPY AQ absent (firmware d\'origine Renesas ?)';
      BluetoothCharacteristic? find(String u) =>
          _firstWhere(svc.characteristics, (BluetoothCharacteristic c) => c.uuid == Guid(u));
      _meas = find(Eu045Uuids.meas);
      _config = find(Eu045Uuids.config);
      _info = find(Eu045Uuids.info);
      _cmd = find(Eu045Uuids.cmd);
      if (_meas == null) throw 'caractéristique de mesure absente';
      await readAll();
      _measSub = _meas!.onValueReceived.listen((v) {
        final m = Measurement.fromCharacteristic(v);
        if (m == null) return;
        if (m.type != PuckType.unknown) puck.type = m.type;
        mgr._addSample(puck, m);
        mgr._changed();
      });
      await _meas!.setNotifyValue(true);
      puck.link = LinkState.connected;
      return true;
    } catch (e) {
      puck.error = e.toString();
      await close();
      return false;
    }
  }

  Future<void> readAll() async {
    try {
      if (_info != null) puck.info = PuckInfo.fromBytes(await _info!.read());
      if (_config != null) puck.config = PuckConfig.fromBytes(await _config!.read());
      final m = Measurement.fromCharacteristic(await _meas!.read());
      if (m != null && m.seq != 0) mgr._addSample(puck, m);
    } catch (e) {
      puck.error = e.toString();
    }
  }

  Future<bool> writeConfig(PuckConfig c) async {
    if (_config == null) return false;
    try {
      await _config!.write(c.toBytes(), withoutResponse: false);
      return true;
    } catch (e) {
      puck.error = e.toString();
      return false;
    }
  }

  Future<bool> command(List<int> cmd) async {
    if (_cmd == null) return false;
    try {
      await _cmd!.write(cmd, withoutResponse: false);
      return true;
    } catch (e) {
      puck.error = e.toString();
      return false;
    }
  }

  Future<void> close() async {
    _closing = true;
    dispose();
    try {
      await device.disconnect();
    } catch (_) {}
  }

  void dispose() {
    _measSub?.cancel();
    _stateSub?.cancel();
    _measSub = null;
    _stateSub = null;
  }
}

T? _firstWhere<T>(Iterable<T> items, bool Function(T) test) {
  for (final i in items) {
    if (test(i)) return i;
  }
  return null;
}
