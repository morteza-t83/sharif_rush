import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the offline audio bundle contains the loop and all gameplay cues',
    () async {
      const files = {
        'campus-loop.ogg': 'OggS',
        'collection.wav': 'RIFF',
        'damage.wav': 'RIFF',
        'power-up.wav': 'RIFF',
      };
      for (final MapEntry(key: file, value: signature) in files.entries) {
        final data = await rootBundle.load('assets/audio/$file');
        expect(data.lengthInBytes, greaterThan(44), reason: file);
        expect(
          String.fromCharCodes(data.buffer.asUint8List(data.offsetInBytes, 4)),
          signature,
          reason: file,
        );
      }
    },
  );
}
