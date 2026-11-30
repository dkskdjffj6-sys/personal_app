// [🎯 Effective Dart] 적용: const 생성자, 앱 진입점 분리, 클린 아키텍처, 테마 설정
import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const PersonalApp());
}

/// SpotiChat 루트 애플리케이션 위젯.
class PersonalApp extends StatelessWidget {
  const PersonalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpotiChat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFF1DB954),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
