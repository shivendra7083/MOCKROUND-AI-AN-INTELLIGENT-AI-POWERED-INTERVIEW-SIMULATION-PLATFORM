import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../state/interview_provider.dart';
import '../../data/services/storage_service.dart';
import '../../data/services/leaderboard_service.dart';
import '../../data/services/subscription_service.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/api_service.dart';
import 'app_shell.dart';
import 'pro_subscription_screen.dart';
import 'leaderboard_screen.dart';
import 'package:intl/intl.dart';
import 'profile_screen.dart';
import 'history_screen.dart';
import 'result_screen.dart';
import 'resume_roast_screen.dart';
import 'pro_voice_landing_screen.dart';
import 'coach_screen.dart';
import 'interviews_tab_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;
  // Use future builder or init state to load history
  Future<List<InterviewSession>>? _historyFuture;
  Future<List<LeaderboardEntry>>? _leaderboardFuture;
  Future<Map<String, dynamic>?>? _dailyChallengeFuture;

  @override
  void initState() {
    super.initState();
    _historyFuture = StorageService().getHistory();
    _leaderboardFuture = LeaderboardService().getGlobalLeaderboard();
    _fetchDailyChallenge();
    
    // Ensure RevenueCat identity is synced
    final user = AuthService().currentUser;
    if (user != null) {
      SubscriptionService().identifyUser(user.id, email: user.email);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildHomeTab(context),
          const CoachScreen(),
          const InterviewsTabScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.mic_rounded), label: 'Coach'),
          BottomNavigationBarItem(icon: Icon(Icons.video_camera_front_rounded), label: 'Interviews'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildHomeTab(BuildContext context) {
    final provider = context.watch<InterviewProvider>();
    final stats = provider.userStats;

    return SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // AppBar
            SliverAppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              expandedHeight: 80,
              floating: true,
              flexibleSpace: FlexibleSpaceBar(
                titlePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                title: Row(
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome Back,',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Candidate',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    // Pro Button - Shows "Manage" for Pro users, "PRO" for free users
                    GestureDetector(
                      onTap: () async {
                        final subscriptionService = SubscriptionService();
                        
                        // Force refresh status from RevenueCat to ensure we are in sync
                        // (handles external cancellations or deletions)
                        final isStillPro = await subscriptionService.checkSubscriptionStatus();
                        
                        if (!context.mounted) return;

                        if (isStillPro) {
                          // Pro user - open Customer Center
                          try {
                            await subscriptionService.presentCustomerCenter();
                          } catch (e) {
                            // Fallback if Customer Center fails
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (context) => const ProSubscriptionScreen()),
                            );
                          }
                        } else {
                          // Free user - open paywall
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (context) => const ProSubscriptionScreen()),
                          );
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: SubscriptionService().isPro 
                                ? [AppColors.primary, AppColors.accent]
                                : [const Color(0xFFFFD740), const Color(0xFFFFAB00)],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                             BoxShadow(
                                color: (SubscriptionService().isPro 
                                    ? AppColors.primary 
                                    : const Color(0xFFFFD740)).withAlpha(100),
                                blurRadius: 8,
                                spreadRadius: 1,
                             ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              SubscriptionService().isPro 
                                  ? Icons.settings_rounded 
                                  : Icons.workspace_premium_rounded, 
                              color: SubscriptionService().isPro ? Colors.white : Colors.black, 
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              SubscriptionService().isPro ? 'Manage' : 'PRO',
                              style: TextStyle(
                                color: SubscriptionService().isPro ? Colors.white : Colors.black,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ).animate(onPlay: (controller) => controller.repeat(reverse: true))
                    .shimmer(delay: 2000.ms, duration: 1500.ms),


                  // User Avatar/Profile
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => const ProfileScreen()),
                        ).then((_) {
                           // Refresh state when returning from profile (e.g. if history was cleared)
                           setState(() {
                             _historyFuture = StorageService().getHistory();
                             // Also refresh stats via provider if needed, but provider handles its own notify
                           });
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primary, width: 2),
                        ),
                        child: const CircleAvatar(
                          radius: 20,
                          backgroundColor: AppColors.surfaceVariant,
                          child: Icon(Icons.person_rounded, color: AppColors.primary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  children: [
                    // Gamification Stats Row
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            label: 'Daily Streak',
                            value: '${stats?.currentStreak ?? 0}',
                            icon: Icons.local_fire_department_rounded,
                            color: const Color(0xFFFF5252),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            label: 'Total XP',
                            value: '${stats?.totalXp ?? 0}',
                            icon: Icons.bolt_rounded,
                            color: const Color(0xFFFFD740),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            label: 'Interviews',
                            value: '${stats?.totalInterviews ?? 0}',
                            icon: Icons.video_camera_front_rounded,
                            color: const Color(0xFF69F0AE),
                          ),
                        ),
                      ],
                    )
                    .animate()
                    .slideX(begin: 0.2, end: 0, duration: 600.ms, curve: Curves.easeOutCubic)
                    .fadeIn(),

                    const SizedBox(height: 24),

                    // Leaderboard Section (Compact Banner)
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => const LeaderboardScreen()),
                        );
                      },
                      child: _buildLeaderboardSection(context),
                    ),
                    
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Daily Challenge Only here now
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: FutureBuilder<Map<String, dynamic>?>(
                  future: _dailyChallengeFuture,
                  builder: (context, snapshot) {
                    final topic = snapshot.data?['topic'] ?? 'Earn XP Daily';
                    return _buildGridActionCard(
                      context,
                      title: 'Daily Challenge',
                      subtitle: topic,
                      icon: Icons.calendar_today_rounded,
                      colors: const [Color(0xFF6A1B9A), Color(0xFFAB47BC)],
                      onTap: () async {
                         final challenge = await _dailyChallengeFuture;
                         if (challenge != null && context.mounted) {
                           _showChallengeDialog(challenge);
                         } else {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Loading challenge...')));
                         }
                      },
                    );
                  },
                ),
              ),
            ),

            // Charts & History Section
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    
                    // Skill Graph Title
                    const Text(
                      'Skill Mastery',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ).animate().fadeIn(delay: 400.ms),
                    
                    const SizedBox(height: 16),
                    _buildSkillMasteryChart(),

                    const SizedBox(height: 24),

                    // Recent History Title
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Recent Interviews',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (context) => const HistoryScreen()),
                            );
                          },
                          child: Text(
                            'View All',
                            style: TextStyle(color: AppColors.primary),
                          ),
                        ),
                      ],
                    ).animate().fadeIn(delay: 600.ms),

                    FutureBuilder<List<InterviewSession>>(
                      future: _historyFuture,
                      builder: (context, snapshot) {
                        if (!snapshot.hasData || snapshot.data!.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              child: Text(
                                "No interviews yet. Start your first one!",
                                style: TextStyle(color: AppColors.textSecondary),
                              ),
                            ),
                          );
                        }
                        
                        // Show only top 3 recent
                        final recent = snapshot.data!.take(3).toList();
                        
                        return Column(
                          children: recent.asMap().entries.map((entry) {
                             final session = entry.value;
                             final date = DateTime.parse(session.date);
                             final formattedDate = DateFormat('MMM d, h:mm a').format(date);
                             
                             return _buildHistoryItem(
                                context: context,
                                session: session,
                                title: session.jobRole,
                                date: formattedDate,
                                score: session.overallScore,
                                delay: (700 + (entry.key * 100)).ms,
                             );
                          }).toList(),
                        );
                      },
                    ),
                    
                    const SizedBox(height: 100), // Bottom padding
                  ],
                ),
              ),
            ),
          ],
        ),
      );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(20),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withAlpha(30),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridActionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> colors,
    required VoidCallback onTap,
    bool isPro = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors.map((c) => c.withAlpha(230)).toList(),
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: colors.first.withAlpha(80),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(50),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                if (isPro)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(80),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'PRO',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withAlpha(200),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),
    );
  }


  Widget _buildHistoryItem({
    required BuildContext context,
    required InterviewSession session,
    required String title,
    required String date,
    required int score,
    required Duration delay,
  }) {
    Color scoreColor = score >= 80 ? const Color(0xFF69F0AE) 
                      : score >= 60 ? const Color(0xFFFFD740) 
                      : const Color(0xFFFF5252);

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ResultScreen(result: session.result),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.code_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    date,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: scoreColor.withAlpha(30),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: scoreColor.withAlpha(50)),
              ),
              child: Text(
                '$score%',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: scoreColor,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ).animate(delay: delay).fadeIn().slideX(begin: 0.1, end: 0),
    );
  }

  Widget _buildSkillMasteryChart() {
    return Container(
      height: 220,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: FutureBuilder<List<InterviewSession>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Text(
                'Complete interviews to see your progress',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            );
          }

          final history = snapshot.data!;
          // Take last 7, reverse to show chronological order
          final recent = history.take(7).toList().reversed.toList();
          
          List<FlSpot> spots = [];
          List<String> labels = [];
          
          for (int i = 0; i < recent.length; i++) {
            spots.add(FlSpot(i.toDouble(), recent[i].overallScore.toDouble()));
            // Simple label: session index or date?
            // Let's use simple index 1..N for "Attempt"
            labels.add('${i + 1}');
          }

          return LineChart(
            _buildLineChartData(spots, labels),
          );
        },
      ),
    ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.1, end: 0);
  }

  LineChartData _buildLineChartData(List<FlSpot> spots, List<String> labels) {
    // If only 1 spot, add a dummy start point to make a line
    if (spots.length == 1) {
      spots.insert(0, const FlSpot(-1, 0)); // hidden point
    }

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: 25,
        getDrawingHorizontalLine: (value) {
          return FlLine(
            color: AppColors.border,
            strokeWidth: 1,
            dashArray: [5, 5],
          );
        },
      ),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            interval: 1,
            getTitlesWidget: (value, meta) {
              if (value.toInt() >= 0 && value.toInt() < labels.length) {
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    labels[value.toInt()],
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              }
              return const SizedBox();
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: false, 
          ),
        ),
      ),
      borderData: FlBorderData(show: false),
      minX: 0,
      maxX: (labels.length - 1).toDouble(),
      minY: 0,
      maxY: 100,
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          color: AppColors.primary,
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: FlDotData(show: true),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.primary.withAlpha(100),
                AppColors.primary.withAlpha(0),
              ],
            ),
          ),
        ),
      ],
    );
  }
  Widget _buildLeaderboardSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Global Leaderboard',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withAlpha(20),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary.withAlpha(50)),
              ),
              child: Row(
                children: [
                   Icon(Icons.emoji_events_rounded, color: AppColors.primary, size: 14),
                   const SizedBox(width: 4),
                   Text(
                    'Top 10',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                   ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          height: 160,
          child: FutureBuilder<List<LeaderboardEntry>>(
            future: _leaderboardFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              
              final entries = snapshot.data ?? [];
              if (entries.isEmpty) {
                return const Center(child: Text('No champions yet!', style: TextStyle(color: Colors.white70)));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: entries.length,
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  return _buildLeaderboardCard(entry, index);
                },
              );
            },
          ),
        ),
      ],
    ).animate().fadeIn(delay: 300.ms).slideX(begin: 0.1, end: 0);
  }

  Widget _buildLeaderboardCard(LeaderboardEntry entry, int index) {
    // Medal colors
    Color borderColor = AppColors.border;
    Color glowColor = Colors.transparent;
    
    if (index == 0) {
      borderColor = const Color(0xFFFFD740); // Gold
      glowColor = const Color(0xFFFFD740).withAlpha(50);
    } else if (index == 1) {
      borderColor = const Color(0xFFC0C0C0); // Silver
      glowColor = const Color(0xFFC0C0C0).withAlpha(50);
    } else if (index == 2) {
      borderColor = const Color(0xFFCD7F32); // Bronze
      glowColor = const Color(0xFFCD7F32).withAlpha(50);
    }

    return Container(
      width: 120,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: index < 3 ? 2 : 1),
        boxShadow: [
          if (index < 3)
            BoxShadow(
              color: glowColor,
              blurRadius: 10,
              spreadRadius: 1,
            ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Rank Badge
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              shape: BoxShape.circle,
            ),
            child: Text(
              '#${entry.rank}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: index < 3 ? borderColor : Colors.white,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            entry.username,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${entry.xp} XP',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  /// Fetch daily challenge from API
  void _fetchDailyChallenge() {
    _dailyChallengeFuture = ApiService().getDailyChallenge().then((res) {
      if (res.isSuccess) return res.data;
      return null;
    });
  }

  /// Build Daily Challenge Card
  Widget _buildDailyChallengeCard() {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _dailyChallengeFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: 120,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        final challenge = snapshot.data;
        if (challenge == null) {
          return const SizedBox.shrink(); // Hide if no challenge
        }

        final topic = challenge['topic'] ?? 'Coding Challenge';
        final question = challenge['question'] ?? '';
        final questionPreview = question.length > 80
            ? '${question.substring(0, 80)}...'
            : question;

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF7C3AED).withAlpha(40),
                const Color(0xFFEC4899).withAlpha(30),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF7C3AED).withAlpha(80)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF7C3AED).withAlpha(40),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.lightbulb_rounded,
                      color: Color(0xFFFFD740),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Daily Challenge',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withAlpha(30),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      '+50 XP',
                      style: TextStyle(
                        color: Color(0xFF10B981),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                topic,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                questionPreview,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    _showChallengeDialog(challenge);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C3AED),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Solve Now',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ).animate().fadeIn(delay: 350.ms).slideY(begin: 0.1, end: 0);
      },
    );
  }

  /// Show Challenge Dialog
  void _showChallengeDialog(Map<String, dynamic> challenge) {
    final topic = challenge['topic'] ?? 'Challenge';
    final question = challenge['question'] ?? '';
    final TextEditingController answerController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.lightbulb_rounded, color: Color(0xFFFFD740)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                topic,
                style: const TextStyle(color: Colors.white, fontSize: 18),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                question,
                style: TextStyle(color: AppColors.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: answerController,
                maxLines: 5,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Write your answer here...',
                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
                  filled: true,
                  fillColor: AppColors.surfaceVariant,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              // Award XP and close
              final provider = context.read<InterviewProvider>();
              provider.addXp(50);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('🎉 +50 XP! Challenge completed!'),
                  backgroundColor: const Color(0xFF10B981),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7C3AED),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  /// Build Resume Roast Card
  Widget _buildResumeRoastCard(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (context) => const ResumeRoastScreen()),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFFEF4444).withAlpha(30),
              const Color(0xFFF97316).withAlpha(20),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFEF4444).withAlpha(60)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withAlpha(40),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                '🔥',
                style: TextStyle(fontSize: 28),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Roast My Resume',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Get brutal AI feedback on your resume',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: const Color(0xFFEF4444),
              size: 18,
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1, end: 0);
  }
}
