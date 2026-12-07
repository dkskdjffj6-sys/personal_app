import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase 프로젝트 연결 설정.
///
/// 프로젝트 생성 후 아래 상수에 직접 입력하거나, 실행 시 `--dart-define`으로 전달하세요:
/// `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
class SupabaseConfig {
  static const String _envUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _envAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  // Supabase 대시보드 > Project Settings > API 에서 확인한 값을 입력하세요.
  static const String defaultUrl = 'https://lkioadaihbrdelwuamcm.supabase.co';
  static const String defaultAnonKey =
      'sb_publishable_Xo7EoyZ26sC8uYm2aceG_Q_d701vsdY';

  static String get url => _envUrl.isNotEmpty ? _envUrl : defaultUrl;
  static String get anonKey =>
      _envAnonKey.isNotEmpty ? _envAnonKey : defaultAnonKey;

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;

  static bool _initialized = false;

  static Future<bool> initializeIfConfigured() async {
    if (!isConfigured) return false;
    if (_initialized) return true;
    await Supabase.initialize(url: url, publishableKey: anonKey);
    _initialized = true;
    return true;
  }
}
