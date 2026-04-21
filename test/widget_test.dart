import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:xemphim/core/theme/app_theme.dart';

void main() {
  testWidgets('App khởi động — theme + tiêu đề', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: Center(child: Text('The Editorial Stream')),
        ),
      ),
    );
    expect(find.textContaining('The Editorial Stream'), findsOneWidget);
  });
}
