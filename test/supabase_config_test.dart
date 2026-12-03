import 'package:flutter_test/flutter_test.dart';
import 'package:ganadero_control/core/supabase/supabase_config.dart';

void main() {
  group('Supabase endpoint security', () {
    test('allows HTTPS endpoints in release and debug', () {
      expect(
        SupabaseConfig.isUrlAllowed(
          'https://project.supabase.co',
          allowLocalHttp: false,
        ),
        isTrue,
      );
      expect(
        SupabaseConfig.isUrlAllowed(
          'https://project.supabase.co',
          allowLocalHttp: true,
        ),
        isTrue,
      );
    });

    test('rejects remote HTTP endpoints even in debug', () {
      expect(
        SupabaseConfig.isUrlAllowed(
          'http://project.supabase.co',
          allowLocalHttp: true,
        ),
        isFalse,
      );
    });

    test('allows HTTP only for loopback in debug', () {
      expect(
        SupabaseConfig.isUrlAllowed(
          'http://localhost:54321',
          allowLocalHttp: true,
        ),
        isTrue,
      );
      expect(
        SupabaseConfig.isUrlAllowed(
          'http://127.0.0.1:54321',
          allowLocalHttp: false,
        ),
        isFalse,
      );
    });
  });
}
