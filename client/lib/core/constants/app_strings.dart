/// App Strings - UI Labels and Messages
class AppStrings {
  AppStrings._();

  // App
  static const String appName = 'MockRound AI';
  static const String appTagline = 'Practice interviews with AI-powered feedback';

  // Interview Setup Screen
  static const String setupTitle = 'Interview Setup';
  static const String jobRoleLabel = 'Job Role';
  static const String jobRoleHint = 'e.g., Flutter Developer, Backend Engineer';
  static const String experienceLabel = 'Years of Experience';
  static const String difficultyLabel = 'Difficulty Level';
  static const String interviewModeLabel = 'Interview Mode';
  static const String skillsLabel = 'Select Your Skills';
  static const String startInterview = 'Start Interview';

  // Difficulty options
  static const String easy = 'Easy';
  static const String medium = 'Medium';
  static const String hard = 'Hard';

  // Interview mode options
  static const String technical = 'Technical';
  static const String hr = 'HR';
  static const String behavioral = 'Behavioral';
  static const String scenario = 'Scenario';
  static const String mba = 'MBA';
  static const String fresher = 'Freshers';
  static const String corporate_comm = 'Corporate Comm';

  // Question Screen
  static const String questionTitle = 'Question';
  static const String answerHint = 'Type your answer here...';
  static const String next = 'Next';
  static const String skip = 'Skip';
  static const String previous = 'Previous';

  // Submission Screen
  static const String reviewTitle = 'Review Your Answers';
  static const String questionsAttempted = 'Questions Attempted';
  static const String questionsSkipped = 'Questions Skipped';
  static const String submitForEvaluation = 'Submit for Evaluation';
  static const String goBack = 'Go Back & Review';
  static const String submissionWarning =
      'Once submitted, you cannot modify your answers.';

  // Result Screen
  static const String resultTitle = 'Interview Results';
  static const String overallScore = 'Overall Score';
  static const String passed = 'Passed';
  static const String borderline = 'Borderline';
  static const String failed = 'Needs Improvement';
  static const String questionWiseResults = 'Question-wise Results';
  static const String yourAnswer = 'Your Answer';
  static const String expectedAnswer = 'Expected Answer';
  static const String feedback = 'Feedback';
  static const String rating = 'Rating';
  static const String strengths = 'Strengths';
  static const String weaknesses = 'Areas for Improvement';
  static const String tips = 'Tips for Next Time';
  static const String retryInterview = 'Retry Interview';
  static const String retryUnanswered = 'Retry Unanswered';
  static const String newInterview = 'Start New Interview';

  // Loading and Error
  static const String loading = 'Loading...';
  static const String generatingQuestions = 'Generating your questions...';
  static const String evaluatingAnswers = 'Evaluating your answers...';
  static const String errorOccurred = 'Something went wrong';
  static const String tryAgain = 'Try Again';
  static const String noInternet = 'Please check your internet connection';

  // Validation
  static const String jobRoleRequired = 'Please enter a job role';
  static const String selectAtLeastOneSkill = 'Please select at least one skill';
}
