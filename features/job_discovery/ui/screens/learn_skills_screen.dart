// file: lib/features/job_discovery/ui/screens/learn_skills_screen.dart

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:developer' as developer; // For logging errors

// A simple data class to hold information about a learning resource.
class ResourceLink {
  final String text;
  final String url;
  final IconData icon;

  const ResourceLink({required this.text, required this.url, required this.icon});
}

/// A screen that provides curated learning resources for a specific skill or specialization.
class LearnSkillsScreen extends StatelessWidget {
  /// The skill name passed from the previous screen (e.g., "Python", "Welding").
  final String specialization;

  const LearnSkillsScreen({
    super.key,
    required this.specialization,
  });

  /// A private method that returns a map of categorized resources for a given skill.
  Map<String, List<ResourceLink>> _getResources(String skill) {
    final String lowerCaseSkill = skill.toLowerCase();
    List<ResourceLink> tutorials = [];
    List<ResourceLink> documentation = [];

    // --- Curated Resource Map ---
    // Add more cases here to expand your app's learning resources.
    switch (lowerCaseSkill) {
      case 'java':
        tutorials = [
          const ResourceLink(text: 'Official Oracle Java Tutorials', url: 'https://docs.oracle.com/javase/tutorial/', icon: Icons.school),
          const ResourceLink(text: 'W3Schools Java Tutorial', url: 'https://www.w3schools.com/java/', icon: Icons.web),
          const ResourceLink(text: 'freeCodeCamp - Learn Java for Beginners', url: 'https://www.freecodecamp.org/news/learn-java-for-beginners/', icon: Icons.code),
        ];
        documentation = [
          const ResourceLink(text: 'Java SE Documentation', url: 'https://docs.oracle.com/en/java/javase/index.html', icon: Icons.menu_book),
          const ResourceLink(text: 'Wikipedia: Java', url: 'https://en.wikipedia.org/wiki/Java_(programming_language)', icon: Icons.article),
        ];
        break;
      case 'python':
        tutorials = [
          const ResourceLink(text: 'Official Python Tutorial', url: 'https://docs.python.org/3/tutorial/', icon: Icons.school),
          const ResourceLink(text: 'W3Schools Python Tutorial', url: 'https://www.w3schools.com/python/', icon: Icons.web),
          const ResourceLink(text: 'Google\'s Python Class', url: 'https://developers.google.com/edu/python', icon: Icons.code),
        ];
        documentation = [
          const ResourceLink(text: 'Python Standard Library Docs', url: 'https://docs.python.org/3/library/index.html', icon: Icons.menu_book),
          const ResourceLink(text: 'Wikipedia: Python', url: 'https://en.wikipedia.org/wiki/Python_(programming_language)', icon: Icons.article),
        ];
        break;
      case 'c++':
      case 'cpp':
        tutorials = [
          const ResourceLink(text: 'LearnCpp.com - The Best C++ Tutorial', url: 'https://www.learncpp.com/', icon: Icons.school),
          const ResourceLink(text: 'W3Schools C++ Tutorial', url: 'https://www.w3schools.com/cpp/', icon: Icons.web),
        ];
        documentation = [
          const ResourceLink(text: 'cppreference.com (Standard Library)', url: 'https://en.cppreference.com/w/', icon: Icons.menu_book),
          const ResourceLink(text: 'Wikipedia: C++', url: 'https://en.wikipedia.org/wiki/C%2B%2B', icon: Icons.article),
        ];
        break;
      // --- Add more cases for other specific skills ---
      // case 'welding': ...
      // case 'nursing skills': ...
      
      default:
        // --- Dynamic Fallback for Unlisted Skills ---
        // If the skill is not in our map, generate search links automatically.
        tutorials = [
          ResourceLink(text: 'Search for "$skill" tutorials on Google', url: 'https://www.google.com/search?q=${Uri.encodeComponent(skill)}+tutorial', icon: Icons.search),
          const ResourceLink(text: 'Explore courses on Coursera', url: 'https://www.coursera.org/', icon: Icons.school),
           const ResourceLink(text: 'Browse topics on freeCodeCamp', url: 'https://www.freecodecamp.org/learn', icon: Icons.code),
        ];
        documentation = [
          ResourceLink(text: 'Search Wikipedia for "$skill"', url: 'https://en.wikipedia.org/w/index.php?search=${Uri.encodeComponent(skill)}', icon: Icons.article),
        ];
    }

    return {'tutorials': tutorials, 'documentation': documentation};
  }

  /// A helper function to safely launch a URL in an external browser.
  Future<void> _launchUrl(String urlString, BuildContext context) async {
    final Uri url = Uri.parse(urlString);
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        // Log the error and show a user-friendly message.
        developer.log('Could not launch $urlString', name: 'LearnSkillsScreen');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not open link: $urlString')),
          );
        }
      }
    } catch (e) {
       developer.log('Error launching URL $urlString', error: e, name: 'LearnSkillsScreen');
       if (context.mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text('An error occurred: ${e.toString()}')),
         );
       }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get the specific resources for this specialization.
    final Map<String, List<ResourceLink>> resources = _getResources(specialization);
    final List<ResourceLink> tutorialLinks = resources['tutorials'] ?? [];
    final List<ResourceLink> docLinks = resources['documentation'] ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text('Learn: $specialization'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Header ---
            Center(
              child: Text(
                specialization,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 24),

            // --- Tutorials & Courses Section ---
            _buildResourceSection(
              context,
              "📚 Tutorials & Courses",
              tutorialLinks,
            ),
            const SizedBox(height: 16),

            // --- Documentation & Wiki Section ---
            _buildResourceSection(
              context,
              "📄 Documentation & Wiki",
              docLinks,
            ),
          ],
        ),
      ),
    );
  }

  /// Helper to build a styled section of resource links.
  Widget _buildResourceSection(BuildContext context, String title, List<ResourceLink> links) {
    if (links.isEmpty) {
      return const SizedBox.shrink(); // Don't build the section if there are no links.
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        const Divider(height: 16, thickness: 1),
        // Use a Column of ListTiles for a clean, tappable list.
        Column(
          children: links.map((link) => ListTile(
            leading: Icon(link.icon, color: Theme.of(context).colorScheme.primary),
            title: Text(link.text),
            trailing: const Icon(Icons.open_in_new, size: 18, color: Colors.grey),
            onTap: () => _launchUrl(link.url, context),
            contentPadding: const EdgeInsets.symmetric(horizontal: 4.0),
            dense: true,
          )).toList(),
        ),
      ],
    );
  }
}