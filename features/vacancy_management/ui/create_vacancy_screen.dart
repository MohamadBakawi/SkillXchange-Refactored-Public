// file: lib/features/vacancy_management/ui/create_vacancy_screen.dart

import 'dart:convert' show json;


import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';
import 'package:workxchange/core/models/job_model.dart';
import 'package:workxchange/core/providers/auth_notifier.dart';
import 'package:workxchange/core/services/ai_service.dart';
import 'package:workxchange/core/services/firestore_service.dart';
import 'package:workxchange/core/utils/ui_helper.dart';
import 'package:workxchange/core/utils/validators.dart';
// Note: You would need to ensure you have a MapScreen that can return a LatLng object.
import 'package:workxchange/features/job_discovery/ui/screens/job_map_screen.dart'; // Make sure this import is correct

class CreateVacancyScreen extends StatefulWidget {
  const CreateVacancyScreen({super.key});

  @override
  State<CreateVacancyScreen> createState() => _CreateVacancyScreenState();
}

class _CreateVacancyScreenState extends State<CreateVacancyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pageController = PageController();
  int _currentPage = 0;
  bool _isProcessing = false;

  // --- Page 1 Controllers ---
  final _jobTitleController = TextEditingController();
  final _jobDescriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _applicationDeadlineController = TextEditingController();
  final _postImgController = TextEditingController();
  String? _selectedEmploymentType;
  String? _selectedExperienceLevel;
  LatLng? _selectedLocation;
  
  // --- Page 2 Controllers ---
  final _minSalaryController = TextEditingController();
  final _teamSizeController = TextEditingController();
  String? _selectedEducationalRequirement;
  String? _selectedPaymentType;
  
  // Multi-input field data
  List<String> _responsibilities = [];
  List<String> _benefits = [];
  List<String> _skills = [];
  List<String> _requirements = [];

  // Post Type
  String _selectedPostType = 'Job';

  // AI & Speech
  final _aiPromptController = TextEditingController();
  late final AudioRecorder _audioRecorder;
  final ValueNotifier<bool> _isListeningNotifier = ValueNotifier(false);
  final ValueNotifier<bool> _isTranscribingNotifier = ValueNotifier(false);

  // --- Dropdown Options ---
  final List<String> _employmentTypes = ['One time', 'Contract', 'Part time', 'Full time'];
  final List<String> _experienceLevels = List.generate(11, (index) => '$index ${index == 1 ? "year" : "years"}');
  final List<String> _educationalRequirements = ['None', 'Trades', "Bachelor's", 'Masters', 'Ph.d'];
  final List<String> _paymentTypes = ['Upfront', 'Upon Completion'];

  @override
  void initState() {
    super.initState();
    _audioRecorder = AudioRecorder();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _jobTitleController.dispose();
    _jobDescriptionController.dispose();
    _locationController.dispose();
    _applicationDeadlineController.dispose();
    _postImgController.dispose();
    _minSalaryController.dispose();
    _teamSizeController.dispose();
    _aiPromptController.dispose();
    _audioRecorder.dispose();
    _isListeningNotifier.dispose();
    _isTranscribingNotifier.dispose();
    super.dispose();
  }

  // --- AI & SPEECH-TO-TEXT LOGIC ---

  Future<void> _showAIPromptDialog() async {
    _aiPromptController.clear();
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Generate with AI'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Describe the ${_selectedPostType.toLowerCase()} you want to create.'),
                const SizedBox(height: 16),
                ValueListenableBuilder<bool>(
                  valueListenable: _isListeningNotifier,
                  builder: (context, isListening, child) {
                    return TextField(
                      controller: _aiPromptController,
                      minLines: 4,
                      maxLines: 8,
                      decoration: InputDecoration(
                        hintText: isListening ? 'Listening...' : 'e.g., "A senior Flutter developer..."',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(isListening ? Icons.mic_off : Icons.mic, color: isListening ? Colors.red : Theme.of(context).primaryColor),
                          onPressed: isListening ? _stopRecordingAndTranscribe : _startRecording,
                        ),
                      ),
                    );
                  },
                ),
                ValueListenableBuilder(
                  valueListenable: _isTranscribingNotifier,
                  builder: (context, isTranscribing, child) {
                    return isTranscribing ? const Padding(padding: EdgeInsets.all(8.0), child: LinearProgressIndicator()) : const SizedBox.shrink();
                  },
                )
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await _processTextWithAI(_aiPromptController.text);
              },
              child: const Text('Generate'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _startRecording() async {
    if (!await _audioRecorder.hasPermission()) {
      UIHelper.showErrorSnackbar(context, "Microphone permission is required.");
      return;
    }
    try {
      final tempDir = await getTemporaryDirectory();
      final path = '${tempDir.path}/recording.m4a';
      await _audioRecorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
      _isListeningNotifier.value = true;
    } catch (e) {
      UIHelper.showErrorSnackbar(context, "Failed to start recording: $e");
    }
  }

  Future<void> _stopRecordingAndTranscribe() async {
    try {
      final path = await _audioRecorder.stop();
      _isListeningNotifier.value = false;
      if (path != null) {
        _isTranscribingNotifier.value = true;
        final fileBytes = await File(path).readAsBytes();
        final transcript = await context.read<AIService>().transcribeAudio(fileBytes);
        _aiPromptController.text = transcript;
        _isTranscribingNotifier.value = false;
      }
    } catch (e) {
      UIHelper.showErrorSnackbar(context, "Failed to transcribe audio: $e");
      _isListeningNotifier.value = false;
      _isTranscribingNotifier.value = false;
    }
  }

  Future<void> _processTextWithAI(String query) async {
    if (query.isEmpty) return;
    setState(() => _isProcessing = true);
    try {
      final filters = await context.read<AIService>().getFiltersFromQuery(query, false);
      _populateFormFromAI(filters);
      UIHelper.showSuccessSnackbar(context, "Form populated by AI!");
    } catch (e) {
      UIHelper.showErrorSnackbar(context, e.toString());
    } finally {
      if(mounted) setState(() => _isProcessing = false);
    }
  }

  void _populateFormFromAI(Map<String, dynamic> data) {
    setState(() {
      _jobTitleController.text = data['jobTitle'] ?? _jobTitleController.text;
      _jobDescriptionController.text = data['description'] ?? _jobDescriptionController.text;
      _minSalaryController.text = (data['fromRate']?.toString()) ?? _minSalaryController.text;
      _applicationDeadlineController.text = data['deadline'] ?? _applicationDeadlineController.text;
      _teamSizeController.text = data['teamsize']?.toString() ?? _teamSizeController.text;

      _selectedEmploymentType = _findClosestMatch(data['employmentType'], _employmentTypes) ?? _selectedEmploymentType;
      _selectedExperienceLevel = _findClosestMatch(data['experience'], _experienceLevels) ?? _selectedExperienceLevel;
      _selectedEducationalRequirement = _findClosestMatch(data['eduReq'], _educationalRequirements) ?? _selectedEducationalRequirement;

      _responsibilities = List<String>.from(data['responsibilities'] ?? _responsibilities);
      _benefits = List<String>.from(data['benefits'] ?? _benefits);
      _skills = List<String>.from(data['skills'] ?? _skills);
      _requirements = List<String>.from(data['requirements'] ?? _requirements);
    });
  }

  String? _findClosestMatch(dynamic aiValue, List<String> options) {
    if (aiValue == null || aiValue is! String || aiValue.isEmpty) return null;
    String lowerAiValue = aiValue.toLowerCase().trim();
    for (String option in options) {
      if (option.toLowerCase() == lowerAiValue) return option;
    }
    return null;
  }

  // --- FORM SUBMISSION ---

  Future<void> _submitVacancy() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      UIHelper.showErrorSnackbar(context, "Please correct the errors on all pages.");
      if (_currentPage == 1 && (_jobTitleController.text.trim().isEmpty || _selectedLocation == null)) {
          _pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.ease);
      }
      return;
    }
    
    final confirmed = await UIHelper.showConfirmationDialog(
        context,
        title: "Confirm Post",
        content: "Are you sure you want to post this ${_selectedPostType.toLowerCase()}? Please agree to our terms of service.",
        confirmText: "Accept & Post"
    );

    if (!confirmed || !mounted) return;

    setState(() => _isProcessing = true);
    
    try {
      final userId = context.read<AuthNotifier>().user!.uid;
      final user = await context.read<FirestoreService>().getUser(userId);
      if (user == null) throw Exception("User profile not found.");

      final stats = await context.read<FirestoreService>().getUserStats(userId);
      if (_selectedPostType == 'Job' && (stats['created'] ?? 0) >= 5) {
          throw Exception("You have reached the maximum of 5 active job postings.");
      }
      if (user.usrHistory.length >= 2) {
          throw Exception("You cannot post while having 2 or more accepted jobs.");
      }

      final newJob = JobModel(
        id: '',
        title: _jobTitleController.text.trim(),
        description: _jobDescriptionController.text.trim(),
        posterUID: userId,
        companyName: user.name,
        companyLogoUrl: user.userImgUrl,
        location: GeoPoint(_selectedLocation!.latitude, _selectedLocation!.longitude),
        salary: int.tryParse(_minSalaryController.text.trim()) ?? 0,
        experience: _selectedExperienceLevel ?? 'N/A',
        jobType: _selectedEmploymentType ?? 'N/A',
        level: 'N/A',
        educationalRequirements: _selectedEducationalRequirement ?? 'N/A',
        applicationDeadline: _applicationDeadlineController.text.trim(),
        paymentType: _selectedPaymentType!,
        teamSize: int.tryParse(_teamSizeController.text.trim()) ?? 0,
        skills: _skills,
        responsibilities: _responsibilities,
        requirements: _requirements,
        benefits: _benefits,
        reportingManager: [user.name],
        createdAt: Timestamp.now(),
        sourceCollection: _selectedPostType == 'Job' ? 'Job Postings' : 'Internships',
      );

      await context.read<FirestoreService>().createJob(newJob);

      if (mounted) {
        UIHelper.showSuccessSnackbar(context, "Vacancy posted successfully!");
        if (context.canPop()) {
            context.pop();
        }
      }
    } catch (e) {
      if (mounted) UIHelper.showErrorSnackbar(context, "Failed to post: ${e.toString().replaceFirst("Exception: ", "")}");
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  // --- UI BUILDERS ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Create $_selectedPostType (${_currentPage + 1}/2)'),
        leading: IconButton(
          icon: Icon(_currentPage == 0 ? Icons.close : Icons.arrow_back),
          onPressed: _isProcessing ? null : () {
            if (_currentPage > 0) {
              _pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.ease);
            } else {
              if (context.canPop()) {
                  context.pop();
              }
            }
          },
        ),
        actions: [
          IconButton(
            icon: _isProcessing ? const SizedBox(width:20, height:20, child: CircularProgressIndicator(color: Colors.white)) : const Icon(Icons.auto_awesome),
            tooltip: "AI Assist",
            onPressed: _isProcessing ? null : _showAIPromptDialog,
          )
        ],
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            _buildPostTypeToggle(),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (page) => setState(() => _currentPage = page),
                children: [_buildPageOne(), _buildPageTwo()],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomButton(),
    );
  }

  Widget _buildPostTypeToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'Job', label: Text('Job')),
          ButtonSegment(value: 'Internship', label: Text('Internship')),
        ],
        selected: {_selectedPostType},
        onSelectionChanged: (newSelection) {
          if(!_isProcessing) {
            setState(() => _selectedPostType = newSelection.first);
          }
        },
      ),
    );
  }

  Widget _buildPageOne() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      children: [
        _buildSectionTitle('Basic Information'),
        TextFormField(
          controller: _jobTitleController,
          decoration: const InputDecoration(labelText: "Job Title*"),
          validator: (val) => Validators.isNotEmpty(val, fieldName: "Job Title"),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _jobDescriptionController,
          decoration: const InputDecoration(labelText: "Description", border: OutlineInputBorder()),
          maxLines: 4,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _locationController,
          decoration: const InputDecoration(labelText: "Location*", suffixIcon: Icon(Icons.map_outlined), border: OutlineInputBorder()),
          readOnly: true,
// In CreateVacancyScreen -> _buildPageOne()
onTap: () async {
  // Pass the mode to the constructor
  final LatLng? result = await Navigator.push(
    context,
    MaterialPageRoute(builder: (context) => const JobMapScreen(mode: MapMode.select)),
  );

  if (result != null && mounted) {
    setState(() {
      _selectedLocation = result;
      _locationController.text = 'Lat: ${result.latitude.toStringAsFixed(4)}, Lng: ${result.longitude.toStringAsFixed(4)}';
    });
  }
},
          validator: (_) => _selectedLocation == null ? 'Please select a location' : null,
        ),
        const SizedBox(height: 16),
        _buildDropdown(_selectedEmploymentType, _employmentTypes, 'Employment Type', (val) => setState(() => _selectedEmploymentType = val)),
        const SizedBox(height: 16),
        _buildDropdown(_selectedExperienceLevel, _experienceLevels, 'Experience Level', (val) => setState(() => _selectedExperienceLevel = val)),
        const SizedBox(height: 16),
        TextFormField(
            controller: _applicationDeadlineController,
            decoration: const InputDecoration(labelText: "Application Deadline", suffixIcon: Icon(Icons.calendar_today), border: OutlineInputBorder()),
            readOnly: true,
            onTap: () async {
              final date = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime.now(), lastDate: DateTime(2030));
              if (date != null) _applicationDeadlineController.text = "${date.day}/${date.month}/${date.year}";
            }
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _postImgController,
          decoration: const InputDecoration(labelText: "Image URL", suffixIcon: Icon(Icons.image_search), border: OutlineInputBorder()),
           onTap: () async {
                final imageUrl = await showSearch<String>(context: context, delegate: ImageSearchDelegate());
                if (imageUrl != null && imageUrl.isNotEmpty) {
                  setState(() => _postImgController.text = imageUrl);
                }
              },
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildPageTwo() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      children: [
        _buildSectionTitle('Details & Requirements'),
         _buildDropdown(_selectedEducationalRequirement, _educationalRequirements, 'Education Level', (val) => setState(() => _selectedEducationalRequirement = val)),
        const SizedBox(height: 16),
        _buildDropdown(_selectedPaymentType, _paymentTypes, 'Payment Type*', (val) => setState(() => _selectedPaymentType = val), isRequired: true),
        const SizedBox(height: 16),
        TextFormField(
          controller: _minSalaryController,
          decoration: InputDecoration(labelText: _selectedPostType == 'Job' ? 'Salary' : 'Stipend', border: const OutlineInputBorder()),
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _teamSizeController,
          decoration: const InputDecoration(labelText: "Team Size", border: OutlineInputBorder()),
          keyboardType: TextInputType.number,
        ),
        _MultiInputField(title: "Skills", items: _skills, onChanged: (items) => setState(() => _skills = items)),
        _MultiInputField(title: "Responsibilities", items: _responsibilities, onChanged: (items) => setState(() => _responsibilities = items)),
        _MultiInputField(title: "Requirements", items: _requirements, onChanged: (items) => setState(() => _requirements = items)),
        _MultiInputField(title: "Benefits", items: _benefits, onChanged: (items) => setState(() => _benefits = items)),
         const SizedBox(height: 24),
      ],
    );
  }
  
  Widget _buildDropdown(String? currentValue, List<String> items, String hint, ValueChanged<String?> onChanged, {bool isRequired = false}) {
    return DropdownButtonFormField<String>(
      value: currentValue,
      hint: Text(hint),
      isExpanded: true,
      decoration: InputDecoration(border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16)),
      items: items.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
      onChanged: onChanged,
      validator: (val) {
        if (isRequired && val == null) return '$hint is required';
        return null;
      },
    );
  }
  
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 16.0, bottom: 8.0),
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    );
  }

  Widget _buildBottomButton() {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, MediaQuery.of(context).padding.bottom + 8),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
        onPressed: _isProcessing ? null : () {
          if (_currentPage == 0) {
            _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.ease);
          } else {
            _submitVacancy();
          }
        },
        child: _isProcessing
            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white))
            : Text(_currentPage == 0 ? 'Next' : 'Submit Vacancy'),
      ),
    );
  }
}


// --- Reusable Multi-Input Field Widget ---
class _MultiInputField extends StatelessWidget {
  final String title;
  final List<String> items;
  final ValueChanged<List<String>> onChanged;

  const _MultiInputField({required this.title, required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final textController = TextEditingController();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8.0,
          runSpacing: 4.0,
          children: items.map((item) => Chip(
            label: Text(item),
            onDeleted: () {
              onChanged(List.from(items)..remove(item));
            },
          )).toList(),
        ),
        TextField(
          controller: textController,
          decoration: InputDecoration(
            hintText: "Type and press enter to add...",
            isDense: true,
          ),
          onSubmitted: (value) {
            final trimmedValue = value.trim();
            if (trimmedValue.isNotEmpty && !items.contains(trimmedValue)) {
              onChanged(List.from(items)..add(trimmedValue));
              textController.clear();
            }
          },
        ),
      ],
    );
  }
}

// --- Image Search Delegate for Unsplash API ---
class ImageSearchDelegate extends SearchDelegate<String> {
  Future<List<String>> fetchImageUrls(String query) async {

    if (apiKey.isEmpty) return [];
    final url = Uri.parse('https://api.unsplash.com/search/photos?query=${Uri.encodeComponent(query)}&per_page=30&client_id=$apiKey');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final results = data['results'] as List?;
        return results?.map((item) => item['urls']?['regular'] as String?).whereType<String>().toList() ?? [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [IconButton(icon: const Icon(Icons.clear), onPressed: () => query = '')];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => close(context, ''));
  }

  @override
  Widget buildResults(BuildContext context) {
    if (query.isEmpty) return const Center(child: Text("Please enter a search term."));
    return FutureBuilder<List<String>>(
      future: fetchImageUrls(query),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
        if (!snapshot.hasData || snapshot.data!.isEmpty) return Center(child: Text('No images found for "$query"'));

        final results = snapshot.data!;
        return GridView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: results.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 8, mainAxisSpacing: 8),
          itemBuilder: (context, index) {
            return GestureDetector(
              onTap: () => close(context, results[index]),
              child: Image.network(results[index], fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) => progress == null ? child : const Center(child: CircularProgressIndicator()),
                errorBuilder: (context, error, stack) => const Icon(Icons.error),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    final suggestions = ['Job posting', 'Office', 'Team', 'Technology', 'Business', 'Computer', 'Design', 'Development', 'Intern', 'Student'];
    final filtered = query.isEmpty ? suggestions : suggestions.where((s) => s.toLowerCase().contains(query.toLowerCase())).toList();
    if (filtered.isEmpty) return const Center(child: Text("No suggestions."));
    return ListView.builder(
      itemCount: filtered.length,
      itemBuilder: (context, index) => ListTile(title: Text(filtered[index]), onTap: () { query = filtered[index]; showResults(context); }),
    );
  }
}