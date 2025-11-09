// file: lib/features/profile_management/ui/screens/locations_map_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:workxchange/core/models/company_model.dart'; // <<< CHANGE: Import the correct model
import 'package:url_launcher/url_launcher.dart';

/// A full-screen widget that displays a list of geographic locations on an
/// interactive OpenStreetMap.
class LocationsMapScreen extends StatelessWidget {
  /// The list of locations to display as markers on the map.
  final List<CompanyLocation> locations; // <<< CHANGE: Use CompanyLocation model

  /// An optional starting point for the map's center.
  final LatLng? initialCenter;

  const LocationsMapScreen({
    super.key,
    required this.locations,
    this.initialCenter,
  });

  @override
  Widget build(BuildContext context) {
    final LatLng center;
    final double zoom;

    if (initialCenter != null) {
      center = initialCenter!;
      zoom = 14.0;
    } else if (locations.isNotEmpty) {
      center = locations.first.point;
      zoom = locations.length > 1 ? 8.0 : 14.0;
    } else {
      center = const LatLng(33.8547, 35.8623); // Default to Lebanon
      zoom = 8.0;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Locations'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
      body: FlutterMap(
        options: MapOptions(
          initialCenter: center,
          initialZoom: zoom,
          minZoom: 5.0,
          maxZoom: 18.0,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.workxchange.app',
          ),
          MarkerLayer(
            markers: locations.map((loc) {
              return Marker(
                width: 80.0,
                height: 80.0,
                point: loc.point,
                child: Tooltip(
                  message: loc.name,
                  child: IconButton(
                    icon: Icon(
                      Icons.location_pin,
                      color: Theme.of(context).colorScheme.error,
                      size: 35.0,
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(loc.name),
                        duration: const Duration(seconds: 2),
                      ));
                    },
                  ),
                ),
              );
            }).toList(),
          ),
          RichAttributionWidget(
            attributions: [
              TextSourceAttribution(
                'OpenStreetMap contributors',
                onTap: () async {
                  final url = Uri.parse('https://openstreetmap.org/copyright');
                  if (await canLaunchUrl(url)) {
                    await launchUrl(url);
                  }
                },
              ),
            ],
            alignment: AttributionAlignment.bottomLeft,
          ),
        ],
      ),
    );
  }
}