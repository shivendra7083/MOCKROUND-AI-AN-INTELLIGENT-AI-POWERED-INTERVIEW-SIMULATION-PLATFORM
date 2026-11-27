/// Answered question for evaluation request
class AnsweredQuestion {
  final String questionId;
  final String question;
  final String? userAnswer;

  AnsweredQuestion({
    required this.questionId,
    required this.question,
    this.userAnswer,
  });

  Map<String, dynamic> toJson() {
    return {
      'questionId': questionId,
      'question': question,
      'userAnswer': userAnswer ?? 'N/A', // Normalize skipped answers
    };
  }
}

/// Evaluation request model
class EvaluationRequest {
  final String interviewId;
  final String jobRole;
  final String difficulty;
  final String interviewMode;
  final List<AnsweredQuestion> questions;

  EvaluationRequest({
    required this.interviewId,
    required this.jobRole,
    required this.difficulty,
    required this.interviewMode,
    required this.questions,
  });

  Map<String, dynamic> toJson() {
    return {
      'interviewId': interviewId,
      'jobRole': jobRole,
      'difficulty': difficulty,
      'interviewMode': interviewMode,
      'questions': questions.map((q) => q.toJson()).toList(),
    };
  }
}

/// Question-wise evaluation result
class QuestionEvaluation {
  final String questionId;
  final String question;
  final String userAnswer;
  final String expectedAnswer;
  final String improvedModelAnswer;
  final String feedback;
  final int rating;

  QuestionEvaluation({
    required this.questionId,
    required this.question,
    required this.userAnswer,
    required this.expectedAnswer,
    this.improvedModelAnswer = '',
    required this.feedback,
    required this.rating,
  });

  factory QuestionEvaluation.fromJson(Map<String, dynamic> json) {
    return QuestionEvaluation(
      questionId: (json['questionId'] ?? json['id'] ?? '').toString(),
      question: (json['question'] ?? json['text'] ?? '').toString(),
      userAnswer: (json['userAnswer'] ?? json['answer'] ?? json['givenAnswer'] ?? '').toString(),
      expectedAnswer: (json['expectedAnswer'] ?? json['correctAnswer'] ?? json['modelAnswer'] ?? '').toString(),
      improvedModelAnswer: (json['improvedModelAnswer'] ?? '').toString(),
      feedback: (json['feedback'] ?? json['comment'] ?? json['explanation'] ?? '').toString(),
      rating: _parseRating(json['rating'] ?? json['ratingOutOf10'] ?? json['score'] ?? json['marks'] ?? 0),
    );
  }

  static int _parseRating(dynamic rating) {
    if (rating is int) return rating;
    if (rating is double) return rating.toInt();
    if (rating is String) return int.tryParse(rating) ?? 0;
    return 0;
  }
}

/// Evaluation response model
class EvaluationResponse {
  final double overallPercentage;
  final String finalResult;
  final int clarityScore;
  final int confidenceScore;
  final int structureScore;
  final int professionalismScore;
  final List<QuestionEvaluation> questionWiseEvaluation;
  final List<String> strengths;
  final List<String> weaknesses;
  final List<String> tips;
  final List<String> redFlags;
  final String nextPracticeFocus;

  EvaluationResponse({
    required this.overallPercentage,
    required this.finalResult,
    this.clarityScore = 0,
    this.confidenceScore = 0,
    this.structureScore = 0,
    this.professionalismScore = 0,
    required this.questionWiseEvaluation,
    required this.strengths,
    required this.weaknesses,
    required this.tips,
    this.redFlags = const [],
    this.nextPracticeFocus = '',
  });

  Map<String, dynamic> toJson() {
    return {
      'overallPercentage': overallPercentage,
      'finalResult': finalResult,
      'questionWiseEvaluation': questionWiseEvaluation.map((e) => _questionEvaluationToJson(e)).toList(),
      'strengths': strengths,
      'weaknesses': weaknesses,
      'tips': tips,
    };
  }

  Map<String, dynamic> _questionEvaluationToJson(QuestionEvaluation q) {
    return {
      'questionId': q.questionId,
      'question': q.question,
      'userAnswer': q.userAnswer,
      'expectedAnswer': q.expectedAnswer,
      'feedback': q.feedback,
      'rating': q.rating,
    };
  }

  factory EvaluationResponse.fromJson(Map<String, dynamic> json) {
    // Handle both possible field names for evaluations
    final evaluations = (json['questionWiseEvaluation'] ?? json['evaluations'] ?? json['results'] ?? []) as List<dynamic>;
    
    // Handle both overallPercentage and overallScore
    final percentage = json['overallPercentage'] ?? json['overallScore'] ?? json['score'] ?? 0;
    
    // Handle both finalResult and result
    final result = json['finalResult'] ?? json['result'] ?? json['status'] ?? '';
    
    // Handle strengths
    final strengthsData = json['strengths'] ?? [];
    
    // Handle weaknesses
    final weaknessesData = json['weaknesses'] ?? json['areasForImprovement'] ?? [];
    
    // Handle tips
    final tipsData = json['tips'] ?? json['recommendations'] ?? json['suggestions'] ?? [];
    
    final redFlagsData = json['redFlags'] ?? [];
    
    return EvaluationResponse(
      overallPercentage: _parsePercentage(percentage),
      finalResult: result.toString(),
      clarityScore: _parseInt(json['clarityScore']),
      confidenceScore: _parseInt(json['confidenceScore']),
      structureScore: _parseInt(json['structureScore']),
      professionalismScore: _parseInt(json['professionalismScore']),
      questionWiseEvaluation: evaluations
          .map((e) {
            if (e is Map<String, dynamic>) {
              return QuestionEvaluation.fromJson(e);
            }
            return QuestionEvaluation(
              questionId: '',
              question: '',
              userAnswer: '',
              expectedAnswer: '',
              improvedModelAnswer: '',
              feedback: e.toString(),
              rating: 0,
            );
          })
          .toList(),
      strengths: _parseStringList(strengthsData),
      weaknesses: _parseStringList(weaknessesData),
      tips: _parseStringList(tipsData),
      redFlags: _parseStringList(redFlagsData),
      nextPracticeFocus: json['nextPracticeFocus']?.toString() ?? '',
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static double _parsePercentage(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static List<String> _parseStringList(dynamic value) {
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }
    return [];
  }

  /// Get result badge type
  String get resultBadge {
    if (overallPercentage >= 70) return 'passed';
    if (overallPercentage >= 50) return 'borderline';
    return 'failed';
  }

  /// Get number of attempted questions
  int get attemptedCount {
    return questionWiseEvaluation
        .where((q) => q.userAnswer != 'N/A' && q.userAnswer.isNotEmpty)
        .length;
  }

  /// Get number of skipped questions
  int get skippedCount {
    return questionWiseEvaluation.length - attemptedCount;
  }

  /// Generate summary line based on performance
  String get summary {
    final total = questionWiseEvaluation.length;
    if (attemptedCount == 0) {
      return 'You did not answer any questions. Try again with more preparation.';
    } else if (attemptedCount < total / 2) {
      return 'You attempted $attemptedCount out of $total questions. Focus on consistency.';
    } else if (resultBadge == 'passed') {
      return 'Great job! You demonstrated strong knowledge in this interview.';
    } else if (resultBadge == 'borderline') {
      return 'You\'re close! Review the feedback to improve your weak areas.';
    } else {
      return 'Keep practicing! Focus on the improvement areas highlighted below.';
    }
  }
}
