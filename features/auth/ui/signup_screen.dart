// file: lib/features/auth/ui/signup_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:workxchange/core/providers/auth_notifier.dart';
import 'package:workxchange/core/services/firestore_service.dart';
import 'package:workxchange/core/utils/ui_helper.dart';
import 'package:workxchange/core/utils/validators.dart';


/// The screen where new users can create an account.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  // A key to manage the state and validation of the Form widget.
  final _formKey = GlobalKey<FormState>();

  // Controllers to manage the text input from the user.
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // A flag to manage the loading state and provide visual feedback to the user.
  bool _isLoading = false;

  @override
  void dispose() {
    // Clean up the controllers when the widget is removed from the widget tree.
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Handles the entire signup process.
  Future<void> _signup() async {
    // 1. Validate the form fields using the rules defined in the Validators class.
    if (!(_formKey.currentState?.validate() ?? false)) {
      UIHelper.showWarningSnackbar(context, "Please correct the errors in the form.");
      return;
    }

    // 2. Set the loading state to true to show a progress indicator and disable the button.
    setState(() => _isLoading = true);

    try {
      // 3. Use the AuthNotifier to create the user in Firebase Authentication.
      // `context.read` is used to call a method on the provider.
      final authNotifier = context.read<AuthNotifier>();
      final userCredential = await authNotifier.signUp(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );

      // 4. If the user was created successfully in Firebase Auth...
      if (userCredential.user != null) {
        // 5. Use FirestoreService to create the user's corresponding document in the database.
        final firestoreService = context.read<FirestoreService>();
        await firestoreService.createUserDocument(
          uid: userCredential.user!.uid,
          email: userCredential.user!.email!,
          name: _nameController.text.trim(),
        );

        // 6. Send a verification email to the new user.
        await userCredential.user!.sendEmailVerification();

        if (mounted) {
          UIHelper.showSuccessSnackbar(context, "Signup successful! A verification email has been sent.");
          // 7. Navigate to the next step (e.g., the start of the profile creation flow).
          // GoRouter will handle the navigation.
          context.go('/profile-creation/step1');
        }
      }
    } catch (e) {
      // If any error occurs during the process, show it to the user.
      if (mounted) {
        // Format the Firebase error message to be more user-friendly.
        final errorMessage = e.toString().split('] ').last;
        UIHelper.showErrorSnackbar(context, "Signup failed: $errorMessage");
      }
    } finally {
      // 8. Always turn off the loading state, whether the process succeeded or failed.
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // --- Header ---
                Image.asset('assets/images/skill4.jpg', height: 100, fit: BoxFit.contain),
                const SizedBox(height: 24),
                Text(
                  'Create Your Account',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                // --- Form Fields ---
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => Validators.isNotEmpty(value, fieldName: 'Full Name'),
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.isValidEmail,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    prefixIcon: Icon(Icons.lock_outline),
                    border: OutlineInputBorder(),
                  ),
                  obscureText: true,
                  validator: (value) => Validators.isMinLength(value, 6, fieldName: 'Password'),
                ),
                const SizedBox(height: 24),

                // --- Action Buttons ---
                ElevatedButton(
                  onPressed: _isLoading ? null : _signup,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 3,
                          ),
                        )
                      : const Text('Sign Up'),
                ),
                const SizedBox(height: 16),
                
                TextButton(
                  onPressed: _isLoading ? null : () => context.go('/login'),
                  child: const Text("Already have an account? Login"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}