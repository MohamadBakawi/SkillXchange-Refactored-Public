// file: lib/features/profile_creation/ui/personal_info_screen.dart

import 'package:flutter/material.dart';

import 'package:provider/provider.dart';
import 'package:workxchange/core/providers/auth_notifier.dart';
import 'package:workxchange/core/services/firestore_service.dart';
import 'package:workxchange/core/utils/ui_helper.dart';
import 'package:workxchange/core/utils/validators.dart';

class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({super.key});

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  // Location would be handled by a map picker widget or a text field
  final _locationController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _saveAndContinue() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isLoading = true);
    try {
      final userId = context.read<AuthNotifier>().user?.uid;
      if (userId == null) throw Exception("User not authenticated.");

      final dataToUpdate = {
        'phoneNb': _phoneController.text.trim(),
        'locationString': _locationController.text.trim(), // Storing location as a string
        // TODO: Add a GeoPoint for the location if you have a map picker
      };

      await context.read<FirestoreService>().updateUser(userId, dataToUpdate);
      
      if (mounted) {
        // TODO: Navigate to the next step in the profile creation flow
        // context.go('/profile-creation/step2');
        UIHelper.showSuccessSnackbar(context, "Personal info saved!");
      }
    } catch (e) {
      if (mounted) {
        UIHelper.showErrorSnackbar(context, "Failed to save info: $e");
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Personal Information (1/3)")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text("Tell us about yourself", style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 24),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(labelText: 'Phone Number', border: OutlineInputBorder()),
                keyboardType: TextInputType.phone,
                validator: (val) => Validators.isNotEmpty(val, fieldName: 'Phone Number'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(labelText: 'City, Country', border: OutlineInputBorder()),
                validator: (val) => Validators.isNotEmpty(val, fieldName: 'Location'),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _isLoading ? null : _saveAndContinue,
                child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("Save & Continue"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}