import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'constants/app_routing.dart';
import 'constants/app_theme.dart';
import 'providers/auth_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: const PendakiNusantaraApp(),
    ),
  );
}

class PendakiNusantaraApp extends StatefulWidget {
  const PendakiNusantaraApp({super.key});

  @override
  State<PendakiNusantaraApp> createState() => _PendakiNusantaraAppState();
}

class _PendakiNusantaraAppState extends State<PendakiNusantaraApp> {
  GoRouter? _router;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Dibuat sekali — Provider sudah tersedia di sini.
    _router ??= buildRouter(context.read<AuthProvider>());
  }

  @override
  Widget build(BuildContext context) {
    if (_router == null) return const SizedBox.shrink();
    return MaterialApp.router(
      title: 'Pendaki Nusantara',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router!,
    );
  }
}
