import 'package:go_router/go_router.dart';
import 'package:children_english_learner/screens/splash_screen.dart';
import 'package:children_english_learner/screens/home_screen.dart';

/// 路由名称常量
class AppRoutes {
  static const splash = '/';
  static const home = '/home';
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
  ],
);

class AppRouter {
  GoRouter get router => _router;
}
