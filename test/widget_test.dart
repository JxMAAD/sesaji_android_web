import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sesaji_android_web/screens/auth/login_screen.dart';

void main() {
  testWidgets('layar masuk menampilkan identitas SESAJI', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('SESAJI'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });
}
