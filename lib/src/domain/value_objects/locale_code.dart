import 'package:meta/meta.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';

/// Validated BCP-47 locale identifier used by app stores (for example `it-IT` or `en-US`).
@immutable
final class LocaleCode {
  /// Creates a [LocaleCode] from a validated [value].
  factory LocaleCode(String value) {
    final trimmed = value.trim();
    if (!_pattern.hasMatch(trimmed)) {
      throw StoreshipFormatException('Invalid BCP-47 locale code "$value".');
    }
    return LocaleCode._(trimmed);
  }

  const LocaleCode._(this.value);

  static final RegExp _pattern = RegExp(r'^[a-z]{2,3}(?:-[A-Za-z0-9]{2,8})*$');

  /// Canonical BCP-47 locale string (for example `it-IT`).
  final String value;

  /// Primary language subtag before the first `-` (for example `it`).
  String get languageCode {
    final dashIndex = value.indexOf('-');
    return dashIndex == -1 ? value : value.substring(0, dashIndex);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is LocaleCode && other.value == value);

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}
