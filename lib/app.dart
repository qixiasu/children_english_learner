import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:children_english_learner/navigation/app_router.dart';
import 'package:children_english_learner/providers/app_provider.dart';
import 'package:children_english_learner/services/sentence_repository.dart';
import 'package:children_english_learner/services/database_service.dart';
import 'package:children_english_learner/services/game_service.dart';

class ChildrenEnglishLearnerApp extends StatelessWidget {
  const ChildrenEnglishLearnerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final databaseService = DatabaseService();
    return ChangeNotifierProvider(
      create: (context) => AppProvider(
        SentenceRepository(databaseService),
        GameService(databaseService),
      ),
      child: MaterialApp.router(
        title: '英语小达人',
        theme: ThemeData(
          primarySwatch: Colors.green,
          fontFamily: 'ComicNeue', // 儿童友好字体
          textTheme: const TextTheme(
            bodyLarge: TextStyle(fontSize: 18.0),
            bodyMedium: TextStyle(fontSize: 16.0),
            titleLarge: TextStyle(fontSize: 24.0, fontWeight: FontWeight.bold),
          ),
        ),
        routerConfig: AppRouter().router,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
