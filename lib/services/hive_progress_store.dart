import 'package:hive_ce_flutter/hive_flutter.dart';

import 'progress.dart';

/// Saves progress in a Hive box. Each save writes the whole record in one
/// `put`, which Hive commits to disk as a single entry, so a force-quit never
/// leaves half-written progress behind.
class HiveProgressStore implements ProgressStore {
  static const _boxName = 'potion_lab_progress';
  static const _key = 'progress';

  Box<String>? _box;

  Future<Box<String>> _open() async {
    return _box ??= await Hive.openBox<String>(_boxName);
  }

  /// Call once at startup, before [load].
  static Future<void> init() => Hive.initFlutter();

  @override
  Future<Progress> load() async {
    final box = await _open();
    final raw = box.get(_key);
    return raw == null ? Progress() : Progress.decode(raw);
  }

  @override
  Future<void> save(Progress progress) async {
    final box = await _open();
    await box.put(_key, progress.encode());
  }
}
