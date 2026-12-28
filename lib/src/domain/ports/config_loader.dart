import 'package:storeship/src/domain/entities/storeship_config.dart';

/// Port for loading and validating a [StoreshipConfig] from a configuration file.
abstract interface class StoreshipConfigLoader {
  /// Loads and parses the configuration file at [configPath].
  StoreshipConfig load(String configPath);
}
