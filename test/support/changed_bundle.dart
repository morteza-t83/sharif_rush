import 'package:flutter/services.dart';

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
