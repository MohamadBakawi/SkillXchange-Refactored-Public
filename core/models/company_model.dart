
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';

/// Represents a single location for a company.
class CompanyLocation {
  final String name;
  final LatLng point;
  final String? imageUrl;
  final Map<String, dynamic> originalData;

  CompanyLocation({
    required this.name,
    required this.point,
    this.imageUrl,
    required this.originalData,
  });
}

/// Represents a Company profile in the SkillXchange application.
class CompanyModel {
  final String id;
  final String name;
  final String description;
  final String contactEmail;
  final String phoneNumber;
  final String socialMediaLink;
  final String companyLogoUrl;
  final bool isCompany;
  final List<String> domains;
  final List<CompanyLocation> locations;

  CompanyModel({
    required this.id,
    required this.name,
    this.description = '',
    this.contactEmail = '',
    this.phoneNumber = '',
    this.socialMediaLink = '',
    this.companyLogoUrl = '',
    this.isCompany = true,
    this.domains = const [],
    this.locations = const [],
  });

  /// The single source of truth for creating a CompanyModel from a Firestore document.
  factory CompanyModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    List<String> parseStringList(dynamic list) {
      if (list is List) return list.whereType<String>().toList();
      return [];
    }

    List<CompanyLocation> parseLocations(dynamic list) {
      if (list is! List) return [];
      final List<CompanyLocation> parsedLocations = [];
      for (var locData in list) {
        if (locData is Map<String, dynamic>) {
          final geoPoint = locData['geoPoint'] as GeoPoint?;
          if (geoPoint != null) {
            parsedLocations.add(CompanyLocation(
              name: locData['name'] ?? 'Unnamed Location',
              point: LatLng(geoPoint.latitude, geoPoint.longitude),
              imageUrl: locData['imageUrl'],
              originalData: locData,
            ));
          }
        }
      }
      return parsedLocations;
    }

    return CompanyModel(
      id: doc.id,
      name: data['name'] ?? 'Unnamed Company',
      description: data['description'] ?? '',
      contactEmail: data['contactEmail'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      socialMediaLink: data['socialMediaLink'] ?? '',
      companyLogoUrl: data['companyLogo'] ?? data['userImg'] ?? '',
      isCompany: data['isCompany'] ?? true, // Defaults to true for this model
      domains: parseStringList(data['domains']),
      locations: parseLocations(data['locations']),
    );
  }
}