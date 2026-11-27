import 'dart:developer';
import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Resume context model for personalized questions
class ResumeContext {
  final List<String> skills;
  final List<String> companies;
  final List<String> projects;
  final List<String> achievements;
  final int? yearsExperience;
  final String? currentRole;

  ResumeContext({
    this.skills = const [],
    this.companies = const [],
    this.projects = const [],
    this.achievements = const [],
    this.yearsExperience,
    this.currentRole,
  });

  Map<String, dynamic> toJson() => {
    'skills': skills,
    'companies': companies,
    'projects': projects,
    'achievements': achievements,
    if (yearsExperience != null) 'yearsExperience': yearsExperience,
    if (currentRole != null) 'currentRole': currentRole,
  };

  bool get isEmpty => skills.isEmpty && companies.isEmpty && projects.isEmpty;
  
  /// Get a summary string for AI prompts
  String toPromptContext() {
    final parts = <String>[];
    if (skills.isNotEmpty) {
      parts.add('Skills: ${skills.take(10).join(", ")}');
    }
    if (companies.isNotEmpty) {
      parts.add('Past Companies: ${companies.take(5).join(", ")}');
    }
    if (projects.isNotEmpty) {
      parts.add('Projects: ${projects.take(3).join(", ")}');
    }
    if (achievements.isNotEmpty) {
      parts.add('Key Achievements: ${achievements.take(3).join("; ")}');
    }
    if (yearsExperience != null) {
      parts.add('Experience: $yearsExperience years');
    }
    return parts.join('\n');
  }
}

class PdfService {
  static final PdfService _instance = PdfService._internal();
  factory PdfService() => _instance;
  PdfService._internal();

  /// Extract text from PDF bytes
  Future<String> extractText(List<int> bytes) async {
    try {
      final PdfDocument document = PdfDocument(inputBytes: bytes);
      String text = PdfTextExtractor(document).extractText();
      document.dispose();
      return text;
    } catch (e) {
      log('PDF Text Extraction Error: $e');
      return '';
    }
  }

  /// Extract detailed resume context for personalized questions
  Future<ResumeContext> extractResumeContext(List<int> bytes) async {
    final text = await extractText(bytes);
    if (text.isEmpty) return ResumeContext();
    
    return ResumeContext(
      skills: extractSkills(text),
      companies: _extractCompanies(text),
      projects: _extractProjects(text),
      achievements: _extractAchievements(text),
      yearsExperience: _extractYearsExperience(text),
      currentRole: _extractCurrentRole(text),
    );
  }

  /// Extract skills from text
  List<String> extractSkills(String text) {
    if (text.isEmpty) return [];

    final keywords = [
      // Languages
      'Java', 'Python', 'JavaScript', 'TypeScript', 'C++', 'C#', 'Go', 'Rust', 'Swift', 'Kotlin', 'Dart', 'Ruby', 'PHP', 'Scala',
      // Frontend
      'Flutter', 'React', 'Angular', 'Vue', 'Next.js', 'Svelte', 'HTML', 'CSS', 'SASS', 'Tailwind',
      // Backend
      'Node.js', 'Express', 'Spring Boot', 'Django', 'Flask', 'FastAPI', 'NestJS', 'GraphQL', 'REST API',
      // Cloud & DevOps
      'AWS', 'Azure', 'GCP', 'Firebase', 'Supabase', 'Docker', 'Kubernetes', 'Terraform', 'Jenkins', 'GitHub Actions', 'CI/CD',
      // Databases
      'SQL', 'NoSQL', 'MongoDB', 'PostgreSQL', 'MySQL', 'Redis', 'Elasticsearch', 'DynamoDB', 'Cassandra',
      // AI/ML
      'Machine Learning', 'Deep Learning', 'TensorFlow', 'PyTorch', 'NLP', 'Computer Vision', 'LLM', 'GPT',
      // Big Data
      'Kafka', 'Spark', 'Hadoop', 'Airflow', 'Data Pipeline', 'ETL',
      // Mobile
      'Android', 'iOS', 'React Native', 'SwiftUI', 'Jetpack Compose',
      // Tools
      'Git', 'Jira', 'Agile', 'Scrum', 'Linux', 'Microservices', 'System Design',
    ];

    final Set<String> foundSkills = {};
    final lowerText = text.toLowerCase();

    for (final keyword in keywords) {
      if (lowerText.contains(keyword.toLowerCase())) {
        foundSkills.add(keyword);
      }
    }

    return foundSkills.toList();
  }

  /// Extract company names from resume
  List<String> _extractCompanies(String text) {
    final companies = <String>{};
    
    // Common big tech and well-known companies
    final knownCompanies = [
      'Google', 'Microsoft', 'Amazon', 'Apple', 'Meta', 'Facebook', 'Netflix', 'Uber', 'Airbnb',
      'LinkedIn', 'Twitter', 'Salesforce', 'Oracle', 'IBM', 'Adobe', 'Atlassian', 'Shopify',
      'Stripe', 'PayPal', 'Visa', 'Mastercard', 'Goldman Sachs', 'Morgan Stanley', 'JPMorgan',
      'TCS', 'Infosys', 'Wipro', 'HCL', 'Tech Mahindra', 'Cognizant', 'Accenture', 'Capgemini',
      'Flipkart', 'Swiggy', 'Zomato', 'Paytm', 'PhonePe', 'Razorpay', 'Zerodha', 'CRED',
      'Ola', 'Meesho', 'ShareChat', 'Dream11', 'Byju\'s', 'Unacademy', 'upGrad',
    ];
    
    for (final company in knownCompanies) {
      if (text.contains(company)) {
        companies.add(company);
      }
    }
    
    // Pattern: "at [Company]" or "@ [Company]" or "[Company] Inc/Ltd/Pvt"
    final companyPatterns = [
      RegExp(r'\bat\s+([A-Z][a-zA-Z]+(?:\s+[A-Z][a-zA-Z]+)?)\b'),
      RegExp(r'([A-Z][a-zA-Z]+(?:\s+[A-Z][a-zA-Z]+)?)\s+(?:Inc|Ltd|Pvt|LLC|Corp)', caseSensitive: false),
    ];
    
    for (final pattern in companyPatterns) {
      final matches = pattern.allMatches(text);
      for (final match in matches) {
        final company = match.group(1);
        if (company != null && company.length > 2 && !_isCommonWord(company)) {
          companies.add(company);
        }
      }
    }
    
    return companies.take(10).toList();
  }

  /// Extract project names/descriptions
  List<String> _extractProjects(String text) {
    final projects = <String>[];
    
    // Look for lines after "Projects" section header
    final projectSection = RegExp(r'(?:Projects?|Personal Projects?|Key Projects?)[:\s]*\n([\s\S]*?)(?:\n[A-Z][a-z]+:|$)', caseSensitive: false);
    final sectionMatch = projectSection.firstMatch(text);
    
    if (sectionMatch != null) {
      final projectText = sectionMatch.group(1) ?? '';
      // Extract bullet points or lines
      final lines = projectText.split('\n')
        .map((l) => l.replaceAll(RegExp(r'^[\s•\-\*]+'), '').trim())
        .where((l) => l.length > 10 && l.length < 100)
        .take(5);
      projects.addAll(lines);
    }
    
    return projects;
  }

  /// Extract achievements/metrics
  List<String> _extractAchievements(String text) {
    final achievements = <String>[];
    
    // Look for lines with metrics (%, numbers, $, etc.)
    final metricPattern = RegExp(r'[^.]*(?:\d+%|\$\d+|\d+x|\d+\+|\d+K|\d+M|improved|increased|reduced|saved|led|managed|built|developed|achieved)[^.]*\.', caseSensitive: false);
    final matches = metricPattern.allMatches(text);
    
    for (final match in matches) {
      final achievement = match.group(0)?.trim();
      if (achievement != null && achievement.length > 20 && achievement.length < 200) {
        achievements.add(achievement);
      }
    }
    
    return achievements.take(5).toList();
  }

  /// Extract years of experience
  int? _extractYearsExperience(String text) {
    // Pattern: "X years of experience" or "X+ years"
    final expPattern = RegExp(r'(\d+)\+?\s*(?:years?|yrs?)(?:\s+of)?\s*(?:experience|exp)?', caseSensitive: false);
    final match = expPattern.firstMatch(text);
    
    if (match != null) {
      return int.tryParse(match.group(1) ?? '');
    }
    return null;
  }

  /// Extract current role/title
  String? _extractCurrentRole(String text) {
    // Common job titles
    final titles = [
      'Software Engineer', 'Senior Software Engineer', 'Staff Engineer', 'Principal Engineer',
      'Frontend Developer', 'Backend Developer', 'Full Stack Developer', 'Mobile Developer',
      'Data Scientist', 'Data Engineer', 'ML Engineer', 'DevOps Engineer', 'SRE',
      'Product Manager', 'Engineering Manager', 'Tech Lead', 'Architect',
      'SDE', 'SDE-1', 'SDE-2', 'SDE-3', 'MTS', 'SMTS',
    ];
    
    for (final title in titles) {
      if (text.contains(title)) {
        return title;
      }
    }
    return null;
  }

  bool _isCommonWord(String word) {
    final common = {'The', 'And', 'For', 'With', 'From', 'This', 'That', 'Have', 'Been', 'Work', 'Team', 'Lead', 'Use', 'Using'};
    return common.contains(word);
  }
}

