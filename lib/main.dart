import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'screens/dashboard_screen.dart';
import 'services/websocket_service.dart';
import 'services/dashboard_provider.dart';
import 'services/notification_service.dart';
import 'theme/cyferx_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait on mobile, allow all on tablet/desktop
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  // Immersive UI
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: CyferxTheme.bgDeep,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  await NotificationService.instance.initialize();

  runApp(const CyferxApp());
}

class CyferxApp extends StatelessWidget {
  const CyferxApp({super.key});

  @override
  Widget build(BuildContext context) {
    final wsService = WebSocketService();
    final notifService = NotificationService.instance;

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => wsService),
        ChangeNotifierProvider(
          create: (_) => DashboardProvider(
            wsService: wsService,
            notifService: notifService,
          ),
        ),
        ChangeNotifierProvider.value(value: notifService),
      ],
      child: MaterialApp(
        title: 'CyferX CyberShield',
        debugShowCheckedModeBanner: false,
        theme: CyferxTheme.darkTheme,
        home: const DashboardScreen(),
        builder: (context, child) {
          // Ensure text doesn't scale beyond reasonable limits
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(
                MediaQuery.of(context).textScaleFactor.clamp(0.8, 1.2),
              ),
            ),
            child: child!,
          );
        },
      ),
    );
  }
}
