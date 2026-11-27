import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:pendaki_nusantara/constants/app_routing.dart';
import 'package:pendaki_nusantara/constants/app_theme.dart';
import 'package:pendaki_nusantara/providers/auth_provider.dart';

void main() {
  testWidgets('App smoke test — renders without crashing',
      (WidgetTester tester) async {
    final auth = AuthProvider();
    final router = buildRouter(auth);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
        ),
      ),
    );

    // Layar pertama adalah SplashScreen — pastikan tidak crash
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
