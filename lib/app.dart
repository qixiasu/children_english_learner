import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'screens/home_screen.dart';

class ChildrenEnglishLearnerApp extends StatelessWidget {
  const ChildrenEnglishLearnerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
