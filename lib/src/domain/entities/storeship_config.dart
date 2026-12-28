import 'package:meta/meta.dart';
import 'package:storeship/src/domain/entities/app_module_config.dart';
import 'package:storeship/src/domain/entities/asset_spec.dart';
import 'package:storeship/src/domain/value_objects/locale_code.dart';

/// Google Play target configuration loaded from `storeship.yaml`.
@immutable
final class PlayTargetConfig {
  /// Creates a [PlayTargetConfig].
  const PlayTargetConfig({
    required this.packageName,
    required this.distributionDir,
    this.whatsNewDir,
    this.whatsNewHeaderTemplate,
    this.credentialsPaths = const [],
    this.requireAlignedVersionName = true,
    this.modules = const {},
    this.assets = const PlayAssetsConfig(),
  });

  /// Android `applicationId` / Google Play package name.
  final String packageName;

  /// Root directory containing `<locale>/` store listings and images.
  final String distributionDir;

  /// Optional directory containing `whatsnew-<locale>` release notes files.
  final String? whatsNewDir;

  /// Optional first-line header template supporting `{version}` (for example `AlNetto v{version}:`).
  final String? whatsNewHeaderTemplate;

  /// Fallback local paths searched for Google Play service account JSON credentials.
  final List<String> credentialsPaths;

  /// Whether modules sharing [packageName] must have identical `versionName` values.
  final bool requireAlignedVersionName;

  /// Releasable modules keyed by logical module name (for example `mobile`, `wearable`).
  final Map<String, AppModuleConfig> modules;

  /// Graphic asset and generator configuration.
  final PlayAssetsConfig assets;
}

/// Top-level `storeship.yaml` configuration.
@immutable
final class StoreshipConfig {
  /// Creates a [StoreshipConfig].
  const StoreshipConfig({required this.appName, required this.locales, this.play});

  /// Human-readable application name.
  final String appName;

  /// Target BCP-47 locales managed by `storeship`.
  final List<LocaleCode> locales;

  /// Google Play store target configuration, if enabled.
  final PlayTargetConfig? play;
}
