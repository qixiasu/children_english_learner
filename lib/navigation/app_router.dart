import 'package:go_router/go_router.dart';
import 'package:children_english_learner/screens/splash_screen.dart';
import 'package:children_english_learner/screens/home_screen.dart';
import 'package:children_english_learner/screens/learning_screen.dart';
import 'package:children_english_learner/screens/learning_plan_screen.dart';
import 'package:children_english_learner/screens/progress_screen.dart';
import 'package:children_english_learner/screens/badges_screen.dart';
import 'package:children_english_learner/screens/settings_screen.dart';
import 'package:children_english_learner/screens/pet_selection_screen.dart';
import 'package:children_english_learner/screens/profile_screen.dart';
import 'package:children_english_learner/screens/content_management_screen.dart';

/// 路由名称常量
class AppRoutes {
  static const splash = '/';
  static const home = '/home';
  static const learning = '/learning';
  static const learningPlan = '/learning-plan';
  static const progress = '/progress';
  static const badges = '/badges';
  static const settings = '/settings';
  static const pets = '/pets';
  static const profile = '/profile';
  static const content = '/content';
}

final GoRouter _router = GoRouter(
  initialLocation: AppRoutes.splash,
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: AppRoutes.learning,
      builder: (context, state) => const LearningScreen(),
    ),
    GoRoute(
      path: AppRoutes.learningPlan,
      builder: (context, state) => const LearningPlanScreen(),
    ),
    GoRoute(
      path: AppRoutes.progress,
      builder: (context, state) => const ProgressScreen(),
    ),
    GoRoute(
      path: AppRoutes.badges,
      builder: (context, state) => const BadgesScreen(),
    ),
    GoRoute(
      path: AppRoutes.settings,
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: AppRoutes.pets,
      builder: (context, state) => const PetSelectionScreen(),
    ),
    GoRoute(
      path: AppRoutes.profile,
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: AppRoutes.content,
      builder: (context, state) => const ContentManagementScreen(),
    ),
  ],
);

class AppRouter {
  GoRouter get router => _router;
}
