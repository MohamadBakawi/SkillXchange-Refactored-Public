// file: lib/core/routing/app_router.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:workxchange/core/models/job_model.dart';
import 'package:workxchange/core/providers/auth_notifier.dart';
import 'package:workxchange/core/services/firestore_service.dart';
import 'package:workxchange/features/auth/ui/alerts_screen.dart';

// --- Import all screen destinations ---
import 'package:workxchange/features/auth/ui/login_screen.dart';
import 'package:workxchange/features/auth/ui/signup_screen.dart';
import 'package:workxchange/features/informatics/informatics.dart';
import 'package:workxchange/features/informatics/informatics_stats_screen.dart';
import 'package:workxchange/features/job_discovery/ui/screens/advanced_search_screen.dart';
import 'package:workxchange/features/job_discovery/ui/screens/job_details_screen.dart';
import 'package:workxchange/features/job_discovery/ui/screens/job_list_screen.dart';
import 'package:workxchange/features/job_discovery/ui/screens/job_map_screen.dart';
import 'package:workxchange/features/job_discovery/ui/screens/learn_skills_screen.dart';
import 'package:workxchange/features/onboarding/ui/onboarding_carousel_screen.dart';
import 'package:workxchange/features/onboarding/ui/splash_screen.dart';
import 'package:workxchange/features/profile_creation/ui/personal_info_screen.dart';
import 'package:workxchange/features/profile_management/ui/screens/company_profile_screen.dart';
import 'package:workxchange/features/profile_management/ui/screens/user_profile_screen.dart';

import 'package:workxchange/features/vacancy_management/ui/create_vacancy_screen.dart';
import 'package:workxchange/features/vacancy_management/ui/applicants_screen.dart';


/// Manages all navigation and routing for the application using GoRouter.
class AppRouter {
  final AuthNotifier _authNotifier;

  AppRouter(this._authNotifier);

  late final GoRouter router = GoRouter(
    refreshListenable: _authNotifier,
    initialLocation: '/splash',
    routes: [
      // --- Public Routes ---
      GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (context, state) => const OnboardingCarouselScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (context, state) => const SignupScreen()),

      // --- Authenticated Routes ---
      GoRoute(path: '/home', builder: (context, state) => const JobListScreen()),
      GoRoute(path: '/map', builder: (context, state) => const JobMapScreen()),
      GoRoute(path: '/search', builder: (context, state) => const AdvancedSearchScreen()),
      GoRoute(path: '/alerts', builder: (context, state) => const AlertsScreen()),
      GoRoute(path: '/create-vacancy', builder: (context, state) => const CreateVacancyScreen()),
     GoRoute( path: '/informatics', builder: (context, state) => const InformaticsScreen(),),
      // --- Profile Creation Flow ---
      GoRoute(
        path: '/profile-creation/personal-info',
        builder: (context, state) => const PersonalInfoScreen(),
      ),


 GoRoute(
          path: '/informatics/stats', // This becomes /informatics/stats
          builder: (context, state) => const InformaticsStatsScreen(),
        ),



      // --- Routes with Parameters ---
      GoRoute(
        path: '/job/:jobId',
        builder: (context, state) {
          final job = state.extra as JobModel?;
          if (job == null) {
            final jobId = state.pathParameters['jobId']!;
            return Scaffold(appBar: AppBar(), body: Center(child: Text('Error: Job data missing for ID $jobId')));
          }
          return JobDetailsScreen(job: job);
        },
      ),

      // --- NEW: Route for viewing applicants for a specific job ---
      GoRoute(
        path: '/job/:jobId/applicants',
        builder: (context, state) {
          final job = state.extra as JobModel?;
          if (job == null) {
            return Scaffold(
              appBar: AppBar(title: const Text("Error")),
              body: const Center(child: Text('Error: Job data is required to view applicants.'))
            );
          }
          return ApplicantsScreen(job: job);
        },
      ),

      // --- NEW: Route for the learning skills screen ---
      GoRoute(
        path: '/learn/:specialization',
        builder: (context, state) {
          final specialization = state.pathParameters['specialization'] ?? 'Unknown';
          return LearnSkillsScreen(specialization: specialization);
        },
      ),
      
      // The "smart" profile route that dispatches to the correct screen.
      GoRoute(
        path: '/profile/:id',
        builder: (context, state) {
          final profileId = state.pathParameters['id']!;
          if (profileId.isEmpty) {
            return const Scaffold(body: Center(child: Text("Invalid Profile ID.")));
          }
          return FutureBuilder<DocumentSnapshot?>(
            future: context.read<FirestoreService>().getUserDocument(profileId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(body: Center(child: CircularProgressIndicator()));
              }
              if (snapshot.hasError || !snapshot.hasData || !(snapshot.data?.exists ?? false)) {
                return Scaffold(appBar: AppBar(title: const Text("Error")), body: const Center(child: Text("Profile not found")));
              }
              final data = snapshot.data!.data() as Map<String, dynamic>;
              final bool isCompany = data['isCompany'] ?? false;
              if (isCompany) {
                return CompanyProfileScreen(userId: profileId);
              } else {
                return UserProfileScreen(userId: profileId);
              }
            },
          );
        },
      ),
    ],

    // --- Global Redirect Logic ---
    redirect: (BuildContext context, GoRouterState state) {
      final bool isAuthenticated = _authNotifier.isAuthenticated;
      final bool isAuthenticating = _authNotifier.isAuthenticating;
      final String location = state.matchedLocation;

      if (isAuthenticating) {
        return location == '/splash' ? null : '/splash';
      }

      final bool isPublicOrAuthRoute = location == '/splash' ||
                                       location == '/onboarding' ||
                                       location == '/login' ||
                                       location == '/signup' ||
                                       location.startsWith('/profile-creation');

      if (!isAuthenticated && !isPublicOrAuthRoute) {
        return '/login';
      }

      if (isAuthenticated && isPublicOrAuthRoute) {
        return '/home';
      }

      return null;
    },

    // --- Error Builder ---
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page Not Found')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Error: The page at "${state.uri}" could not be found.'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => context.go('/home'),
              child: const Text('Go to Home'),
            ),
          ],
        ),
      ),
    ),
  );
}