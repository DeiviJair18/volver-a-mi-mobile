import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/challenges_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/community_provider.dart';
import 'providers/home_provider.dart';
import 'providers/inspiration_provider.dart';
import 'providers/story_provider.dart';
import 'providers/unsent_letter_provider.dart';
import 'services/auth_service.dart';
import 'services/challenges_service.dart';
import 'services/chat_service.dart';
import 'services/community_service.dart';
import 'services/daily_progress_service.dart';
import 'services/haptics_service.dart';
import 'services/inspiration_service.dart';
import 'services/notification_service.dart';
import 'services/onboarding_service.dart';
import 'services/story_service.dart';
import 'services/unsent_letter_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  await NotificationService.instance.initialize();
  await HapticsService.instance.load();

  final tokenStorage = SecureTokenStorage();
  final apiClient = ApiClient(tokenStorage: tokenStorage);

  final authService = AuthService(apiClient);
  final onboardingService = OnboardingService(apiClient);
  final dailyProgressService = DailyProgressService(apiClient);
  final challengesService = ChallengesService(apiClient);
  final chatService = ChatService(apiClient);
  final communityService = CommunityService(apiClient);
  final inspirationService = InspirationService(apiClient);
  final storyService = StoryService(apiClient);

  final authProvider = AuthProvider(
    authService: authService,
    onboardingService: onboardingService,
  );
  apiClient.setUnauthorizedHandler(authProvider.handleUnauthorized);

  // Validate stored token on startup.
  authProvider.bootstrap();

  runApp(
    VolverAMiApp(
      authProvider: authProvider,
      dailyProgressService: dailyProgressService,
      challengesService: challengesService,
      chatService: chatService,
      communityService: communityService,
      inspirationService: inspirationService,
      storyService: storyService,
    ),
  );
}

class VolverAMiApp extends StatefulWidget {
  const VolverAMiApp({
    super.key,
    required this.authProvider,
    required this.dailyProgressService,
    required this.challengesService,
    required this.chatService,
    required this.communityService,
    required this.inspirationService,
    required this.storyService,
  });

  final AuthProvider authProvider;
  final DailyProgressService dailyProgressService;
  final ChallengesService challengesService;
  final ChatService chatService;
  final CommunityService communityService;
  final InspirationService inspirationService;
  final StoryService storyService;

  @override
  State<VolverAMiApp> createState() => _VolverAMiAppState();
}

class _VolverAMiAppState extends State<VolverAMiApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = createAppRouter(widget.authProvider);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: widget.authProvider),
        ChangeNotifierProvider<HomeProvider>(
          create: (_) => HomeProvider(widget.dailyProgressService),
        ),
        ChangeNotifierProvider<ChallengesProvider>(
          create: (_) =>
              ChallengesProvider(service: widget.challengesService)..load(),
        ),
        ChangeNotifierProvider<ChatProvider>(
          create: (_) => ChatProvider(widget.chatService),
        ),
        ChangeNotifierProvider<CommunityProvider>(
          create: (_) => CommunityProvider(widget.communityService),
        ),
        ChangeNotifierProvider<InspirationProvider>(
          create: (_) => InspirationProvider(widget.inspirationService),
        ),
        ChangeNotifierProvider<StoryProvider>(
          create: (_) => StoryProvider(widget.storyService),
        ),
        ChangeNotifierProvider<UnsentLetterProvider>(
          create: (_) => UnsentLetterProvider(UnsentLetterService()),
        ),
      ],
      child: MaterialApp.router(
        title: 'Volver a Mí',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: _router,
      ),
    );
  }
}
