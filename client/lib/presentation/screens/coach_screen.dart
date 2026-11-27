import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../state/coach_provider.dart';
import '../../data/models/coaching_model.dart';
import 'package:flutter_animate/flutter_animate.dart';

class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key});

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CoachProvider>().loadCoachData();
    });
  }

  @override
  Widget build(BuildContext context) {
    final coachProvider = context.watch<CoachProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Daily English Coach', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _buildBody(coachProvider),
    );
  }

  Widget _buildBody(CoachProvider provider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Coach Personality', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: CoachPersonality.values.map((p) {
                final isSelected = provider.personality == p;
                return GestureDetector(
                  onTap: () => provider.setPersonality(p),
                  child: Container(
                    margin: const EdgeInsets.only(right: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: isSelected ? AppColors.primary : AppColors.border),
                    ),
                    child: Text(
                      p.displayName,
                      style: TextStyle(
                         color: isSelected ? Colors.white : AppColors.textSecondary,
                         fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 60),
          Center(
            child: GestureDetector(
              onTap: () async {
                 if (provider.state == CoachState.idle || provider.state == CoachState.result || provider.state == CoachState.error) {
                    await provider.startSession('Candidate');
                 } else if (provider.state == CoachState.active) {
                    await provider.endSession();
                 }
              },
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: provider.state == CoachState.active 
                      ? [const Color(0xFFFF5252), const Color(0xFFD50000)] 
                      : AppColors.primaryGradient,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (provider.state == CoachState.active ? Colors.red : AppColors.primary).withAlpha(100),
                      blurRadius: 24,
                      spreadRadius: 8,
                    ),
                  ],
                ),
                child: Icon(
                  provider.state == CoachState.active ? Icons.stop_rounded : Icons.mic_rounded,
                  size: 64,
                  color: Colors.white,
                ),
              ).animate(target: provider.state == CoachState.active ? 1 : 0).scale(begin: const Offset(1, 1), end: const Offset(1.05, 1.05), duration: 800.ms, curve: Curves.easeInOut).then().scale(begin: const Offset(1.05, 1.05), end: const Offset(1, 1), duration: 800.ms),
            ),
          ),
          const SizedBox(height: 32),
          Center(
            child: Text(
              _getStatusText(provider.state),
              style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
            ),
          ),
          if (provider.errorMessage != null)
             Padding(
               padding: const EdgeInsets.only(top: 16),
               child: Center(
                 child: Text(provider.errorMessage!, style: const TextStyle(color: Colors.redAccent)),
               ),
             ),
          if (provider.transcript.isNotEmpty) ...[
             const SizedBox(height: 24),
             Container(
               width: double.infinity,
               padding: const EdgeInsets.all(16),
               decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
               child: Text(provider.transcript, style: const TextStyle(color: Colors.white, fontStyle: FontStyle.italic)),
             ),
          ],
          if (provider.lastSession != null && provider.state == CoachState.result) ...[
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
                     children: [
                        const Text('Feedback', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                        Text('Score: ${provider.lastSession!.communicationScore}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                     ]
                  ),
                  const SizedBox(height: 12),
                  Text(provider.lastSession!.feedbackJson['feedback'] ?? '', style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 48),
          const Text('Pending Homework', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 16),
          provider.homeworkList.where((h) => h.status == 'pending').isEmpty
             ? Center(child: Padding(
               padding: const EdgeInsets.all(20.0),
               child: Text('No pending homework. Excellent!', style: TextStyle(color: AppColors.textSecondary)),
             ))
             : Column(
                 children: provider.homeworkList.where((h) => h.status == 'pending').map((hw) {
                   return Container(
                     margin: const EdgeInsets.only(bottom: 8),
                     decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                     ),
                     child: ListTile(
                       leading: const Icon(Icons.assignment_rounded, color: AppColors.primary),
                       title: Text(hw.taskDescription, style: const TextStyle(color: Colors.white, fontSize: 14)),
                       trailing: IconButton(
                         icon: const Icon(Icons.check_circle_outline_rounded, color: Colors.green),
                         onPressed: () => provider.completeHomework(hw.id),
                       ),
                     ),
                   );
                 }).toList(),
               ),
        ],
      ),
    );
  }

  String _getStatusText(CoachState state) {
    switch (state) {
       case CoachState.idle: return 'Tap microphone to start session';
       case CoachState.loading: return 'Connecting to AI Coach...';
       case CoachState.active: return 'Listening... Tap to end';
       case CoachState.evaluating: return 'Evaluating your speech...';
       case CoachState.result: return 'Session Complete. See feedback.';
       case CoachState.error: return 'Error occurred. Tap to try again.';
    }
  }
}
