// file: lib/features/onboarding/ui/onboarding_carousel_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class OnboardingCarouselScreen extends StatefulWidget {
  const OnboardingCarouselScreen({super.key});

  @override
  State<OnboardingCarouselScreen> createState() => _OnboardingCarouselScreenState();
}

class _OnboardingCarouselScreenState extends State<OnboardingCarouselScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Define the content for each onboarding page.
  final List<Widget> _onboardingPages = [
    _buildOnboardingPage(
      imagePath: 'assets/images/skill4.jpg', // Replace with your assets
      title: 'Welcome to SkillXchange',
      description: 'Discover jobs and internships that match your unique skills.',
    ),
    _buildOnboardingPage(
      imagePath: 'assets/images/user_profile.png', // Replace with your assets
      title: 'Showcase Your Talent',
      description: 'Build a rich profile, upload your CV, and let opportunities find you.',
    ),
    _buildOnboardingPage(
      imagePath: 'assets/images/corporation_profile.png', // Replace with your assets
      title: 'Connect & Grow',
      description: 'Join a community of professionals and companies. Your next career move is just a tap away.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // The main PageView for the carousel.
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (int page) {
                  setState(() {
                    _currentPage = page;
                  });
                },
                children: _onboardingPages,
              ),
            ),
            // Page Indicator dots.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_onboardingPages.length, (index) => _buildDot(index)),
            ),
            const SizedBox(height: 20),
            // Next / Get Started Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (_currentPage == _onboardingPages.length - 1) {
                      // On the last page, navigate to the login screen.
                      context.go('/login');
                    } else {
                      // Go to the next page in the carousel.
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    }
                  },
                  child: Text(_currentPage == _onboardingPages.length - 1 ? 'Get Started' : 'Next'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Helper to build a single dot for the page indicator.
  Widget _buildDot(int index) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      margin: const EdgeInsets.symmetric(horizontal: 4.0),
      height: 8.0,
      width: _currentPage == index ? 24.0 : 8.0,
      decoration: BoxDecoration(
        color: _currentPage == index ? Theme.of(context).primaryColor : Colors.grey,
        borderRadius: BorderRadius.circular(4.0),
      ),
    );
  }

  /// Helper to build a single onboarding page.
  static Widget _buildOnboardingPage({
    required String imagePath,
    required String title,
    required String description,
  }) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(imagePath, height: 250),
          const SizedBox(height: 40),
          Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Text(description, style: const TextStyle(fontSize: 16, color: Colors.grey), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}