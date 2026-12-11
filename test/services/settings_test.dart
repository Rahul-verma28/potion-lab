import 'package:flutter_test/flutter_test.dart';
import 'package:potion_lab/services/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('loads spec defaults when nothing is saved', () async {
    final s = await AppSettings.load();
    expect(s.musicVolume, 0.4);
    expect(s.sfxVolume, 0.8);
    expect(s.hapticsEnabled, isTrue);
  });

  test('saved values round-trip', () async {
    final s = await AppSettings.load();
    s.update(musicEnabled: false, sfxVolume: 0.3, hapticsEnabled: false);
    await s.save();

    final again = await AppSettings.load();
    expect(again.musicEnabled, isFalse);
    expect(again.sfxVolume, closeTo(0.3, 1e-9));
    expect(again.hapticsEnabled, isFalse);
    expect(again.musicVolume, 0.4);
  });

  test('volumes are clamped to 0..1', () {
    final s = AppSettings();
    s.update(musicVolume: 2, sfxVolume: -1);
    expect(s.musicVolume, 1);
    expect(s.sfxVolume, 0);
  });
}
