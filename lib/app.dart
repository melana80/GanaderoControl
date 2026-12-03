import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'controllers/auth_controller.dart';
import 'controllers/animal_detail_controller.dart';
import 'controllers/animales_controller.dart';
import 'controllers/dashboard_controller.dart';
import 'controllers/finanzas_controller.dart';
import 'controllers/produccion_controller.dart';
import 'controllers/vacunas_controller.dart';
import 'core/theme/app_theme.dart';
import 'data/data_change_notifier.dart';
import 'data/repositories/animal_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/finanza_repository.dart';
import 'data/repositories/finca_repository.dart';
import 'data/repositories/produccion_repository.dart';
import 'data/repositories/vacuna_repository.dart';
import 'data/storage/animal_photo_storage.dart';
import 'domain/usecases.dart';
import 'screens/animal_detail_screen.dart';
import 'screens/animales_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/finanzas_screen.dart';
import 'screens/produccion_screen.dart';
import 'screens/vacunas_screen.dart';
import 'widgets/app_shell.dart';

class GanaderoApp extends StatefulWidget {
  final SupabaseClient supabase;

  const GanaderoApp({super.key, required this.supabase});

  @override
  State<GanaderoApp> createState() => _GanaderoAppState();
}

class _GanaderoAppState extends State<GanaderoApp> {
  late final GoRouter _router;
  late final _AuthRouterRefresh _authRouterRefresh;

  @override
  void initState() {
    super.initState();
    _authRouterRefresh = _AuthRouterRefresh(widget.supabase);
    _router = GoRouter(
      initialLocation: '/login',
      refreshListenable: _authRouterRefresh,
      redirect: (context, state) {
        const publicRoutes = {'/login', '/register'};
        final path = state.uri.path;
        final isAuthenticated = widget.supabase.auth.currentSession != null;

        if (!isAuthenticated) {
          return publicRoutes.contains(path) ? null : '/login';
        }
        if (publicRoutes.contains(path) || path == '/stage3') {
          return '/dashboard';
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (_, _) => const AuthScreen(isRegistration: false),
        ),
        GoRoute(
          path: '/register',
          builder: (_, _) => const AuthScreen(isRegistration: true),
        ),
        ShellRoute(
          builder: (context, state, child) {
            return MultiProvider(
              providers: [
                ChangeNotifierProvider<DashboardController>(
                  create: (context) => DashboardController(
                    animalRepository: context.read<AnimalRepository>(),
                    produccionRepository: context.read<ProduccionRepository>(),
                    vacunaRepository: context.read<VacunaRepository>(),
                    finanzaRepository: context.read<FinanzaRepository>(),
                    dataChanges: context.read<DataChangeNotifier>(),
                  ),
                ),
                ChangeNotifierProvider<AnimalesController>(
                  create: (context) => AnimalesController(
                    animalRepository: context.read<AnimalRepository>(),
                    registrarAnimal: context.read<RegistrarAnimalUseCase>(),
                    actualizarAnimal: context.read<ActualizarAnimalUseCase>(),
                    dataChanges: context.read<DataChangeNotifier>(),
                  ),
                ),
                ChangeNotifierProvider<ProduccionController>(
                  create: (context) => ProduccionController(
                    produccionRepository: context.read<ProduccionRepository>(),
                    animalRepository: context.read<AnimalRepository>(),
                    registrarProduccion: context
                        .read<RegistrarProduccionUseCase>(),
                    dataChanges: context.read<DataChangeNotifier>(),
                  ),
                ),
                ChangeNotifierProvider<VacunasController>(
                  create: (context) => VacunasController(
                    vacunaRepository: context.read<VacunaRepository>(),
                    animalRepository: context.read<AnimalRepository>(),
                    registrarVacuna: context.read<RegistrarVacunaUseCase>(),
                    dataChanges: context.read<DataChangeNotifier>(),
                  ),
                ),
                ChangeNotifierProvider<FinanzasController>(
                  create: (context) => FinanzasController(
                    finanzaRepository: context.read<FinanzaRepository>(),
                    registrarFinanza: context.read<RegistrarFinanzaUseCase>(),
                    dataChanges: context.read<DataChangeNotifier>(),
                  ),
                ),
              ],
              child: AppShell(path: state.uri.path, child: child),
            );
          },
          routes: [
            GoRoute(
              path: '/dashboard',
              builder: (_, _) => const DashboardScreen(),
            ),
            GoRoute(
              path: '/animales',
              builder: (_, _) => const AnimalesScreen(),
            ),
            GoRoute(
              path: '/produccion',
              builder: (_, _) => const ProduccionScreen(),
            ),
            GoRoute(path: '/vacunas', builder: (_, _) => const VacunasScreen()),
            GoRoute(
              path: '/finanzas',
              builder: (_, _) => const FinanzasScreen(),
            ),
            GoRoute(
              path: '/animal_detail/:animalId',
              builder: (context, state) {
                return ChangeNotifierProvider(
                  create: (context) => AnimalDetailController(
                    animalId: state.pathParameters['animalId'] ?? '',
                    animalRepository: context.read<AnimalRepository>(),
                    produccionRepository: context.read<ProduccionRepository>(),
                    actualizarAnimal: context.read<ActualizarAnimalUseCase>(),
                    dataChanges: context.read<DataChangeNotifier>(),
                  ),
                  child: const AnimalDetailScreen(),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  @override
  void dispose() {
    _router.dispose();
    _authRouterRefresh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<SupabaseClient>.value(value: widget.supabase),
        Provider<AuthRepository>(
          create: (_) => SupabaseAuthRepository(widget.supabase),
        ),
        ChangeNotifierProvider<AuthController>(
          create: (context) => AuthController(context.read<AuthRepository>()),
        ),
        Provider<FincaRepository>(
          create: (_) => SupabaseFincaRepository(widget.supabase),
        ),
        Provider<DataChangeNotifier>(
          create: (_) => DataChangeNotifier(),
          dispose: (_, value) {
            value.dispose();
          },
        ),
        Provider<AnimalPhotoStorage>(
          create: (context) => AnimalPhotoStorage(
            widget.supabase,
            context.read<FincaRepository>(),
          ),
        ),
        Provider<AnimalRepository>(
          create: (context) => AnimalRepositoryImpl(
            widget.supabase,
            context.read<FincaRepository>(),
            context.read<AnimalPhotoStorage>(),
            context.read<DataChangeNotifier>(),
          ),
        ),
        Provider<ProduccionRepository>(
          create: (context) => ProduccionRepositoryImpl(
            widget.supabase,
            context.read<FincaRepository>(),
            context.read<DataChangeNotifier>(),
          ),
        ),
        Provider<VacunaRepository>(
          create: (context) => VacunaRepositoryImpl(
            widget.supabase,
            context.read<FincaRepository>(),
            context.read<DataChangeNotifier>(),
          ),
        ),
        Provider<FinanzaRepository>(
          create: (context) => FinanzaRepositoryImpl(
            widget.supabase,
            context.read<FincaRepository>(),
            context.read<DataChangeNotifier>(),
          ),
        ),
        Provider<RegistrarAnimalUseCase>(
          create: (context) =>
              RegistrarAnimalUseCase(context.read<AnimalRepository>()),
        ),
        Provider<ActualizarAnimalUseCase>(
          create: (context) =>
              ActualizarAnimalUseCase(context.read<AnimalRepository>()),
        ),
        Provider<RegistrarProduccionUseCase>(
          create: (context) =>
              RegistrarProduccionUseCase(context.read<ProduccionRepository>()),
        ),
        Provider<RegistrarVacunaUseCase>(
          create: (context) =>
              RegistrarVacunaUseCase(context.read<VacunaRepository>()),
        ),
        Provider<RegistrarFinanzaUseCase>(
          create: (context) =>
              RegistrarFinanzaUseCase(context.read<FinanzaRepository>()),
        ),
      ],
      child: MaterialApp.router(
        title: 'Ganadero Control',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: _router,
        locale: const Locale('es'),
        supportedLocales: const [Locale('es')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }
}

class _AuthRouterRefresh extends ChangeNotifier {
  _AuthRouterRefresh(SupabaseClient client) {
    _subscription = client.auth.onAuthStateChange.listen((_) {
      notifyListeners();
    });
  }

  late final StreamSubscription<AuthState> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
