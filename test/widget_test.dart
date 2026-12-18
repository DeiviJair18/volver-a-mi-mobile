import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:volver_a_mi_mobile/core/api_client.dart';
import 'package:volver_a_mi_mobile/core/theme.dart';
import 'package:volver_a_mi_mobile/models/daily_checkin.dart';
import 'package:volver_a_mi_mobile/models/daily_message.dart';
import 'package:volver_a_mi_mobile/models/user.dart';
import 'package:volver_a_mi_mobile/providers/auth_provider.dart';
import 'package:volver_a_mi_mobile/providers/home_provider.dart';
import 'package:volver_a_mi_mobile/screens/auth/login_screen.dart';
import 'package:volver_a_mi_mobile/screens/home/home_screen.dart';
import 'package:volver_a_mi_mobile/services/auth_service.dart';
import 'package:volver_a_mi_mobile/services/daily_progress_service.dart';
import 'package:volver_a_mi_mobile/services/onboarding_service.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  ApiClient buildTestApiClient() =>
      ApiClient(tokenStorage: MemoryTokenStorage());

  testWidgets('LoginScreen renders core UI elements and mascot', (
    WidgetTester tester,
  ) async {
    final apiClient = buildTestApiClient();
    final authProvider = AuthProvider(
      authService: AuthService(apiClient),
      onboardingService: OnboardingService(apiClient),
      initialStatus: AuthStatus.unauthenticated,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(theme: AppTheme.lightTheme, home: const LoginScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Volver a Mí'), findsOneWidget);
    expect(find.text('Tu espacio seguro para empezar de nuevo'), findsOneWidget);
    expect(find.text('Continuar con Google'), findsOneWidget);
    expect(find.byKey(const Key('input_email')), findsOneWidget);
    expect(find.byKey(const Key('input_password')), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Regístrate aquí'), findsOneWidget);
  });

  testWidgets('LoginScreen shows validation messages when fields are empty', (
    WidgetTester tester,
  ) async {
    final apiClient = buildTestApiClient();
    final authProvider = AuthProvider(
      authService: AuthService(apiClient),
      onboardingService: OnboardingService(apiClient),
      initialStatus: AuthStatus.unauthenticated,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(theme: AppTheme.lightTheme, home: const LoginScreen()),
      ),
    );
    await tester.pump();

    final loginButton = find.text('Iniciar sesión');
    await tester.ensureVisible(loginButton);
    await tester.tap(loginButton);
    await tester.pump();

    expect(find.text('Ingresa tu correo electrónico.'), findsOneWidget);
    expect(find.text('Ingresa tu contraseña.'), findsOneWidget);
  });

  testWidgets('HomeScreen renders greeting, progress card, and daily message', (
    WidgetTester tester,
  ) async {
    final apiClient = buildTestApiClient();
    final sampleUser = UserModel(
      id: 1,
      name: 'Valeria QA',
      email: 'qa@volverami.local',
      journeyStartDate: DateTime(2026, 12, 7),
      daysSinceStart: 12,
      hasOnboarding: true,
      onboardingCompletedAt: DateTime(2026, 12, 7),
    );
    final authProvider = AuthProvider(
      authService: AuthService(apiClient),
      onboardingService: OnboardingService(apiClient),
      initialStatus: AuthStatus.authenticated,
      initialUser: sampleUser,
    );
    final homeProvider = HomeProvider(
      DailyProgressService(apiClient),
      initialMessage: DailyMessageModel(
        id: 10,
        message: 'Cada paso pequeño también cuenta.',
        messageDate: DateTime(2026, 12, 18),
        isFavorite: true,
        dayNumber: 12,
      ),
      initialCheckins: [
        DailyCheckinModel(
          id: 5,
          mood: 'en_calma',
          checkinDate: DateTime(2026, 12, 18),
        ),
      ],
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<HomeProvider>.value(value: homeProvider),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeScreen(autoLoad: false),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Hola, Valeria'), findsOneWidget);
    expect(find.text('En calma'), findsOneWidget);
    expect(find.text('Día 12 de tu cambio'), findsOneWidget);
    expect(find.text('Mensaje del día'), findsOneWidget);
    expect(find.text('“Cada paso pequeño también cuenta.”'), findsOneWidget);
    expect(find.text('Hablar con IA'), findsOneWidget);
    expect(find.text('Leer historias'), findsOneWidget);
  });
}
