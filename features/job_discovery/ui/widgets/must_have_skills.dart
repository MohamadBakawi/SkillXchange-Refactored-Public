// file: lib/features/job_discovery/ui/widgets/must_have_skills.dart


import 'package:flutter/material.dart';
import 'package:workxchange/features/job_discovery/ui/screens/learn_skills_screen.dart'; // Ensure this path is correct

/// A widget that displays a list of required skills for a job.
///
/// It visually differentiates between skills the current user possesses and
/// those they are missing, providing a clear "skill gap" analysis. Each skill
/// is tappable, leading to a screen where the user can learn more about it.
class MustHaveSkills extends StatelessWidget {
  /// The list of skills required by the job posting.
  final List<String> skills;

  /// The list of skills the current user has in their profile (can be null if not logged in or no skills).
  final List<String>? userSkills;

  /// A flag to indicate if the person viewing the screen is the job poster.
  /// If true, no "missing skill" highlighting will be applied.
  final bool isPosterViewing;

  const MustHaveSkills({
    super.key,
    required this.skills,
    this.userSkills,
    this.isPosterViewing = false,
  });

  @override
  Widget build(BuildContext context) {
    // If the job requires no skills, don't display the widget at all.
    if (skills.isEmpty) {
      return const SizedBox.shrink();
    }

    // Convert the user's skills list to a Set for highly efficient lookups.
    // This is much faster than using list.contains() inside a loop.
    final Set<String> userSkillSet = userSkills?.map((s) => s.toLowerCase()).toSet() ?? {};

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- Section Title ---
          Text(
            "Must-Have Skills",
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),

          // --- Skills as Wrapped Clickable Tags ---
          Wrap(
            spacing: 8.0, // Horizontal space between tags.
            runSpacing: 8.0, // Vertical space between rows of tags.
            children: skills.map((skill) {
              // --- Skill Gap Logic ---
              // A skill is considered "missing" if:
              // 1. The viewer is NOT the job poster.
              // 2. The user's skills have been provided (are not null).
              // 3. The user's set of skills does NOT contain the current job skill.
              final bool isMissing = !isPosterViewing &&
                                     userSkills != null &&
                                     !userSkillSet.contains(skill.toLowerCase());

              // Build the visual part of the tag using a helper.
              Widget skillTagContent = _buildSkillTagVisual(skill, isMissing: isMissing);

              // Make the tag tappable to navigate to the learning screen.
              return InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      // Pass the specific skill name to the learning page.
                      builder: (context) => LearnSkillsScreen(specialization: skill),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(8),
                child: skillTagContent,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  /// Helper Method to build the visual part of a single skill tag.
  /// It applies conditional styling based on the `isMissing` flag.
  Widget _buildSkillTagVisual(String skill, {required bool isMissing}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        // Conditional background color: light red if missing, light grey otherwise.
        color: isMissing ? Colors.red.shade50 : Colors.grey.shade100,
        // Conditional border color.
        border: Border.all(
          color: isMissing ? Colors.red.shade200 : Colors.grey.shade300,
          width: 1.0,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        skill,
        style: TextStyle(
          // Conditional font weight and color.
          fontWeight: isMissing ? FontWeight.bold : FontWeight.normal,
          fontSize: 13,
          color: isMissing ? Colors.red.shade900 : Colors.black87,
        ),
      ),
    );
  }
}