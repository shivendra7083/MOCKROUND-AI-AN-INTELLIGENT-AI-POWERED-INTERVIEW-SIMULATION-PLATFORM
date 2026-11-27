import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/responsive_helper.dart';
import '../../data/models/evaluation_model.dart';
import '../state/interview_provider.dart';

/// Result Screen - Shows detailed interview results with animations
class ResultScreen extends StatefulWidget {
  final EvaluationResponse? result;
  
  const ResultScreen({super.key, this.result});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> with TickerProviderStateMixin {
  late AnimationController _scoreController;
  late AnimationController _fadeController;
  late Animation<double> _scoreAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    
    // Score animation - fills up the circular progress
    _scoreController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _scoreAnimation = CurvedAnimation(
      parent: _scoreController,
      curve: Curves.easeOutCubic,
    );
    
    // Fade animation for content
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    
    // Start animations
    Future.delayed(const Duration(milliseconds: 300), () {
      _scoreController.forward();
      _fadeController.forward();
    });
  }

  @override
  void dispose() {
    _scoreController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InterviewProvider>();
    final result = widget.result ?? provider.result;

    if (result == null) {
      return const Scaffold(
        body: Center(child: Text('No results available')),
      );
    }

    final isDesktop = ResponsiveHelper.isDesktop(context);
    final horizontalPadding = ResponsiveHelper.getHorizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.resultTitle),
        automaticallyImplyLeading: widget.result != null,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: CenteredContent(
        maxWidth: isDesktop ? 900 : double.infinity,
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 8),
          children: [
          // Animated Score Card
          AnimatedBuilder(
            animation: _scoreAnimation,
            builder: (context, child) => _buildAnimatedScoreCard(result),
          ),
          const SizedBox(height: 20),
          
          // Summary Card with fade
          FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.2),
                end: Offset.zero,
              ).animate(_fadeAnimation),
              child: Column(
                children: [
                  _buildSummaryCard(result),
                  const SizedBox(height: 16),
                  _buildCoachScoresRow(result),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          
          // Question Results Header
          FadeTransition(
            opacity: _fadeAnimation,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withAlpha(20),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.quiz_outlined, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  AppStrings.questionWiseResults,
                  style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${result.questionWiseEvaluation.length} Questions',
                    style: AppTextStyles.caption,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          
          // Question Cards with staggered animation
          ...result.questionWiseEvaluation.asMap().entries.map((entry) {
            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: Duration(milliseconds: 400 + (entry.key * 100)),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return Transform.translate(
                  offset: Offset(0, 20 * (1 - value)),
                  child: Opacity(
                    opacity: value,
                    child: _buildQuestionCard(entry.key, entry.value),
                  ),
                );
              },
            );
          }),
          
          const SizedBox(height: 20),
          
          // Feedback Sections with animations
          if (result.strengths.isNotEmpty)
            _buildAnimatedFeedbackCard(
              AppStrings.strengths,
              result.strengths,
              Icons.trending_up_rounded,
              const Color(0xFF10B981),
              const Color(0xFFD1FAE5),
            ),
          
          if (result.weaknesses.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildAnimatedFeedbackCard(
              AppStrings.weaknesses,
              result.weaknesses,
              Icons.trending_down_rounded,
              const Color(0xFFF59E0B),
              const Color(0xFFFEF3C7),
            ),
          ],
          
          if (result.tips.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildAnimatedFeedbackCard(
              AppStrings.tips,
              result.tips,
              Icons.lightbulb_rounded,
              const Color(0xFF6366F1),
              const Color(0xFFE0E7FF),
            ),
          ],
          
          if (result.redFlags != null && result.redFlags!.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildAnimatedFeedbackCard(
              'Red Flags',
              result.redFlags!,
              Icons.warning_amber_rounded,
              const Color(0xFFEF4444),
              const Color(0xFFFEE2E2),
            ),
          ],

          if (result.nextPracticeFocus != null && result.nextPracticeFocus!.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildAnimatedFeedbackCard(
              'Next Practice Focus',
              [result.nextPracticeFocus!],
              Icons.track_changes_rounded,
              AppColors.primary,
              AppColors.primary.withAlpha(20),
            ),
          ],
          
          const SizedBox(height: 100),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomBar(provider, result),
    );
  }

  Widget _buildAnimatedScoreCard(EvaluationResponse result) {
    final percentage = result.overallPercentage;
    Color primaryColor;
    Color secondaryColor;
    String badgeText;
    IconData badgeIcon;
    
    if (percentage >= 70) {
      primaryColor = const Color(0xFF10B981);
      secondaryColor = const Color(0xFFD1FAE5);
      badgeText = AppStrings.passed;
      badgeIcon = Icons.emoji_events_rounded;
    } else if (percentage >= 50) {
      primaryColor = const Color(0xFFF59E0B);
      secondaryColor = const Color(0xFFFEF3C7);
      badgeText = AppStrings.borderline;
      badgeIcon = Icons.hourglass_bottom_rounded;
    } else {
      primaryColor = const Color(0xFFEF4444);
      secondaryColor = const Color(0xFFFEE2E2);
      badgeText = AppStrings.failed;
      badgeIcon = Icons.refresh_rounded;
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            secondaryColor,
            secondaryColor.withAlpha(120),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withAlpha(30),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            // Animated circular score
            SizedBox(
              width: 160,
              height: 160,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Background circle
                  Container(
                    width: 160,
                    height: 160,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withAlpha(180),
                    ),
                  ),
                  // Custom animated progress
                  CustomPaint(
                    size: const Size(160, 160),
                    painter: _AnimatedCircularProgressPainter(
                      progress: (_scoreAnimation.value * percentage) / 100,
                      color: primaryColor,
                      strokeWidth: 12,
                    ),
                  ),
                  // Score text
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TweenAnimationBuilder<int>(
                        tween: IntTween(begin: 0, end: percentage.toInt()),
                        duration: const Duration(milliseconds: 1500),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) {
                          return Text(
                            '$value%',
                            style: TextStyle(
                              fontSize: 42,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          );
                        },
                      ),
                      Text(
                        AppStrings.overallScore,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            
            // Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: primaryColor.withAlpha(60),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(badgeIcon, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    badgeText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Stats row
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildStatPill(
                  '${result.attemptedCount}',
                  'Answered',
                  const Color(0xFF10B981),
                ),
                const SizedBox(width: 12),
                _buildStatPill(
                  '${result.skippedCount}',
                  'Skipped',
                  const Color(0xFFF59E0B),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatPill(String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(50)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 16,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(EvaluationResponse result) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary.withAlpha(15),
            AppColors.accent.withAlpha(10),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withAlpha(30)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withAlpha(20),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.psychology_rounded,
                color: AppColors.primary,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                result.summary,
                style: AppTextStyles.bodyMedium.copyWith(
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoachScoresRow(EvaluationResponse result) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: _buildCoachScoreCard('Clarity', result.clarityScore ?? 0, Icons.chat_bubble_outline)),
        const SizedBox(width: 8),
        Expanded(child: _buildCoachScoreCard('Confidence', result.confidenceScore ?? 0, Icons.moving_rounded)),
        const SizedBox(width: 8),
        Expanded(child: _buildCoachScoreCard('Structure', result.structureScore ?? 0, Icons.account_tree_outlined)),
        const SizedBox(width: 8),
        Expanded(child: _buildCoachScoreCard('Professional', result.professionalismScore ?? 0, Icons.work_outline)),
      ],
    );
  }

  Widget _buildCoachScoreCard(String label, int score, IconData icon) {
    Color getScoreColor(int s) {
      if (s >= 80) return const Color(0xFF10B981);
      if (s >= 60) return const Color(0xFFF59E0B);
      return const Color(0xFFEF4444);
    }
    final color = getScoreColor(score);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 8),
          Text(
            '$score',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(int index, QuestionEvaluation evaluation) {
    final rating = evaluation.rating;
    Color ratingColor;
    Color bgColor;
    
    if (rating >= 7) {
      ratingColor = const Color(0xFF10B981);
      bgColor = const Color(0xFFD1FAE5);
    } else if (rating >= 4) {
      ratingColor = const Color(0xFFF59E0B);
      bgColor = const Color(0xFFFEF3C7);
    } else {
      ratingColor = const Color(0xFFEF4444);
      bgColor = const Color(0xFFFEE2E2);
    }

    final isSkipped = evaluation.userAnswer == 'N/A' || evaluation.userAnswer.isEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(25),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          childrenPadding: EdgeInsets.zero,
          leading: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$rating',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: ratingColor,
                  ),
                ),
                Text(
                  '/10',
                  style: TextStyle(
                    fontSize: 11,
                    color: ratingColor.withAlpha(180),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withAlpha(15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Q${index + 1}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (isSkipped)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withAlpha(20),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Skipped',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.warning,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              evaluation.question,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyMedium,
            ),
          ),
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant.withAlpha(80),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Rating Bar
                  _buildRatingBar(rating, ratingColor),
                  const SizedBox(height: 16),
                  
                  // Your Answer
                  _buildAnswerSection(
                    'Your Answer',
                    isSkipped ? 'Question was skipped' : evaluation.userAnswer,
                    isSkipped ? AppColors.warning : AppColors.textPrimary,
                    isSkipped ? AppColors.warning.withAlpha(15) : AppColors.surfaceVariant,
                  ),
                  const SizedBox(height: 12),
                  
                  // Expected Answer
                  _buildAnswerSection(
                    'Expected Answer',
                    evaluation.expectedAnswer,
                    const Color(0xFF10B981),
                    const Color(0xFFD1FAE5),
                  ),
                  const SizedBox(height: 12),

                  // Improved Answer
                  if (evaluation.improvedModelAnswer != null && evaluation.improvedModelAnswer!.isNotEmpty) ...[
                    _buildAnswerSection(
                      'Improved Answer (AI Coach)',
                      evaluation.improvedModelAnswer!,
                      AppColors.primary,
                      AppColors.primary.withAlpha(20),
                    ),
                    const SizedBox(height: 12),
                  ],
                  
                  // Feedback
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(10),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.primary.withAlpha(20)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          color: AppColors.primary,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Feedback',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                evaluation.feedback,
                                style: AppTextStyles.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingBar(int rating, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Rating',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            Text(
              '$rating/10',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: color,
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: rating / 10,
            backgroundColor: color.withAlpha(40),
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildAnswerSection(String label, String content, Color textColor, Color bgColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            content,
            style: TextStyle(
              color: textColor,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnimatedFeedbackCard(
    String title,
    List<String> items,
    IconData icon,
    Color color,
    Color bgColor,
  ) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withAlpha(30)),
                boxShadow: [
                  BoxShadow(
                    color: color.withAlpha(20),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: color.withAlpha(30),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(icon, color: color, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: color,
                            fontSize: 16,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: color.withAlpha(20),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${items.length}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: color,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Items
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: items.asMap().entries.map((entry) {
                        return Padding(
                          padding: EdgeInsets.only(bottom: entry.key < items.length - 1 ? 12 : 0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                margin: const EdgeInsets.only(top: 6),
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  entry.value,
                                  style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomBar(InterviewProvider provider, EvaluationResponse result) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => provider.resetToSetup(),
                  icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                  label: const Text(AppStrings.newInterview, style: TextStyle(color: Colors.white)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              if (result.skippedCount > 0) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => provider.retryUnanswered(),
                    icon: const Icon(Icons.replay_rounded),
                    label: const Text(AppStrings.retryUnanswered),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom painter for animated circular progress
class _AnimatedCircularProgressPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  _AnimatedCircularProgressPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Background arc
    final bgPaint = Paint()
      ..color = color.withAlpha(30)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc with gradient
    final progressPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [
          color.withAlpha(180),
          color,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _AnimatedCircularProgressPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
