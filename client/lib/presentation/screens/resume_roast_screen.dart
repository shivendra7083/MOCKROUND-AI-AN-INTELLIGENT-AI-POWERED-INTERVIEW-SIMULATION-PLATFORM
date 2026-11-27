import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_theme.dart';
import '../../data/services/api_service.dart';
import '../../data/services/file_picker_service.dart';

class ResumeRoastScreen extends StatefulWidget {
  const ResumeRoastScreen({super.key});

  @override
  State<ResumeRoastScreen> createState() => _ResumeRoastScreenState();
}

class _ResumeRoastScreenState extends State<ResumeRoastScreen> {
  bool _isLoading = false;
  Map<String, dynamic>? _roastResult;
  String? _error;
  String? _selectedFileName;
  List<int>? _selectedFileBytes;

  Future<void> _pickAndRoast() async {
    final picker = FilePickerService();
    final file = await picker.pickPDF();
    
    if (file == null) return;
    
    final bytes = picker.getFileBytes(file);
    if (bytes == null) {
      setState(() => _error = 'Could not read file');
      return;
    }

    setState(() {
      _selectedFileName = file.name;
      _selectedFileBytes = bytes;
      _isLoading = true;
      _error = null;
      _roastResult = null;
    });

    final response = await ApiService().roastResume(
      resumeBytes: bytes,
      resumeFileName: file.name,
    );

    setState(() {
      _isLoading = false;
      if (response.isSuccess) {
        _roastResult = response.data;
      } else {
        _error = response.error ?? 'Failed to roast resume';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🔥', style: TextStyle(fontSize: 24)),
            const SizedBox(width: 8),
            const Text(
              'Resume Roast',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Upload Section
              _buildUploadSection(),
              
              const SizedBox(height: 24),
              
              // Loading State
              if (_isLoading) _buildLoadingState(),
              
              // Error State
              if (_error != null) _buildErrorState(),
              
              // Result Section
              if (_roastResult != null) _buildRoastResult(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUploadSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFEF4444).withAlpha(20),
            const Color(0xFFF97316).withAlpha(15),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFEF4444).withAlpha(50)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.local_fire_department_rounded,
            size: 48,
            color: Color(0xFFEF4444),
          ),
          const SizedBox(height: 16),
          Text(
            'Get Your Resume Roasted',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Our brutal AI hiring manager will tear apart your resume and give you honest feedback.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          if (_selectedFileName != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.description, color: Color(0xFFEF4444), size: 20),
                  const SizedBox(width: 8),
                  Text(
                    _selectedFileName!,
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _pickAndRoast,
              icon: const Icon(Icons.upload_file),
              label: Text(_selectedFileName == null ? 'Upload Resume' : 'Roast Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: 0.1, end: 0);
  }

  Widget _buildLoadingState() {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          const CircularProgressIndicator(color: Color(0xFFEF4444)),
          const SizedBox(height: 24),
          Text(
            '🔥 Preparing your roast...',
            style: TextStyle(
              fontSize: 16,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Our AI hiring manager is reading your resume with disgust.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.error.withAlpha(20),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.error.withAlpha(50)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: AppColors.error),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _error!,
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoastResult() {
    final roastScore = _roastResult!['roastScore'] ?? 0;
    final savageTitle = _roastResult!['savageTitle'] ?? 'No Title';
    final roasts = List<String>.from(_roastResult!['roasts'] ?? []);
    final advice = List<String>.from(_roastResult!['actualAdvice'] ?? []);
    final verdict = _roastResult!['verdict'] ?? '';

    return Column(
      children: [
        // Score Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _getScoreColor(roastScore).withAlpha(30),
                _getScoreColor(roastScore).withAlpha(15),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _getScoreColor(roastScore).withAlpha(60)),
          ),
          child: Column(
            children: [
              Text(
                '$roastScore',
                style: TextStyle(
                  fontSize: 64,
                  fontWeight: FontWeight.bold,
                  color: _getScoreColor(roastScore),
                ),
              ),
              Text(
                'ROAST SCORE',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '"$savageTitle"',
                  style: const TextStyle(
                    color: Colors.white,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 200.ms).scale(begin: const Offset(0.9, 0.9)),

        const SizedBox(height: 24),

        // Roasts Section
        _buildSection(
          title: '🔥 The Roast',
          items: roasts,
          color: const Color(0xFFEF4444),
        ).animate().fadeIn(delay: 400.ms).slideX(begin: 0.1),

        const SizedBox(height: 20),

        // Advice Section
        _buildSection(
          title: '💡 Actually Helpful Tips',
          items: advice,
          color: const Color(0xFF10B981),
        ).animate().fadeIn(delay: 600.ms).slideX(begin: -0.1),

        const SizedBox(height: 20),

        // Verdict
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Text(
                '⚖️ FINAL VERDICT',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                verdict,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  fontStyle: FontStyle.italic,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 800.ms),

        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildSection({
    required String title,
    required List<String> items,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withAlpha(10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 16),
          ...items.map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.arrow_right, color: color, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Color _getScoreColor(int score) {
    if (score >= 70) return const Color(0xFF10B981);
    if (score >= 50) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }
}
