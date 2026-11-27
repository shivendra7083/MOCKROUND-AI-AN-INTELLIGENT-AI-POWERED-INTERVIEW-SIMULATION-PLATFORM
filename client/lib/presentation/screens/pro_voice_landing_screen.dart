import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../data/services/file_picker_service.dart';
import '../../data/services/api_service.dart';
import 'pro_active_interview_screen.dart';

class ProVoiceLandingScreen extends StatefulWidget {
  const ProVoiceLandingScreen({super.key});

  @override
  State<ProVoiceLandingScreen> createState() => _ProVoiceLandingScreenState();
}

class _ProVoiceLandingScreenState extends State<ProVoiceLandingScreen> {
  // Input State
  PickedFile? _resumeFile;
  final TextEditingController _jdController = TextEditingController();
  int _selectedDuration = 15; // Minutes
  String _selectedInterviewer = 'emma'; // emma | john
  String _selectedRound = 'Behavioral'; // Behavioral | Coding | System Design

  bool _isLoading = false;

  final Map<String, Map<String, String>> _interviewers = {
    'emma': {
      'name': 'Dr. Emma',
      'role': 'Senior Technical Recruiter',
      'image': 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=800&h=600&fit=crop&crop=top',
    },
    'john': {
      'name': 'Dr. John',
      'role': 'Principal Engineer',
      'image': 'https://images.unsplash.com/photo-1560250097-0b93528c311a?w=800&h=600&fit=crop&crop=top',
    }
  };

  @override
  void dispose() {
    _jdController.dispose();
    super.dispose();
  }

  Future<void> _pickResume() async {
    final file = await FilePickerService().pickPDF();
    if (file != null) {
      setState(() {
        _resumeFile = file;
      });
    }
  }

  void _startSession() async {
    // If it's a coding round, we strictly need a role or JD
    if (_jdController.text.trim().isEmpty && _resumeFile == null) {
       ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide a Resume or Job Description for context.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
        final api = ApiService();
        final response = await api.startProSession(
           resumeBytes: _resumeFile?.bytes,
           resumeFileName: _resumeFile?.name,
           jobDescription: _jdController.text,
           duration: _selectedDuration
        );

        if (!mounted) return;

        if (response.isSuccess && response.data != null) {
             final baseSystemPrompt = response.data!['systemPrompt'];
             final sessionId = response.data!['sessionId'];
             
             // Inject Interviewer and Round into the prompt
             final enhancedPrompt = _buildFinalPrompt(baseSystemPrompt);

             Navigator.push(context, MaterialPageRoute(builder: (_) => ProActiveInterviewScreen(
               systemPrompt: enhancedPrompt,
               sessionId: sessionId,
               interviewer: _selectedInterviewer,
               roundType: _selectedRound,
             )));
        } else {
             ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(response.error ?? 'Failed to start session')));
        }
    } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
        if (mounted) setState(() => _isLoading = false);
    }
  }

  String _buildFinalPrompt(String basePrompt) {
    final interviewer = _interviewers[_selectedInterviewer]!;
    return '''You are ${interviewer['name']}, a ${interviewer['role']}.
Conduct a structured $_selectedRound interview.

$basePrompt

SPECIFIC INSTRUCTIONS FOR THIS ROUND:
${_selectedRound == 'Coding' ? '- Focus on algorithmic problem solving and code quality.\n- Guide the candidate through a programming challenge.' : ''}
${_selectedRound == 'System Design' ? '- Focus on scalability, high-level architecture, and trade-offs.' : ''}
${_selectedRound == 'Behavioral' ? '- Focus on soft skills, past experiences, and cultural fit.' : ''}

Remember to stay in character as ${interviewer['name']}.''';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Pro Setup',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 32),
              
              _buildSectionTitle('1. Choose Interviewer', Icons.person_rounded),
              const SizedBox(height: 16),
              _buildInterviewerSelector(),

              const SizedBox(height: 32),
              
              _buildSectionTitle('2. Select Round', Icons.layers_rounded),
              const SizedBox(height: 16),
              _buildRoundSelector(),

              const SizedBox(height: 32),
              
              _buildSectionTitle('3. Context (Resume/JD)', Icons.description_rounded),
              const SizedBox(height: 16),
              _buildResumeUpload(),
              const SizedBox(height: 12),
              _buildJobDescriptionInput(),
              
              const SizedBox(height: 32),
              
              _buildSectionTitle('4. Duration', Icons.timer_rounded),
              const SizedBox(height: 16),
              _buildDurationSelector(),
              
              const SizedBox(height: 48),
              
              _buildStartButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pro Realtime Interview',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'AI-powered immersive voice and coding sessions.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: -0.1, end: 0);
  }

  Widget _buildInterviewerSelector() {
    return Row(
      children: _interviewers.entries.map((e) {
        final id = e.key;
        final data = e.value;
        final isSelected = _selectedInterviewer == id;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _selectedInterviewer = id),
            child: AnimatedContainer(
              duration: 300.ms,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary.withOpacity(0.2) : AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.border,
                  width: 2,
                ),
              ),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(data['image']!, height: 80, width: double.infinity, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 10),
                  Text(data['name']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  Text(data['role']!, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 10), textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRoundSelector() {
    final rounds = ['Behavioral', 'Coding', 'System Design'];
    return Wrap(
      spacing: 8,
      children: rounds.map((round) {
        final isSelected = _selectedRound == round;
        return ChoiceChip(
          label: Text(round),
          selected: isSelected,
          onSelected: (val) => setState(() => _selectedRound = round),
          backgroundColor: AppColors.surface,
          selectedColor: AppColors.primary,
          labelStyle: TextStyle(
            color: isSelected ? Colors.white : AppColors.textSecondary,
            fontWeight: FontWeight.bold,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildResumeUpload() {
    bool hasFile = _resumeFile != null;
    return GestureDetector(
      onTap: _pickResume,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: hasFile ? AppColors.primary : AppColors.border),
        ),
        child: Row(
          children: [
            Icon(
              hasFile ? Icons.check_circle_rounded : Icons.cloud_upload_rounded,
              color: hasFile ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                hasFile ? _resumeFile!.name : 'Upload Resume PDF',
                style: TextStyle(color: hasFile ? Colors.white : AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJobDescriptionInput() {
    return TextField(
      controller: _jdController,
      maxLines: 3,
      style: const TextStyle(color: Colors.white, fontSize: 13),
      decoration: InputDecoration(
        hintText: 'Or paste Job Description here...',
        hintStyle: TextStyle(color: Colors.white.withAlpha(100)),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: AppColors.primary)),
      ),
    );
  }

  Widget _buildDurationSelector() {
    return Row(
      children: [15, 30, 45, 60].map((duration) {
        final isSelected = _selectedDuration == duration;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _selectedDuration = duration),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  '${duration}m',
                  style: TextStyle(color: isSelected ? Colors.white : AppColors.textSecondary, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStartButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _startSession,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: _isLoading
            ? const CircularProgressIndicator(color: Colors.white)
            : const Text('Launch Interview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
