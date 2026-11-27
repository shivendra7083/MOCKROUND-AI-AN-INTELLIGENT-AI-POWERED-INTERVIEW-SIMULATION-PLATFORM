import '../models/interview_model.dart';
import '../models/evaluation_model.dart';
import '../services/api_service.dart';

/// Repository for interview operations
class InterviewRepository {
  final ApiService _apiService;

  InterviewRepository({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  /// Start a new interview
  Future<ApiResponse<InterviewStartResponse>> startInterview({
    required String jobRole,
    String? targetCompany,
    required List<String> skills,
    required int experienceYears,
    required String difficulty,
    required String interviewMode,
  }) {
    final request = InterviewStartRequest(
      jobRole: jobRole,
      targetCompany: targetCompany,
      skills: skills,
      experienceYears: experienceYears,
      difficulty: difficulty,
      interviewMode: interviewMode,
    );
    return _apiService.startInterview(request);
  }

  /// Start interview with optional PDF uploads
  Future<ApiResponse<InterviewStartResponse>> startInterviewWithUploads({
    required String jobRole,
    String? targetCompany,
    required List<String> skills,
    required int experienceYears,
    required String difficulty,
    required String interviewMode,
    List<int>? resumeBytes,
    String? resumeFileName,
    List<int>? jobDescriptionBytes,
    String? jobDescriptionFileName,
  }) {
    final request = InterviewStartRequest(
      jobRole: jobRole,
      targetCompany: targetCompany,
      skills: skills,
      experienceYears: experienceYears,
      difficulty: difficulty,
      interviewMode: interviewMode,
    );
    return _apiService.startInterviewWithUploads(
      request: request,
      resumeBytes: resumeBytes,
      resumeFileName: resumeFileName,
      jobDescriptionBytes: jobDescriptionBytes,
      jobDescriptionFileName: jobDescriptionFileName,
    );
  }

  /// Evaluate interview with answers
  Future<ApiResponse<EvaluationResponse>> evaluateInterview({
    required String interviewId,
    required String jobRole,
    required String difficulty,
    required String interviewMode,
    required List<AnsweredQuestion> questions,
  }) {
    final request = EvaluationRequest(
      interviewId: interviewId,
      jobRole: jobRole,
      difficulty: difficulty,
      interviewMode: interviewMode,
      questions: questions,
    );
    return _apiService.evaluateInterview(request);
  }

  /// Dispose resources
  void dispose() {
    _apiService.dispose();
  }
}
