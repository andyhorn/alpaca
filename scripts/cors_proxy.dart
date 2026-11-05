// A minimal development CORS proxy for Alpaca's web build.
//
// Browser builds can only fetch pages that send permissive CORS headers;
// this relay adds them. Point the app at it by setting the
// `web_fetch_proxy` preference (web: `localStorage.setItem('web_fetch_proxy',
// 'http://localhost:8787/?url={url}')`) and reloading.
//
// Requests take the form `http://localhost:8787/?url=<url-encoded target>`.
// Dev-only: binds to loopback and relays whatever it is asked for — do not
// expose it to a network.
import 'dart:io';

/// Serves the proxy on [args]' optional port (default 8787).
Future<void> main(List<String> args) async {
  final port = args.isNotEmpty ? int.tryParse(args.first) ?? 8787 : 8787;
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  final client = HttpClient();
  stderr.writeln(
    'CORS proxy on http://localhost:$port/?url=<url-encoded target>',
  );
  await for (final request in server) {
    _handle(request, client);
  }
}

Future<void> _handle(HttpRequest request, HttpClient client) async {
  request.response.headers.set('Access-Control-Allow-Origin', '*');
  request.response.headers.set('Access-Control-Allow-Methods', 'GET, OPTIONS');
  request.response.headers.set('Access-Control-Allow-Headers', '*');
  if (request.method == 'OPTIONS') {
    request.response.statusCode = HttpStatus.noContent;
    await request.response.close();
    return;
  }
  if (request.method != 'GET') {
    request.response.statusCode = HttpStatus.methodNotAllowed;
    await request.response.close();
    return;
  }

  final target = request.uri.queryParameters['url'];
  final uri = target == null ? null : Uri.tryParse(target);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
    request.response.statusCode = HttpStatus.badRequest;
    request.response.write('Expected ?url=<absolute http(s) address>');
    await request.response.close();
    return;
  }

  try {
    final upstream = await client.openUrl('GET', uri);
    final response = await upstream.close();
    request.response.statusCode = response.statusCode;
    final contentType = response.headers.value(HttpHeaders.contentTypeHeader);
    if (contentType != null) {
      request.response.headers.set(HttpHeaders.contentTypeHeader, contentType);
    }
    await request.response.addStream(response);
    await request.response.close();
  } catch (error) {
    try {
      request.response.statusCode = HttpStatus.badGateway;
      request.response.write('Upstream request failed: $error');
      await request.response.close();
    } on StateError {
      // Headers were already sent; nothing left to report.
    }
  }
}
