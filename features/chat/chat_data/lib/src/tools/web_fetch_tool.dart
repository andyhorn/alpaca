import 'dart:async';
import 'dart:convert';

import 'package:chat_domain/chat_domain.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

/// Fetches a web page and returns its readable text content for the model.
///
/// JSON responses pass through as-is; HTML is stripped down to plain text and
/// truncated, so tool results stay readable on either side of the wire.
class WebFetchTool implements ChatTool {
  WebFetchTool({
    http.Client? client,
    Duration? timeout,
    this.proxyTemplate,
    this.isWeb = kIsWeb,
  }) : _client = client ?? http.Client(),
       _timeout = timeout ?? const Duration(seconds: 15);

  final http.Client _client;
  final Duration _timeout;

  /// Whether requests run in a browser, where a failed fetch is most likely a
  /// CORS block. Defaults to the build target.
  final bool isWeb;

  /// Optional URL template for routing fetches through a CORS proxy.
  ///
  /// Browser builds can only fetch pages that send permissive CORS headers;
  /// a proxy relay adds them. The template must contain `{url}`, which is
  /// replaced with the URL-encoded target address — for example
  /// `http://localhost:8787/?url={url}`. Leave unset to fetch directly.
  final String? proxyTemplate;

  static const int maxResultLength = 8000;

  @override
  String get name => 'web_fetch';

  @override
  String get description =>
      'Fetches a web page and returns its readable text content. '
      'Use it when a question needs information from an address.';

  @override
  Map<String, Object?> get parameters => const {
    'type': 'object',
    'properties': {
      'url': {
        'type': 'string',
        'description': 'The absolute http or https address to fetch.',
      },
    },
    'required': ['url'],
  };

  @override
  Future<({bool success, String content})> execute(
    Map<String, Object?> arguments,
  ) async {
    final url = arguments['url'];
    if (url is! String || url.isEmpty) {
      return (success: false, content: 'A non-empty "url" is required.');
    }
    final uri = _resolveTarget(url);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return (
        success: false,
        content: 'The "url" must be an absolute http or https address.',
      );
    }
    final http.Response response;
    try {
      response = await _client.get(uri).timeout(_timeout);
    } on TimeoutException {
      return (
        success: false,
        content: 'Fetching the page timed out after ${_timeout.inSeconds}s.',
      );
    } on http.ClientException catch (error) {
      // The browser reports a CORS block as a bare network error, so the
      // original message alone gives the model nothing to act on.
      final blockedByBrowser = isWeb && (proxyTemplate ?? '').isEmpty;
      return (
        success: false,
        content: blockedByBrowser
            ? 'Fetching the page failed: $error. The browser most likely '
                  'blocked the request (CORS). Set a web fetch proxy in '
                  'Settings to fetch pages that do not allow it.'
            : 'Fetching the page failed: $error',
      );
    } catch (error) {
      return (success: false, content: 'Fetching the page failed: $error');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      return (
        success: false,
        content: 'The server responded with HTTP ${response.statusCode}.',
      );
    }
    final body = utf8.decode(response.bodyBytes, allowMalformed: true);
    return (success: true, content: _extractText(body));
  }

  /// Resolves the address to fetch: [url] directly, or rewritten through
  /// [proxyTemplate] when one is configured.
  Uri? _resolveTarget(String url) {
    final template = proxyTemplate ?? '';
    if (template.isEmpty) return Uri.tryParse(url);
    if (!template.contains('{url}')) return null;
    return Uri.tryParse(
      template.replaceAll('{url}', Uri.encodeComponent(url)),
    );
  }

  static String _extractText(String body) {
    final trimmed = body.trim();
    if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
      return _truncate(trimmed);
    }
    var text = trimmed
        .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '')
        .replaceAll(
          RegExp(r'<(script|style)\b[^>]*>.*?</\1>', dotAll: true, caseSensitive: false),
          '',
        )
        .replaceAll(RegExp(r'<[^>]+>'), '\n');
    text = _decodeEntities(text);

    final lines = [
      for (final line in text.split('\n')) line.trim(),
    ].where((line) => line.isNotEmpty);
    return _truncate(lines.join('\n'));
  }

  static String _decodeEntities(String text) {
    final named = {'nbsp': ' ', 'amp': '&', 'lt': '<', 'gt': '>', 'quot': '"', 'apos': '\''};
    text = text.replaceAllMapped(
      RegExp(r'&(\w+);'),
      (match) => named[match.group(1)] ?? match.group(0)!,
    );
    return text.replaceAllMapped(
      RegExp(r'&#(\d+);'),
      (match) => String.fromCharCode(int.parse(match.group(1)!)),
    );
  }

  static String _truncate(String text) {
    if (text.length <= maxResultLength) return text;
    return '${text.substring(0, maxResultLength)}\n… (truncated)';
  }
}
