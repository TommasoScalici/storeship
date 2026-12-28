import 'package:meta/meta.dart';
import 'package:storeship/src/domain/entities/play_image_type.dart';
import 'package:storeship/src/domain/value_objects/image_dimensions.dart';

/// Configuration for a single graphic asset such as `icon` or `feature_graphic`.
@immutable
final class SingleAssetConfig {
  /// Creates a [SingleAssetConfig].
  const SingleAssetConfig({this.source, this.dimensions, this.required = true});

  /// Optional custom file path or template supporting `{locale}` and `{language}`.
  final String? source;

  /// Optional expected pixel dimensions for validation.
  final ImageDimensions? dimensions;

  /// Whether a missing file should be reported as a validation error.
  final bool required;
}

/// Configuration for a screenshot collection of a given [imageType].
@immutable
final class ScreenshotTypeConfig {
  /// Creates a [ScreenshotTypeConfig].
  const ScreenshotTypeConfig({
    required this.imageType,
    this.source,
    this.dimensions,
    this.minCount = 1,
    this.maxCount = 8,
    this.requiredFileNames = const [],
  });

  /// Target Google Play screenshot collection type.
  final PlayImageType imageType;

  /// Optional custom directory path or template supporting `{locale}` and `{language}`.
  final String? source;

  /// Optional expected pixel dimensions for every screenshot in this collection.
  final ImageDimensions? dimensions;

  /// Minimum number of PNG screenshots required.
  final int minCount;

  /// Maximum number of PNG screenshots allowed by Google Play.
  final int maxCount;

  /// Optional list of required PNG file names inside the screenshot directory.
  final List<String> requiredFileNames;
}

/// External command hook used to generate store assets before validation or sync.
@immutable
final class GenerateCommandConfig {
  /// Creates a [GenerateCommandConfig].
  const GenerateCommandConfig({required this.command, this.workingDir});

  /// Shell command to execute.
  final String command;

  /// Optional working directory in which [command] is executed.
  final String? workingDir;
}

/// Graphic asset configuration for the Google Play target.
@immutable
final class PlayAssetsConfig {
  /// Creates a [PlayAssetsConfig].
  const PlayAssetsConfig({
    this.icon,
    this.featureGraphic,
    this.screenshots = const {},
    this.generateCommands = const [],
  });

  /// Optional app icon configuration.
  final SingleAssetConfig? icon;

  /// Optional feature graphic configuration.
  final SingleAssetConfig? featureGraphic;

  /// Configured screenshot collections keyed by [PlayImageType].
  final Map<PlayImageType, ScreenshotTypeConfig> screenshots;

  /// Commands executed when running asset generation.
  final List<GenerateCommandConfig> generateCommands;
}
