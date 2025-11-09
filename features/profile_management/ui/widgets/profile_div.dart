// file: lib/features/profile_management/ui/widgets/profile_div.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:workxchange/core/models/company_model.dart';
import 'package:workxchange/core/models/user_model.dart';

/// A reusable, stateless widget that displays a compact summary of a user or company.
/// It receives its data directly and navigates to a unified profile route.
class ProfileDiv extends StatelessWidget {
  final UserModel? user;
  final CompanyModel? company;

  const ProfileDiv({
    super.key,
    this.user,
    this.company,
  }) : assert(user != null || company != null, 'You must provide either a user or a company model.');

  @override
  Widget build(BuildContext context) {
    final bool isCompany = company != null;
    final String imageUrl = isCompany ? company!.companyLogoUrl : user!.userImgUrl;
    final String displayName = isCompany ? company!.name : user!.name;
    final String displayDetail = isCompany
        ? (company!.domains.isNotEmpty ? company!.domains.first : 'Company')
        : user!.profession;
    final String profileId = isCompany ? company!.id : user!.id;

    // --- THE FIX: Navigation logic is now simplified ---
    // It always goes to the same route, and the router figures out which screen to show.
    void navigateToProfile() {
      context.go('/profile/$profileId');
    }

    return InkWell(
      onTap: navigateToProfile,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(isCompany ? 8 : 25),
              child: Image.network(
                imageUrl,
                width: 50, height: 50, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(isCompany ? Icons.business : Icons.person, size: 50),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(displayName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(displayDetail, style: TextStyle(fontSize: 14, color: Colors.grey[700])),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}