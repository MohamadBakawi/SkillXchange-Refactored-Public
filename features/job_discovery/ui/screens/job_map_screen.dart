import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:workxchange/core/models/job_model.dart';
import 'package:workxchange/core/services/firestore_service.dart';
import 'package:workxchange/core/utils/ui_helper.dart';

// The enum defines the two possible behaviors of this screen.
enum MapMode {
  view,
  select,
}

class JobMapScreen extends StatefulWidget {
  // Add the mode to the constructor. Default to 'view'.
  final MapMode mode;

  const JobMapScreen({
    super.key,
    this.mode = MapMode.view,
  });

  @override
  State<JobMapScreen> createState() => _JobMapScreenState();
}

class _JobMapScreenState extends State<JobMapScreen> {
  final MapController _mapController = MapController();

  // State for VIEW mode
  Future<List<JobModel>>? _listingsFuture;
  JobModel? _selectedJob;

  // State for SELECT mode
  LatLng? _singleSelectedLocation;

  @override
  void initState() {
    super.initState();
    // <<< THIS IS THE KEY LOGIC >>>
    // Only fetch jobs if the screen is in 'view' mode.
    if (widget.mode == MapMode.view) {
      _listingsFuture = context.read<FirestoreService>().getRecentJobsForMap(limit: 50);
    }
  }
  
  // --- Event Handlers for SELECT Mode ---
  void _handleSelectTap(dynamic tapPosition, LatLng latLng) {
    setState(() {
      _singleSelectedLocation = latLng;
    });
  }

  void _confirmSelection() {
    if (_singleSelectedLocation != null) {
      // Return the selected location to the previous screen (CreateVacancyScreen)
      Navigator.pop(context, _singleSelectedLocation);
    } else {
      UIHelper.showErrorSnackbar(context, "Please tap on the map to select a location.");
    }
  }

  @override
  Widget build(BuildContext context) {
    // The main build method now delegates to other builders based on the mode.
    return Scaffold(
      appBar: _buildAppBar(),
      body: widget.mode == MapMode.view ? _buildViewBody() : _buildSelectBody(),
      floatingActionButton: _buildFab(),
      bottomSheet: _buildBottomSheet(),
    );
  }

  // --- UI BUILDER HELPERS ---

  AppBar _buildAppBar() {
    if (widget.mode == MapMode.select) {
      return AppBar(
        title: const Text("Select a Location"),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            tooltip: "Confirm Selection",
            onPressed: _confirmSelection,
          ),
        ],
      );
    } else { // View Mode
      return AppBar(
        title: const Text("Job Map"),
        actions: [
          if (_selectedJob != null)
            IconButton(
              icon: const Icon(Icons.clear),
              tooltip: "Clear Selection",
              onPressed: () => setState(() => _selectedJob = null),
            )
        ],
      );
    }
  }

  Widget _buildViewBody() {
    return FutureBuilder<List<JobModel>>(
      future: _listingsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
        if (!snapshot.hasData || snapshot.data!.isEmpty) return const Center(child: Text("No jobs found."));
        
        final markers = _buildMarkersFromJobs(snapshot.data!);
        return FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: const LatLng(33.8938, 35.5018),
            initialZoom: 12.0,
            onTap: (_, __) => setState(() => _selectedJob = null),
          ),
          children: [
            TileLayer(urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png'),
            MarkerLayer(markers: markers),
          ],
        );
      },
    );
  }

  Widget _buildSelectBody() {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        onTap: _handleSelectTap,
        initialCenter: const LatLng(33.8938, 35.5018),
        initialZoom: 13.0,
      ),
      children: [
        TileLayer(urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png'),
        if (_singleSelectedLocation != null)
          MarkerLayer(markers: [_buildSingleMarker(_singleSelectedLocation!)]),
      ],
    );
  }

  Widget? _buildFab() {
    if (widget.mode == MapMode.select) {
      return FloatingActionButton(
        onPressed: _confirmSelection,
        tooltip: 'Confirm Selection',
        child: const Icon(Icons.check),
      );
    }
    return null; // No FAB in view mode
  }
  
  Widget? _buildBottomSheet() {
    if (widget.mode == MapMode.view && _selectedJob != null) {
      return _buildJobDetailSheet(_selectedJob!);
    }
    if (widget.mode == MapMode.select && _singleSelectedLocation != null) {
       return Container(
          width: double.infinity,
          color: Colors.white,
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Selected: Lat: ${_singleSelectedLocation!.latitude.toStringAsFixed(4)}, Lng: ${_singleSelectedLocation!.longitude.toStringAsFixed(4)}',
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        );
    }
    return null;
  }

  // --- MARKER BUILDERS ---

  List<Marker> _buildMarkersFromJobs(List<JobModel> jobs) {
    return jobs.map((job) {
      if (job.location.latitude != 0) {
        return Marker(
          width: 40.0, height: 40.0,
          point: LatLng(job.location.latitude, job.location.longitude),
          child: GestureDetector(
            onTap: () {
              setState(() => _selectedJob = job);
              _mapController.move(LatLng(job.location.latitude, job.location.longitude), 15.0);
            },
            child: Icon(Icons.location_pin, color: Theme.of(context).primaryColor, size: 40.0),
          ),
        );
      }
      return null;
    }).whereType<Marker>().toList();
  }

  Marker _buildSingleMarker(LatLng point) {
    return Marker(
      width: 80.0, height: 80.0,
      point: point,
      child: const Icon(Icons.location_pin, color: Colors.red, size: 40.0),
    );
  }
  
  // Widget to show job details (for VIEW mode)
  Widget _buildJobDetailSheet(JobModel job) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
        boxShadow: [BoxShadow(blurRadius: 10, color: Colors.black26)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(job.title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(job.companyName, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              child: const Text("View Details"),
              onPressed: () => context.go('/job/${job.id}', extra: job),
            ),
          )
        ],
      ),
    );
  }
}