/// Base exception for all errors raised by `storeship`.
sealed class StoreshipException implements Exception {
  /// Creates a [StoreshipException] with a descriptive [message] and optional [path].
  const StoreshipException(this.message, {this.path});

  /// Human-readable description of the error.
  final String message;

  /// Optional file or directory path associated with the failure.
  final String? path;

  @override
  String toString() {
    final label = switch (this) {
      StoreshipConfigException() => 'StoreshipConfigException',
      StoreshipFormatException() => 'StoreshipFormatException',
    };
    return path == null ? '$label: $message' : '$label ($path): $message';
  }
}

/// Exception thrown when a `storeship.yaml` or `pubspec.yaml` configuration is invalid.
final class StoreshipConfigException extends StoreshipException {
  /// Creates a [StoreshipConfigException] with [message] and optional [path].
  const StoreshipConfigException(super.message, {super.path});
}

/// Exception thrown when a file or value does not conform to the expected format.
final class StoreshipFormatException extends StoreshipException {
  /// Creates a [StoreshipFormatException] with [message] and optional [path].
  const StoreshipFormatException(super.message, {super.path});
}
