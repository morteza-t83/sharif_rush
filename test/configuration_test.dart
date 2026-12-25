import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharif_rush/services/configuration_loader.dart';

class ChangedBundle extends CachingAssetBundle {
  ChangedBundle(this.path, this.replacement);

  final String path;
  final String replacement;

  @override
  Future<ByteData> load(String key) async =>
      key == path && key.endsWith('.png') ? ByteData(1) : rootBundle.load(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      key == path ? replacement : rootBundle.loadString(key, cache: cache);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('rejects invalid bytes in a bundled sprite', () async {
    await expectLater(
      loadConfiguration(ChangedBundle('assets/images/placeholder.png', '')),
      throwsFormatException,
    );
  });

  test('loads the approved offline configuration', () async {
    final config = await loadConfiguration(rootBundle);
    expect(config.characters.length, 4);
    expect(config.collectibles.map((item) => item.coinValue), [
      5,
      10,
      15,
      20,
      30,
      50,
    ]);
    expect(config.missions.length, 5);
    expect(config.gameplay.initialLives, 3);
  });

  test('rejects invalid gameplay tuning', () async {
    final path = 'assets/config/gameplay.json';
    final source = await rootBundle.loadString(path);
    await expectLater(
      loadConfiguration(
        ChangedBundle(
          path,
          source.replaceFirst('"initialLives": 3', '"initialLives": 0'),
        ),
      ),
      throwsFormatException,
    );
  });

  test('rejects duplicate IDs and missing sprites', () async {
    const path = 'assets/config/characters.json';
    final source = await rootBundle.loadString(path);
    for (final replacement in [
      source.replaceFirst('"runner-campus"', '"runner-student"'),
      source.replaceFirst('placeholder.png', 'missing.png'),
    ]) {
      await expectLater(
        loadConfiguration(ChangedBundle(path, replacement)),
        throwsFormatException,
      );
    }
  });
}
