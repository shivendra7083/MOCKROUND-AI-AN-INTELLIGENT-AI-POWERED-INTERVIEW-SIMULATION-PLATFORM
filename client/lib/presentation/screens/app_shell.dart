import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/widgets/loading_overlay.dart';
import '../state/interview_provider.dart';
import 'interview_setup_screen.dart';
import 'question_screen.dart';
import 'submission_screen.dart';
import 'result_screen.dart';

/// App shell - manages navigation based on interview state
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InterviewProvider>();

    // Return screen based on current state
    switch (provider.state) {
      case InterviewState.setup:
        return const InterviewSetupScreen();

      case InterviewState.loading:
        return const Scaffold(
          body: LoadingOverlay(
            message: AppStrings.generatingQuestions,
          ),
        );

      case InterviewState.questions:
        return const QuestionScreen();

      case InterviewState.submission:
        return const SubmissionScreen();

      case InterviewState.evaluating:
        return const Scaffold(
          body: LoadingOverlay(
            message: AppStrings.evaluatingAnswers,
          ),
        );

      case InterviewState.result:
        return const ResultScreen();

      case InterviewState.error:
        return Scaffold(
          body: ErrorView(
            message: provider.errorMessage ?? AppStrings.errorOccurred,
            onRetry: provider.retryFromError,
          ),
        );
    }
  }
}
