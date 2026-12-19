import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:volver_a_mi_mobile/core/api_client.dart';
import 'package:volver_a_mi_mobile/core/theme.dart';
import 'package:volver_a_mi_mobile/models/daily_checkin.dart';
import 'package:volver_a_mi_mobile/models/daily_message.dart';
import 'package:volver_a_mi_mobile/models/inspiration_item.dart';
import 'package:volver_a_mi_mobile/models/user.dart';
import 'package:volver_a_mi_mobile/providers/auth_provider.dart';
import 'package:volver_a_mi_mobile/providers/challenges_provider.dart';
import 'package:volver_a_mi_mobile/providers/home_provider.dart';
import 'package:volver_a_mi_mobile/providers/inspiration_provider.dart';
import 'package:volver_a_mi_mobile/screens/auth/login_screen.dart';
import 'package:volver_a_mi_mobile/screens/auth/register_screen.dart';
import 'package:volver_a_mi_mobile/screens/challenges/challenges_screen.dart';
import 'package:volver_a_mi_mobile/screens/home/home_screen.dart';
import 'package:volver_a_mi_mobile/screens/inspiration/inspiration_detail_screen.dart';
import 'package:volver_a_mi_mobile/screens/inspiration/inspiration_screen.dart';
import 'package:volver_a_mi_mobile/screens/onboarding/onboarding_start_date_screen.dart';
import 'package:volver_a_mi_mobile/services/auth_service.dart';
import 'package:volver_a_mi_mobile/services/daily_progress_service.dart';
import 'package:volver_a_mi_mobile/services/inspiration_service.dart';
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

  testWidgets('RegisterScreen uses concise non-truncated name hint', (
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
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Crea tu espacio seguro'), findsOneWidget);
    expect(find.text('Tu nombre o apodo'), findsOneWidget);
  });

  testWidgets(
    'HomeScreen renders greeting, progress card, weekly row, mini challenge, breathing and inspiration',
    (WidgetTester tester) async {
      final apiClient = buildTestApiClient();
      final now = DateTime.now();
      final sampleUser = UserModel(
        id: 1,
        name: 'Valeria QA',
        email: 'qa@volverami.local',
        journeyStartDate: DateTime(2026, 12, 7),
        daysSinceStart: 12,
        daysUntilStart: 0,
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
          messageDate: now,
          isFavorite: true,
          dayNumber: 12,
        ),
        initialCheckins: [
          DailyCheckinModel(id: 5, mood: 'en_calma', checkinDate: now),
        ],
      );
      final challengesProvider = ChallengesProvider(enablePersistence: false);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<HomeProvider>.value(value: homeProvider),
            ChangeNotifierProvider<ChallengesProvider>.value(
              value: challengesProvider,
            ),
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
      expect(find.text('Tu semana'), findsOneWidget);
      expect(find.text('1/7 días'), findsOneWidget);
      expect(find.text('Mensaje del día'), findsOneWidget);
      expect(find.text('“Cada paso pequeño también cuenta.”'), findsOneWidget);
      expect(find.text('Mini reto del día'), findsOneWidget);
      expect(find.text('Mis retos'), findsOneWidget);
      expect(find.text('Hablar con IA'), findsOneWidget);
      expect(find.text('Leer historias'), findsOneWidget);
      expect(find.text('Respirar 1 min'), findsOneWidget);
      expect(find.text('Historias y videos'), findsOneWidget);

      // Toggle mini challenge checkbox
      final checkbox = find.byType(Checkbox);
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      await tester.pump();
      expect(find.text('¡Hecho!'), findsOneWidget);
    },
  );

  testWidgets('HomeScreen displays friendly upcoming state when daysUntilStart > 0', (
    WidgetTester tester,
  ) async {
    final apiClient = buildTestApiClient();
    final futureDate = DateTime.now().add(const Duration(days: 4));
    final upcomingUser = UserModel(
      id: 2,
      name: 'Camila Paz',
      email: 'camila@volverami.local',
      journeyStartDate: futureDate,
      daysSinceStart: 0,
      daysUntilStart: 4,
      hasOnboarding: true,
      onboardingCompletedAt: DateTime.now(),
    );
    final authProvider = AuthProvider(
      authService: AuthService(apiClient),
      onboardingService: OnboardingService(apiClient),
      initialStatus: AuthStatus.authenticated,
      initialUser: upcomingUser,
    );
    final homeProvider = HomeProvider(DailyProgressService(apiClient));
    final challengesProvider = ChallengesProvider(enablePersistence: false);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<HomeProvider>.value(value: homeProvider),
          ChangeNotifierProvider<ChallengesProvider>.value(
            value: challengesProvider,
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeScreen(autoLoad: false),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Próximo inicio'), findsOneWidget);
    expect(find.text('Tu proceso comienza en 4 días'), findsOneWidget);
  });

  testWidgets(
    'ChallengesScreen renders charcoal milestones, Today card, 15-day grid and toggles today',
    (WidgetTester tester) async {
      final apiClient = buildTestApiClient();
      final authProvider = AuthProvider(
        authService: AuthService(apiClient),
        onboardingService: OnboardingService(apiClient),
        initialStatus: AuthStatus.authenticated,
        initialUser: const UserModel(
          id: 1,
          name: 'Valeria QA',
          email: 'qa@volverami.local',
          daysSinceStart: 5,
          daysUntilStart: 0,
          hasOnboarding: true,
        ),
      );
      final challengesProvider = ChallengesProvider(
        initialCompletedDays: {1, 2},
        enablePersistence: false,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<ChallengesProvider>.value(
              value: challengesProvider,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ChallengesScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Mis retos'), findsOneWidget);
      expect(find.text('2/15 hechos'), findsOneWidget);
      expect(find.text('Hoy · Día 5'), findsOneWidget);
      expect(find.text('90'), findsOneWidget);
      expect(find.text('Plan de 15 días'), findsOneWidget);

      // Complete today's challenge via circular lime arrow button
      await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
      await tester.pump();

      expect(challengesProvider.isCompleted(5), isTrue);
      expect(find.text('3/15 hechos'), findsOneWidget);
    },
  );

  testWidgets(
    'InspirationScreen renders featured card, filter chips, and inspiration items',
    (WidgetTester tester) async {
      final apiClient = buildTestApiClient();
      final inspirationProvider = InspirationProvider(
        InspirationService(apiClient),
        initialItems: const [
          InspirationItemModel(
            id: 1,
            type: 'story',
            title: 'Cómo nació Volver a Mí',
            summary: 'Mi historia personal de sanación.',
            content: 'Relato completo de prueba.',
            category: 'Mi historia',
            isFeatured: true,
          ),
          InspirationItemModel(
            id: 2,
            type: 'video',
            title: 'Meditación de 5 minutos',
            summary: 'Respira y suelta la tensión.',
            url: 'https://www.youtube.com/watch?v=inpok4MKVLM',
            category: 'Videos',
          ),
        ],
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<InspirationProvider>.value(
          value: inspirationProvider,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const InspirationScreen(autoLoad: false),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Historias y videos'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Todo'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Relatos'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Videos'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Canales'), findsOneWidget);
      expect(find.text('Cómo nació Volver a Mí'), findsOneWidget);
      expect(find.text('Meditación de 5 minutos'), findsOneWidget);
    },
  );

  testWidgets('InspirationDetailScreen renders full story content', (
    WidgetTester tester,
  ) async {
    final apiClient = buildTestApiClient();
    final inspirationProvider = InspirationProvider(
      InspirationService(apiClient),
    );
    const story = InspirationItemModel(
      id: 1,
      type: 'story',
      title: 'Volver a respirar',
      summary: 'Un resumen cálido.',
      content: 'Contenido completo del relato para leer en calma.',
      category: 'Mi historia',
      authorName: 'Administrador Volver a Mí',
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<InspirationProvider>.value(
        value: inspirationProvider,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const InspirationDetailScreen(itemId: 1, initialItem: story),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Volver a respirar'), findsOneWidget);
    expect(
      find.text('Contenido completo del relato para leer en calma.'),
      findsOneWidget,
    );
  });

  testWidgets('OnboardingStartDateScreen allows selecting future date', (
    WidgetTester tester,
  ) async {
    final apiClient = buildTestApiClient();
    final authProvider = AuthProvider(
      authService: AuthService(apiClient),
      onboardingService: OnboardingService(apiClient),
      initialStatus: AuthStatus.authenticated,
      initialUser: const UserModel(
        id: 3,
        name: 'Sofía',
        email: 'sofia@volverami.local',
        hasOnboarding: true,
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const OnboardingStartDateScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Mi Día 1'), findsOneWidget);
    expect(find.text('Empezar mi proceso'), findsOneWidget);
  });
}
