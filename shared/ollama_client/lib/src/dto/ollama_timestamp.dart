import 'package:json_annotation/json_annotation.dart';

/// Parses Ollama timestamps, which use RFC3339 with up to nanosecond
/// precision — a format [DateTime.parse] rejects.
///
/// The fractional seconds are truncated to milliseconds.
DateTime parseOllamaTimestamp(String value) {
  final truncated = value.replaceAllMapped(
    RegExp(r'\.\d+'),
    (Match match) {
      final fraction = match.group(0)!.substring(1);
      return '.${fraction.substring(0, fraction.length > 3 ? 3 : fraction.length)}';
    },
  );
  return DateTime.parse(truncated);
}

/// A [JsonConverter] for Ollama timestamps (see [parseOllamaTimestamp]).
class OllamaTimestampConverter implements JsonConverter<DateTime, String> {
  const OllamaTimestampConverter();

  @override
  DateTime fromJson(String json) => parseOllamaTimestamp(json);

  @override
  String toJson(DateTime object) => object.toIso8601String();
}
