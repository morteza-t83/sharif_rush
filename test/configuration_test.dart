import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharif_rush/services/configuration_loader.dart';

import 'support/changed_bundle.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('rejects invalid bytes in a bundled sprite', () async {
    await expectLater(
      loadConfiguration(ChangedBundle('assets/images/book.png', '')),
      throwsFormatException,
    );
  });

  test('loads the approved offline configuration', () async {
    final config = await loadConfiguration(rootBundle);
    expect(config.characters.length, 5);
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
    for (final replacement in [
      source.replaceFirst('"initialLives": 3', '"initialLives": 0'),
      source.replaceFirst(
        '"obstacleMaxExtraGapSeconds": 0.75',
        '"obstacleMaxExtraGapSeconds": 0.1',
      ),
      source.replaceFirst(
        '"collectibleMaxSpacing": 2.2',
        '"collectibleMaxSpacing": 0.1',
      ),
      source.replaceFirst(
        '"obstacleProgressionEndSeconds": 210',
        '"obstacleProgressionEndSeconds": 15',
      ),
      source.replaceFirst(
        '"obstacleLateCadenceSeconds": 1.14',
        '"obstacleLateCadenceSeconds": 2',
      ),
      source.replaceFirst(
        '"obstacleBarrierLength": 3.2',
        '"obstacleBarrierLength": 0.5',
      ),
    ]) {
      await expectLater(
        loadConfiguration(ChangedBundle(path, replacement)),
        throwsFormatException,
      );
    }
  });

  test('rejects duplicate IDs and missing sprites', () async {
    const path = 'assets/config/characters.json';
    final source = await rootBundle.loadString(path);
    for (final replacement in [
      source.replaceFirst('"runner-campus"', '"runner-student"'),
      source.replaceFirst('runner-student.png', 'missing.png'),
    ]) {
      await expectLater(
        loadConfiguration(ChangedBundle(path, replacement)),
        throwsFormatException,
      );
    }
  });
}
