/// Interview start request model
class InterviewStartRequest {
  final String jobRole;
  final String? targetCompany;
  final List<String> skills;
  final int experienceYears;
  final String difficulty;
  final String interviewMode;

  InterviewStartRequest({
    required this.jobRole,
    this.targetCompany,
    required this.skills,
    required this.experienceYears,
    required this.difficulty,
    required this.interviewMode,
  });

  Map<String, dynamic> toJson() {
    return {
      'jobRole': jobRole,
      'targetCompany': targetCompany,
      'skills': skills,
      'experienceYears': experienceYears,
      'difficulty': difficulty,
      'interviewMode': interviewMode,
    };
  }
}

/// Question model
class Question {
  final String questionId;
  final String question;

  Question({
    required this.questionId,
    required this.question,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      questionId: json['questionId']?.toString() ?? '',
      question: json['question']?.toString() ?? '',
    );
  }
}

/// Interview start response model
class InterviewStartResponse {
  final String interviewId;
  final List<Question> questions;

  InterviewStartResponse({
    required this.interviewId,
    required this.questions,
  });

  factory InterviewStartResponse.fromJson(Map<String, dynamic> json) {
    final questionsList = json['questions'] as List<dynamic>? ?? [];
    return InterviewStartResponse(
      interviewId: json['interviewId']?.toString() ?? '',
      questions: questionsList
          .map((q) => Question.fromJson(q as Map<String, dynamic>))
          .toList(),
    );
  }
}
