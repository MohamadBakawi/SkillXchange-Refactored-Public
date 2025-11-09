// file: lib/features/onboarding/ui/splash_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';



class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _decideNextRoute();
  }

  Future<void> _decideNextRoute() async {
    // Wait for a moment to show the splash screen.
    await Future.delayed(const Duration(seconds: 2));

    // After the delay, check if the widget is still in the tree.
    if (mounted) {
      // The GoRouter's redirect logic is the single source of truth for navigation.
      // We don't need to check the auth state here. We simply navigate to a
      // route that will trigger the redirect logic. '/onboarding' is a good
      // candidate because if the user is logged in, they will be redirected
      // to '/home' automatically. If not, they will see the onboarding.
      context.go('/onboarding');
    }
  }

  @override
  Widget build(BuildContext context) {
    // A simple splash screen UI.
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Your logo asset.
            Image(
              image: AssetImage('assets/images/skill4.jpg'), // Ensure asset path is correct
              width: 200,
            ),
            SizedBox(height: 20),
            CircularProgressIndicator(),
            SizedBox(height: 10),
            Text("Initializing..."),
          ],
        ),
      ),
    );
  }
}