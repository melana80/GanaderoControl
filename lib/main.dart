import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/supabase/secure_session_storage.dart';
import 'core/supabase/supabase_config.dart';
import 'core/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _GanaderoBootstrap());
}

class _GanaderoBootstrap extends StatefulWidget {
  const _GanaderoBootstrap();

  @override
  State<_GanaderoBootstrap> createState() => _GanaderoBootstrapState();
}

class _GanaderoBootstrapState extends State<_GanaderoBootstrap> {
  SupabaseClient? _client;
  String? _errorMessage;
  bool _isSlow = false;
  Timer? _slowTimer;

  @override
  void initState() {
    super.initState();
    _slowTimer = Timer(const Duration(seconds: 12), () {
      if (!mounted || _client != null || _errorMessage != null) return;
      setState(() => _isSlow = true);
    });
    unawaited(_initializeSupabase());
  }

  Future<void> _initializeSupabase() async {
    try {
      SupabaseConfig.validate();
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
        authOptions: FlutterAuthClientOptions(
          localStorage: SecureSupabaseLocalStorage(
            FlutterSecureKeyValueStore(const FlutterSecureStorage()),
          ),
        ),
      );
      if (!mounted) return;
      _slowTimer?.cancel();
      setState(() => _client = Supabase.instance.client);
    } on Object catch (error, stackTrace) {
      _slowTimer?.cancel();
      debugPrint('Supabase initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() => _errorMessage = error.toString());
    }
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final client = _client;
    if (client != null) return GanaderoApp(supabase: client);

    return MaterialApp(
      title: 'Ganadero Control',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: _StartupScreen(errorMessage: _errorMessage, isSlow: _isSlow),
    );
  }
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen({required this.errorMessage, required this.isSlow});

  final String? errorMessage;
  final bool isSlow;

  @override
  Widget build(BuildContext context) {
    final error = errorMessage;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.agriculture_outlined, size: 56),
                  const SizedBox(height: 16),
                  Text(
                    'Ganadero Control',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 20),
                  if (error == null) ...[
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      isSlow
                          ? 'La inicialización está tardando más de lo normal. '
                                'Comprueba la conexión y la configuración.'
                          : 'Iniciando la aplicación...',
                      textAlign: TextAlign.center,
                    ),
                  ] else ...[
                    Text(
                      'No se pudo iniciar la aplicación.',
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    SelectableText(error, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    const Text(
                      'Comprueba supabase.local.json y vuelve a abrir la app.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
