import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:webview_flutter/webview_flutter.dart';
import 'package:volver_a_mi_mobile/core/api_client.dart';
import 'package:volver_a_mi_mobile/core/theme.dart';
import 'package:volver_a_mi_mobile/models/conversation.dart';
import 'package:volver_a_mi_mobile/models/daily_checkin.dart';
import 'package:volver_a_mi_mobile/models/daily_message.dart';
import 'package:volver_a_mi_mobile/models/inspiration_item.dart';
import 'package:volver_a_mi_mobile/models/lesson.dart';
import 'package:volver_a_mi_mobile/models/message.dart';
import 'package:volver_a_mi_mobile/models/story_chapter.dart';
import 'package:volver_a_mi_mobile/models/user.dart';
import 'package:volver_a_mi_mobile/models/user_context.dart';
import 'package:volver_a_mi_mobile/providers/auth_provider.dart';
import 'package:volver_a_mi_mobile/providers/challenges_provider.dart';
import 'package:volver_a_mi_mobile/providers/chat_provider.dart';
import 'package:volver_a_mi_mobile/providers/home_provider.dart';
import 'package:volver_a_mi_mobile/providers/inspiration_provider.dart';
import 'package:volver_a_mi_mobile/providers/story_provider.dart';
import 'package:volver_a_mi_mobile/providers/unsent_letter_provider.dart';
import 'package:volver_a_mi_mobile/screens/ai_chat/ai_chat_screen.dart';
import 'package:volver_a_mi_mobile/screens/auth/login_screen.dart';
import 'package:volver_a_mi_mobile/screens/auth/register_screen.dart';
import 'package:volver_a_mi_mobile/screens/challenges/challenges_screen.dart';
import 'package:volver_a_mi_mobile/screens/home/home_screen.dart';
import 'package:volver_a_mi_mobile/screens/inspiration/inspiration_player_screen.dart';
import 'package:volver_a_mi_mobile/screens/inspiration/inspiration_screen.dart';
import 'package:volver_a_mi_mobile/screens/onboarding/onboarding_start_date_screen.dart';
import 'package:volver_a_mi_mobile/screens/profile/profile_screen.dart';
import 'package:volver_a_mi_mobile/screens/sos/sos_pause_screen.dart';
import 'package:volver_a_mi_mobile/screens/sos/unsent_letter_screen.dart';
import 'package:volver_a_mi_mobile/screens/story/story_book_screen.dart';
import 'package:volver_a_mi_mobile/services/auth_service.dart';
import 'package:volver_a_mi_mobile/services/challenges_service.dart';
import 'package:volver_a_mi_mobile/services/chat_service.dart';
import 'package:volver_a_mi_mobile/services/daily_progress_service.dart';
import 'package:volver_a_mi_mobile/services/haptics_service.dart';
import 'package:volver_a_mi_mobile/services/inspiration_service.dart';
import 'package:volver_a_mi_mobile/services/notification_service.dart';
import 'package:volver_a_mi_mobile/services/onboarding_service.dart';
import 'package:volver_a_mi_mobile/services/story_service.dart';
import 'package:volver_a_mi_mobile/services/unsent_letter_service.dart';
import 'package:volver_a_mi_mobile/widgets/mascot_widget.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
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
        enableNotifications: false,
        initialMessage: DailyMessageModel(
          id: 10,
          title: 'Amar también es dejar ir',
          message: 'Cada paso pequeño también cuenta.',
          source: 'admin',
          adminQuoteId: 1,
          messageDate: now,
          isFavorite: true,
          dayNumber: 12,
        ),
        initialCheckins: [
          DailyCheckinModel(id: 5, mood: 'en_calma', checkinDate: now),
        ],
        initialLessons: const [
          LessonModel(
            id: 7,
            title: 'Límites con calma',
            content: 'Puedes querer a alguien y aun así cuidar tu paz.',
          ),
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
      expect(find.text('Del creador'), findsOneWidget);
      expect(find.text('Amar también es dejar ir'), findsOneWidget);
      expect(find.text('“Cada paso pequeño también cuenta.”'), findsOneWidget);
      expect(find.text('Lecciones del creador'), findsOneWidget);
      expect(find.text('Límites con calma'), findsOneWidget);
      expect(find.text('Mini reto del día'), findsOneWidget);
      expect(find.text('Mis retos'), findsOneWidget);
      expect(find.text('Hablar con IA'), findsOneWidget);
      expect(find.text('Leer historias'), findsOneWidget);
      expect(find.text('Respirar 1 min'), findsOneWidget);
      expect(find.text('Historia del creador'), findsOneWidget);
      expect(
        find.text('Cómo nació esta app · 11 capítulos'),
        findsOneWidget,
      );
      expect(find.text('Canales y Videos'), findsOneWidget);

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
    final homeProvider = HomeProvider(
      DailyProgressService(apiClient),
      enableNotifications: false,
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
    'InspirationScreen renders filter chips and video/channel cards',
    (WidgetTester tester) async {
      final apiClient = buildTestApiClient();
      final inspirationProvider = InspirationProvider(
        InspirationService(apiClient),
        initialItems: const [
          InspirationItemModel(
            id: 2,
            type: 'video',
            title: 'Meditación de 5 minutos',
            url: 'https://www.youtube.com/watch?v=inpok4MKVLM',
            category: 'Meditación',
            isFeatured: true,
          ),
          InspirationItemModel(
            id: 3,
            type: 'video',
            title: '3 hábitos para sanar',
            url: 'https://www.tiktok.com/@calma/video/7400000000000000001',
            category: 'TikTok',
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

      expect(find.text('Canales y Videos'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Todo'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Videos'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Canales'), findsOneWidget);
      expect(find.text('Meditación de 5 minutos'), findsOneWidget);
      expect(find.text('3 hábitos para sanar'), findsOneWidget);
      expect(find.text('Ver en TikTok'), findsOneWidget);
    },
  );

  testWidgets(
    'StoryBookScreen renders chapter progress, highlight quote, and next navigation',
    (WidgetTester tester) async {
      final apiClient = buildTestApiClient();
      final storyProvider = StoryProvider(
        StoryService(apiClient),
        initialChapters: const [
          StoryChapterModel(
            id: 1,
            chapterNumber: 1,
            title: 'Cómo comenzó todo',
            content: 'Primer párrafo del capítulo uno.',
          ),
          StoryChapterModel(
            id: 2,
            chapterNumber: 2,
            title: 'Cómo fui con ella',
            highlightQuote:
                '«Hago lo que puedo por los demás porque me encantaría tener a alguien como yo en mi vida».',
            content: 'Primer párrafo del capítulo dos.',
          ),
        ],
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<StoryProvider>.value(
          value: storyProvider,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const StoryBookScreen(autoLoad: false),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Historia del creador'), findsOneWidget);
      expect(find.text('Capítulo 1 de 2'), findsOneWidget);
      expect(find.text('Cómo comenzó todo'), findsOneWidget);
      expect(find.text('Índice'), findsOneWidget);

      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();

      expect(find.text('Capítulo 2 de 2'), findsOneWidget);
      expect(find.text('Cómo fui con ella'), findsOneWidget);
      expect(
        find.text(
          '«Hago lo que puedo por los demás porque me encantaría tener a alguien como yo en mi vida».',
        ),
        findsOneWidget,
      );
    },
  );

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

  testWidgets(
    'ProfileScreen renders simplified single context box, 30-day notice and Etapas anteriores accordion',
    (WidgetTester tester) async {
      final apiClient = buildTestApiClient();
      final authProvider = AuthProvider(
        authService: AuthService(apiClient),
        onboardingService: OnboardingService(apiClient),
        initialStatus: AuthStatus.authenticated,
        initialUser: UserModel(
          id: 4,
          name: 'Valeria QA',
          email: 'qa@volverami.local',
          journeyStartDate: DateTime(2026, 12, 1),
          daysSinceStart: 19,
          daysUntilStart: 0,
          hasOnboarding: true,
        ),
        initialUserContext: UserContextModel(
          id: 2,
          versionNumber: 2,
          isCurrent: true,
          rawStory:
              'Ya duermo mejor y estoy enfocada en mis proyectos personales.',
          aiSummary: 'Etapa de mayor tranquilidad y enfoque propio.',
          createdAt: DateTime(2026, 12, 15),
        ),
        initialContextHistory: [
          UserContextModel(
            id: 1,
            versionNumber: 1,
            isCurrent: false,
            rawStory: 'Al inicio me costaba mucho no revisar sus redes.',
            aiSummary: 'Primera etapa con nostalgia intensa.',
            createdAt: DateTime(2026, 11, 15),
          ),
        ],
        initialCanUpdateContextRecommended: false,
        initialDaysUntilNextContextUpdate: 25,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: authProvider,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ProfileScreen(autoLoad: false),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Mi contexto actual'), findsOneWidget);
      expect(find.text('Etapa v2'), findsOneWidget);
      expect(find.textContaining('te faltan 25 días'), findsOneWidget);
      expect(find.text('Actualizar mi etapa'), findsOneWidget);
      expect(find.text('Etapas anteriores'), findsOneWidget);

      final accordion = find.text('Etapas anteriores');
      await tester.ensureVisible(accordion);
      await tester.tap(accordion);
      await tester.pumpAndSettle();

      expect(find.text('Etapa v1'), findsOneWidget);
      expect(find.text('Primera etapa con nostalgia intensa.'), findsOneWidget);
    },
  );

  testWidgets('AiChatScreen displays quick starter chips when chat is empty', (
    WidgetTester tester,
  ) async {
    final apiClient = buildTestApiClient();
    final authProvider = AuthProvider(
      authService: AuthService(apiClient),
      onboardingService: OnboardingService(apiClient),
      initialStatus: AuthStatus.authenticated,
      initialUser: const UserModel(
        id: 1,
        name: 'Valeria QA',
        email: 'qa@volverami.local',
        hasOnboarding: true,
      ),
    );
    final chatProvider = ChatProvider(ChatService(apiClient));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<ChatProvider>.value(value: chatProvider),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AiChatScreen(autoLoad: false),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Tengo ganas de escribirle'), findsOneWidget);
    expect(find.text('No puedo dormir pensando'), findsOneWidget);
    expect(find.text('Hoy la vi en redes'), findsOneWidget);
    expect(find.text('Quiero enfocarme en mí'), findsOneWidget);
  });

  testWidgets(
    'AiChatScreen opens history sheet with active badge and animates only newest assistant reply',
    (WidgetTester tester) async {
      final apiClient = buildTestApiClient();
      final now = DateTime.now();
      final authProvider = AuthProvider(
        authService: AuthService(apiClient),
        onboardingService: OnboardingService(apiClient),
        initialStatus: AuthStatus.authenticated,
        initialUser: const UserModel(
          id: 1,
          name: 'Valeria QA',
          email: 'qa@volverami.local',
          hasOnboarding: true,
        ),
      );
      final conv1 = ConversationModel(
        id: 10,
        title: 'Impulso nocturno',
        updatedAt: now,
        latestMessage: MessageModel(
          id: 2,
          conversationId: 10,
          role: 'assistant',
          content: 'Uno dos tres cuatro cinco seis siete ocho.',
          createdAt: now,
        ),
      );
      final conv2 = ConversationModel(
        id: 9,
        title: 'Nueva conversación',
        updatedAt: now.subtract(const Duration(days: 1)),
        latestMessage: MessageModel(
          id: 1,
          conversationId: 9,
          role: 'user',
          content: 'Hoy la vi en redes y me puse triste',
          createdAt: now.subtract(const Duration(days: 1)),
        ),
      );
      final chatProvider = ChatProvider(
        ChatService(apiClient),
        initialConversations: [conv1, conv2],
        initialActiveConversation: conv1,
        initialMessages: [
          MessageModel(
            id: 1,
            conversationId: 10,
            role: 'user',
            content: 'Hola, necesito desahogarme.',
            createdAt: now,
          ),
          MessageModel(
            id: 2,
            conversationId: 10,
            role: 'assistant',
            content: 'Uno dos tres cuatro cinco seis siete ocho.',
            createdAt: now,
          ),
        ],
        initialAnimatingMessageId: 2,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<ChatProvider>.value(value: chatProvider),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AiChatScreen(autoLoad: false),
          ),
        ),
      );
      await tester.pump();

      // Initially reveals only first 2 words (typewriter in progress)
      expect(find.text('Uno dos '), findsOneWidget);
      expect(
        find.text('Uno dos tres cuatro cinco seis siete ocho.'),
        findsNothing,
      );

      // Tapping bubble reveals full text immediately
      await tester.tap(find.text('Uno dos '));
      await tester.pump();
      expect(
        find.text('Uno dos tres cuatro cinco seis siete ocho.'),
        findsOneWidget,
      );
      expect(chatProvider.animatingMessageId, isNull);

      // Tap History button in lavender header
      await tester.tap(find.byIcon(Icons.history_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Historial de charlas'), findsOneWidget);
      expect(find.text('Impulso nocturno'), findsOneWidget);
      expect(find.text('Activa'), findsOneWidget);
      expect(find.text('Hoy la vi en redes y me puse triste'), findsOneWidget);
    },
  );

  testWidgets(
    'InspirationScreen navigates to InspirationPlayerScreen when item has embedUrl',
    (WidgetTester tester) async {
      final apiClient = buildTestApiClient();
      final reelItem = InspirationItemModel.fromJson({
        'id': 42,
        'type': 'video',
        'title': 'Reflexión sobre soltar',
        'url': 'https://www.instagram.com/reel/CxYz12345/',
        'embed_url': 'https://www.instagram.com/reel/CxYz12345/embed',
        'is_vertical': true,
        'category': 'Instagram',
      });

      expect(reelItem.hasEmbed, isTrue);
      expect(reelItem.isVertical, isTrue);
      expect(reelItem.externalButtonLabel, 'Abrir en Instagram');

      final inspirationProvider = InspirationProvider(
        InspirationService(apiClient),
        initialItems: [reelItem],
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

      expect(find.text('Ver aquí'), findsOneWidget);

      await tester.tap(find.text('Reflexión sobre soltar'));
      await tester.pumpAndSettle();

      expect(find.byType(InspirationPlayerScreen), findsOneWidget);
      expect(find.byType(WebViewWidget), findsNothing);
      expect(find.text('Abrir en Instagram'), findsOneWidget);
      expect(find.text('Instagram'), findsWidgets);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      expect(
        find.text(
          'Si esta publicación pide iniciar sesión, puedes abrirla en la app.',
        ),
        findsNothing,
      );

      final embeddedSemantics = find.byWidgetPredicate(
        (w) =>
            w is Semantics && w.properties.identifier == 'view_embedded_media',
      );
      expect(embeddedSemantics, findsOneWidget);
    },
  );

  testWidgets(
    'HomeScreen renders Compartido hoy below Lecciones del creador and opens embedded player',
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
          daysSinceStart: 4,
          daysUntilStart: 0,
          hasOnboarding: true,
        ),
      );
      final homeProvider = HomeProvider(
        DailyProgressService(apiClient),
        enableNotifications: false,
        initialMessage: DailyMessageModel(
          id: 10,
          message: 'Hoy elige tu calma.',
          messageDate: DateTime.now(),
          isFavorite: false,
          dayNumber: 4,
        ),
        initialLessons: const [
          LessonModel(
            id: 1,
            title: 'Límite de hoy',
            content: 'Cuida tu energía.',
          ),
        ],
        initialDailyMedia: const [
          InspirationItemModel(
            id: 77,
            type: 'video',
            title: 'TikTok que me inspiró hoy',
            summary: 'Quería compartírselos hoy.',
            url: 'https://www.tiktok.com/@calma/video/7400000000000000099',
            embedUrl: 'https://www.tiktok.com/embed/v2/7400000000000000099',
            isVertical: true,
          ),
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

      await tester.scrollUntilVisible(
        find.text('TikTok que me inspiró hoy'),
        220,
      );
      await tester.pump();

      expect(find.text('Lecciones del creador'), findsOneWidget);
      expect(find.text('Compartido hoy'), findsOneWidget);
      expect(find.text('Del creador hoy'), findsNothing);
      expect(find.text('Solo hoy · 1'), findsOneWidget);
      expect(find.text('TikTok que me inspiró hoy'), findsOneWidget);

      await tester.tap(find.text('TikTok que me inspiró hoy'));
      await tester.pumpAndSettle();

      expect(find.byType(InspirationPlayerScreen), findsOneWidget);
      expect(find.text('Abrir en TikTok'), findsOneWidget);
    },
  );

  testWidgets(
    'Notification tap target opens lesson modal or embedded media player automatically',
    (WidgetTester tester) async {
      final parsedMedia = NotificationTapTarget.parse('media:77');
      expect(parsedMedia?.kind, 'media');
      expect(parsedMedia?.itemId, 77);

      final apiClient = buildTestApiClient();
      final authProvider = AuthProvider(
        authService: AuthService(apiClient),
        onboardingService: OnboardingService(apiClient),
        initialStatus: AuthStatus.authenticated,
        initialUser: const UserModel(
          id: 1,
          name: 'Valeria QA',
          email: 'qa@volverami.local',
          daysSinceStart: 4,
          daysUntilStart: 0,
          hasOnboarding: true,
        ),
      );
      final homeProvider = HomeProvider(
        DailyProgressService(apiClient),
        enableNotifications: false,
        initialMessage: DailyMessageModel(
          id: 10,
          message: 'Hoy elige tu calma.',
          messageDate: DateTime.now(),
          isFavorite: false,
          dayNumber: 4,
        ),
        initialLessons: const [
          LessonModel(
            id: 5,
            title: 'Lección desde notificación',
            content: 'Contenido completo abierto al tocar la notificación.',
          ),
        ],
        initialDailyMedia: const [
          InspirationItemModel(
            id: 77,
            type: 'video',
            title: 'Reel motivador de hoy',
            url: 'https://www.instagram.com/reel/AbCd123/',
            embedUrl: 'https://www.instagram.com/reel/AbCd123/embed',
            isVertical: true,
          ),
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

      // Tapping a lesson notification opens its reading modal directly
      homeProvider.requestOpenNotificationTarget(
        const NotificationTapTarget(kind: 'lesson', itemId: 5),
      );
      await tester.pumpAndSettle();

      expect(find.text('Entendido'), findsOneWidget);
      expect(
        find.text('Contenido completo abierto al tocar la notificación.'),
        findsNWidgets(2),
      );

      // Dismiss modal
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();

      // Tapping a daily media notification opens InspirationPlayerScreen directly
      homeProvider.requestOpenNotificationTarget(
        const NotificationTapTarget(kind: 'media', itemId: 77),
      );
      await tester.pumpAndSettle();

      expect(find.byType(InspirationPlayerScreen), findsOneWidget);
      expect(find.text('Abrir en Instagram'), findsOneWidget);
    },
  );

  test('HapticsService invokes callbacks only when enabled', () async {
    var selections = 0;
    var lights = 0;
    var mediums = 0;

    final haptics = HapticsService.forTest(
      initialEnabled: true,
      selectionInvoker: () async => selections++,
      lightInvoker: () async => lights++,
      mediumInvoker: () async => mediums++,
    );

    await haptics.selectionClick();
    await haptics.lightImpact();
    await haptics.breathingPhasePulse();
    await haptics.mediumImpact();

    expect(selections, 1);
    expect(lights, 2);
    expect(mediums, 1);

    await haptics.setEnabled(false, persist: false);
    expect(haptics.isEnabled, isFalse);

    await haptics.selectionClick();
    await haptics.lightImpact();
    await haptics.mediumImpact();

    expect(selections, 1);
    expect(lights, 2);
    expect(mediums, 1);

    await haptics.setEnabled(true, persist: false);
    expect(haptics.isEnabled, isTrue);
    expect(selections, 2); // Triggers gentle selection click on re-enable
  });

  testWidgets(
    'MascotWidget renders all MascotMood expressions and Home mascot reacts and shows bubble on tap',
    (WidgetTester tester) async {
      expect(mascotMoodFromCheckin('motivado'), MascotMood.happy);
      expect(mascotMoodFromCheckin('triste'), MascotMood.sad);
      expect(mascotMoodFromCheckin('ansioso'), MascotMood.anxious);
      expect(mascotMoodFromCheckin('pensativo'), MascotMood.tired);
      expect(mascotMoodFromCheckin('en_calma'), MascotMood.calm);

      // Render every MascotMood cleanly without painter errors
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Wrap(
              children: MascotMood.values
                  .map(
                    (m) => MascotWidget(
                      variant: MascotVariant.welcome,
                      mood: m,
                      size: 48,
                      animate: false,
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(MascotWidget), findsNWidgets(MascotMood.values.length));

      // Verify HomeScreen corner mascot reflects check-in mood and shows bubble when tapped
      final apiClient = buildTestApiClient();
      final authProvider = AuthProvider(
        authService: AuthService(apiClient),
        onboardingService: OnboardingService(apiClient),
        initialStatus: AuthStatus.authenticated,
        initialUser: const UserModel(
          id: 1,
          name: 'Valeria QA',
          email: 'qa@volverami.local',
          daysSinceStart: 3,
          daysUntilStart: 0,
          hasOnboarding: true,
        ),
      );
      final homeProvider = HomeProvider(
        DailyProgressService(apiClient),
        enableNotifications: false,
        initialMessage: DailyMessageModel(
          id: 1,
          message: 'Paso a paso.',
          messageDate: DateTime.now(),
          isFavorite: false,
          dayNumber: 3,
        ),
        initialCheckins: [
          DailyCheckinModel(
            id: 9,
            mood: 'triste',
            checkinDate: DateTime.now(),
          ),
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

      final cornerMascot = tester.widget<MascotWidget>(
        find
            .byWidgetPredicate(
              (w) => w is MascotWidget && w.size == 72,
            )
            .first,
      );
      expect(cornerMascot.mood, MascotMood.sad);

      // Tap interactive Home mascot -> shows companion bubble
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.identifier == 'btn_home_mascot',
        ),
      );
      await tester.pump(const Duration(milliseconds: 260));

      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.identifier == 'bubble_mascot_message',
        ),
        findsOneWidget,
      );

      // Wait out bubble hide timer cleanly so no pending timer remains
      await tester.pump(const Duration(seconds: 4));
    },
  );

  testWidgets('ProfileScreen renders Vibración suave switch and toggles it', (
    WidgetTester tester,
  ) async {
    final apiClient = buildTestApiClient();
    final authProvider = AuthProvider(
      authService: AuthService(apiClient),
      onboardingService: OnboardingService(apiClient),
      initialStatus: AuthStatus.authenticated,
      initialUser: const UserModel(
        id: 1,
        name: 'Valeria QA',
        email: 'qa@volverami.local',
        daysSinceStart: 3,
        daysUntilStart: 0,
        hasOnboarding: true,
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ProfileScreen(autoLoad: false),
        ),
      ),
    );
    await tester.pump();

    await tester.ensureVisible(find.text('Vibración suave'));
    await tester.pump();

    expect(find.text('Vibración suave'), findsOneWidget);
    final hapticsSwitchFinder = find.descendant(
      of: find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.identifier == 'switch_haptics_enabled',
      ),
      matching: find.byType(Switch),
    );
    expect(hapticsSwitchFinder, findsOneWidget);
    expect(tester.widget<Switch>(hapticsSwitchFinder).value, isTrue);

    await tester.ensureVisible(hapticsSwitchFinder);
    await tester.tap(hapticsSwitchFinder);
    await tester.pump();

    expect(tester.widget<Switch>(hapticsSwitchFinder).value, isFalse);
    expect(find.text('Desactivada en toda la app'), findsOneWidget);

    // Reset singleton to default enabled state for clean test isolation
    await HapticsService.instance.setEnabled(
      true,
      persist: false,
      emitFeedback: false,
    );
  });

  test(
    'UnsentLetterService persists letters isolated per userId and deletes cleanly',
    () async {
      final store = MemorySecureKeyValueStore();
      final service = UnsentLetterService(store: store);

      final savedU1 = await service.saveLetter(
        userId: 101,
        title: 'Para soltar hoy',
        content: 'Hoy decido elegir mi calma antes que escribirte.',
      );
      await service.saveLetter(
        userId: 202,
        content: 'Carta privada de otro usuario.',
      );

      final u1Letters = await service.loadLetters(userId: 101);
      final u2Letters = await service.loadLetters(userId: 202);

      expect(u1Letters.length, 1);
      expect(u1Letters.first.title, 'Para soltar hoy');
      expect(u2Letters.length, 1);
      expect(u2Letters.first.content, 'Carta privada de otro usuario.');

      await service.deleteLetter(userId: 101, letterId: savedU1.id);
      expect(await service.loadLetters(userId: 101), isEmpty);
      expect((await service.loadLetters(userId: 202)).length, 1);
    },
  );

  testWidgets(
    'SosPauseScreen walks through 3 steps and navigates to UnsentLetterScreen',
    (WidgetTester tester) async {
      final apiClient = buildTestApiClient();
      final authProvider = AuthProvider(
        authService: AuthService(apiClient),
        onboardingService: OnboardingService(apiClient),
        initialStatus: AuthStatus.authenticated,
        initialUser: const UserModel(
          id: 7,
          name: 'Valeria QA',
          email: 'qa@volverami.local',
          daysSinceStart: 5,
          daysUntilStart: 0,
          hasOnboarding: true,
        ),
      );
      final letterProvider = UnsentLetterProvider(
        UnsentLetterService(store: MemorySecureKeyValueStore()),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<UnsentLetterProvider>.value(
              value: letterProvider,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SosPauseScreen(autoStartTimer: false),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Pausa SOS'), findsOneWidget);
      expect(find.text('01:00'), findsOneWidget);

      // Switch to 3 minutes
      await tester.tap(find.text('3 minutos'));
      await tester.pump();
      expect(find.text('03:00'), findsOneWidget);

      // Step 2: 3 quick reminders
      final next1 = find.text('Continuar con mis recordatorios');
      await tester.ensureVisible(next1);
      await tester.tap(next1);
      await tester.pumpAndSettle();

      expect(find.text('¿Esto me dará paz mañana?'), findsOneWidget);
      expect(find.text('¿Estoy buscando respuesta o alivio?'), findsOneWidget);
      expect(find.text('Puedo esperar hasta mañana y releer'), findsOneWidget);

      // Edit first reminder safely (verifies dialog controller lifecycle)
      await tester.tap(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.identifier == 'btn_sos_edit_reminder_0',
        ),
      );
      await tester.pumpAndSettle();

      final editField = find.descendant(
        of: find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.identifier == 'input_sos_edit_reminder',
        ),
        matching: find.byType(TextField),
      );
      await tester.enterText(editField, 'Prefiero elegir mi tranquilidad hoy');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('Prefiero elegir mi tranquilidad hoy'), findsOneWidget);

      // Step 3: closing actions
      final next2 = find.text('Continuar');
      await tester.ensureVisible(next2);
      await tester.tap(next2);
      await tester.pumpAndSettle();

      expect(find.text('Ya me siento más en calma'), findsOneWidget);
      expect(find.text('Escribir lo que siento aquí'), findsOneWidget);

      await tester.tap(find.text('Escribir lo que siento aquí'));
      await tester.pumpAndSettle();

      expect(find.byType(UnsentLetterScreen), findsOneWidget);
      expect(find.text('Carta que no se envía'), findsOneWidget);
    },
  );

  testWidgets(
    'UnsentLetterScreen supports release-and-discard, save, read, and delete',
    (WidgetTester tester) async {
      final apiClient = buildTestApiClient();
      final authProvider = AuthProvider(
        authService: AuthService(apiClient),
        onboardingService: OnboardingService(apiClient),
        initialStatus: AuthStatus.authenticated,
        initialUser: const UserModel(
          id: 9,
          name: 'Valeria QA',
          email: 'qa@volverami.local',
          daysSinceStart: 5,
          daysUntilStart: 0,
          hasOnboarding: true,
        ),
      );
      final letterService = UnsentLetterService(
        store: MemorySecureKeyValueStore(),
      );
      final letterProvider = UnsentLetterProvider(letterService);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<UnsentLetterProvider>.value(
              value: letterProvider,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const UnsentLetterScreen(autoLoad: false),
          ),
        ),
      );
      await tester.pump();

      // 1) Release and discard clears text without persisting
      final contentField = find.descendant(
        of: find.byWidgetPredicate(
          (w) =>
              w is Semantics && w.properties.identifier == 'input_letter_content',
        ),
        matching: find.byType(TextField),
      );
      await tester.enterText(contentField, 'Solo quiero soltar esto ahora.');
      await tester.pump();

      final releaseBtn = find.text('Soltar y borrar');
      await tester.ensureVisible(releaseBtn);
      await tester.pumpAndSettle();
      await tester.tap(releaseBtn);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(letterProvider.letters, isEmpty);
      expect(find.text('Solo quiero soltar esto ahora.'), findsNothing);

      // 2) Save privately -> appears in Guardadas
      final titleField = find.descendant(
        of: find.byWidgetPredicate(
          (w) =>
              w is Semantics && w.properties.identifier == 'input_letter_title',
        ),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(titleField);
      await tester.pumpAndSettle();
      await tester.enterText(titleField, 'Cierre tranquilo');
      await tester.enterText(
        contentField,
        'Gracias por lo aprendido, pero hoy elijo seguir adelante.',
      );
      await tester.pump();

      final saveBtn = find.text('Guardar en privado');
      await tester.ensureVisible(saveBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(letterProvider.letters.length, 1);
      expect(find.text('Guardadas (1)'), findsOneWidget);
      expect(find.text('Cierre tranquilo'), findsOneWidget);

      // 3) Delete with confirmation -> returns to empty state
      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar'));
      await tester.pumpAndSettle();

      expect(letterProvider.letters, isEmpty);
      expect(find.text('Aún no tienes cartas guardadas'), findsOneWidget);
    },
  );

  test(
    'NotificationService.scheduleWithFallback falls back from exact to inexact and retries without custom icons',
    () async {
      // 1) exact_alarms_not_permitted -> falls back to inexactAllowWhileIdle
      final attemptedModes = <AndroidScheduleMode>[];
      final fallbackResult = await NotificationService.scheduleWithFallback(
        preferredMode: AndroidScheduleMode.exactAllowWhileIdle,
        execute: (mode, {required bool useCustomIcons}) async {
          attemptedModes.add(mode);
          if (mode == AndroidScheduleMode.exactAllowWhileIdle) {
            throw PlatformException(
              code: 'exact_alarms_not_permitted',
              message: 'Exact alarms are not permitted',
            );
          }
        },
      );

      expect(fallbackResult.isSuccess, isTrue);
      expect(fallbackResult.usedInexactFallback, isTrue);
      expect(attemptedModes, [
        AndroidScheduleMode.exactAllowWhileIdle,
        AndroidScheduleMode.inexactAllowWhileIdle,
      ]);

      // 2) invalid_icon -> retries cleanly with useCustomIcons = false
      final iconAttempts = <bool>[];
      final iconFallbackResult = await NotificationService.scheduleWithFallback(
        preferredMode: AndroidScheduleMode.inexactAllowWhileIdle,
        initialUseCustomIcons: true,
        execute: (mode, {required bool useCustomIcons}) async {
          iconAttempts.add(useCustomIcons);
          if (useCustomIcons) {
            throw PlatformException(
              code: 'invalid_icon',
              message: 'The resource ic_stat_mascot could not be found.',
            );
          }
        },
      );

      expect(iconFallbackResult.isSuccess, isTrue);
      expect(iconAttempts, [true, false]);

      // 3) Unexpected error exposes specific code instead of masking as permissions
      final errorResult = await NotificationService.scheduleWithFallback(
        preferredMode: AndroidScheduleMode.inexactAllowWhileIdle,
        execute: (mode, {required bool useCustomIcons}) async {
          throw PlatformException(code: 'scheduler_busy', message: 'Busy');
        },
      );

      expect(errorResult.isSuccess, isFalse);
      expect(errorResult.failureReason, NotificationFailureReason.unknown);
      expect(errorResult.errorMessage, contains('scheduler_busy'));
    },
  );

  test(
    'ApiClient sets uppercase X-Country-Code header by default and on requests',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api'));
      Map<String, dynamic>? capturedHeaders;

      final apiClient = ApiClient(
        tokenStorage: MemoryTokenStorage(),
        dio: dio,
        countryCode: 'pe',
      );

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            capturedHeaders = Map<String, dynamic>.from(options.headers);
            handler.resolve(
              Response<dynamic>(
                requestOptions: options,
                statusCode: 200,
                data: {'status': 'ok'},
              ),
            );
          },
        ),
      );

      expect(apiClient.countryCode, 'PE');
      expect(apiClient.defaultHeaders['X-Country-Code'], 'PE');

      await apiClient.get('/health');
      expect(capturedHeaders?['X-Country-Code'], 'PE');
    },
  );

  testWidgets(
    'AiChatScreen automatically scrolls to the latest message when opened',
    (WidgetTester tester) async {
      final apiClient = buildTestApiClient();
      final authProvider = AuthProvider(
        authService: AuthService(apiClient),
        onboardingService: OnboardingService(apiClient),
        initialStatus: AuthStatus.authenticated,
        initialUser: const UserModel(
          id: 9,
          name: 'Mateo QA',
          email: 'mateo@volverami.local',
          hasOnboarding: true,
        ),
      );

      final longHistory = List<MessageModel>.generate(
        24,
        (i) => MessageModel(
          id: i + 1,
          conversationId: 50,
          role: i.isEven ? 'user' : 'assistant',
          content: i == 0
              ? 'Mensaje antiguo #1 que debe quedar arriba fuera de vista.'
              : i == 23
              ? 'Último mensaje reciente #24 visible al abrir el chat.'
              : 'Mensaje intermedio número ${i + 1} de la conversación de prueba para llenar el alto.',
          createdAt: DateTime(2026, 12, 20, 10, i),
        ),
      );

      final longConv = ConversationModel(
        id: 50,
        title: 'Charla larga',
        updatedAt: DateTime(2026, 12, 20, 10, 23),
        latestMessage: longHistory.last,
      );

      final chatProvider = ChatProvider(
        ChatService(apiClient),
        initialConversations: [longConv],
        initialActiveConversation: longConv,
        initialMessages: longHistory,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<ChatProvider>.value(value: chatProvider),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AiChatScreen(autoLoad: false),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text('Último mensaje reciente #24 visible al abrir el chat.'),
        findsOneWidget,
      );
      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scrollable.position.pixels, greaterThan(0));
      expect(
        scrollable.position.pixels,
        closeTo(scrollable.position.maxScrollExtent, 2.0),
      );
    },
  );

  testWidgets(
    'ChallengesProvider syncs personalized AI challenges and ChallengesScreen shows subtle badge',
    (WidgetTester tester) async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path == '/challenges' && options.method == 'GET') {
              handler.resolve(
                Response<dynamic>(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'source': 'ai',
                    'data': List.generate(
                      15,
                      (i) => {
                        'id': 100 + i,
                        'day_number': i + 1,
                        'title': i == 0
                            ? 'Reto hecho a tu medida'
                            : 'Paso personalizado ${i + 1}',
                        'description':
                            'Acción adaptada a lo que estás viviendo hoy.',
                        'is_completed': i == 0,
                        'source': 'ai',
                      },
                    ),
                  },
                ),
              );
              return;
            }
            handler.next(options);
          },
        ),
      );

      final apiClient = ApiClient(
        tokenStorage: MemoryTokenStorage(),
        dio: dio,
        countryCode: 'PE',
      );
      final authProvider = AuthProvider(
        authService: AuthService(apiClient),
        onboardingService: OnboardingService(apiClient),
        initialStatus: AuthStatus.authenticated,
        initialUser: const UserModel(
          id: 12,
          name: 'Lucía QA',
          email: 'lucia@volverami.local',
          daysSinceStart: 1,
          daysUntilStart: 0,
          hasOnboarding: true,
        ),
      );
      final challengesProvider = ChallengesProvider(
        service: ChallengesService(apiClient),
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

      await tester.pumpAndSettle();

      expect(challengesProvider.isPersonalized, isTrue);
      expect(challengesProvider.isCompleted(1), isTrue);
      expect(find.text('Adaptados a tu historia'), findsOneWidget);
      expect(find.text('Reto hecho a tu medida'), findsWidgets);
    },
  );
}
