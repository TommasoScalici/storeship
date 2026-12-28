import 'dart:math' as math;

import 'package:storeship/src/domain/entities/app_module_config.dart';
import 'package:storeship/src/domain/entities/module_version_info.dart';
import 'package:storeship/src/domain/entities/storeship_config.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/ports/pubspec_version_reader.dart';
import 'package:storeship/src/domain/ports/pubspec_version_writer.dart';
import 'package:storeship/src/domain/value_objects/semantic_version.dart';

/// Reads and updates semantic versions and Android build numbers across modules.
final class ManageVersionUseCase {
  /// Creates a [ManageVersionUseCase].
  const ManageVersionUseCase({
    required PubspecVersionReader versionReader,
    required PubspecVersionWriter versionWriter,
  }) : _versionReader = versionReader,
       _versionWriter = versionWriter;

  final PubspecVersionReader _versionReader;
  final PubspecVersionWriter _versionWriter;

  /// Reads version metadata for every configured module in [config].
  List<ModuleVersionInfo> readAllModuleVersions(StoreshipConfig config) {
    final play = _requirePlay(config);
    if (play.modules.isEmpty) {
      throw const StoreshipConfigException('No modules configured under "play.modules".');
    }

    return play.modules.values
        .map(
          (module) => ModuleVersionInfo(
            moduleName: module.name,
            packageName: play.packageName,
            pubspecPath: module.pubspecPath,
            version: _versionReader.readVersion(module.pubspecPath),
          ),
        )
        .toList(growable: false);
  }

  /// Reads version metadata for [moduleName], or the sole module when [moduleName] is `null`.
  ModuleVersionInfo readModuleVersion(StoreshipConfig config, {String? moduleName}) {
    final play = _requirePlay(config);
    if (play.modules.isEmpty) {
      throw const StoreshipConfigException('No modules configured under "play.modules".');
    }

    final AppModuleConfig module;
    if (moduleName == null || moduleName.trim().isEmpty) {
      if (play.modules.length > 1) {
        throw StoreshipConfigException(
          'Multiple modules configured (${play.modules.keys.join(', ')}); '
          'specify --module=<name>.',
        );
      }
      module = play.modules.values.first;
    } else {
      final matched = play.modules[moduleName.trim()];
      if (matched == null) {
        throw StoreshipConfigException(
          'Unknown module "$moduleName". Available modules: ${play.modules.keys.join(', ')}.',
        );
      }
      module = matched;
    }

    return ModuleVersionInfo(
      moduleName: module.name,
      packageName: play.packageName,
      pubspecPath: module.pubspecPath,
      version: _versionReader.readVersion(module.pubspecPath),
    );
  }

  /// Updates `versionName` and/or increments `+buildNumber` for selected [moduleNames]
  /// (or all modules when [moduleNames] is empty), ensuring distinct `versionCode` values.
  List<ModuleVersionInfo> bumpVersions(
    StoreshipConfig config, {
    String? versionName,
    bool incrementBuild = true,
    List<String> moduleNames = const [],
  }) {
    final play = _requirePlay(config);
    if (play.modules.isEmpty) {
      throw const StoreshipConfigException('No modules configured under "play.modules".');
    }

    final parsedName = versionName == null ? null : SemanticVersion.parse(versionName);
    if (parsedName != null && parsedName.buildNumber != null) {
      throw const StoreshipFormatException(
        'Pass X.Y.Z without +buildNumber to --version; build numbers are managed per module.',
      );
    }

    final targetModules = _resolveModules(play, moduleNames);
    final allCurrent = readAllModuleVersions(config);
    var nextBuild =
        allCurrent.fold<int>(
          0,
          (maxCode, item) => math.max(maxCode, item.version.buildNumber ?? 0),
        ) +
        1;

    final updated = <ModuleVersionInfo>[];
    for (final module in targetModules) {
      final current = _versionReader.readVersion(module.pubspecPath);
      final targetBuild = incrementBuild ? nextBuild++ : current.buildNumber;
      final newVersion = SemanticVersion(
        major: parsedName?.major ?? current.major,
        minor: parsedName?.minor ?? current.minor,
        patch: parsedName?.patch ?? current.patch,
        buildNumber: targetBuild,
      );

      _versionWriter.writeVersion(module.pubspecPath, newVersion);
      updated.add(
        ModuleVersionInfo(
          moduleName: module.name,
          packageName: play.packageName,
          pubspecPath: module.pubspecPath,
          version: newVersion,
        ),
      );
    }

    return List<ModuleVersionInfo>.unmodifiable(updated);
  }

  PlayTargetConfig _requirePlay(StoreshipConfig config) {
    final play = config.play;
    if (play == null) {
      throw const StoreshipConfigException(
        'No "play" target configuration found in storeship.yaml.',
      );
    }
    return play;
  }

  List<AppModuleConfig> _resolveModules(PlayTargetConfig play, List<String> requestedNames) {
    if (requestedNames.isEmpty) {
      return play.modules.values.toList(growable: false);
    }
    final result = <AppModuleConfig>[];
    for (final name in requestedNames) {
      final module = play.modules[name];
      if (module == null) {
        throw StoreshipConfigException(
          'Unknown module "$name". Available modules: ${play.modules.keys.join(', ')}.',
        );
      }
      result.add(module);
    }
    return result;
  }
}
