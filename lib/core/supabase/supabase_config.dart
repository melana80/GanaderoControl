import 'dart:convert';

import 'package:flutter/foundation.dart';

class SupabaseConfig {
  SupabaseConfig._();

  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  static void validate() {
    if (url.isEmpty) {
      throw StateError(
        'SUPABASE_URL no está definida en esta compilación. '
        'Compila con --dart-define-from-file=supabase.local.json.',
      );
    }

    if (!isUrlAllowed(url, allowLocalHttp: kDebugMode)) {
      throw StateError(
        'Configura SUPABASE_URL con HTTPS. HTTP solo se permite para loopback en debug.',
      );
    }

    if (publishableKey.isEmpty || _isServerKey(publishableKey)) {
      throw StateError(
        'Configura SUPABASE_PUBLISHABLE_KEY. Nunca uses una clave secret/service_role en Flutter.',
      );
    }
  }

  @visibleForTesting
  static bool isUrlAllowed(String value, {required bool allowLocalHttp}) {
    final parsedUrl = Uri.tryParse(value);
    if (parsedUrl == null || parsedUrl.host.isEmpty) return false;
    if (parsedUrl.scheme == 'https') return true;
    if (!allowLocalHttp || parsedUrl.scheme != 'http') return false;
    return const {
      'localhost',
      '127.0.0.1',
      '::1',
      '[::1]',
    }.contains(parsedUrl.host);
  }

  static bool _isServerKey(String key) {
    if (key.startsWith('sb_secret_') || key == 'service_role') return true;

    final parts = key.split('.');
    if (parts.length != 3) return false;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      return payload is Map && payload['role'] == 'service_role';
    } on FormatException {
      return false;
    }
  }
}
