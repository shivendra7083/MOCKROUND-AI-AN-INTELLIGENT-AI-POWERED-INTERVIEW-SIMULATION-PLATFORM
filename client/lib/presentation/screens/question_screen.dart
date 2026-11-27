import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/responsive_helper.dart';
import '../state/interview_provider.dart';
import '../widgets/camera_preview_widget.dart';

/// Question Screen - Enhanced with animations and modern design
class QuestionScreen extends StatefulWidget {
  const QuestionScreen({super.key});

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen>
    with SingleTickerProviderStateMixin {
  late TextEditingController _answerController;
  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  int _lastQuestionIndex = -1;
  bool _isVideoEnabled = false;

  @override
  void initState() {
    super.initState();
    _answerController = TextEditingController();
    
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.3, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOut,
    ));
    
    _slideController.forward();
  }

  void _syncAnswerController(InterviewProvider provider) {
    final currentAnswer = provider.currentAnswer;
    if (_answerController.text != currentAnswer) {
      // Preserve cursor position at the end for voice input
      _answerController.text = currentAnswer;
      _answerController.selection = TextSelection.fromPosition(
        TextPosition(offset: currentAnswer.length),
      );
    }
  }

  void _animateQuestionChange(int newIndex) {
    if (newIndex != _lastQuestionIndex) {
      _lastQuestionIndex = newIndex;
      _slideController.reset();
      _slideController.forward();
    }
  }

  @override
  void dispose() {
    _answerController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InterviewProvider>();
    final question = provider.currentQuestion;
    final questionNumber = provider.currentQuestionIndex + 1;
    final totalQuestions = provider.questions.length;
    final progress = questionNumber / totalQuestions;

    // Animate when question changes
    _animateQuestionChange(provider.currentQuestionIndex);
    
    // Sync controller
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncAnswerController(provider);
    });

    if (question == null) {
      return const Scaffold(
        body: Center(child: Text('No questions available')),
      );
    }

    final isDesktop = ResponsiveHelper.isDesktop(context);
    
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context, provider, questionNumber, totalQuestions),
      body: Stack(
        children: [
          SafeArea(
            child: CenteredContent(
              maxWidth: isDesktop ? 900 : double.infinity,
              child: Column(
                children: [
                  // Progress Section
                  _buildProgressSection(questionNumber, totalQuestions, progress),
                  
                  // Question Content
                  Expanded(
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: _buildQuestionContent(provider, question),
                      ),
                    ),
                  ),
                  
                  // Navigation Buttons
                  _buildNavigationButtons(
                    provider,
                    questionNumber == totalQuestions,
                    questionNumber == 1,
                  ),
                ],
              ),
            ),
          ),
          
          // Video Preview Overlay
          if (_isVideoEnabled)
            const CameraPreviewWidget(),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    InterviewProvider provider,
    int questionNumber,
    int totalQuestions,
  ) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: questionNumber > 1
          ? IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.arrow_back, size: 20),
              ),
              onPressed: provider.previousQuestion,
            )
          : null,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.accent],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Q$questionNumber',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'of $totalQuestions',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      centerTitle: true,
      actions: [
        // Conversational Mode Toggle
        IconButton(
          onPressed: provider.toggleConversationalMode,
          icon: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: provider.isConversational 
                  ? AppColors.primary.withAlpha(20) 
                  : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: provider.isConversational 
                    ? AppColors.primary 
                    : Colors.transparent,
              ),
            ),
            child: Icon(
              provider.isConversational 
                  ? Icons.record_voice_over_rounded 
                  : Icons.voice_over_off_rounded,
              color: provider.isConversational 
                  ? AppColors.primary 
                  : AppColors.textSecondary,
              size: 20,
            ),
          ),
          tooltip: 'Conversational Mode',
        ),
        // Video Toggle
        IconButton(
          onPressed: () {
            setState(() {
              _isVideoEnabled = !_isVideoEnabled;
            });
          },
          icon: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _isVideoEnabled 
                  ? AppColors.primary.withAlpha(20) 
                  : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: _isVideoEnabled 
                    ? AppColors.primary 
                    : Colors.transparent,
              ),
            ),
            child: Icon(
              _isVideoEnabled 
                  ? Icons.videocam_rounded 
                  : Icons.videocam_off_rounded,
              color: _isVideoEnabled 
                  ? AppColors.primary 
                  : AppColors.textSecondary,
              size: 20,
            ),
          ),
          tooltip: 'Camera Preview',
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildProgressSection(int current, int total, double progress) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        children: [
          // Question pills
          SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: total,
              itemBuilder: (context, index) {
                final provider = context.read<InterviewProvider>();
                final isCurrent = index == current - 1;
                final isAnswered = provider.isQuestionAnswered(
                  provider.questions[index].questionId,
                );
                
                return TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.8, end: 1.0),
                  duration: Duration(milliseconds: 200 + index * 50),
                  curve: Curves.easeOut,
                  builder: (context, value, child) {
                    return Transform.scale(
                      scale: value,
                      child: child,
                    );
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      gradient: isCurrent
                          ? LinearGradient(
                              colors: [AppColors.primary, AppColors.accent],
                            )
                          : null,
                      color: isCurrent
                          ? null
                          : isAnswered
                              ? const Color(0xFF10B981).withAlpha(30)
                              : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isCurrent
                            ? Colors.transparent
                            : isAnswered
                                ? const Color(0xFF10B981)
                                : AppColors.border,
                        width: isAnswered ? 2 : 1,
                      ),
                    ),
                    child: Center(
                      child: isAnswered && !isCurrent
                          ? const Icon(
                              Icons.check,
                              color: Color(0xFF10B981),
                              size: 18,
                            )
                          : Text(
                              '${index + 1}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isCurrent
                                    ? Colors.white
                                    : AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 8,
                  backgroundColor: AppColors.surfaceVariant,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionContent(InterviewProvider provider, question) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(30),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Question label with speaker button
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.quiz_outlined,
                          color: AppColors.primary,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Question',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // Speaker button
                  _buildSpeakerButton(provider),
                ],
              ),
              const SizedBox(height: 16),
              
              // Question text
              Text(
                question.question,
                style: AppTextStyles.headlineMedium.copyWith(
                  height: 1.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 24),
              
              // Answer label with mic button
              Row(
                children: [
                  Icon(
                    Icons.edit_note_rounded,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Your Answer',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  // Microphone button
                  _buildMicButton(provider),
                ],
              ),
              const SizedBox(height: 10),
              
              // Answer field
              Expanded(
                child: Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: provider.isListening 
                            ? const Color(0xFF10B981).withAlpha(10)
                            : AppColors.surfaceVariant.withAlpha(100),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: provider.isListening 
                              ? const Color(0xFF10B981)
                              : AppColors.border,
                          width: provider.isListening ? 2 : 1,
                        ),
                      ),
                      child: TextField(
                        controller: _answerController,
                        onChanged: provider.updateCurrentAnswer,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        decoration: InputDecoration(
                          hintText: provider.isListening 
                              ? 'Listening... speak your answer'
                              : AppStrings.answerHint,
                          alignLabelWithHint: true,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.all(16),
                          hintStyle: TextStyle(
                            color: provider.isListening 
                                ? const Color(0xFF10B981)
                                : AppColors.textSecondary.withAlpha(150),
                          ),
                        ),
                        style: AppTextStyles.bodyLarge.copyWith(height: 1.6),
                      ),
                    ),
                    // Listening indicator
                    if (provider.isListening)
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: _buildListeningIndicator(),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSpeakerButton(InterviewProvider provider) {
    final isSpeaking = provider.isSpeaking;
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (isSpeaking) {
            provider.stopSpeaking();
          } else {
            provider.speakCurrentQuestion();
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isSpeaking 
                ? AppColors.primary.withAlpha(20)
                : AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSpeaking ? AppColors.primary : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSpeaking ? Icons.stop_rounded : Icons.volume_up_rounded,
                color: isSpeaking ? AppColors.primary : AppColors.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                isSpeaking ? 'Stop' : 'Listen',
                style: TextStyle(
                  color: isSpeaking ? AppColors.primary : AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMicButton(InterviewProvider provider) {
    final isListening = provider.isListening;
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (isListening) {
            provider.stopVoiceAnswer();
          } else {
            provider.startVoiceAnswer();
          }
        },
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            gradient: isListening 
                ? const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF059669)])
                : null,
            color: isListening ? null : AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isListening ? [
              BoxShadow(
                color: const Color(0xFF10B981).withAlpha(40),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ] : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isListening ? Icons.mic : Icons.mic_none_rounded,
                color: isListening ? Colors.white : AppColors.textSecondary,
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                isListening ? 'Recording...' : 'Voice Input',
                style: TextStyle(
                  color: isListening ? Colors.white : AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildListeningIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'Listening',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationButtons(InterviewProvider provider, bool isLast, bool isFirst) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(30),
            blurRadius: 20,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Keyboard hint
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.keyboard_alt_outlined, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  'Tip: Take your time to answer thoroughly',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Navigation buttons
          Row(
            children: [
              // Previous button
              if (!isFirst)
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 300),
                    builder: (context, value, child) {
                      return Transform.scale(
                        scale: 0.8 + (0.2 * value),
                        child: Opacity(opacity: value, child: child),
                      );
                    },
                    child: SizedBox(
                      height: 56,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: provider.previousQuestion,
                            borderRadius: BorderRadius.circular(16),
                            child: Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.arrow_back_rounded,
                                    color: AppColors.textSecondary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Previous',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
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
                ),
              if (!isFirst) const SizedBox(width: 12),
              // Next/Finish button
              Expanded(
                flex: isFirst ? 1 : 2,
                child: SizedBox(
                  height: 56,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isLast 
                            ? [const Color(0xFF10B981), const Color(0xFF059669)]
                            : [AppColors.primary, AppColors.accent],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: (isLast ? const Color(0xFF10B981) : AppColors.primary).withAlpha(50),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: provider.nextQuestion,
                        borderRadius: BorderRadius.circular(16),
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (isLast) ...[
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                                const SizedBox(width: 10),
                              ],
                              Text(
                                isLast ? 'Finish Interview' : AppStrings.next,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              if (!isLast) ...[
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ],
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
        ],
      ),
    );
  }
}
