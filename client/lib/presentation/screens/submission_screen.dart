import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/responsive_helper.dart';
import '../state/interview_provider.dart';

/// Submission Screen - Enhanced with animations and modern design
class SubmissionScreen extends StatefulWidget {
  const SubmissionScreen({super.key});

  @override
  State<SubmissionScreen> createState() => _SubmissionScreenState();
}

class _SubmissionScreenState extends State<SubmissionScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InterviewProvider>();
    final attempted = provider.attemptedCount;
    final skipped = provider.skippedCount;
    final total = provider.questions.length;
    final completionRate = (attempted / total * 100).toInt();
    final isDesktop = ResponsiveHelper.isDesktop(context);
    final horizontalPadding = ResponsiveHelper.getHorizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.arrow_back, size: 20),
          ),
          onPressed: provider.goBackToReview,
        ),
        title: const Text(AppStrings.reviewTitle),
        centerTitle: true,
      ),
      body: SafeArea(
        child: CenteredContent(
          maxWidth: isDesktop ? 700 : double.infinity,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20),
            child: Column(
              children: [
                Expanded(
                  child: ScaleTransition(
                    scale: _scaleAnimation,
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: _buildMainCard(provider, attempted, skipped, total, completionRate),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _buildBottomButtons(provider),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMainCard(
    InterviewProvider provider,
    int attempted,
    int skipped,
    int total,
    int completionRate,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface, // Changed from Colors.white
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border.withAlpha(50)), // Added subtle border
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(40), // Darker shadow
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            // Animated completion circle
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: completionRate / 100),
              duration: const Duration(milliseconds: 1200),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 140,
                      height: 140,
                      child: CircularProgressIndicator(
                        value: value,
                        strokeWidth: 12,
                        backgroundColor: AppColors.surfaceVariant,
                        valueColor: AlwaysStoppedAnimation(
                          completionRate == 100
                              ? const Color(0xFF10B981)
                              : AppColors.primary,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TweenAnimationBuilder<int>(
                          tween: IntTween(begin: 0, end: completionRate),
                          duration: const Duration(milliseconds: 1200),
                          builder: (context, value, child) {
                            return Text(
                              '$value%',
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: completionRate == 100
                                    ? const Color(0xFF10B981)
                                    : AppColors.primary,
                              ),
                            );
                          },
                        ),
                        Text(
                          'Complete',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 32),
            
            // Title and subtitle
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: completionRate == 100
                    ? const Color(0xFF10B981).withAlpha(20)
                    : AppColors.warning.withAlpha(15),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: completionRate == 100
                      ? const Color(0xFF10B981).withAlpha(50)
                      : AppColors.warning.withAlpha(50),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    completionRate == 100
                        ? Icons.check_circle_rounded
                        : Icons.hourglass_bottom_rounded,
                    color: completionRate == 100
                        ? const Color(0xFF10B981)
                        : AppColors.warning,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    completionRate == 100 ? 'All Questions Answered!' : 'Some Questions Skipped',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: completionRate == 100
                          ? const Color(0xFF10B981)
                          : AppColors.warning,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            Text(
              'Ready to Submit?',
              style: AppTextStyles.headlineMedium.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.white, // Explicit white for dark bg
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.submissionWarning,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            
            // Stats row
            Row(
              children: [
                Expanded(
                  child: _AnimatedStatCard(
                    icon: Icons.check_circle_outline,
                    label: 'Answered',
                    value: '$attempted',
                    color: const Color(0xFF10B981),
                    delay: 200,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _AnimatedStatCard(
                    icon: Icons.skip_next_rounded,
                    label: 'Skipped',
                    value: '$skipped',
                    color: skipped > 0 ? AppColors.warning : AppColors.textSecondary,
                    delay: 300,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _AnimatedStatCard(
                    icon: Icons.quiz_outlined,
                    label: 'Total',
                    value: '$total',
                    color: AppColors.primary,
                    delay: 400,
                  ),
                ),
              ],
            ),
            
            // Skipped questions chips
            if (skipped > 0) ...[
              const SizedBox(height: 28),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.warning.withAlpha(10),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.warning.withAlpha(30)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: AppColors.warning,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Tap to Answer',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: provider.questions.asMap().entries.where((entry) {
                        return !provider.isQuestionAnswered(entry.value.questionId);
                      }).map((entry) {
                        return TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.0, end: 1.0),
                          duration: Duration(milliseconds: 400 + entry.key * 50),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, child) {
                            return Transform.scale(
                              scale: value,
                              child: child,
                            );
                          },
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => provider.goToQuestion(entry.key),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariant, // Changed from white
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.warning.withAlpha(60)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Q${entry.key + 1}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.warning,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.arrow_forward,
                                      color: AppColors.warning,
                                      size: 14,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBottomButtons(InterviewProvider provider) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Row(
        children: [
          // Go back button
          Expanded(
            child: SizedBox(
              height: 56,
              child: OutlinedButton.icon(
                onPressed: provider.goBackToReview,
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text(AppStrings.goBack),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Submit button
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 56,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.accent],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withAlpha(50),
                      blurRadius: 15,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: provider.submitForEvaluation,
                    borderRadius: BorderRadius.circular(14),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.send_rounded,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            AppStrings.submitForEvaluation,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated stat card
class _AnimatedStatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final int delay;

  const _AnimatedStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 600 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, animValue, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - animValue)),
          child: Opacity(
            opacity: animValue,
            child: child,
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withAlpha(15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withAlpha(40)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
