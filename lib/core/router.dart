import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../models/inspiration_item.dart';
import '../models/post.dart';
import '../providers/auth_provider.dart';
import '../screens/ai_chat/ai_chat_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/challenges/challenges_screen.dart';
import '../screens/community/community_screen.dart';
import '../screens/community/post_detail_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/home/main_shell.dart';
import '../screens/inspiration/inspiration_detail_screen.dart';
import '../screens/inspiration/inspiration_player_screen.dart';
import '../screens/inspiration/inspiration_screen.dart';
import '../screens/onboarding/onboarding_basic_screen.dart';
import '../screens/onboarding/onboarding_start_date_screen.dart';
import '../screens/onboarding/onboarding_story_screen.dart';
import '../screens/onboarding/onboarding_transition_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/sos/sos_pause_screen.dart';
import '../screens/sos/unsent_letter_screen.dart';
import '../screens/story/story_book_screen.dart';
import '../widgets/app_gradient_background.dart';
import '../widgets/mascot_widget.dart';
import 'theme.dart';

GoRouter createAppRouter(AuthProvider authProvider) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: authProvider,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final status = authProvider.status;

      if (status == AuthStatus.initializing) {
        return location == '/splash' ? null : '/splash';
      }

      final isAuthRoute = location == '/login' || location == '/register';
      final isOnboardingRoute = location.startsWith('/onboarding');

      if (status == AuthStatus.unauthenticated) {
        return isAuthRoute ? null : '/login';
      }

      // Authenticated user
      if (authProvider.needsOnboarding) {
        return isOnboardingRoute ? null : '/onboarding/basic';
      }

      if (authProvider.inOnboardingFlow) {
        if (location == '/onboarding/start-date' ||
            location == '/onboarding/transition') {
          return null;
        }
        return '/onboarding/start-date';
      }

      if (location == '/splash' || isAuthRoute || isOnboardingRoute) {
        return '/home';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const _SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/onboarding/basic',
        builder: (context, state) => const OnboardingBasicScreen(),
      ),
      GoRoute(
        path: '/onboarding/story',
        builder: (context, state) => const OnboardingStoryScreen(),
      ),
      GoRoute(
        path: '/onboarding/transition',
        builder: (context, state) => const OnboardingTransitionScreen(),
      ),
      GoRoute(
        path: '/onboarding/start-date',
        builder: (context, state) => const OnboardingStartDateScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'challenges',
                    builder: (context, state) => const ChallengesScreen(),
                  ),
                  GoRoute(
                    path: 'sos',
                    builder: (context, state) => const SosPauseScreen(),
                  ),
                  GoRoute(
                    path: 'unsent-letter',
                    builder: (context, state) => const UnsentLetterScreen(),
                  ),
                  GoRoute(
                    path: 'story',
                    builder: (context, state) => const StoryBookScreen(),
                  ),
                  GoRoute(
                    path: 'inspiration',
                    builder: (context, state) => const InspirationScreen(),
                    routes: [
                      GoRoute(
                        path: 'player',
                        builder: (context, state) {
                          final extra = state.extra;
                          if (extra is InspirationItemModel) {
                            return InspirationPlayerScreen(item: extra);
                          }
                          return const InspirationScreen();
                        },
                      ),
                      GoRoute(
                        path: ':id',
                        builder: (context, state) {
                          final id =
                              int.tryParse(state.pathParameters['id'] ?? '') ??
                              0;
                          final extra = state.extra;
                          return InspirationDetailScreen(
                            itemId: id,
                            initialItem: extra is InspirationItemModel
                                ? extra
                                : null,
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/ai-chat',
                builder: (context, state) => const AiChatScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/community',
                builder: (context, state) => const CommunityScreen(),
                routes: [
                  GoRoute(
                    path: 'post/:id',
                    builder: (context, state) {
                      final id =
                          int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
                      final extra = state.extra;
                      return PostDetailScreen(
                        postId: id,
                        initialPost: extra is PostModel ? extra : null,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'start-date',
                    builder: (context, state) =>
                        const OnboardingStartDateScreen(
                          isEditingFromProfile: true,
                        ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return AppGradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MascotWidget(variant: MascotVariant.welcome),
              const SizedBox(height: 16),
              Text(
                'Volver a Mí',
                style: Theme.of(
                  context,
                ).textTheme.headlineLarge?.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: 20),
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
