import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Tiny JSON file store in the app documents folder (no extra plugin needed).
class JsonStore {
  JsonStore._(this._dir);
  final Directory _dir;

  static Future<JsonStore> open() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/pulpy_aq');
    if (!await dir.exists()) await dir.create(recursive: true);
    return JsonStore._(dir);
  }

  String get path => _dir.path;

  File _file(String name) => File('${_dir.path}/$name.json');

  Future<dynamic> read(String name) async {
    try {
      final f = _file(name);
      if (!await f.exists()) return null;
      return jsonDecode(await f.readAsString());
    } catch (_) {
      return null; // corrupted file: start again
    }
  }

  Future<void> write(String name, Object? value) async {
    final f = _file(name);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(value), flush: true);
    await tmp.rename(f.path);
  }

  Future<void> delete(String name) async {
    final f = _file(name);
    if (await f.exists()) await f.delete();
  }

  Future<File> writeText(String fileName, String text) async {
    final f = File('${_dir.path}/$fileName');
    return f.writeAsString(text, flush: true);
  }
}
