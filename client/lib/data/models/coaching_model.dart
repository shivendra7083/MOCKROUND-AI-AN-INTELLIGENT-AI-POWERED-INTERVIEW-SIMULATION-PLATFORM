enum CoachPersonality {
  strictMentor,
  friendlyCoach,
  corporateHR,
  motivationalTrainer
}

extension CoachPersonalityExtension on CoachPersonality {
  String get name {
    switch (this) {
      case CoachPersonality.strictMentor:
        return 'strictMentor';
      case CoachPersonality.friendlyCoach:
        return 'friendlyCoach';
      case CoachPersonality.corporateHR:
        return 'corporateHR';
      case CoachPersonality.motivationalTrainer:
        return 'motivationalTrainer';
    }
  }

  String get displayName {
    switch (this) {
      case CoachPersonality.strictMentor:
        return 'Strict Mentor';
      case CoachPersonality.friendlyCoach:
        return 'Friendly Coach';
      case CoachPersonality.corporateHR:
        return 'Corporate HR';
      case CoachPersonality.motivationalTrainer:
        return 'Motivational Trainer';
    }
  }
}

class Homework {
  final String id;
  final String sessionId;
  final String taskType;
  final String taskDescription;
  final String status;
  final DateTime? assignedAt;

  Homework({
    required this.id,
    required this.sessionId,
    required this.taskType,
    required this.taskDescription,
    required this.status,
    this.assignedAt,
  });

  factory Homework.fromJson(Map<String, dynamic> json) {
    return Homework(
      id: json['id']?.toString() ?? '',
      sessionId: json['session_id']?.toString() ?? '',
      taskType: json['task_type']?.toString() ?? '',
      taskDescription: json['task_description']?.toString() ?? json['task']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      assignedAt: json['assigned_at'] != null ? DateTime.tryParse(json['assigned_at'].toString()) : null,
    );
  }
}

class CoachingSession {
  final String id;
  final DateTime date;
  final int durationSeconds;
  final int communicationScore;
  final int disciplineScore;
  final int growthPercent;
  final String transcript;
  final Map<String, dynamic> feedbackJson;
  final CoachPersonality personality;

  CoachingSession({
    required this.id,
    required this.date,
    required this.durationSeconds,
    required this.communicationScore,
    required this.disciplineScore,
    required this.growthPercent,
    required this.transcript,
    required this.feedbackJson,
    required this.personality,
  });

  factory CoachingSession.fromJson(Map<String, dynamic> json) {
    CoachPersonality p = CoachPersonality.friendlyCoach;
    try {
      if (json['personality'] != null) {
        p = CoachPersonality.values.firstWhere((e) => e.name == json['personality']);
      }
    } catch (_) {}

    return CoachingSession(
      id: json['id']?.toString() ?? json['sessionId']?.toString() ?? '',
      date: json['date'] != null ? DateTime.tryParse(json['date'].toString()) ?? DateTime.now() : DateTime.now(),
      durationSeconds: json['duration_seconds'] ?? json['durationSeconds'] ?? 0,
      communicationScore: json['communication_score'] ?? json['communicationScore'] ?? 0,
      disciplineScore: json['discipline_score'] ?? json['disciplineScore'] ?? 0,
      growthPercent: json['growth_percent'] ?? json['growthPercent'] ?? 0,
      transcript: json['transcript']?.toString() ?? '',
      feedbackJson: json['feedback_json'] ?? json,
      personality: p,
    );
  }
}
