import 'package:flutter/material.dart';

import '../ble/protocol.dart';

enum LinkState { away, seen, connecting, connected }

/// Everything the app knows about one puck.
class Puck {
  Puck(this.id, {this.name = 'Puck', this.type = PuckType.unknown, this.alias});

  final String id; // BLE remote id (MAC on Android, UUID on iOS)
  String name; // advertised name
  String? alias; // user given name, app side only
  PuckType type;
  bool favorite = false; // auto connect
  int rssi = -127;
  DateTime? lastSeen;
  LinkState link = LinkState.away;
  Measurement? last;
  PuckConfig? config;
  PuckInfo? info;
  String? error;

  final List<Measurement> history = [];

  String get displayName => (alias != null && alias!.trim().isNotEmpty) ? alias! : name;

  Color get color {
    switch (type) {
      case PuckType.indoor:
        return const Color(0xFF3D8BFD);
      case PuckType.outdoor:
        return const Color(0xFF34C77B);
      case PuckType.fridge:
        return const Color(0xFFF2D43D);
      case PuckType.unknown:
        return const Color(0xFF9AA3B2);
    }
  }

  bool get isOnline => link == LinkState.connected || (lastSeen != null && DateTime.now().difference(lastSeen!).inSeconds < 30);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'alias': alias,
        'type': type.code,
        'fav': favorite,
      };

  static Puck fromJson(Map<String, dynamic> j) => Puck(
        j['id'] as String,
        name: (j['name'] as String?) ?? 'Puck',
        alias: j['alias'] as String?,
        type: PuckType.fromCode((j['type'] as int?) ?? 0),
      )..favorite = (j['fav'] as bool?) ?? false;
}
