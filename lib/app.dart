import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:children_english_learner/navigation/app_router.dart';
import 'package:children_english_learner/providers/app_provider.dart';
import 'package:children_english_learner/services/sentence_repository.dart';
import 'package:children_english_learner/services/database_service.dart';
import 'package:children_english_learner/services/game_service.dart';
import 'package:children_english_learner/services/pet_service.dart';
import 'package:children_english_learner/theme/app_theme.dart';
import 'package:children_english_learner/widgets/error_boundary.dart';

class ChildrenEnglishLearnerApp extends StatelessWidget {
  const ChildrenEnglishLearnerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final databaseService = DatabaseService();

    return ChangeNotifierProvider(
      create: (context) {
        final provider = AppProvider(
          SentenceRepository(databaseService),
          GameService(databaseService),
          PetService(databaseService, 'default_user'),
        );
        unawaited(provider.loadSettings());
        unawaited(provider.initializePets());
        return provider;
      },
      child: MaterialApp.router(
        title: '口语喵',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.light,
        routerConfig: AppRouter().router,
        debugShowCheckedModeBanner: false,
        builder: (context, child) => SafeArea(
          top: false,
          bottom: true,
          child: ErrorBoundary(
            fallbackMessage: '应用发生了一点问题，请尝试重启',
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
