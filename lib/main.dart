import 'package:flutter/material.dart';
import 'theme_manager.dart';
import 'login_page.dart';
import 'dashboard_page.dart';
import 'home_page.dart';
import 'seller_page.dart';
import 'admin_page.dart';
import 'owner_page.dart';
import 'landing.dart';
import 'fingerprint_auth.dart';
import 'services/config_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: AppTheme.instance.bg,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Error UI:\n${details.exceptionAsString()}',
            style: const TextStyle(color: Colors.red, fontSize: 12),
          ),
        ),
      ),
    );
  };

  await AppTheme.instance.load();
  
  
  try {
    await ConfigService.bootstrap();
  } catch (e) {
    print('Config bootstrap failed: $e');
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppTheme.instance,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Dazxneltraz V3',
          theme: AppTheme.instance.toThemeData(),
          // Responsive scale: ukuran tetap stabil di DPI 400–600+
          // (tidak mengecil di HP high-DPI, tidak membesar ekstrem)
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            final width = mq.size.width;
            final dpr = mq.devicePixelRatio;
            // Desain base ~390 logical px
            // Di DPI tinggi (>=3.0 / ~480+) jangan scale-down di bawah 1.0
            final minW = dpr >= 3.0 ? 1.0 : 0.95;
            final widthScale = (width / 390.0).clamp(minW, 1.12);
            final systemScale = mq.textScaler.scale(1.0).clamp(0.95, 1.15);
            final finalScale = (widthScale * systemScale).clamp(minW, 1.20);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear(finalScale),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          initialRoute: '/',
          onGenerateRoute: (settings) {
            switch (settings.name) {
              case '/':
                
                return MaterialPageRoute(builder: (_) => const FingerprintAuthPage());
              case '/login':
                return MaterialPageRoute(builder: (_) => const LoginPage());
              case '/dashboard':
                final args = settings.arguments as Map<String, dynamic>;
                return MaterialPageRoute(
                  builder: (_) => DashboardPage(
                    username: args['username'],
                    password: args['password'],
                    role: args['role'],
                    sessionKey: args['key'],
                    expiredDate: args['expiredDate'],
                    uid: args['uid'] ?? '',
                    listBug: List<Map<String, dynamic>>.from(args['listBug'] ?? []),
                    listBugGb: List<Map<String, dynamic>>.from(args['listBugGb'] ?? []),
                    listDoos: List<Map<String, dynamic>>.from(args['listDoos'] ?? []),
                    news: List<Map<String, dynamic>>.from(args['news'] ?? []),
                  ),
                );
              case '/home':
                final args = settings.arguments as Map<String, dynamic>;
                return MaterialPageRoute(
                  builder: (_) => AttackPage(
                    username: args['username'],
                    password: args['password'],
                    listBug: List<Map<String, dynamic>>.from(args['listBug'] ?? []),
                    listBugGb: List<Map<String, dynamic>>.from(args['listBugGb'] ?? []),
                    role: args['role'],
                    expiredDate: args['expiredDate'],
                    sessionKey: args['sessionKey'],
                  ),
                );
              case '/seller':
                final args = settings.arguments as Map<String, dynamic>;
                return MaterialPageRoute(
                  builder: (_) => SellerPage(keyToken: args['keyToken']),
                );
              case '/admin':
                final args = settings.arguments as Map<String, dynamic>;
                return MaterialPageRoute(
                  builder: (_) => AdminPage(sessionKey: args['sessionKey']),
                );
              case '/owner':
                final args = settings.arguments as Map<String, dynamic>;
                return MaterialPageRoute(
                  builder: (_) => OwnerPage(
                    sessionKey: args['sessionKey'],
                    username: args['username'],
                  ),
                );
              default:
                return MaterialPageRoute(
                  builder: (_) => const Scaffold(
                    body: Center(child: Text('404 - Not Found')),
                  ),
                );
            }
          },
        );
      },
    );
  }
}
