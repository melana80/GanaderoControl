import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../controllers/auth_controller.dart';

class StageThreeGateScreen extends StatelessWidget {
  const StageThreeGateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_done_outlined, size: 56),
                const SizedBox(height: 16),
                Text(
                  'Cuenta conectada',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(email),
                ],
                const SizedBox(height: 20),
                const Text(
                  'Los datos de negocio siguen en SQLite y todavía no están '
                  'aislados por cuenta. Las pantallas se habilitarán cuando '
                  'los repositorios se migren a Supabase en la Etapa 4.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Consumer<AuthController>(
                  builder: (context, auth, _) => Column(
                    children: [
                      if (auth.errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            auth.errorMessage!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      OutlinedButton(
                        onPressed: auth.isLoading ? null : auth.signOut,
                        child: auth.isLoading
                            ? const CircularProgressIndicator()
                            : const Text('Cerrar sesión'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
