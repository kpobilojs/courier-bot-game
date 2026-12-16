import 'dart:convert';

import 'package:flutter/services.dart';

import '../game/domain/level_definition.dart';
import 'level_catalog.dart';

class LevelLoader {
  const LevelLoader();

  Future<LevelDefinition> loadAsset(String path) async {
    final source = await rootBundle.loadString(path);
    return decode(source, sourceName: path);
  }

  Future<LevelCatalog> loadStarterCatalog() async {
    final levels = <LevelDefinition>[];
    for (final path in LevelCatalog.assetPaths) {
      levels.add(await loadAsset(path));
    }
    return LevelCatalog(levels);
  }

  LevelDefinition decode(String source, {String sourceName = 'level'}) {
    final decoded = jsonDecode(source);
    if (decoded is! Map) {
      throw FormatException('$sourceName must contain a JSON object');
    }
    return LevelDefinition.fromJson(decoded.cast<String, Object?>());
  }
}
