// file: lib/features/profile_management/ui/screens/company_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:provider/provider.dart';
import 'package:workxchange/core/models/company_model.dart';
import 'package:workxchange/core/providers/auth_notifier.dart';
import 'package:workxchange/core/services/firestore_service.dart';
import 'package:workxchange/core/utils/ui_helper.dart';
import 'package:workxchange/core/utils/validators.dart';
import 'package:workxchange/features/profile_management/ui/screens/base_profile_screen.dart';
import 'package:workxchange/features/profile_management/ui/widgets/profile_div.dart';
import 'package:workxchange/features/profile_management/ui/screens/locations_map_screen.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_map/flutter_map.dart'; // For MapController in dialog

class CompanyProfileScreen extends BaseProfileScreen {
  const CompanyProfileScreen({super.key, required String userId}) : super(documentId: userId);

  @override
  State<CompanyProfileScreen> createState() => _CompanyProfileScreenState();
}

class _CompanyProfileScreenState extends BaseProfileScreenState<CompanyProfileScreen> {
  // State specific to this screen
  bool _isEditing = false;
  final _formKey = GlobalKey<FormState>();

  // Controllers for editable fields
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _socialController;
  
  // Stores a copy of the data before editing to allow for cancellation.
  late CompanyModel _originalCompanyData;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _descriptionController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _socialController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _socialController.dispose();
    super.dispose();
  }

  // --- OVERRIDE: Data Fetching ---
  @override
  Future<DocumentSnapshot?> fetchData() {
    return context.read<FirestoreService>().getUserDocument(widget.documentId);
  }

  // --- OVERRIDE: AppBar Configuration ---
  @override
  String getAppBarTitle(DocumentSnapshot doc) {
    final company = CompanyModel.fromFirestore(doc);
    return _isEditing ? "Edit Profile" : company.name;
  }

  @override
  List<Widget> buildAppBarActions(BuildContext context, DocumentSnapshot doc) {
    if (isOwner) {
      return _isEditing
          ? [
              IconButton(icon: const Icon(Icons.cancel_outlined), tooltip: "Cancel", onPressed: _cancelEditMode),
              IconButton(icon: const Icon(Icons.save_alt_outlined), tooltip: "Save Changes", onPressed: _saveProfileChanges),
            ]
          : [
              IconButton(icon: const Icon(Icons.edit_outlined), tooltip: "Edit Profile", onPressed: () => _enterEditMode(doc)),
              IconButton(icon: const Icon(Icons.logout), tooltip: "Logout", onPressed: () => context.read<AuthNotifier>().signOut()),
            ];
    } else {
      // TODO: Implement report logic
      return [IconButton(icon: const Icon(Icons.flag_outlined), tooltip: "Report Company", onPressed: () {})];
    }
  }

  // --- OVERRIDE: Main Profile Content ---
  @override
  Widget buildProfileContent(BuildContext context, DocumentSnapshot doc) {
    final company = CompanyModel.fromFirestore(doc);
    if (!_isEditing) _populateControllers(company);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: const EdgeInsets.all(16), child: ProfileDiv(company: company)),
          _buildStatsSection(company),
          // =================== FIX: Pass the company model ===================
          _buildAboutSection(company),
          _buildDomainsSection(company),
          _buildLocationsSection(company),
          _buildDetailsSection(company),
          // ===================================================================
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // --- Edit Mode and Saving Logic ---
  
  void _populateControllers(CompanyModel company) {
    _nameController.text = company.name;
    _descriptionController.text = company.description;
    _emailController.text = company.contactEmail;
    _phoneController.text = company.phoneNumber;
    _socialController.text = company.socialMediaLink;
  }

  void _enterEditMode(DocumentSnapshot doc) {
    _originalCompanyData = CompanyModel.fromFirestore(doc);
    setState(() => _isEditing = true);
  }

  void _cancelEditMode() {
    _populateControllers(_originalCompanyData);
    setState(() => _isEditing = false);
  }

  Future<void> _saveProfileChanges() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
        UIHelper.showWarningSnackbar(context, "Please fix the errors in the form.");
        return;
    }

    final updatedData = {
      'name': _nameController.text.trim(),
      'description': _descriptionController.text.trim(),
      'contactEmail': _emailController.text.trim(),
      'phoneNumber': _phoneController.text.trim(),
      'socialMediaLink': _socialController.text.trim(),
    };

    try {
      await context.read<FirestoreService>().updateUser(widget.documentId, updatedData);
      if (mounted) {
        UIHelper.showSuccessSnackbar(context, 'Profile updated successfully!');
        setState(() => _isEditing = false);
        refreshData();
      }
    } catch (e) {
      if (mounted) UIHelper.showErrorSnackbar(context, 'Failed to update profile: $e');
    }
  }

  // --- UI Builder Helpers ---

  Widget _buildSectionCard({required Widget child}) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }

  Widget _buildSectionHeader(String title, {VoidCallback? onAddPressed}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          if (isOwner && onAddPressed != null && !_isEditing)
            IconButton(icon: const Icon(Icons.add_circle_outline, color: Colors.blueAccent), onPressed: onAddPressed, tooltip: "Add"),
        ],
      ),
    );
  }

  Widget _buildStatsSection(CompanyModel company) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: const [
              _StatItem(title: 'Jobs Posted', value: 0),
              _StatItem(title: 'Hires', value: 0),
              _StatItem(title: 'Reviews', value: 0),
            ],
          ),
        ),
      ),
    );
  }

  // <<< FIX: This method now accepts the company model >>>
  Widget _buildAboutSection(CompanyModel company) {
    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader("About"),
          const SizedBox(height: 8),
          _isEditing
              ? TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Company Description', border: OutlineInputBorder()),
                  maxLines: 4,
                  validator: (val) => Validators.isNotEmpty(val, fieldName: 'Description'),
                )
              : Text(company.description.isEmpty ? "No description provided." : company.description),
        ],
      ),
    );
  }

  Widget _buildDomainsSection(CompanyModel company) {
    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader("Domains", onAddPressed: _showAddDomainDialog),
          const SizedBox(height: 8),
          if (company.domains.isEmpty) const Text("No business domains specified.")
          else Wrap(
            spacing: 8, runSpacing: 4,
            children: company.domains.map((domain) => Chip(
              label: Text(domain),
              onDeleted: _isEditing ? () async {
                final confirmed = await UIHelper.showConfirmationDialog(context, title: "Remove Domain?", content: "Are you sure you want to remove '$domain'?", isDestructive: true);
                if (confirmed && mounted) {
                  await context.read<FirestoreService>().updateArrayField(widget.documentId, 'domains', domain, add: false);
                  refreshData();
                }
              } : null,
            )).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationsSection(CompanyModel company) {
    return _buildSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader("Locations", onAddPressed: _showAddLocationDialog),
          if (company.locations.isNotEmpty && !_isEditing)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: const Icon(Icons.map, size: 18),
                label: const Text('View All on Map'),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (ctx) => LocationsMapScreen(locations: company.locations))),
              ),
            ),
          const SizedBox(height: 8),
          if (company.locations.isEmpty) const Text("No locations have been added.")
          else ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: company.locations.length,
            itemBuilder: (context, index) {
              final loc = company.locations[index];
              return ListTile(
                leading: const Icon(Icons.location_city),
                title: Text(loc.name),
                trailing: _isEditing ? IconButton(
                  icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent),
                  onPressed: () async {
                    final confirmed = await UIHelper.showConfirmationDialog(context, title: "Remove Location?", content: "Are you sure you want to remove '${loc.name}'?", isDestructive: true);
                    if (confirmed && mounted) {
                      await context.read<FirestoreService>().removeCompanyLocation(widget.documentId, loc.originalData);
                      refreshData();
                    }
                  },
                ) : null,
              );
            },
          ),
        ],
      ),
    );
  }
  
  // <<< FIX: This method now accepts the company model >>>
  Widget _buildDetailsSection(CompanyModel company) {
    return _buildSectionCard(
      child: ExpansionTile(
        title: Text("Contact Details", style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        initiallyExpanded: _isEditing,
        childrenPadding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _buildDetailRow(controller: _nameController, label: "Company Name", icon: Icons.business, initialValue: company.name, validator: Validators.isNotEmpty),
          _buildDetailRow(controller: _emailController, label: "Contact Email", icon: Icons.email, initialValue: company.contactEmail, validator: Validators.isValidEmail),
          _buildDetailRow(controller: _phoneController, label: "Phone Number", icon: Icons.phone, initialValue: company.phoneNumber),
          _buildDetailRow(controller: _socialController, label: "Website/Social", icon: Icons.link, initialValue: company.socialMediaLink, validator: Validators.isValidUrl),
        ],
      ),
    );
  }

  Widget _buildDetailRow({required TextEditingController controller, required String label, required IconData icon, required String initialValue, String? Function(String?)? validator}) {
    final textValue = _isEditing ? controller.text : initialValue;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
      child: _isEditing
          ? TextFormField(
              controller: controller,
              decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon), border: const OutlineInputBorder()),
              validator: validator,
            )
          : ListTile(
              leading: Icon(icon, color: Colors.grey[700]),
              title: Text(label, style: const TextStyle(color: Colors.grey)),
              subtitle: Text(textValue.isEmpty ? "Not provided" : textValue, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500)),
              trailing: textValue.isEmpty ? null : IconButton(
                icon: const Icon(Icons.copy_outlined, size: 18),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: textValue));
                  UIHelper.showSuccessSnackbar(context, '$label copied!');
                },
              ),
            ),
    );
  }

  // --- Dialog Implementation ---

  void _showAddDomainDialog() {
    final domainController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Add New Domain"),
        content: TextField(controller: domainController, decoration: const InputDecoration(labelText: "Domain Name")),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text("Cancel")),
          ElevatedButton(onPressed: () async {
            final domain = domainController.text.trim();
            if (domain.isNotEmpty) {
              await context.read<FirestoreService>().updateArrayField(widget.documentId, 'domains', domain, add: true);
              if(mounted) Navigator.of(ctx).pop();
              refreshData();
            }
          }, child: const Text("Add")),
        ],
      ),
    );
  }

  void _showAddLocationDialog() {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final imageController = TextEditingController();
    final mapController = MapController();
    LatLng? selectedPoint;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (stfContext, setDialogState) => AlertDialog(
          title: const Text("Add New Location"),
          content: SizedBox(
            width: double.maxFinite,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(controller: nameController, decoration: const InputDecoration(labelText: "Location Name"), validator: Validators.isNotEmpty),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 250,
                      child: FlutterMap(
                        mapController: mapController,
                        options: MapOptions(
                          initialCenter: const LatLng(33.8938, 35.5018),
                          initialZoom: 8,
                          onTap: (_, point) => setDialogState(() => selectedPoint = point),
                        ),
                        children: [
                          TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'),
                          if (selectedPoint != null) MarkerLayer(markers: [Marker(point: selectedPoint!, child: const Icon(Icons.location_pin, color: Colors.red))]),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(selectedPoint == null ? "Tap map to select a point" : "Location Selected!"),
                    const SizedBox(height: 16),
                    TextFormField(controller: imageController, decoration: const InputDecoration(labelText: "Image URL (Optional)"), validator: Validators.isValidUrl),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: selectedPoint == null ? null : () async {
                if (formKey.currentState?.validate() ?? false) {
                  final newLocation = {
                    'name': nameController.text.trim(),
                    'latitude': selectedPoint!.latitude,
                    'longitude': selectedPoint!.longitude,
                    'imageUrl': imageController.text.trim(),
                  };
                  await context.read<FirestoreService>().addCompanyLocation(widget.documentId, newLocation);
                  if(mounted) Navigator.pop(dialogContext);
                  refreshData();
                }
              },
              child: const Text("Add Location"),
            ),
          ],
        ),
      ),
    );
  }
}

// A simple placeholder for the stats widget
class _StatItem extends StatelessWidget {
  final String title;
  final int value;
  const _StatItem({required this.title, required this.value});

  
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value.toString(), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        // <<< FIX: Changed hardcoded red color to use the theme's secondary text color >>>
        Text(title, style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)),
      ],
    );
  }
}