// file: lib/main.dart

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:workxchange/core/providers/auth_notifier.dart';
import 'package:workxchange/core/providers/bookmark_notifier.dart';
import 'package:workxchange/core/providers/dropbox_auth_notifier.dart';
import 'package:workxchange/core/providers/notification_state.dart';
import 'package:workxchange/core/routing/app_router.dart';
import 'package:workxchange/core/services/ai_service.dart'; // <<< 1. ADD THIS IMPORT
import 'package:workxchange/core/services/firestore_service.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<FirestoreService>(create: (_) => FirestoreService()),
        Provider<AIService>(create: (_) => AIService()), // <<< 2. ADD THIS PROVIDER
        ChangeNotifierProvider(create: (_) => AuthNotifier()),
        ChangeNotifierProvider(create: (_) => DropboxAuthNotifier()),
        ChangeNotifierProvider(create: (_) => NotificationState()),
        ChangeNotifierProxyProvider<AuthNotifier, BookmarkNotifier>(
          create: (context) => BookmarkNotifier(
            null, // Initially no user
            context.read<FirestoreService>(),
          ),
          update: (context, auth, previous) => BookmarkNotifier(
            auth.user?.uid, // Update with the current user's ID
            context.read<FirestoreService>(),
          ),
        ),
      ],
      child: Builder(
        builder: (context) {
          final goRouter = AppRouter(context.read<AuthNotifier>()).router;

          return MaterialApp.router(
            title: 'workxchange',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              primarySwatch: Colors.blue,
              scaffoldBackgroundColor: Colors.grey[50],
              appBarTheme: const AppBarTheme(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black87,
                elevation: 1.0,
                surfaceTintColor: Colors.white,
              ),
              elevatedButtonTheme: ElevatedButtonThemeData(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ),
            routerConfig: goRouter,
          );
        },
      ),
    );
  }
}