import 'package:meta/meta.dart';

/// Severity level for a [ValidationIssue].
enum ValidationSeverity {
  /// Blocking validation failure.
  error,

  /// Non-blocking warning (for example approaching a character limit).
  warning,

  /// Informational diagnostic message.
  info,
}

/// Single diagnostic finding produced by a validation policy or use case.
@immutable
final class ValidationIssue {
  /// Creates a [ValidationIssue].
  const ValidationIssue({
    required this.severity,
    required this.code,
    required this.message,
    this.scope,
    this.path,
  });

  /// Severity of the finding.
  final ValidationSeverity severity;

  /// Stable machine-readable issue code (for example `text_exceeded`).
  final String code;

  /// Human-readable diagnostic description.
  final String message;

  /// Optional logical scope (for example locale `it-IT` or module `wearable`).
  final String? scope;

  /// Optional file or directory path related to the issue.
  final String? path;
}

/// Aggregated result of one or more validation checks.
@immutable
final class ValidationReport {
  /// Creates a [ValidationReport] from an unmodifiable list of [issues].
  ValidationReport(List<ValidationIssue> issues)
    : issues = List<ValidationIssue>.unmodifiable(issues);

  /// Empty validation report with no issues.
  static final ValidationReport empty = ValidationReport(const []);

  /// All issues recorded in this report.
  final List<ValidationIssue> issues;

  /// Blocking error issues.
  List<ValidationIssue> get errors =>
      issues.where((issue) => issue.severity == ValidationSeverity.error).toList(growable: false);

  /// Non-blocking warning issues.
  List<ValidationIssue> get warnings =>
      issues.where((issue) => issue.severity == ValidationSeverity.warning).toList(growable: false);

  /// Informational issues.
  List<ValidationIssue> get infos =>
      issues.where((issue) => issue.severity == ValidationSeverity.info).toList(growable: false);

  /// Whether no blocking errors were reported.
  bool get isValid => errors.isEmpty;

  /// Whether at least one warning was reported.
  bool get hasWarnings => warnings.isNotEmpty;

  /// Returns a new [ValidationReport] combining `this` and [other].
  ValidationReport merge(ValidationReport other) => ValidationReport([...issues, ...other.issues]);
}
