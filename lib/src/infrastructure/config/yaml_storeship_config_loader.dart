import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:storeship/src/domain/entities/app_module_config.dart';
import 'package:storeship/src/domain/entities/asset_spec.dart';
import 'package:storeship/src/domain/entities/play_image_type.dart';
import 'package:storeship/src/domain/entities/storeship_config.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/policies/play_store_limits.dart';
import 'package:storeship/src/domain/ports/config_loader.dart';
import 'package:storeship/src/domain/value_objects/image_dimensions.dart';
import 'package:storeship/src/domain/value_objects/locale_code.dart';
import 'package:yaml/yaml.dart';

/// YAML-backed [StoreshipConfigLoader] for `storeship.yaml` files.
final class YamlStoreshipConfigLoader implements StoreshipConfigLoader {
  /// Creates a [YamlStoreshipConfigLoader] using [fileSystem].
  const YamlStoreshipConfigLoader({FileSystem fileSystem = const LocalFileSystem()})
    : _fileSystem = fileSystem;

  final FileSystem _fileSystem;

  @override
  StoreshipConfig load(String configPath) {
    final file = _fileSystem.file(configPath);
    if (!file.existsSync()) {
      throw StoreshipConfigException('Configuration file does not exist.', path: configPath);
    }

    final Object? parsed;
    try {
      parsed = loadYaml(file.readAsStringSync());
    } on YamlException catch (error) {
      throw StoreshipConfigException(
        'Failed to parse configuration YAML: ${error.message}',
        path: configPath,
      );
    }

    if (parsed is! YamlMap) {
      throw StoreshipConfigException(
        'Root configuration must be a YAML mapping.',
        path: configPath,
      );
    }

    final baseDir = _fileSystem.path.dirname(_fileSystem.path.normalize(file.absolute.path));
    final appName = _readRequiredString(parsed, 'app_name', configPath: configPath);
    final locales = _readLocales(parsed, configPath: configPath);

    final Object? rawPlay = parsed['play'];
    PlayTargetConfig? play;
    if (rawPlay != null) {
      if (rawPlay is! YamlMap) {
        throw StoreshipConfigException('"play" must be a YAML mapping.', path: configPath);
      }
      play = _parsePlayConfig(rawPlay, baseDir: baseDir, configPath: configPath);
    }

    return StoreshipConfig(appName: appName, locales: locales, play: play);
  }

  PlayTargetConfig _parsePlayConfig(
    YamlMap map, {
    required String baseDir,
    required String configPath,
  }) {
    final packageName = _readRequiredString(map, 'package_name', configPath: configPath);
    final rawDistributionDir = _readRequiredString(map, 'distribution_dir', configPath: configPath);
    final distributionDir = _resolvePath(baseDir, rawDistributionDir);

    final rawWhatsNewDir = _readOptionalString(map, 'whatsnew_dir', configPath: configPath);
    final whatsNewDir = rawWhatsNewDir == null ? null : _resolvePath(baseDir, rawWhatsNewDir);
    final whatsNewHeaderTemplate = _readOptionalString(
      map,
      'whatsnew_header_template',
      configPath: configPath,
    );
    final requireAlignedVersionName = _readOptionalBool(
      map,
      'require_aligned_version_name',
      defaultValue: true,
      configPath: configPath,
    );

    final credentialsPaths = _readStringList(
      map,
      'credentials_paths',
      configPath: configPath,
    ).map((path) => _resolvePath(baseDir, path)).toList(growable: false);

    final modules = _parseModules(map['modules'], baseDir: baseDir, configPath: configPath);
    final assets = _parseAssets(map['assets'], baseDir: baseDir, configPath: configPath);

    return PlayTargetConfig(
      packageName: packageName,
      distributionDir: distributionDir,
      whatsNewDir: whatsNewDir,
      whatsNewHeaderTemplate: whatsNewHeaderTemplate,
      credentialsPaths: credentialsPaths,
      requireAlignedVersionName: requireAlignedVersionName,
      modules: modules,
      assets: assets,
    );
  }

  Map<String, AppModuleConfig> _parseModules(
    Object? rawModules, {
    required String baseDir,
    required String configPath,
  }) {
    if (rawModules == null) return const {};
    if (rawModules is! YamlMap) {
      throw StoreshipConfigException('"play.modules" must be a YAML mapping.', path: configPath);
    }

    final modules = <String, AppModuleConfig>{};
    for (final entry in rawModules.entries) {
      final Object? rawKey = entry.key;
      final Object? rawValue = entry.value;
      if (rawKey is! String || rawKey.trim().isEmpty) {
        throw StoreshipConfigException(
          'Module name in "play.modules" must be a non-empty string.',
          path: configPath,
        );
      }
      if (rawValue is! YamlMap) {
        throw StoreshipConfigException(
          'Module "$rawKey" in "play.modules" must be a YAML mapping.',
          path: configPath,
        );
      }

      final pubspecPath = _resolvePath(
        baseDir,
        _readRequiredString(rawValue, 'pubspec', configPath: configPath),
      );
      final aabPath = _resolvePath(
        baseDir,
        _readRequiredString(rawValue, 'aab_path', configPath: configPath),
      );
      final trackPrefix =
          _readOptionalString(rawValue, 'track_prefix', configPath: configPath) ?? '';
      final rawMappingPath = _readOptionalString(rawValue, 'mapping_path', configPath: configPath);

      modules[rawKey] = AppModuleConfig(
        name: rawKey,
        pubspecPath: pubspecPath,
        trackPrefix: trackPrefix,
        aabPath: aabPath,
        mappingPath: rawMappingPath == null ? null : _resolvePath(baseDir, rawMappingPath),
      );
    }

    return Map<String, AppModuleConfig>.unmodifiable(modules);
  }

  PlayAssetsConfig _parseAssets(
    Object? rawAssets, {
    required String baseDir,
    required String configPath,
  }) {
    if (rawAssets == null) return const PlayAssetsConfig();
    if (rawAssets is! YamlMap) {
      throw StoreshipConfigException('"play.assets" must be a YAML mapping.', path: configPath);
    }

    final icon = _parseSingleAsset(
      rawAssets['icon'],
      fieldName: 'play.assets.icon',
      baseDir: baseDir,
      configPath: configPath,
    );
    final featureGraphic = _parseSingleAsset(
      rawAssets['feature_graphic'],
      fieldName: 'play.assets.feature_graphic',
      baseDir: baseDir,
      configPath: configPath,
    );

    final screenshots = _parseScreenshots(
      rawAssets['screenshots'],
      baseDir: baseDir,
      configPath: configPath,
    );
    final generateCommands = _parseGenerateCommands(
      rawAssets['generate_commands'],
      baseDir: baseDir,
      configPath: configPath,
    );

    return PlayAssetsConfig(
      icon: icon,
      featureGraphic: featureGraphic,
      screenshots: screenshots,
      generateCommands: generateCommands,
    );
  }

  SingleAssetConfig? _parseSingleAsset(
    Object? rawAsset, {
    required String fieldName,
    required String baseDir,
    required String configPath,
  }) {
    if (rawAsset == null) return null;
    if (rawAsset is! YamlMap) {
      throw StoreshipConfigException('"$fieldName" must be a YAML mapping.', path: configPath);
    }

    final rawSource = _readOptionalString(rawAsset, 'source', configPath: configPath);
    final dimensions = _parseDimensions(
      rawAsset['dimensions'],
      fieldName: '$fieldName.dimensions',
      configPath: configPath,
    );
    final required = _readOptionalBool(
      rawAsset,
      'required',
      defaultValue: true,
      configPath: configPath,
    );

    return SingleAssetConfig(
      source: rawSource == null ? null : _resolvePath(baseDir, rawSource),
      dimensions: dimensions,
      required: required,
    );
  }

  Map<PlayImageType, ScreenshotTypeConfig> _parseScreenshots(
    Object? rawScreenshots, {
    required String baseDir,
    required String configPath,
  }) {
    if (rawScreenshots == null) return const {};
    if (rawScreenshots is! YamlMap) {
      throw StoreshipConfigException(
        '"play.assets.screenshots" must be a YAML mapping.',
        path: configPath,
      );
    }

    final result = <PlayImageType, ScreenshotTypeConfig>{};
    for (final entry in rawScreenshots.entries) {
      final Object? rawKey = entry.key;
      final Object? rawValue = entry.value;
      if (rawKey is! String) {
        throw StoreshipConfigException('Screenshot type key must be a string.', path: configPath);
      }

      final imageType = PlayImageType.fromApiName(rawKey);
      if (!imageType.isScreenshotCollection) {
        throw StoreshipConfigException(
          '"$rawKey" is not a screenshot collection type.',
          path: configPath,
        );
      }

      if (rawValue is! YamlMap) {
        throw StoreshipConfigException(
          '"play.assets.screenshots.$rawKey" must be a YAML mapping.',
          path: configPath,
        );
      }

      final rawSource = _readOptionalString(rawValue, 'source', configPath: configPath);
      final dimensions = _parseDimensions(
        rawValue['dimensions'],
        fieldName: 'play.assets.screenshots.$rawKey.dimensions',
        configPath: configPath,
      );
      final minCount = _readOptionalInt(
        rawValue,
        'min_count',
        defaultValue: 1,
        configPath: configPath,
      );
      final maxCount = _readOptionalInt(
        rawValue,
        'max_count',
        defaultValue: PlayStoreLimits.maxScreenshotsPerType,
        configPath: configPath,
      );
      final requiredFiles = _readStringList(rawValue, 'required_files', configPath: configPath);

      if (minCount < 0 || maxCount < minCount) {
        throw StoreshipConfigException(
          'Invalid min_count ($minCount) / max_count ($maxCount) for "$rawKey".',
          path: configPath,
        );
      }

      result[imageType] = ScreenshotTypeConfig(
        imageType: imageType,
        source: rawSource == null ? null : _resolvePath(baseDir, rawSource),
        dimensions: dimensions,
        minCount: minCount,
        maxCount: maxCount,
        requiredFileNames: requiredFiles,
      );
    }

    return Map<PlayImageType, ScreenshotTypeConfig>.unmodifiable(result);
  }

  List<GenerateCommandConfig> _parseGenerateCommands(
    Object? rawCommands, {
    required String baseDir,
    required String configPath,
  }) {
    if (rawCommands == null) return const [];
    if (rawCommands is! YamlList) {
      throw StoreshipConfigException(
        '"play.assets.generate_commands" must be a YAML list.',
        path: configPath,
      );
    }

    final commands = <GenerateCommandConfig>[];
    for (final Object? item in rawCommands) {
      if (item is! YamlMap) {
        throw StoreshipConfigException(
          'Each entry in "play.assets.generate_commands" must be a YAML mapping.',
          path: configPath,
        );
      }
      final command = _readRequiredString(item, 'command', configPath: configPath);
      final rawWorkingDir = _readOptionalString(item, 'working_dir', configPath: configPath);
      commands.add(
        GenerateCommandConfig(
          command: command,
          workingDir: rawWorkingDir == null ? null : _resolvePath(baseDir, rawWorkingDir),
        ),
      );
    }

    return List<GenerateCommandConfig>.unmodifiable(commands);
  }

  List<LocaleCode> _readLocales(YamlMap map, {required String configPath}) {
    final Object? rawLocales = map['locales'];
    if (rawLocales is! YamlList || rawLocales.isEmpty) {
      throw StoreshipConfigException(
        '"locales" must be a non-empty list of BCP-47 locale codes.',
        path: configPath,
      );
    }

    final locales = <LocaleCode>[];
    for (final Object? item in rawLocales) {
      if (item is! String) {
        throw StoreshipConfigException(
          'Each locale in "locales" must be a string.',
          path: configPath,
        );
      }
      locales.add(LocaleCode(item));
    }
    return List<LocaleCode>.unmodifiable(locales);
  }

  ImageDimensions? _parseDimensions(
    Object? rawDimensions, {
    required String fieldName,
    required String configPath,
  }) {
    if (rawDimensions == null) return null;
    if (rawDimensions is! YamlList || rawDimensions.length != 2) {
      throw StoreshipConfigException(
        '"$fieldName" must be a 2-element [width, height] list.',
        path: configPath,
      );
    }

    final Object? rawWidth = rawDimensions[0];
    final Object? rawHeight = rawDimensions[1];
    if (rawWidth is! int || rawHeight is! int) {
      throw StoreshipConfigException('"$fieldName" values must be integers.', path: configPath);
    }

    return ImageDimensions.validated(width: rawWidth, height: rawHeight);
  }

  String _readRequiredString(YamlMap map, String key, {required String configPath}) {
    final Object? value = map[key];
    if (value is! String || value.trim().isEmpty) {
      throw StoreshipConfigException('Missing or empty required string "$key".', path: configPath);
    }
    return value.trim();
  }

  String? _readOptionalString(YamlMap map, String key, {required String configPath}) {
    final Object? value = map[key];
    if (value == null) return null;
    if (value is! String) {
      throw StoreshipConfigException('"$key" must be a string.', path: configPath);
    }
    return value;
  }

  bool _readOptionalBool(
    YamlMap map,
    String key, {
    required bool defaultValue,
    required String configPath,
  }) {
    final Object? value = map[key];
    if (value == null) return defaultValue;
    if (value is! bool) {
      throw StoreshipConfigException('"$key" must be a boolean.', path: configPath);
    }
    return value;
  }

  int _readOptionalInt(
    YamlMap map,
    String key, {
    required int defaultValue,
    required String configPath,
  }) {
    final Object? value = map[key];
    if (value == null) return defaultValue;
    if (value is! int) {
      throw StoreshipConfigException('"$key" must be an integer.', path: configPath);
    }
    return value;
  }

  List<String> _readStringList(YamlMap map, String key, {required String configPath}) {
    final Object? value = map[key];
    if (value == null) return const [];
    if (value is! YamlList) {
      throw StoreshipConfigException('"$key" must be a list of strings.', path: configPath);
    }
    final result = <String>[];
    for (final Object? item in value) {
      if (item is! String) {
        throw StoreshipConfigException('All elements in "$key" must be strings.', path: configPath);
      }
      result.add(item);
    }
    return List<String>.unmodifiable(result);
  }

  String _resolvePath(String baseDir, String targetPath) {
    final pathContext = _fileSystem.path;
    if (pathContext.isAbsolute(targetPath)) {
      return pathContext.normalize(targetPath);
    }
    return pathContext.normalize(pathContext.join(baseDir, targetPath));
  }
}
