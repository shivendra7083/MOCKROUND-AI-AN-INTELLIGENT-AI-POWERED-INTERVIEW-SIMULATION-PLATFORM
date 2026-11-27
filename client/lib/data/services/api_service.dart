import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../../core/constants/api_constants.dart';
import '../models/interview_model.dart';
import '../models/evaluation_model.dart';
import '../models/coaching_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// API response wrapper
class ApiResponse<T> {
  final T? data;
  final String? error;
  final bool isSuccess;

  ApiResponse.success(this.data)
      : error = null,
        isSuccess = true;

  ApiResponse.failure(this.error)
      : data = null,
        isSuccess = false;
}

/// API Service for interview operations
class ApiService {
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  /// Headers for API requests
  /// Headers for API requests
  Map<String, String> get _headers {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    
    // Add auth token if available
    final session = Supabase.instance.client.auth.currentSession;
    if (session != null) {
      headers['Authorization'] = 'Bearer ${session.accessToken}';
    }
    
    return headers;
  }

  /// Start gfa new interview
  Future<ApiResponse<InterviewStartResponse>> startInterview(
    InterviewStartRequest request,
  ) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.startInterview}');
      
      final response = await _client
          .post(
            url,
            headers: _headers,
            body: jsonEncode(request.toJson()),
          )
          .timeout(ApiConstants.timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return ApiResponse.success(InterviewStartResponse.fromJson(data));
      } else {
        return ApiResponse.failure(
          'Failed to start interview. Status: ${response.statusCode}',
        );
      }
    } on Exception catch (e) {
      if (e.toString().contains('TimeoutException')) {
        return ApiResponse.failure(
          'Request timed out. Please check your connection and try again.',
        );
      }
      return ApiResponse.failure('Network error: ${e.toString()}');
    }
  }

  /// Evaluate interview answers
  Future<ApiResponse<EvaluationResponse>> evaluateInterview(
    EvaluationRequest request,
  ) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.evaluateInterview}');
      
      final response = await _client
          .post(
            url,
            headers: _headers,
            body: jsonEncode(request.toJson()),
          )
          .timeout(ApiConstants.timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        try {
          final decoded = jsonDecode(response.body);
          
          // Handle different response formats
          Map<String, dynamic> data;
          
          if (decoded is List && decoded.isNotEmpty) {
            final firstItem = decoded[0];
            if (firstItem is Map<String, dynamic>) {
              if (firstItem.containsKey('output') && firstItem['output'] is Map) {
                data = firstItem['output'] as Map<String, dynamic>;
              } else {
                data = firstItem;
              }
            } else {
              return ApiResponse.failure('Invalid response format');
            }
          } else if (decoded is Map<String, dynamic>) {
            if (decoded.containsKey('output') && decoded['output'] is Map) {
              data = decoded['output'] as Map<String, dynamic>;
            } else {
              data = decoded;
            }
          } else {
            return ApiResponse.failure('Invalid response format');
          }
          
          final evaluationResponse = EvaluationResponse.fromJson(data);
          return ApiResponse.success(evaluationResponse);
        } catch (parseError) {
          return ApiResponse.failure('Error parsing response');
        }
      } else {
        return ApiResponse.failure(
          'Failed to evaluate interview. Status: ${response.statusCode}',
        );
      }
    } on Exception catch (e) {
      if (e.toString().contains('TimeoutException')) {
        return ApiResponse.failure('Evaluation timed out. Please try again.');
      }
      return ApiResponse.failure('Network error: ${e.toString()}');
    }
  }

  /// Start interview with optional PDF uploads
  Future<ApiResponse<InterviewStartResponse>> startInterviewWithUploads({
    required InterviewStartRequest request,
    List<int>? resumeBytes,
    String? resumeFileName,
    List<int>? jobDescriptionBytes,
    String? jobDescriptionFileName,
  }) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.startInterviewWithUploads}');
      
      var httpRequest = http.MultipartRequest('POST', url);
      
      // Add form fields
      httpRequest.fields['jobRole'] = request.jobRole;
      httpRequest.fields['difficulty'] = request.difficulty;
      httpRequest.fields['interviewMode'] = request.interviewMode;
      httpRequest.fields['experienceYears'] = request.experienceYears.toString();
      httpRequest.fields['skills'] = jsonEncode(request.skills);
      if (request.targetCompany != null) {
        httpRequest.fields['targetCompany'] = request.targetCompany!;
      }
      
      // Add resume file if provided
      if (resumeBytes != null && resumeFileName != null) {
        httpRequest.files.add(http.MultipartFile.fromBytes(
          'resume',
          resumeBytes,
          filename: resumeFileName,
          contentType: MediaType('application', 'pdf'),
        ));
      }
      
      // Add job description file if provided
      if (jobDescriptionBytes != null && jobDescriptionFileName != null) {
        httpRequest.files.add(http.MultipartFile.fromBytes(
          'jobDescription',
          jobDescriptionBytes,
          filename: jobDescriptionFileName,
          contentType: MediaType('application', 'pdf'),
        ));
      }
      
      final streamedResponse = await httpRequest.send().timeout(ApiConstants.timeout);
      final response = await http.Response.fromStream(streamedResponse);
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return ApiResponse.success(InterviewStartResponse.fromJson(data));
      } else {
        try {
          final errorData = jsonDecode(response.body);
          return ApiResponse.failure(errorData['message'] ?? 'Failed to start interview');
        } catch (_) {
          return ApiResponse.failure('Failed to start interview. Status: ${response.statusCode}');
        }
      }
    } on Exception catch (e) {
      if (e.toString().contains('TimeoutException')) {
        return ApiResponse.failure(
          'Request timed out. Please check your connection and try again.',
        );
      }
      return ApiResponse.failure('Network error: ${e.toString()}');
    }
  }

  /// Get interview history
  Future<ApiResponse<List<Map<String, dynamic>>>> getHistory() async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}/user/history');
      
      final response = await _client.get(url, headers: _headers)
          .timeout(ApiConstants.timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final json = jsonDecode(response.body);
        if (json['success'] == true && json['data'] != null) {
          final List<dynamic> data = json['data'];
          return ApiResponse.success(data.cast<Map<String, dynamic>>());
        }
        return ApiResponse.success([]); // Empty list default
      }
      return ApiResponse.failure('Failed to fetch history');
    } catch (e) {
      return ApiResponse.failure('Network error: $e');
    }
  }

  /// Save interview history
  Future<ApiResponse<void>> saveHistory(Map<String, dynamic> sessionData) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}/user/history');
      
      final response = await _client.post(
        url, 
        headers: _headers,
        body: jsonEncode(sessionData),
      ).timeout(ApiConstants.timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return ApiResponse.success(null);
      }
      return ApiResponse.failure('Failed to save history');
    } catch (e) {
      return ApiResponse.failure('Network error: $e');
    }
  }

  /// Fetch the daily challenge
  Future<ApiResponse<Map<String, dynamic>>> getDailyChallenge() async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}/ai-interview/daily-challenge');
      
      final response = await _client.get(url, headers: _headers)
          .timeout(ApiConstants.timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final json = jsonDecode(response.body);
        if (json['success'] == true && json['data'] != null) {
          return ApiResponse.success(json['data'] as Map<String, dynamic>);
        }
        return ApiResponse.failure('No challenge available');
      }
      return ApiResponse.failure('Failed to fetch daily challenge');
    } catch (e) {
      return ApiResponse.failure('Network error: $e');
    }
  }

  /// Roast a resume with brutal AI feedback
  Future<ApiResponse<Map<String, dynamic>>> roastResume({
    required List<int> resumeBytes,
    required String resumeFileName,
  }) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}/ai-interview/roast');
      
      var request = http.MultipartRequest('POST', url);
      
      // Add auth header if available
      final session = Supabase.instance.client.auth.currentSession;
      if (session != null) {
        request.headers['Authorization'] = 'Bearer ${session.accessToken}';
      }
      
      // Add resume file
      request.files.add(http.MultipartFile.fromBytes(
        'resume',
        resumeBytes,
        filename: resumeFileName,
        contentType: MediaType('application', 'pdf'),
      ));
      
      final streamedResponse = await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamedResponse);
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final json = jsonDecode(response.body);
        if (json['success'] == true && json['data'] != null) {
          return ApiResponse.success(json['data'] as Map<String, dynamic>);
        }
        return ApiResponse.failure(json['message'] ?? 'Roast failed');
      }
      return ApiResponse.failure('Failed to roast resume. Status: ${response.statusCode}');
    } catch (e) {
      return ApiResponse.failure('Network error: $e');
    }
  }

  /// Start Pro Realtime Session
  Future<ApiResponse<Map<String, dynamic>>> startProSession({
    List<int>? resumeBytes,
    String? resumeFileName,
    String? jobDescription, 
    int? duration,
  }) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.proStartSession}');
      var httpRequest = http.MultipartRequest('POST', url);
      
      // Headers (Auth)
      final session = Supabase.instance.client.auth.currentSession;
      if (session != null) {
        httpRequest.headers['Authorization'] = 'Bearer ${session.accessToken}';
      }

      if (jobDescription != null && jobDescription.isNotEmpty) {
        httpRequest.fields['jobDescription'] = jobDescription;
      }
      if (duration != null) {
        httpRequest.fields['duration'] = duration.toString();
      }

      if (resumeBytes != null && resumeFileName != null) {
        httpRequest.files.add(http.MultipartFile.fromBytes(
          'resume',
          resumeBytes,
          filename: resumeFileName,
          contentType: MediaType('application', 'pdf'),
        ));
      }

      final streamedResponse = await httpRequest.send().timeout(const Duration(seconds: 45));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode >= 200 && response.statusCode < 300) {
          final json = jsonDecode(response.body);
          if (json['success'] == true) {
             return ApiResponse.success(json);
          }
          return ApiResponse.failure(json['message'] ?? 'Failed to start session');
      }
      return ApiResponse.failure('Failed to start session. Status: ${response.statusCode}');

    } catch (e) {
      return ApiResponse.failure('Network error: $e');
    }
  }

  /// Start Coach Session
  Future<ApiResponse<Map<String, dynamic>>> startCoachSession(String personality, String userName) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.startCoachSession}');
      final response = await _client.post(
        url,
        headers: _headers,
        body: jsonEncode({ 'personality': personality, 'userName': userName }),
      ).timeout(ApiConstants.timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final json = jsonDecode(response.body);
        return ApiResponse.success(json['data']);
      }
      return ApiResponse.failure('Failed to start coach session');
    } catch (e) {
      return ApiResponse.failure('Network error: $e');
    }
  }

  /// Evaluate Coach Session
  Future<ApiResponse<CoachingSession>> evaluateCoachSession(String transcript, String personality, int durationSeconds) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.evaluateCoachSession}');
      final response = await _client.post(
        url,
        headers: _headers,
        body: jsonEncode({ 'transcript': transcript, 'personality': personality, 'durationSeconds': durationSeconds }),
      ).timeout(ApiConstants.timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final json = jsonDecode(response.body);
        return ApiResponse.success(CoachingSession.fromJson(json['data']));
      }
      print('evaluateCoachSession failed: ${response.statusCode} - ${response.body}');
      return ApiResponse.failure('Failed to evaluate coach session');
    } catch (e) {
      return ApiResponse.failure('Network error: $e');
    }
  }

  /// Get Homework
  Future<ApiResponse<List<Homework>>> getHomework() async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.getHomework}');
      final response = await _client.get(url, headers: _headers).timeout(ApiConstants.timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final json = jsonDecode(response.body);
        if (json['success'] == true && json['data'] != null) {
           final list = (json['data'] as List).map((i) => Homework.fromJson(i)).toList();
           return ApiResponse.success(list);
        }
        return ApiResponse.success([]);
      }
      return ApiResponse.failure('Failed to get homework');
    } catch (e) {
      return ApiResponse.failure('Network error: $e');
    }
  }

  /// Complete Homework
  Future<ApiResponse<void>> completeHomework(String homeworkId) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.completeHomework}');
      final response = await _client.post(
        url,
        headers: _headers,
        body: jsonEncode({ 'homeworkId': homeworkId })
      ).timeout(ApiConstants.timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return ApiResponse.success(null);
      }
      return ApiResponse.failure('Failed to complete homework');
    } catch (e) {
      return ApiResponse.failure('Network error: $e');
    }
  }

  /// Get Coach Scores
  Future<ApiResponse<Map<String, dynamic>>> getCoachScores() async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.getCoachScores}');
      final response = await _client.get(url, headers: _headers).timeout(ApiConstants.timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final json = jsonDecode(response.body);
        return ApiResponse.success(json['data'] ?? {});
      }
      return ApiResponse.failure('Failed to get coach scores');
    } catch (e) {
      return ApiResponse.failure('Network error: $e');
    }
  }

  /// Dispose the client
  void dispose() {
    _client.close();
  }
}

