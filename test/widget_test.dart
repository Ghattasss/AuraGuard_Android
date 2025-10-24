// اختبار أساسي لتطبيق AuraGuard
// هذا اختبار بسيط للتأكد من أن التطبيق يعمل بشكل صحيح

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:auraguard/widgets/app.dart';

void main() {
  testWidgets('AuraGuard app smoke test', (WidgetTester tester) async {
    // بناء التطبيق وتشغيل إطار واحد
    await tester.pumpWidget(const App());

    // التحقق من أن التطبيق يحتوي على عنوان AuraGuard
    expect(find.text('AuraGuard'), findsOneWidget);
  });
}
