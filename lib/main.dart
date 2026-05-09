import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'firebase_options.dart';
import 'core/router/app_router.dart';
import 'core/services/local_notification_service.dart';

// Global navigator key — needed for notification tap navigation
// when app is launched from terminated state
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Enable Firestore offline persistence
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  // Setup notification tap handler BEFORE initialize()
  LocalNotificationService.onNotificationTap = (payload) {
    if (payload == NotificationPayloads.weeklyScreen) {
      // Navigate to weekly screen
      navigatorKey.currentState?.pushNamed('/student/weekly');
    }
  };

  // Initialize local notifications
  await LocalNotificationService.initialize();

  runApp(const ProviderScope(child: MessProApp()));
}

class MessProApp extends ConsumerWidget {
  const MessProApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'MessPro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
        useMaterial3: true,
      ),
      routerConfig: router,
      builder: (context, child) {
        return child ??
            const Scaffold(body: Center(child: CircularProgressIndicator()));
      },
    );
  }
}
