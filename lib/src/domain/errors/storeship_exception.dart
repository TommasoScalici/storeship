import 'package:storeship/src/domain/entities/validation_report.dart';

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
      StoreshipAuthException() => 'StoreshipAuthException',
      StoreshipApiException() => 'StoreshipApiException',
      StoreshipValidationException() => 'StoreshipValidationException',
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

/// Exception thrown when store authentication credentials are missing or invalid.
final class StoreshipAuthException extends StoreshipException {
  /// Creates a [StoreshipAuthException] with [message] and optional [path].
  const StoreshipAuthException(super.message, {super.path});
}

/// Exception thrown when a remote store API request fails.
final class StoreshipApiException extends StoreshipException {
  /// Creates a [StoreshipApiException] with [message], optional HTTP [statusCode], and [path].
  const StoreshipApiException(super.message, {this.statusCode, super.path});

  /// Optional HTTP status code returned by the store API.
  final int? statusCode;
}

/// Exception thrown when pre-flight validation fails before a remote operation.
final class StoreshipValidationException extends StoreshipException {
  /// Creates a [StoreshipValidationException] wrapping [report].
  StoreshipValidationException(this.report, {String? message})
    : super(message ?? 'Validation failed with ${report.errors.length} error(s).');

  /// Detailed validation report containing blocking errors.
  final ValidationReport report;
}
