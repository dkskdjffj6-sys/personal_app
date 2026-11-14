import 'package:flutter_test/flutter_test.dart';

import 'package:personal_app/main.dart';

void main() {
  testWidgets('첫 화면에 로그인 버튼이 보인다', (WidgetTester tester) async {
    await tester.pumpWidget(const PersonalApp());

    expect(find.text('Spotify로 로그인'), findsOneWidget);
  });
}